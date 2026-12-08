enum SessionDestination { signIn, workspaceSelection, workspace }

abstract interface class SessionStore {
  String get token;
  String get rememberedPhone;
  String get workspaceJson;
  int? get workspaceId;
  bool get hasWorkspace;
  void saveToken(String token);
  void rememberPhone(String phone);
  void selectWorkspace(String serialized);
  void signOut();
}

SessionDestination sessionDestination(SessionStore session) {
  if (session.token.isEmpty) return SessionDestination.signIn;
  return session.hasWorkspace
      ? SessionDestination.workspace
      : SessionDestination.workspaceSelection;
}

enum SignInFailureKind {
  invalidCredentials,
  inactive,
  missingSession,
  unavailable,
}

sealed class SignInResult {
  const SignInResult();
}

final class SignedIn extends SignInResult {
  const SignedIn(this.token);
  final String token;
}

final class SignInFailed extends SignInResult {
  const SignInFailed(this.kind, {this.transportCode});
  final SignInFailureKind kind;
  final int? transportCode;
}

abstract interface class SignInRepository {
  Future<SignInResult> signIn({
    required String phone,
    required String password,
  });
}
