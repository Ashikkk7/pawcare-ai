import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/theme.dart';
import '../login_screen.dart';
import '../marketplace_screen.dart';
import '../pet_profile_screen.dart';
import '../booking_screen.dart';
import '../care_services_screen.dart';
import '../recommendations_screen.dart';
import '../pet_mood_screen.dart';
import '../order_history_screen.dart';
import '../profile_screen.dart';
import '../report_screen.dart';

class UserDashboard extends StatefulWidget {
  final Map<String, dynamic> user;

  const UserDashboard({super.key, required this.user});

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  final int _currentNavIndex = 0;

  void _onNavTapped(int index) {
    if (index == _currentNavIndex) return;

    switch (index) {
      case 0:
        // Already on home
        break;
      case 1:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MarketplaceScreen(user: widget.user),
          ),
        );
        break;
      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PetProfileScreen(user: widget.user),
          ),
        );
        break;
      case 3:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProfileScreen(user: widget.user),
          ),
        );
        break;
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return "Good Morning";
    if (hour < 17) return "Good Afternoon";
    return "Good Evening";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Row(
          children: [
            const Icon(Icons.pets, color: AppTheme.primary, size: 24),
            const SizedBox(width: 8),
            Text(
              "PawCare",
              style: GoogleFonts.manrope(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.logout_rounded,
                  color: AppTheme.error, size: 20),
            ),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Greeting section
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${_getGreeting()}, ${widget.user['name']} 👋",
                  style: GoogleFonts.manrope(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "We hope you and your pet have a paw‑some day!",
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Section title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text("Quick Actions", style: AppTheme.heading3),
          ),

          const SizedBox(height: 12),

          // Dashboard grid
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.1,
                children: [
                  _dashboardCard(
                    context,
                    icon: Icons.pets,
                    title: "Pet Profile",
                    subtitle: "Manage your pets",
                    color: AppTheme.greenTint,
                    iconColor: const Color(0xFF2E7D32),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PetProfileScreen(user: widget.user),
                        ),
                      );
                    },
                  ),
                  _dashboardCard(
                    context,
                    icon: Icons.calendar_today_rounded,
                    title: "Book Daycare",
                    subtitle: "Schedule a stay",
                    color: AppTheme.blueTint,
                    iconColor: const Color(0xFF1565C0),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BookingScreen(user: widget.user),
                        ),
                      );
                    },
                  ),
                  _dashboardCard(
                    context,
                    icon: Icons.favorite_rounded,
                    title: "Monitor Activity",
                    subtitle: "Health & activity",
                    color: AppTheme.orangeTint,
                    iconColor: const Color(0xFFE65100),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PetMoodScreen(user: widget.user),
                        ),
                      );
                    },
                  ),
                  _dashboardCard(
                    context,
                    icon: Icons.lightbulb_rounded,
                    title: "Recommendations",
                    subtitle: "Tips for your pet",
                    color: AppTheme.purpleTint,
                    iconColor: const Color(0xFF6A1B9A),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              RecommendationsScreen(user: widget.user),
                        ),
                      );
                    },
                  ),
                  _dashboardCard(
                    context,
                    icon: Icons.shopping_bag_rounded,
                    title: "Marketplace",
                    subtitle: "Shop pet items",
                    color: AppTheme.redTint,
                    iconColor: const Color(0xFFC62828),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              MarketplaceScreen(user: widget.user),
                        ),
                      );
                    },
                  ),
                  _dashboardCard(
                    context,
                    icon: Icons.medical_services_rounded,
                    title: "Care Services",
                    subtitle: "Grooming & vet",
                    color: AppTheme.tealTint,
                    iconColor: AppTheme.primary,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              CareServicesScreen(user: widget.user),
                        ),
                      );
                    },
                  ),
                  _dashboardCard(
                    context,
                    icon: Icons.receipt_long_rounded,
                    title: "My Orders",
                    subtitle: "Purchase history",
                    color: const Color(0xFFFFF8E1),
                    iconColor: const Color(0xFFF57F17),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              OrderHistoryScreen(user: widget.user),
                        ),
                      );
                    },
                  ),
                  _dashboardCard(
                    context,
                    icon: Icons.person_rounded,
                    title: "Profile",
                    subtitle: "Account settings",
                    color: const Color(0xFFE8EAF6),
                    iconColor: const Color(0xFF3949AB),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProfileScreen(user: widget.user),
                        ),
                      );
                    },
                  ),
                  _dashboardCard(
                    context,
                    icon: Icons.report_problem_rounded,
                    title: "Report",
                    subtitle: "Help & support",
                    color: const Color(0xFFFFEBEE),
                    iconColor: const Color(0xFFEF4444),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ReportScreen(user: widget.user),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentNavIndex,
          onTap: _onNavTapped,
          selectedItemColor: AppTheme.primary,
          unselectedItemColor: AppTheme.textLight,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          selectedLabelStyle: GoogleFonts.manrope(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: GoogleFonts.manrope(fontSize: 11),
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded), label: "Home"),
            BottomNavigationBarItem(
                icon: Icon(Icons.shopping_bag_rounded), label: "Shop"),
            BottomNavigationBarItem(
                icon: Icon(Icons.pets_rounded), label: "My Pets"),
            BottomNavigationBarItem(
                icon: Icon(Icons.person_rounded), label: "Profile"),
          ],
        ),
      ),
    );
  }

  Widget _dashboardCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.4),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 26, color: iconColor),
            ),
            const Spacer(),
            Text(
              title,
              style: GoogleFonts.manrope(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.manrope(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}