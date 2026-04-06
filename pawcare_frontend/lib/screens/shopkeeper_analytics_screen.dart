import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/theme.dart';
import '../services/marketplace_service.dart';

class ShopkeeperAnalyticsScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const ShopkeeperAnalyticsScreen({super.key, required this.user});

  @override
  State<ShopkeeperAnalyticsScreen> createState() =>
      _ShopkeeperAnalyticsScreenState();
}

class _ShopkeeperAnalyticsScreenState extends State<ShopkeeperAnalyticsScreen> {
  Map<String, dynamic> stats = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => isLoading = true);
    try {
      stats =
          await MarketplaceService.getShopkeeperStats(widget.user['user_id']);
    } catch (_) {}
    setState(() => isLoading = false);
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
        title: Text("Marketplace Analytics",
            style: GoogleFonts.manrope(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 20)),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF7C3AED)))
          : RefreshIndicator(
              onRefresh: _loadStats,
              color: const Color(0xFF7C3AED),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Revenue & Orders KPIs
                    Text("Overview", style: AppTheme.heading3),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _kpiCard(
                            icon: Icons.attach_money_rounded,
                            label: "Total Revenue",
                            value:
                                "\u20B9${(stats['total_revenue'] ?? 0).toStringAsFixed(2)}",
                            color: const Color(0xFF2E7D32),
                            tint: AppTheme.greenTint,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _kpiCard(
                            icon: Icons.receipt_long_rounded,
                            label: "Total Orders",
                            value: "${stats['total_orders'] ?? 0}",
                            color: const Color(0xFF1565C0),
                            tint: AppTheme.blueTint,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _kpiCard(
                            icon: Icons.today_rounded,
                            label: "Orders Today",
                            value: "${stats['orders_today'] ?? 0}",
                            color: const Color(0xFF7C3AED),
                            tint: const Color(0xFFF5F3FF),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _kpiCard(
                            icon: Icons.inventory_2_rounded,
                            label: "Total Items",
                            value: "${stats['total_items'] ?? 0}",
                            color: const Color(0xFFE65100),
                            tint: AppTheme.orangeTint,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // Top Selling Items
                    Text("Top Selling Items", style: AppTheme.heading3),
                    const SizedBox(height: 12),
                    if ((stats['top_items'] as List?)?.isEmpty ?? true)
                      _emptyState(Icons.trending_up_rounded, "No sales data yet")
                    else
                      ...((stats['top_items'] as List).asMap().entries.map(
                            (entry) {
                          final i = entry.key;
                          final item =
                              entry.value as Map<String, dynamic>;
                          return _topItemCard(i + 1, item);
                        },
                      )),

                    const SizedBox(height: 28),

                    // Category Distribution
                    Text("Category Distribution", style: AppTheme.heading3),
                    const SizedBox(height: 12),
                    if ((stats['categories'] as List?)?.isEmpty ?? true)
                      _emptyState(Icons.category_rounded, "No categories yet")
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            (stats['categories'] as List).map((cat) {
                          final c = cat as Map<String, dynamic>;
                          return _categoryChip(c);
                        }).toList(),
                      ),

                    const SizedBox(height: 28),

                    // Low Stock Alerts
                    Row(
                      children: [
                        Text("Low Stock Alerts", style: AppTheme.heading3),
                        const SizedBox(width: 8),
                        if ((stats['low_stock_count'] ?? 0) > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.error.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              "${stats['low_stock_count']}",
                              style: GoogleFonts.manrope(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if ((stats['low_stock_items'] as List?)?.isEmpty ?? true)
                      _emptyState(
                          Icons.check_circle_outline, "All items well stocked!")
                    else
                      ...((stats['low_stock_items'] as List).map((item) {
                        final i = item as Map<String, dynamic>;
                        return _lowStockCard(i);
                      })),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _kpiCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required Color tint,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: tint.withValues(alpha: 0.5),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 10),
          Text(
            value,
            style: GoogleFonts.manrope(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.manrope(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _topItemCard(int rank, Map<String, dynamic> item) {
    final colors = [
      const Color(0xFFFFD700),
      const Color(0xFFC0C0C0),
      const Color(0xFFCD7F32),
      const Color(0xFF7C3AED),
      const Color(0xFF0F766E),
    ];
    final color = colors[rank - 1 < colors.length ? rank - 1 : colors.length - 1];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                "#$rank",
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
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
                ),
                Text(
                  "\u20B9${(item['price'] ?? 0).toStringAsFixed(2)}",
                  style: AppTheme.caption,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              "${item['total_sold'] ?? 0} sold",
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF2E7D32),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryChip(Map<String, dynamic> cat) {
    final catColors = {
      'General': const Color(0xFF64748B),
      'Food': const Color(0xFFE65100),
      'Toys': const Color(0xFF7C3AED),
      'Accessories': const Color(0xFF1565C0),
      'Health': const Color(0xFF2E7D32),
      'Grooming': const Color(0xFFC62828),
    };
    final color =
        catColors[cat['category']] ?? const Color(0xFF64748B);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            cat['category'] ?? 'Unknown',
            style: GoogleFonts.manrope(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            "${cat['item_count']} items · ${cat['total_stock']} stock",
            style: GoogleFonts.manrope(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _lowStockCard(Map<String, dynamic> item) {
    final stock = item['stock'] ?? 0;
    final isOut = stock <= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (isOut ? AppTheme.error : AppTheme.warning).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isOut ? Icons.error_outline : Icons.warning_amber_rounded,
              color: isOut ? AppTheme.error : AppTheme.warning,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name'] ?? '',
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  item['category'] ?? 'General',
                  style: AppTheme.caption,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: (isOut ? AppTheme.error : AppTheme.warning).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              isOut ? "Out of Stock" : "$stock left",
              style: GoogleFonts.manrope(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isOut ? AppTheme.error : AppTheme.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      width: double.infinity,
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppTheme.textLight),
          const SizedBox(height: 8),
          Text(text, style: AppTheme.bodyText),
        ],
      ),
    );
  }
}
