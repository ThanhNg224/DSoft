import 'package:spa_project/features/session/data/api_sign_in_repository.dart';
import 'package:spa_project/features/session/data/stored_session.dart';
import 'package:spa_project/features/session/domain/session.dart';
import 'package:spa_project/model/response/model_list_spa.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:spa_project/base_project/package.dart';
import 'package:spa_project/common/monitor_router_page.dart';
import 'package:spa_project/common/multi_bloc.dart';
import 'package:spa_project/router/app_part.dart';
import 'package:spa_project/view/login/login_screen.dart';
import 'package:spa_project/view/multi_view/multi_view_screen.dart';

import 'view/chose_spa/chose_spa_screen.dart';

void main() async {
  Utilities.initSplash();
  await Global.load();
  final api = Repository();
  runApp(
    MultiBloc(
      child: MyApp(
        session: const StoredSession(),
        signIn: ApiSignInRepository(api),
        loadWorkspaces: api.listSpaAPI,
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.session,
    required this.signIn,
    required this.loadWorkspaces,
  });

  final SessionStore session;
  final SignInRepository signIn;
  final Future<Result<ModelListSpa>> Function() loadWorkspaces;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('vi', 'VN'), Locale('en', 'US')],
      title: 'DATA SPA',
      debugShowCheckedModeBanner: false,
      navigatorObservers: [MonitorRouterPage()],
      theme: ThemeData(
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: MyColor.slateBlue,
          selectionHandleColor: MyColor.slateBlue,
        ),
      ),
      onGenerateRoute:
          (settings) => AppRouter.generateRoute(
            settings,
            session: session,
            signIn: signIn,
            loadWorkspaces: loadWorkspaces,
          ),
      initialRoute: switch (sessionDestination(session)) {
        SessionDestination.signIn => LoginScreen.router,
        SessionDestination.workspaceSelection => ChoseSpaScreen.router,
        SessionDestination.workspace => MultiViewScreen.router,
      },
    );
  }
}
