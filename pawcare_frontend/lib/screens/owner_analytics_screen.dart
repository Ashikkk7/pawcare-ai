import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/theme.dart';
import '../services/user_service.dart';

class OwnerAnalyticsScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const OwnerAnalyticsScreen({super.key, required this.user});

  @override
  State<OwnerAnalyticsScreen> createState() => _OwnerAnalyticsScreenState();
}

class _OwnerAnalyticsScreenState extends State<OwnerAnalyticsScreen> {
  Map<String, dynamic> stats = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final result = await UserService.getOwnerStats(widget.user['user_id']);
      if (mounted) {
        setState(() {
          stats = result;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
        title: Text(
          "Analytics",
          style: GoogleFonts.manrope(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF1E293B)))
          : RefreshIndicator(
              onRefresh: _loadStats,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Revenue banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF1E293B), Color(0xFF334155)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1E293B).withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Total Revenue",
                            style: GoogleFonts.manrope(
                              fontSize: 14,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "₹${(stats['total_revenue'] ?? 0).toStringAsFixed(2)}",
                            style: GoogleFonts.manrope(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "This month: ₹${(stats['revenue_this_month'] ?? 0).toStringAsFixed(2)}",
                            style: GoogleFonts.manrope(
                              fontSize: 13,
                              color: const Color(0xFF22C55E),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Today's Overview
                    Text("Today's Overview", style: AppTheme.heading3),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        _todayCard(
                          icon: Icons.calendar_today_rounded,
                          label: "Bookings Today",
                          value: "${stats['bookings_today'] ?? 0}",
                          color: AppTheme.blueTint,
                          iconColor: const Color(0xFF1565C0),
                        ),
                        const SizedBox(width: 12),
                        _todayCard(
                          icon: Icons.shopping_bag_rounded,
                          label: "Orders Today",
                          value: "${stats['orders_today'] ?? 0}",
                          color: AppTheme.greenTint,
                          iconColor: const Color(0xFF2E7D32),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Business Metrics
                    Text("Business Metrics", style: AppTheme.heading3),
                    const SizedBox(height: 12),

                    _metricTile(
                      icon: Icons.people_rounded,
                      title: "Active Users",
                      value: "${stats['total_users'] ?? 0}",
                      subtitle: "Registered and active accounts",
                      color: const Color(0xFF1565C0),
                    ),
                    _metricTile(
                      icon: Icons.pets_rounded,
                      title: "Registered Pets",
                      value: "${stats['active_pets'] ?? 0}",
                      subtitle: "Total pets in the system",
                      color: const Color(0xFF2E7D32),
                    ),
                    _metricTile(
                      icon: Icons.calendar_month_rounded,
                      title: "Total Bookings",
                      value: "${stats['total_bookings'] ?? 0}",
                      subtitle: "All-time daycare bookings",
                      color: const Color(0xFFE65100),
                    ),
                    _metricTile(
                      icon: Icons.medical_services_rounded,
                      title: "Care Services",
                      value: "${stats['total_care_services'] ?? 0}",
                      subtitle: "Vaccinations, grooming & training",
                      color: const Color(0xFF6A1B9A),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _todayCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required Color iconColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(height: 10),
            Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.manrope(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricTile({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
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
            Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
