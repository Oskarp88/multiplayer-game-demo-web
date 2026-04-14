import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // static const String baseUrl = 'http://localhost:5001';
  // static const String socketBaseUrl = 'http://localhost:5001';

  static const String baseUrl = 'https://multiplayer-game-backend-zx9m.onrender.com';
  static const String socketBaseUrl = 'https://multiplayer-game-backend-zx9m.onrender.com';

  // static const String baseUrl = 'http://192.168.2.7:5001';
  // static const String socketBaseUrl = 'http://192.168.2.7:5001';

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email.trim(),
        'password': password,
      }),
    );

    final data = jsonDecode(res.body);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return Map<String, dynamic>.from(data);
    } else {
      throw Exception((data['message'] ?? 'Login incorrecto').toString());
    }
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name.trim(),
        'username': username.trim(),
        'email': email.trim(),
        'password': password,
      }),
    );

    final data = jsonDecode(res.body);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return Map<String, dynamic>.from(data);
    } else {
      throw Exception((data['message'] ?? 'No se pudo registrar').toString());
    }
  }

  static Future<List<Map<String, dynamic>>> getConversation({
    required String accessToken,
    required String myUserId,
    required String otherUserId,
  }) async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/chat/history/$myUserId/$otherUserId'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );

    final data = jsonDecode(res.body);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final raw = data is List ? data : (data['messages'] ?? []);
      return List<Map<String, dynamic>>.from(
        raw.map((item) => Map<String, dynamic>.from(item)),
      );
    } else {
      throw Exception((data['error'] ?? data['message'] ?? 'No se pudo cargar la conversación').toString());
    }
  }
  static Future<Map<String, dynamic>> sendMessage({
    required String accessToken,
    required String to,
    required String content,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/chat/send'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({
        'to': to,
        'content': content,
      }),
    );

    final data = jsonDecode(res.body);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return Map<String, dynamic>.from(data);
    } else {
      throw Exception((data['error'] ?? data['message'] ?? 'No se pudo enviar el mensaje').toString());
    }
  }
}