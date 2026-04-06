import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class MarketplaceService {
  /// Fetch all items with optional search, sort, category filters
  static Future<List<Map<String, dynamic>>> getItems({
    String search = '',
    String sort = 'newest',
    String category = '',
  }) async {
    final queryParams = <String, String>{};
    if (search.isNotEmpty) queryParams['search'] = search;
    if (sort.isNotEmpty) queryParams['sort'] = sort;
    if (category.isNotEmpty) queryParams['category'] = category;

    final uri = Uri.parse('${AppConstants.baseUrl}/view_items')
        .replace(queryParameters: queryParams);


    final response = await http.get(uri);


    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);

      return List<Map<String, dynamic>>.from(data);
    } else {

      throw Exception('Failed to load items');
    }
  }

  /// Fetch single item details
  static Future<Map<String, dynamic>> getItemDetail(int itemId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/view_item/$itemId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Item not found');
    }
  }

  /// Add item (shopkeeper only)
  static Future<void> addItem(Map<String, dynamic> data) async {
    final url = Uri.parse('${AppConstants.baseUrl}/add_item');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body);
      throw Exception(body['message'] ?? 'Failed to add item');
    }
  }

  /// Update item (shopkeeper only)
  static Future<void> updateItem(int itemId, Map<String, dynamic> data) async {
    final url = Uri.parse('${AppConstants.baseUrl}/update_item/$itemId');
    final response = await http.put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update item');
    }
  }

  /// Delete item (shopkeeper only)
  static Future<void> deleteItem(int itemId, int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/delete_item/$itemId');
    final response = await http.delete(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'user_id': userId}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to delete item');
    }
  }

  /// Get cart for a user
  static Future<Map<String, dynamic>> getCart(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/view_cart/$userId');

    final response = await http.get(url);


    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {

      throw Exception('Failed to load cart');
    }
  }

  /// Add item to cart
  static Future<void> addToCart(int userId, int itemId, {int quantity = 1}) async {
    final url = Uri.parse('${AppConstants.baseUrl}/add_to_cart');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': userId,
        'item_id': itemId,
        'quantity': quantity,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to add to cart');
    }
  }

  /// Update cart item quantity
  static Future<void> updateCartItem(int cartItemId, int quantity) async {
    final url = Uri.parse('${AppConstants.baseUrl}/update_cart_item/$cartItemId');
    final response = await http.put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'quantity': quantity}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update cart');
    }
  }

  /// Remove item from cart
  static Future<void> removeFromCart(int cartItemId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/remove_from_cart/$cartItemId');
    final response = await http.delete(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to remove from cart');
    }
  }

  /// Checkout
  static Future<Map<String, dynamic>> checkout(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/checkout/$userId');
    final response = await http.post(url);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final body = jsonDecode(response.body);
      throw Exception(body['message'] ?? 'Checkout failed');
    }
  }

  /// Get shopkeeper/marketplace stats
  static Future<Map<String, dynamic>> getShopkeeperStats(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/shopkeeper_stats/$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load shopkeeper stats');
    }
  }

  /// Get all orders (shopkeeper/owner/staff)
  static Future<List<Map<String, dynamic>>> getOrders(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/view_orders/$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load orders');
    }
  }

  /// Get user's own order history
  static Future<List<Map<String, dynamic>>> getMyOrders(int userId) async {
    final url = Uri.parse('${AppConstants.baseUrl}/my_orders/$userId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load order history');
    }
  }
}

