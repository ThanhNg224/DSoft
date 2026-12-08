import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spa_project/base_project/api/exception.dart';
import 'package:spa_project/base_project/api/service_network.dart';
import 'package:spa_project/common/multi_bloc.dart';
import 'package:spa_project/common/constant.dart';
import 'package:spa_project/common/global.dart';
import 'package:spa_project/features/session/data/api_sign_in_repository.dart';
import 'package:spa_project/features/session/data/stored_session.dart';
import 'package:spa_project/features/session/domain/session.dart';
import 'package:spa_project/model/request/req_login.dart';
import 'package:spa_project/model/response/model_list_spa.dart';
import 'package:spa_project/model/response/model_user.dart' show ModelUser;
import 'package:spa_project/repository/repository_part.dart';
import 'package:spa_project/res/my_config.dart';
import 'package:spa_project/view/login/bloc/login_bloc.dart';
import 'package:spa_project/view/login/login_screen.dart';
import 'package:spa_project/view/multi_view/multi_view_screen.dart';

import 'fakes.dart';

void main() {
  test(
    'selects the original startup destinations from typed session state',
    () {
      final session = MemorySession();
      expect(sessionDestination(session), SessionDestination.signIn);
      session.saveToken('offline-token');
      expect(
        sessionDestination(session),
        SessionDestination.workspaceSelection,
      );
      session.selectWorkspace('{"id":4,"name":"Offline shop"}');
      expect(sessionDestination(session), SessionDestination.workspace);
      session.signOut();
      expect(sessionDestination(session), SessionDestination.signIn);
      expect(StoredSession.decodeWorkspace('invalid JSON'), isNull);
      expect(StoredSession.decodeWorkspace('[1,2]'), isNull);
    },
  );

  test(
    'reads and clears existing stored session keys without dropping remembered phone',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({
        MyConfig.tokenStringKey: 'offline-token',
        Constant.defaultSpa: '{"id":4,"name":"Offline fixture"}',
        Constant.myPhoneNumber: '0000000000',
      });
      await Global.load();
      const stored = StoredSession();
      expect(stored.token, 'offline-token');
      expect(stored.workspaceId, 4);
      expect(stored.rememberedPhone, '0000000000');
      stored.signOut();
      expect(stored.token, isEmpty);
      expect(stored.workspaceJson, isEmpty);
      expect(stored.rememberedPhone, '0000000000');
      stored.selectWorkspace('{broken');
      expect(stored.hasWorkspace, isFalse);
    },
  );

  test('maps legacy sign-in codes and preserves the request schema', () async {
    final api = _SignInApi();
    final repo = ApiSignInRepository(api);
    Future<SignInResult> attempt() =>
        repo.signIn(phone: '0000000000', password: 'offline-fixture');
    expect(await attempt(), isA<SignedIn>());
    expect(api.request, containsPair('phone', '0000000000'));
    expect(api.request, containsPair('password', 'offline-fixture'));
    expect(api.request, contains('token_device'));
    api.code = 5;
    expect(await attempt(), isA<SignedIn>());
    api.code = 3;
    expect(
      (await attempt() as SignInFailed).kind,
      SignInFailureKind.invalidCredentials,
    );
    api.code = 4;
    expect((await attempt() as SignInFailed).kind, SignInFailureKind.inactive);
    api.code = Result.isOk;
    api.token = '';
    expect(
      (await attempt() as SignInFailed).kind,
      SignInFailureKind.missingSession,
    );
  });

  test(
    'request injection preserves session field placement without mutating input',
    () async {
      final session = MemorySession()
        ..saveToken('offline-token')
        ..selectWorkspace('{"id":9}');
      final observed = <Object?>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://test.invalid'))
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              observed.add(options.data);
              handler.resolve(
                Response(requestOptions: options, statusCode: 200, data: 'ok'),
              );
            },
          ),
        );
      addTearDown(dio.close);
      final network = ServiceNetwork(
        baseUrl: 'https://test.invalid',
        session: session,
        client: dio,
      );
      final original = <String, dynamic>{'name': 'fictional'};
      await network.post<String>(
        endpoint: '/fixture',
        data: original,
        withToken: true,
        fromJson: (x) => x as String,
      );
      await network.post<String>(
        endpoint: '/fixture',
        data: original,
        fromJson: (x) => x as String,
      );
      final form = FormData.fromMap(original);
      await network.postFormData<String>(
        endpoint: '/fixture',
        data: form,
        withToken: true,
        fromJson: (x) => x as String,
      );
      expect(original, {'name': 'fictional'});
      expect(observed[0], {
        'name': 'fictional',
        'id_spa': 9,
        MyConfig.tokenStringKey: 'offline-token',
      });
      expect(observed[1], {'name': 'fictional', 'id_spa': 9});
      expect(
          Map<String, String>.fromEntries((observed[2] as FormData).fields), {
        'name': 'fictional',
        MyConfig.tokenStringKey: 'offline-token',
        'id_spa': '9',
      });
    },
  );

  testWidgets(
    'sign-in prevents duplicate submissions and routes successful sign-in',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final pending = Completer<SignInResult>();
      final session = MemorySession();
      final fake = FakeSignIn((_, unusedPassword) => pending.future);
      await tester.pumpWidget(
        MultiBloc(
          child: MaterialApp(
            routes: {
              MultiViewScreen.router: (_) =>
                  const Scaffold(body: Text('Offline workspace')),
            },
            home: BlocProvider(
              create: (_) => LoginBloc(),
              child: LoginScreen(
                session: session,
                signIn: fake,
                loadWorkspaces: () async => Success(
                  ModelListSpa(code: Result.isOk, data: [Data(id: 4)]),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      final fields = find.byType(EditableText);
      await tester.enterText(fields.at(0), '0000000000');
      await tester.enterText(fields.at(1), 'offline-fixture');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final button = find.text('Đăng nhập');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.tap(button, warnIfMissed: false);
      await tester.pump();
      expect(fake.calls, 1);
      expect(find.text('Đang đăng nhập…'), findsOneWidget);
      pending.complete(const SignedIn('offline-token'));
      await tester.pumpAndSettle();
      expect(find.text('Offline workspace'), findsOneWidget);
      expect(session.token, 'offline-token');
      expect(session.workspaceId, 4);
      expect(session.rememberedPhone, isEmpty);
    },
  );
}

class _SignInApi implements Repository {
  Map<String, dynamic>? request;
  int code = Result.isOk;
  String token = 'offline-token';

  @override
  Future<Result<ModelUser>> loginAPI(ReqLogin body) async {
    request = body.toJson();
    return Success(
      ModelUser.fromJson({
        'code': code,
        'data': {'token': token},
      }),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
