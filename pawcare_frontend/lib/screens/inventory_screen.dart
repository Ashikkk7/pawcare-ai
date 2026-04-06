import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/theme.dart';
import '../services/marketplace_service.dart';
import 'add_item_screen.dart';

class InventoryScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const InventoryScreen({super.key, required this.user});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  List<Map<String, dynamic>> items = [];
  bool isLoading = true;
  String searchQuery = '';
  String selectedCategory = 'All';

  final searchController = TextEditingController();
  final categories = [
    'All',
    'General',
    'Food',
    'Toys',
    'Accessories',
    'Health',
    'Grooming'
  ];

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    setState(() => isLoading = true);
    try {
      final result = await MarketplaceService.getItems(
        search: searchQuery,
        category: selectedCategory == 'All' ? '' : selectedCategory,
      );
      setState(() {
        items = result;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _updateStock(int itemId, Map<String, dynamic> item,
      int newStock) async {
    try {
      await MarketplaceService.updateItem(itemId, {
        'name': item['name'],
        'description': item['description'] ?? '',
        'price': item['price'],
        'image_url': item['image_url'] ?? '',
        'category': item['category'] ?? 'General',
        'stock': newStock,
        'user_id': widget.user['user_id'],
      });
      _loadItems();
    } catch (e) {
      _showError("Failed to update stock");
    }
  }

  Future<void> _deleteItem(int itemId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Delete Item", style: AppTheme.heading3),
        content: Text(
          "Are you sure you want to permanently delete this item? This action cannot be undone.",
          style: AppTheme.bodyText,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text("Cancel",
                style: GoogleFonts.manrope(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text("Delete",
                style: GoogleFonts.manrope(
                    color: AppTheme.error, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await MarketplaceService.deleteItem(itemId, widget.user['user_id']);
        _loadItems();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Item deleted", style: GoogleFonts.manrope()),
              backgroundColor: AppTheme.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      } catch (e) {
        _showError("Failed to delete item");
      }
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.manrope()),
      backgroundColor: AppTheme.error,
      behavior: SnackBarBehavior.floating,
    ));
  }

  Color _stockColor(int stock) {
    if (stock <= 0) return AppTheme.error;
    if (stock <= 5) return const Color(0xFFE65100);
    if (stock <= 20) return AppTheme.warning;
    return AppTheme.success;
  }

  String _stockLabel(int stock) {
    if (stock <= 0) return "Out of Stock";
    if (stock <= 5) return "Low Stock";
    if (stock <= 20) return "Medium";
    return "In Stock";
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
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
        title: Text("Inventory Management",
            style: GoogleFonts.manrope(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 20)),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => AddItemScreen(user: widget.user)),
          );
          _loadItems();
        },
        backgroundColor: const Color(0xFF7C3AED),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // Search bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: searchController,
              style: GoogleFonts.manrope(fontSize: 14),
              decoration: InputDecoration(
                hintText: "Search inventory...",
                hintStyle:
                    GoogleFonts.manrope(color: AppTheme.textLight, fontSize: 14),
                prefixIcon: const Icon(Icons.search,
                    color: AppTheme.textLight, size: 20),
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (value) {
                searchQuery = value.trim();
                _loadItems();
              },
            ),
          ),

          // Category chips
          Container(
            color: Colors.white,
            height: 44,
            padding: const EdgeInsets.only(bottom: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final cat = categories[index];
                final isSelected = cat == selectedCategory;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      selectedCategory = cat;
                      _loadItems();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF7C3AED)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Text(
                          cat,
                          style: GoogleFonts.manrope(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 4),

          // Summary bar
          if (!isLoading)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F3FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text(
                    "${items.length} items",
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF7C3AED),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    "Total stock: ${items.fold<int>(0, (sum, i) => sum + ((i['stock'] ?? 0) as int))}",
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 4),

          // Items list
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFF7C3AED)))
                : items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inventory_2_outlined,
                                size: 64, color: AppTheme.textLight),
                            const SizedBox(height: 12),
                            Text("No items found", style: AppTheme.heading3),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadItems,
                        color: const Color(0xFF7C3AED),
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: items.length,
                          itemBuilder: (context, index) =>
                              _inventoryCard(items[index]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _inventoryCard(Map<String, dynamic> item) {
    final stock = (item['stock'] ?? 0) as int;
    final stockColor = _stockColor(stock);
    final stockLabel = _stockLabel(stock);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration,
      child: Column(
        children: [
          Row(
            children: [
              // Item image/icon
              Container(
                width: 50,
                height: 50,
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
                    ? const Icon(Icons.shopping_bag_outlined,
                        size: 24, color: AppTheme.textLight)
                    : null,
              ),
              const SizedBox(width: 12),
              // Item info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['name'] ?? '',
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "\u20B9${(item['price'] ?? 0).toStringAsFixed(2)} · ${item['category'] ?? 'General'}",
                      style: AppTheme.caption,
                    ),
                  ],
                ),
              ),
              // Stock badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: stockColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Text(
                      "$stock",
                      style: GoogleFonts.manrope(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: stockColor,
                      ),
                    ),
                    Text(
                      stockLabel,
                      style: GoogleFonts.manrope(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: stockColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Action row
          Row(
            children: [
              // Stock controls
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    _stockButton(Icons.remove, () {
                      if (stock > 0) {
                        _updateStock(item['item_id'], item, stock - 1);
                      }
                    }),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        "$stock",
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    _stockButton(Icons.add, () {
                      _updateStock(item['item_id'], item, stock + 1);
                    }),
                  ],
                ),
              ),
              const Spacer(),
              // Edit
              _iconAction(Icons.edit_outlined, const Color(0xFF1565C0), () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddItemScreen(
                      user: widget.user,
                      existingItem: item,
                    ),
                  ),
                ).then((_) => _loadItems());
              }),
              const SizedBox(width: 8),
              // Delete
              _iconAction(Icons.delete_outline, AppTheme.error, () {
                _deleteItem(item['item_id']);
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stockButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 18, color: const Color(0xFF7C3AED)),
        ),
      ),
    );
  }

  Widget _iconAction(IconData icon, Color color, VoidCallback onTap) {
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 20, color: color),
        ),
      ),
    );
  }
}
