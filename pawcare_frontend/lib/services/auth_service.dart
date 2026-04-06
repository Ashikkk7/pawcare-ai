import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class AuthService {
  /// ---------------- LOGIN ----------------
  /// Sends email & password to backend
  /// Returns user data if successful
  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    final url = Uri.parse('${AppConstants.baseUrl}/login');

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Login failed');
    }
  }

  /// ---------------- REGISTER ----------------
  /// Sends name, email & password to backend
  /// Used for signup
  static Future<void> register(
      String name, String email, String password, {String? phone}) async {
    final url = Uri.parse('${AppConstants.baseUrl}/add_user');

    final body = {
      'name': name,
      'email': email,
      'password': password,
    };
    if (phone != null && phone.isNotEmpty) {
      body['phone'] = phone;
    }

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    // Backend returns 200 on success
    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Registration failed');
    }
  }
}