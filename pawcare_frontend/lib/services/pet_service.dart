import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class PetService {
  /// Get all pets for a user
  static Future<List<Map<String, dynamic>>> getPets(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/view_pets/$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load pets');
    }
  }

  /// Add a new pet
  static Future<void> addPet(Map<String, dynamic> data) async {
    final url = Uri.parse('${AppConstants.baseUrl}/add_pet');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to add pet');
    }
  }

  /// Update a pet profile
  static Future<void> updatePet(int petId, Map<String, dynamic> data) async {
    final url = Uri.parse('${AppConstants.baseUrl}/update_pet/$petId');
    final response = await http.put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update pet');
    }
  }

  /// Get all pets in the system (staff/owner)
  static Future<List<Map<String, dynamic>>> getAllPets(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/view_all_pets/$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load all pets');
    }
  }

  /// Delete a pet profile
  static Future<void> deletePet(int petId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/delete_pet/$petId');
    final response = await http.delete(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to delete pet');
    }
  }
}
