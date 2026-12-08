import 'dart:convert';

import 'package:spa_project/features/session/domain/session.dart';

final class MemorySession implements SessionStore {
  @override
  String token = '';
  @override
  String rememberedPhone = '';
  @override
  String workspaceJson = '';

  @override
  int? get workspaceId => workspaceJson.isEmpty
      ? null
      : (jsonDecode(workspaceJson) as Map<String, dynamic>)['id'] as int?;

  @override
  bool get hasWorkspace => workspaceId != null;

  @override
  void saveToken(String token) => this.token = token;

  @override
  void rememberPhone(String phone) => rememberedPhone = phone;

  @override
  void selectWorkspace(String serialized) => workspaceJson = serialized;

  @override
  void signOut() {
    token = '';
    workspaceJson = '';
  }
}

final class FakeSignIn implements SignInRepository {
  FakeSignIn(this.onSignIn);

  final Future<SignInResult> Function(String, String) onSignIn;
  int calls = 0;

  @override
  Future<SignInResult> signIn({
    required String phone,
    required String password,
  }) {
    calls++;
    return onSignIn(phone, password);
  }
}
