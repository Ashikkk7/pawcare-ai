import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/theme.dart';
import '../login_screen.dart';
import '../marketplace_screen.dart';
import '../booking_screen.dart';
import '../manage_bookings_screen.dart';
import '../pet_profile_screen.dart';
import '../manage_care_services_screen.dart';
import '../../services/booking_service.dart';

class StaffDashboard extends StatefulWidget {
  final Map<String, dynamic> user;

  const StaffDashboard({super.key, required this.user});

  @override
  State<StaffDashboard> createState() => _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard> {
  Map<String, dynamic> stats = {
    'active_bookings': '—',
    'pets_today': '—',
    'pending_tasks': '—'
  };
  bool isLoadingStats = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final result = await BookingService.getStaffStats(widget.user['user_id']);
      if (mounted) {
        setState(() {
          stats = {
            'active_bookings': result['active_bookings'].toString(),
            'pets_today': result['pets_today'].toString(),
            'pending_tasks': result['pending_tasks'].toString(),
          };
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
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const Icon(Icons.badge_outlined, color: Colors.white, size: 22),
            const SizedBox(width: 8),
            Text(
              "PawCare · Staff",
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
        color: AppTheme.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting
              Text(
                "Hello Staff, ${widget.user['name']} 👩‍⚕️",
                style: AppTheme.heading2,
              ),
              const SizedBox(height: 6),
              Text("Manage daycare operations", style: AppTheme.bodyText),

              const SizedBox(height: 20),

              // Stats row
              Row(
                children: [
                  _statCard(
                    icon: Icons.calendar_month,
                    label: "Active\nBookings",
                    value: stats['active_bookings'],
                    color: AppTheme.blueTint,
                  ),
                  const SizedBox(width: 10),
                  _statCard(
                    icon: Icons.pets,
                    label: "Pets\nToday",
                    value: stats['pets_today'],
                    color: AppTheme.greenTint,
                  ),
                  const SizedBox(width: 10),
                  _statCard(
                    icon: Icons.checklist_rounded,
                    label: "Pending\nTasks",
                    value: stats['pending_tasks'],
                    color: AppTheme.orangeTint,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              Text("Management", style: AppTheme.heading3),
              const SizedBox(height: 12),

              _actionTile(
                icon: Icons.storefront_rounded,
                title: "Manage Marketplace",
                subtitle: "Add, edit, or remove items",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MarketplaceScreen(user: widget.user),
                    ),
                  );
                },
              ),
              _actionTile(
                icon: Icons.list_alt_rounded,
                title: "View All Bookings",
                subtitle: "See all daycare bookings",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookingScreen(user: widget.user),
                    ),
                  ).then((_) => _loadStats());
                },
              ),
              _actionTile(
                icon: Icons.pets_rounded,
                title: "Manage Pets",
                subtitle: "View & update pet records",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PetProfileScreen(user: widget.user),
                    ),
                  );
                },
              ),
              _actionTile(
                icon: Icons.check_circle_outline,
                title: "Manage Bookings",
                subtitle: "View & manage all daycare bookings",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ManageBookingsScreen(user: widget.user),
                    ),
                  ).then((_) => _loadStats());
                },
              ),
              _actionTile(
                icon: Icons.medical_services_rounded,
                title: "Manage Care Services",
                subtitle: "View & manage all care services",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ManageCareServicesScreen(user: widget.user),
                    ),
                  );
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
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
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
          children: [
            Icon(icon, color: AppTheme.primary, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                fontSize: 10,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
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
                    color: AppTheme.primary.withValues(alpha: 0.1),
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
