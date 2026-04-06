import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class BookingService {
  /// Book daycare
  static Future<void> bookDaycare(Map<String, dynamic> data) async {
    final url = Uri.parse('${AppConstants.baseUrl}/book_daycare');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to book daycare');
    }
  }

  /// Get bookings for a user
  static Future<List<Map<String, dynamic>>> getBookings(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/view_bookings/$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load bookings');
    }
  }

  /// Cancel a booking
  static Future<void> cancelBooking(int bookingId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/cancel_booking/$bookingId');
    final response = await http.put(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to cancel booking');
    }
  }

  /// Get all bookings (staff/owner)
  static Future<List<Map<String, dynamic>>> getAllBookings(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/view_all_bookings/$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load all bookings');
    }
  }

  /// Update booking status (staff/owner)
  static Future<void> updateBookingStatus(
      int bookingId, String status, int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/update_booking_status');
    final response = await http.put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'booking_id': bookingId,
        'status': status,
        'user_id': userId,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update booking status');
    }
  }

  /// Get staff dashboard stats
  static Future<Map<String, dynamic>> getStaffStats(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/staff_stats/$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load stats');
    }
  }

  /// Get booking stats (staff/owner admin dashboard)
  static Future<Map<String, dynamic>> getBookingStats(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/booking_stats/$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load booking stats');
    }
  }
}
