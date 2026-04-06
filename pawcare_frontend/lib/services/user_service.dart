import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class UserService {
  /// Get all users (Owner only)
  static Future<List<Map<String, dynamic>>> getUsers(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/view_users/$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load users');
    }
  }

  /// Update user role (Owner only)
  static Future<void> setUserRole(int requesterId, int targetUserId, String newRole) async {
    final url = Uri.parse('${AppConstants.baseUrl}/set_user_role');
    final response = await http.put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'requester_id': requesterId,
        'target_user_id': targetUserId,
        'new_role': newRole,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update user role');
    }
  }

  /// Get owner dashboard stats
  static Future<Map<String, dynamic>> getOwnerStats(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/owner_stats/$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load owner stats');
    }
  }
}

