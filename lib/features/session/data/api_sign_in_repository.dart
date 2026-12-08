import 'package:spa_project/base_project/api/exception.dart';
import 'package:spa_project/model/request/req_login.dart';
import 'package:spa_project/model/response/model_user.dart';
import 'package:spa_project/repository/repository_part.dart';

import '../domain/session.dart';

final class ApiSignInRepository implements SignInRepository {
  ApiSignInRepository(this._api);
  final Repository _api;

  @override
  Future<SignInResult> signIn({
    required String phone,
    required String password,
  }) async {
    final result = await _api.loginAPI(
      ReqLogin(phone: phone, password: password, tokenDevice: 'flihwhef'),
    );
    return switch (result) {
      Success<ModelUser>(:final value) => _interpret(value),
      Failure<ModelUser>(:final errorCode) => SignInFailed(
        SignInFailureKind.unavailable,
        transportCode: errorCode,
      ),
    };
  }

  SignInResult _interpret(ModelUser value) {
    final token = value.data?.token;
    return switch (value.code) {
      Result.isOk || 5 =>
        token == null || token.isEmpty
            ? const SignInFailed(SignInFailureKind.missingSession)
            : SignedIn(token),
      3 => const SignInFailed(SignInFailureKind.invalidCredentials),
      4 => const SignInFailed(SignInFailureKind.inactive),
      _ => const SignInFailed(SignInFailureKind.unavailable),
    };
  }
}
