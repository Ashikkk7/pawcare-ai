import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/theme.dart';
import '../login_screen.dart';
import '../marketplace_screen.dart';
import '../inventory_screen.dart';
import '../add_item_screen.dart';
import '../shopkeeper_analytics_screen.dart';
import '../order_management_screen.dart';
import '../../services/marketplace_service.dart';

class ShopkeeperDashboard extends StatefulWidget {
  final Map<String, dynamic> user;

  const ShopkeeperDashboard({super.key, required this.user});

  @override
  State<ShopkeeperDashboard> createState() => _ShopkeeperDashboardState();
}

class _ShopkeeperDashboardState extends State<ShopkeeperDashboard> {
  Map<String, dynamic> stats = {};
  bool isLoadingStats = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final result =
          await MarketplaceService.getShopkeeperStats(widget.user['user_id']);
      if (mounted) {
        setState(() {
          stats = result;
          isLoadingStats = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoadingStats = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF7C3AED),
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const Icon(Icons.storefront_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 8),
            Text(
              "PawCare · Shop",
              style: GoogleFonts.manrope(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: Colors.white,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, size: 22),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadStats,
        color: const Color(0xFF7C3AED),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Hello, ${widget.user['name']} 🏪",
                      style: GoogleFonts.manrope(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Manage your marketplace and inventory",
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Stats grid
              if (isLoadingStats)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child:
                        CircularProgressIndicator(color: Color(0xFF7C3AED)),
                  ),
                )
              else
                GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.5,
                  children: [
                    _statCard(
                      icon: Icons.inventory_2_rounded,
                      label: "Total Items",
                      value: "${stats['total_items'] ?? 0}",
                      color: AppTheme.blueTint,
                      iconColor: const Color(0xFF1565C0),
                    ),
                    _statCard(
                      icon: Icons.warehouse_rounded,
                      label: "Total Stock",
                      value: "${stats['total_stock'] ?? 0}",
                      color: AppTheme.greenTint,
                      iconColor: const Color(0xFF2E7D32),
                    ),
                    _statCard(
                      icon: Icons.warning_amber_rounded,
                      label: "Low Stock",
                      value: "${stats['low_stock_count'] ?? 0}",
                      color: const Color(0xFFFFF3E0),
                      iconColor: const Color(0xFFE65100),
                    ),
                    _statCard(
                      icon: Icons.attach_money_rounded,
                      label: "Revenue",
                      value:
                          "\u20B9${(stats['total_revenue'] ?? 0).toStringAsFixed(0)}",
                      color: AppTheme.purpleTint,
                      iconColor: const Color(0xFF6A1B9A),
                    ),
                  ],
                ),

              const SizedBox(height: 24),

              Text("Quick Actions", style: AppTheme.heading3),
              const SizedBox(height: 12),

              _actionTile(
                icon: Icons.inventory_rounded,
                title: "Manage Inventory",
                subtitle: "Stock control, edit & delete items",
                color: const Color(0xFF1565C0),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InventoryScreen(user: widget.user),
                    ),
                  ).then((_) => _loadStats());
                },
              ),
              _actionTile(
                icon: Icons.add_box_rounded,
                title: "Add New Item",
                subtitle: "List a new product in the marketplace",
                color: const Color(0xFF2E7D32),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AddItemScreen(user: widget.user),
                    ),
                  ).then((_) => _loadStats());
                },
              ),
              _actionTile(
                icon: Icons.receipt_long_rounded,
                title: "View Orders",
                subtitle: "Track customer orders & details",
                color: const Color(0xFFE65100),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OrderManagementScreen(user: widget.user),
                    ),
                  );
                },
              ),
              _actionTile(
                icon: Icons.analytics_rounded,
                title: "Marketplace Analytics",
                subtitle: "Revenue, top sellers & insights",
                color: const Color(0xFF7C3AED),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ShopkeeperAnalyticsScreen(user: widget.user),
                    ),
                  );
                },
              ),
              _actionTile(
                icon: Icons.storefront_rounded,
                title: "Browse Marketplace",
                subtitle: "View the store as customers see it",
                color: const Color(0xFF0F766E),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MarketplaceScreen(user: widget.user),
                    ),
                  ).then((_) => _loadStats());
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.manrope(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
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

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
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
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.manrope(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(subtitle, style: AppTheme.caption),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios,
                    size: 14, color: AppTheme.textLight),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
