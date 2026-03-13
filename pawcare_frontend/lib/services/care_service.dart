import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class CareService {
  /// Book a care service (vaccination, grooming, or training)
  static Future<void> bookCareService(Map<String, dynamic> data) async {
    final url = Uri.parse('${AppConstants.baseUrl}/book_care_service');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to book care service');
    }
  }

  /// Get care services for a user, optionally filtered by category
  static Future<List<Map<String, dynamic>>> getCareServices(
      int userId, {String? category}) async {
    String urlStr = '${AppConstants.baseUrl}/view_care_services/$userId';
    if (category != null && category.isNotEmpty) {
      urlStr += '?category=$category';
    }
    final url = Uri.parse(urlStr);
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load care services');
    }
  }

  /// Get all care services (staff/owner)
  static Future<List<Map<String, dynamic>>> getAllCareServices(
      int userId, {String? category}) async {
    String urlStr = '${AppConstants.baseUrl}/view_all_care_services/$userId';
    if (category != null && category.isNotEmpty) {
      urlStr += '?category=$category';
    }
    final url = Uri.parse(urlStr);
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load all care services');
    }
  }

  /// Cancel a care service
  static Future<void> cancelCareService(int serviceId) async {
    final url =
        Uri.parse('${AppConstants.baseUrl}/cancel_care_service/$serviceId');
    final response = await http.put(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to cancel care service');
    }
  }
}
