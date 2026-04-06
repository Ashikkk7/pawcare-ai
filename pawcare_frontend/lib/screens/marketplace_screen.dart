import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/theme.dart';
import '../services/marketplace_service.dart';
import 'item_detail_screen.dart';
import 'cart_screen.dart';
import 'add_item_screen.dart';

class MarketplaceScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const MarketplaceScreen({super.key, required this.user});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  List<Map<String, dynamic>> items = [];
  bool isLoading = true;
  String searchQuery = '';
  String selectedSort = 'newest';
  String selectedCategory = 'All';
  int cartCount = 0;

  final searchController = TextEditingController();

  final List<String> categories = ['All', 'General', 'Food', 'Toys', 'Accessories', 'Health', 'Grooming'];
  final Map<String, String> sortOptions = {
    'newest': 'Newest',
    'price_low': 'Price: Low → High',
    'price_high': 'Price: High → Low',
    'az': 'Name: A → Z',
    'za': 'Name: Z → A',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadItems();
      // Delay cart count load slightly to further reduce race condition risk
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) _loadCartCount();
      });
    });
  }

  Future<void> _loadItems() async {
    setState(() => isLoading = true);
    try {
      final result = await MarketplaceService.getItems(
        search: searchQuery,
        sort: selectedSort,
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

  Future<void> _loadCartCount() async {
    try {
      final cart = await MarketplaceService.getCart(widget.user['user_id']);
      setState(() {
        cartCount = (cart['items'] as List).length;
      });
    } catch (_) {}
  }

  bool get isShopkeeper {
    final role = widget.user['role'] ?? 'user';
    return role == 'shopkeeper' || role == 'owner' || role == 'staff';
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
        title: Text(
          "Marketplace",
          style: GoogleFonts.manrope(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        actions: [
          // Cart icon with badge
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined,
                    color: AppTheme.textPrimary, size: 24),
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CartScreen(user: widget.user),
                    ),
                  );
                  _loadCartCount();
                },
              ),
              if (cartCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppTheme.error,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$cartCount',
                      style: GoogleFonts.manrope(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: isShopkeeper
          ? FloatingActionButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddItemScreen(user: widget.user),
                  ),
                );
                _loadItems();
              },
              backgroundColor: AppTheme.primary,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
      body: Column(
        children: [
          // Search bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchController,
                    style: GoogleFonts.manrope(fontSize: 14),
                    decoration: InputDecoration(
                      hintText: "Search pet items...",
                      hintStyle: GoogleFonts.manrope(
                          color: AppTheme.textLight, fontSize: 14),
                      prefixIcon: const Icon(Icons.search,
                          color: AppTheme.textLight, size: 20),
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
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
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: PopupMenuButton<String>(
                    icon: const Icon(Icons.sort, color: AppTheme.primary),
                    onSelected: (value) {
                      selectedSort = value;
                      _loadItems();
                    },
                    itemBuilder: (context) => sortOptions.entries
                        .map((e) => PopupMenuItem(
                              value: e.key,
                              child: Text(e.value,
                                  style: GoogleFonts.manrope(fontSize: 13)),
                            ))
                        .toList(),
                  ),
                ),
              ],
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
                            ? AppTheme.primary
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

          const SizedBox(height: 8),

          // Product grid
          Expanded(
            child: isLoading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppTheme.primary))
                : items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.shopping_bag_outlined,
                                size: 64, color: AppTheme.textLight),
                            const SizedBox(height: 12),
                            Text("No items found",
                                style: AppTheme.heading3
                                    .copyWith(color: AppTheme.textLight)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadItems,
                        color: AppTheme.primary,
                        child: GridView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.68,
                          ),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            return _productCard(items[index]);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _productCard(Map<String, dynamic> item) {
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ItemDetailScreen(
              itemId: item['item_id'],
              user: widget.user,
            ),
          ),
        );
        _loadCartCount();
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image placeholder
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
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
                          size: 40, color: AppTheme.textLight),
                    )
                  : null,
            ),
            // Info
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['name'] ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item['description'] ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "\u20B9${item['price']?.toStringAsFixed(2) ?? '0.00'}",
                        style: GoogleFonts.manrope(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          try {
                            await MarketplaceService.addToCart(
                              widget.user['user_id'],
                              item['item_id'],
                            );
                            _loadCartCount();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Added to cart!",
                                      style: GoogleFonts.manrope()),
                                  backgroundColor: AppTheme.success,
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 1),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(10)),
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Failed to add",
                                      style: GoogleFonts.manrope()),
                                  backgroundColor: AppTheme.error,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.add_shopping_cart,
                              size: 18, color: AppTheme.primary),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
