import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/theme.dart';
import '../login_screen.dart';
import '../marketplace_screen.dart';
import '../booking_screen.dart';
import 'manage_users_screen.dart';

class OwnerDashboard extends StatelessWidget {
  final Map<String, dynamic> user;

  const OwnerDashboard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1E293B), // Primary Dark
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const Text("👑", style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Text(
              "PawCare · Owner",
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting
            Text(
              "Welcome Owner, ${user['name']} 👑",
              style: AppTheme.heading2,
            ),
            const SizedBox(height: 6),
            Text("Your business at a glance", style: AppTheme.bodyText),

            const SizedBox(height: 20),

            // Stats grid 2×2
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.6,
              children: [
                _kpiCard(
                  icon: Icons.people_rounded,
                  label: "Total Users",
                  value: "—",
                  trend: "+5%",
                  trendUp: true,
                  color: AppTheme.blueTint,
                ),
                _kpiCard(
                  icon: Icons.calendar_month_rounded,
                  label: "Bookings",
                  value: "—",
                  trend: "+12%",
                  trendUp: true,
                  color: AppTheme.greenTint,
                ),
                _kpiCard(
                  icon: Icons.attach_money_rounded,
                  label: "Revenue",
                  value: "—",
                  trend: "+8%",
                  trendUp: true,
                  color: AppTheme.orangeTint,
                ),
                _kpiCard(
                  icon: Icons.pets_rounded,
                  label: "Active Pets",
                  value: "—",
                  trend: "+3%",
                  trendUp: true,
                  color: AppTheme.purpleTint,
                ),
              ],
            ),

            const SizedBox(height: 24),

            Text("Administration", style: AppTheme.heading3),
            const SizedBox(height: 12),

            _actionTile(
              icon: Icons.people_outline_rounded,
              title: "Manage Users",
              subtitle: "View, edit, deactivate users",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ManageUsersScreen(user: user)),
                );
              },
            ),
            _actionTile(
              icon: Icons.list_alt_rounded,
              title: "View All Bookings",
              subtitle: "All daycare activity",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => BookingScreen(user: user)),
                );
              },
            ),
            _actionTile(
              icon: Icons.admin_panel_settings_rounded,
              title: "Assign Roles / Manage Staff",
              subtitle: "Set user, staff, shopkeeper, owner",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ManageUsersScreen(user: user)),
                );
              },
            ),
            _actionTile(
              icon: Icons.storefront_rounded,
              title: "Marketplace Management",
              subtitle: "Manage store items & orders",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MarketplaceScreen(user: user),
                  ),
                );
              },
            ),
            _actionTile(
              icon: Icons.bar_chart_rounded,
              title: "Analytics",
              subtitle: "Revenue & booking insights",
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }

  Widget _kpiCard({
    required IconData icon,
    required String label,
    required String value,
    required String trend,
    required bool trendUp,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: AppTheme.primary, size: 22),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: trendUp
                      ? AppTheme.success.withOpacity(0.15)
                      : AppTheme.error.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  trend,
                  style: GoogleFonts.manrope(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: trendUp ? AppTheme.success : AppTheme.error,
                  ),
                ),
              ),
            ],
          ),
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
                  color: Colors.black.withOpacity(0.03),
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
                    color: AppTheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppTheme.primary, size: 22),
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