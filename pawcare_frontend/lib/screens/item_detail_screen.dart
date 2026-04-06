import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/theme.dart';
import '../services/marketplace_service.dart';
import 'add_item_screen.dart';

class ItemDetailScreen extends StatefulWidget {
  final int itemId;
  final Map<String, dynamic> user;

  const ItemDetailScreen({
    super.key,
    required this.itemId,
    required this.user,
  });

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  Map<String, dynamic>? item;
  bool isLoading = true;
  int quantity = 1;
  bool isAddingToCart = false;
  bool isDeleting = false;

  bool get isAuthorized {
    // Robust check for various role cases
    final String role = (widget.user['role'] ?? 'user').toString().toLowerCase().trim();
    final bool allowed = role == 'shopkeeper' || role == 'owner' || role == 'staff';
    return allowed;
  }

  @override
  void initState() {
    super.initState();
    _loadItem();
  }

  Future<void> _loadItem() async {
    try {
      final result = await MarketplaceService.getItemDetail(widget.itemId);
      setState(() {
        item = result;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _addToCart() async {
    setState(() => isAddingToCart = true);
    try {
      await MarketplaceService.addToCart(
        widget.user['user_id'],
        widget.itemId,
        quantity: quantity,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Added $quantity item(s) to cart!",
                style: GoogleFonts.manrope()),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        String errorMsg = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg.contains('500') ? "Failed to add to cart" : errorMsg,
                style: GoogleFonts.manrope()),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
    setState(() => isAddingToCart = false);
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Delete Item", style: AppTheme.heading3),
        content: Text("Are you sure you want to delete this item?",
            style: AppTheme.bodyText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text("Cancel", style: AppTheme.bodyText),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text("Delete",
                style: AppTheme.bodyText.copyWith(color: AppTheme.error)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _deleteItem();
    }
  }

  Future<void> _deleteItem() async {
    setState(() => isDeleting = true);
    try {
      await MarketplaceService.deleteItem(
        widget.itemId,
        widget.user['user_id'],
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Item deleted", style: GoogleFonts.manrope()),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to delete", style: GoogleFonts.manrope()),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
    if (mounted) setState(() => isDeleting = false);
  }
  @override
  Widget build(BuildContext context) {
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
          "Item Details",
          style: GoogleFonts.manrope(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        actions: [
          if (isAuthorized && item != null) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: AppTheme.primary),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddItemScreen(
                      user: widget.user,
                      existingItem: item,
                    ),
                  ),
                );
                _loadItem();
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppTheme.error),
              onPressed: _confirmDelete,
            ),
          ],
          const SizedBox(width: 8),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : item == null
              ? Center(
                  child: Text("Item not found", style: AppTheme.heading3))
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Large product image
                      Container(
                        width: double.infinity,
                        height: 280,
                        margin: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(20),
                          image: (item!['image_url'] != null &&
                                  item!['image_url'].toString().isNotEmpty)
                              ? DecorationImage(
                                  image: NetworkImage(item!['image_url']),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: (item!['image_url'] == null ||
                                item!['image_url'].toString().isEmpty)
                            ? const Center(
                                child: Icon(Icons.shopping_bag_outlined,
                                    size: 80, color: AppTheme.textLight),
                              )
                            : null,
                      ),

                      // Item info
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(
                              top: Radius.circular(24)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Name + Price row
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    item!['name'] ?? '',
                                    style: AppTheme.heading2,
                                  ),
                                ),
                                Text(
                                  "\u20B9${(item!['price'] as num).toStringAsFixed(2)}",
                                  style: GoogleFonts.manrope(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            // Category + Stock badges
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    item!['category'] ?? 'General',
                                    style: GoogleFonts.manrope(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: (item!['stock'] ?? 0) > 0
                                        ? AppTheme.success.withValues(alpha: 0.1)
                                        : AppTheme.error.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    (item!['stock'] ?? 0) > 0
                                        ? "In Stock (${item!['stock']})"
                                        : "Out of Stock",
                                    style: GoogleFonts.manrope(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: (item!['stock'] ?? 0) > 0
                                          ? AppTheme.success
                                          : AppTheme.error,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // Description
                            Text("Description", style: AppTheme.heading3),
                            const SizedBox(height: 8),
                            Text(
                              item!['description'] ?? 'No description available.',
                              style: AppTheme.bodyText.copyWith(height: 1.6),
                            ),

                            const SizedBox(height: 24),

                            // Quantity selector
                            Text("Quantity", style: AppTheme.heading3),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _qtyButton(Icons.remove, () {
                                  if (quantity > 1) {
                                    setState(() => quantity--);
                                  }
                                }),
                                Container(
                                  width: 50,
                                  alignment: Alignment.center,
                                  child: Text(
                                    '$quantity',
                                    style: GoogleFonts.manrope(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                                _qtyButton(Icons.add, () {
                                  if (quantity < (item!['stock'] ?? 0)) {
                                    setState(() => quantity++);
                                  } else {
                                     ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text("Only ${item!['stock']} units in stock", style: GoogleFonts.manrope()),
                                          backgroundColor: AppTheme.error,
                                          duration: const Duration(seconds: 1),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                  }
                                }),
                              ],
                            ),

                            const SizedBox(height: 28),

                            // Add to cart button
                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton.icon(
                                onPressed: (isAddingToCart || (item!['stock'] ?? 0) <= 0) ? null : _addToCart,
                                icon: isAddingToCart
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.shopping_cart_outlined,
                                        color: Colors.white),
                                label: Text(
                                  (item!['stock'] ?? 0) <= 0 
                                      ? "Out of Stock"
                                      : isAddingToCart
                                          ? "Adding..."
                                          : "Add to Cart \u00B7 \u20B9${((item!['price'] as num) * quantity).toStringAsFixed(2)}",
                                  style: AppTheme.buttonText,
                                ),
                                style: AppTheme.primaryButton,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _qtyButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: AppTheme.textPrimary),
      ),
    );
  }
}
