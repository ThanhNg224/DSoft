import 'dart:convert';

import 'package:spa_project/common/constant.dart';
import 'package:spa_project/common/global.dart';
import 'package:spa_project/res/my_config.dart';

import '../domain/session.dart';

/// The legacy on-device keys stay unchanged, so upgrades preserve sessions.
final class StoredSession implements SessionStore {
  const StoredSession();

  @override
  String get token => Global.getString(MyConfig.tokenStringKey);

  @override
  String get rememberedPhone => Global.getString(Constant.myPhoneNumber);

  @override
  String get workspaceJson => Global.getString(Constant.defaultSpa);

  @override
  int? get workspaceId {
    final workspace = decodeWorkspace(workspaceJson);
    final id = workspace?['id'];
    return id is int ? id : null;
  }

  @override
  bool get hasWorkspace => workspaceId != null;

  static Map<String, dynamic>? decodeWorkspace(String stored) {
    if (stored.isEmpty) return null;
    try {
      final decoded = jsonDecode(stored);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  @override
  void saveToken(String value) =>
      Global.setString(MyConfig.tokenStringKey, value);

  @override
  void rememberPhone(String value) =>
      Global.setString(Constant.myPhoneNumber, value);

  @override
  void selectWorkspace(String serialized) =>
      Global.setString(Constant.defaultSpa, serialized);

  @override
  void signOut() {
    saveToken('');
    selectWorkspace('');
  }
}
