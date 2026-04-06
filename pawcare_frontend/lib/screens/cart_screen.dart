import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/theme.dart';
import '../services/marketplace_service.dart';

class CartScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const CartScreen({super.key, required this.user});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  Map<String, dynamic>? cartData;
  bool isLoading = true;
  bool isCheckingOut = false;

  @override
  void initState() {
    super.initState();
    _loadCart();
  }

  Future<void> _loadCart() async {
    setState(() => isLoading = true);
    try {
      final result = await MarketplaceService.getCart(widget.user['user_id']);
      setState(() {
        cartData = result;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _updateQuantity(int cartItemId, int newQty) async {
    try {
      await MarketplaceService.updateCartItem(cartItemId, newQty);
      _loadCart();
    } catch (_) {}
  }

  Future<void> _removeItem(int cartItemId) async {
    try {
      await MarketplaceService.removeFromCart(cartItemId);
      _loadCart();
    } catch (_) {}
  }

  Future<void> _checkout() async {
    setState(() => isCheckingOut = true);
    try {
      final result =
          await MarketplaceService.checkout(widget.user['user_id']);
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                const Icon(Icons.check_circle, color: AppTheme.success, size: 28),
                const SizedBox(width: 10),
                Text("Order Placed!", style: AppTheme.heading3),
              ],
            ),
            content: Text(
              "Order #${result['order_id']} placed successfully.\nTotal: \u20B9${(result['total'] as num).toStringAsFixed(2)}",
              style: AppTheme.bodyText,
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: Text("Done",
                    style: GoogleFonts.manrope(
                        color: AppTheme.primary, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', ''),
                style: GoogleFonts.manrope()),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
    setState(() => isCheckingOut = false);
  }

  @override
  Widget build(BuildContext context) {
    final items =
        cartData != null ? (cartData!['items'] as List? ?? []) : [];
    final subtotal = cartData?['subtotal'] ?? 0.0;
    final deliveryFee = cartData?['delivery_fee'] ?? 0.0;
    final total = cartData?['total'] ?? 0.0;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: AppTheme.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "My Cart",
          style: GoogleFonts.manrope(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        actions: [
          if (items.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  "${items.length} item${items.length > 1 ? 's' : ''}",
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : items.isEmpty
              ? _buildEmptyCart()
              : Column(
                  children: [
                    // Cart items list
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item =
                              items[index] as Map<String, dynamic>;
                          return _cartItemCard(item);
                        },
                      ),
                    ),

                    // Order summary
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(24)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 16,
                            offset: const Offset(0, -4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _summaryRow("Subtotal",
                              "\u20B9${(subtotal as num).toStringAsFixed(2)}"),
                          const SizedBox(height: 8),
                          _summaryRow("Delivery Fee",
                              "\u20B9${(deliveryFee as num).toStringAsFixed(2)}"),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(),
                          ),
                          _summaryRow(
                            "Total",
                            "\u20B9${(total as num).toStringAsFixed(2)}",
                            isBold: true,
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton(
                              onPressed: isCheckingOut ? null : _checkout,
                              style: AppTheme.primaryButton,
                              child: isCheckingOut
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Text("Proceed to Checkout",
                                      style: AppTheme.buttonText),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.shopping_cart_outlined,
                size: 56, color: AppTheme.primary),
          ),
          const SizedBox(height: 20),
          Text("Your cart is empty", style: AppTheme.heading3),
          const SizedBox(height: 8),
          Text("Browse the marketplace to add items",
              style: AppTheme.bodyText),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: AppTheme.primaryButton.copyWith(
              padding: WidgetStatePropertyAll(
                const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              ),
            ),
            child: Text("Browse Marketplace", style: AppTheme.buttonText),
          ),
        ],
      ),
    );
  }

  Widget _cartItemCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Image
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              image: (item['image_url'] != null &&
                      item['image_url'].toString().isNotEmpty)
                  ? DecorationImage(
                      image: NetworkImage(item['image_url']),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: (item['image_url'] == null ||
                    item['image_url'].toString().isEmpty)
                ? const Center(
                    child: Icon(Icons.shopping_bag_outlined,
                        size: 28, color: AppTheme.textLight),
                  )
                : null,
          ),
          const SizedBox(width: 14),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name'] ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "\u20B9${(item['price'] as num).toStringAsFixed(2)}",
                  style: GoogleFonts.manrope(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                // Quantity controls
                Row(
                  children: [
                    _qtyBtn(Icons.remove, () {
                      if (item['quantity'] > 1) {
                        _updateQuantity(
                            item['cart_item_id'], item['quantity'] - 1);
                      }
                    }),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        '${item['quantity']}',
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _qtyBtn(Icons.add, () {
                      _updateQuantity(
                          item['cart_item_id'], item['quantity'] + 1);
                    }),
                  ],
                ),
              ],
            ),
          ),
          // Delete button
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.delete_outline,
                  size: 18, color: AppTheme.error),
            ),
            onPressed: () => _removeItem(item['cart_item_id']),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: isBold
              ? GoogleFonts.manrope(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary)
              : AppTheme.bodyText,
        ),
        Text(
          value,
          style: isBold
              ? GoogleFonts.manrope(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary)
              : GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary),
        ),
      ],
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: AppTheme.textPrimary),
      ),
    );
  }
}
