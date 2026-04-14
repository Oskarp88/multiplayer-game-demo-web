import 'package:shared_preferences/shared_preferences.dart';
import 'package:multiplayer_demo/models/user_model.dart';

class LocalStorageService {
  static Future<void> saveSession({
    required String accessToken,
    required UserModel user,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('accessToken', accessToken);
    await prefs.setString('myUserId', user.id);
    await prefs.setString('myName', user.name);
    await prefs.setString('userJson', user.toRawJson());
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('accessToken');
  }

  static Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('myUserId');
  }

  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('myName');
  }

  static Future<UserModel?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('userJson');

    if (raw == null || raw.isEmpty) return null;

    try {
      return UserModel.fromRawJson(raw);
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, String?>> getSession() async {
    final prefs = await SharedPreferences.getInstance();

    return {
      'accessToken': prefs.getString('accessToken'),
      'userId': prefs.getString('myUserId'),
      'userName': prefs.getString('myName'),
    };
  }
}