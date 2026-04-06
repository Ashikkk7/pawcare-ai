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

  /// Upload a vaccination record
  static Future<void> uploadVaccinationRecord(Map<String, dynamic> data) async {
    final url = Uri.parse('${AppConstants.baseUrl}/upload_vaccination_record');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    ).timeout(
      const Duration(seconds: 60),
      onTimeout: () => http.Response('{"error": "Upload timed out"}', 408),
    );
    if (response.statusCode != 200) {
      throw Exception('Upload failed (${response.statusCode}): ${response.body}');
    }
  }

  /// Get vaccination records for a pet
  static Future<List<Map<String, dynamic>>> getVaccinationRecords(int petId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/vaccination_records/$petId');
    final response = await http.get(url);
    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load vaccination records');
    }
  }

  /// Get vaccination record image
  static Future<Map<String, dynamic>> getVaccinationRecordImage(int recordId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/vaccination_record_image/$recordId');
    final response = await http.get(url);
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load vaccination record image');
    }
  }

  /// Delete a vaccination record
  static Future<void> deleteVaccinationRecord(int recordId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/delete_vaccination_record/$recordId');
    final response = await http.delete(url);
    if (response.statusCode != 200) {
      throw Exception('Failed to delete vaccination record');
    }
  }

  /// Update care service status (staff/owner only)
  static Future<void> updateCareServiceStatus(int serviceId, int userId, String status) async {
    final url = Uri.parse('${AppConstants.baseUrl}/update_care_service_status/$serviceId');
    final response = await http.put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'user_id': userId, 'status': status}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update service status');
    }
  }

  /// Get care service stats (staff/owner only)
  static Future<Map<String, dynamic>> getCareServiceStats(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/care_service_stats/$userId');
    final response = await http.get(url);
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load care service stats');
    }
  }
}
