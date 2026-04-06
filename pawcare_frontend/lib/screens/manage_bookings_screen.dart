import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/theme.dart';
import '../services/booking_service.dart';

class ManageBookingsScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const ManageBookingsScreen({super.key, required this.user});

  @override
  State<ManageBookingsScreen> createState() => _ManageBookingsScreenState();
}

class _ManageBookingsScreenState extends State<ManageBookingsScreen> {
  Map<String, dynamic> stats = {};
  List<Map<String, dynamic>> bookings = [];
  bool isLoading = true;
  String selectedStatus = 'All';

  final List<String> statuses = [
    'All',
    'Booked',
    'In Progress',
    'Completed',
    'Cancelled'
  ];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => isLoading = true);
    try {
      final futures = await Future.wait([
        BookingService.getBookingStats(widget.user['user_id']),
        BookingService.getAllBookings(widget.user['user_id']),
      ]);
      stats = futures[0] as Map<String, dynamic>;
      bookings = futures[1] as List<Map<String, dynamic>>;
    } catch (_) {}
    setState(() => isLoading = false);
  }

  Future<void> _updateStatus(int bookingId, String newStatus) async {
    try {
      await BookingService.updateBookingStatus(
          bookingId, newStatus, widget.user['user_id']);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Status updated to '$newStatus'",
                style: GoogleFonts.manrope()),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 1),
          ),
        );
      }
      _loadAll();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text("Failed to update status", style: GoogleFonts.manrope()),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> get filteredBookings {
    if (selectedStatus == 'All') return bookings;
    return bookings.where((b) => b['status'] == selectedStatus).toList();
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
        title: Text("Manage Bookings",
            style: GoogleFonts.manrope(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 20)),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : RefreshIndicator(
              onRefresh: _loadAll,
              color: AppTheme.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header banner
                    _buildHeaderBanner(),
                    const SizedBox(height: 20),

                    // KPI cards
                    _buildKpiSection(),
                    const SizedBox(height: 24),

                    // Status filter
                    Text("Filter by Status",
                        style: GoogleFonts.manrope(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary)),
                    const SizedBox(height: 10),
                    _buildStatusChips(),
                    const SizedBox(height: 20),

                    // Bookings list
                    Row(
                      children: [
                        Text("All Bookings (${filteredBookings.length})",
                            style: GoogleFonts.manrope(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary)),
                        const Spacer(),
                        GestureDetector(
                          onTap: _loadAll,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.refresh_rounded,
                                    size: 14, color: AppTheme.primary),
                                const SizedBox(width: 4),
                                Text("Refresh",
                                    style: GoogleFonts.manrope(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.primary)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (filteredBookings.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        width: double.infinity,
                        child: Column(
                          children: [
                            Icon(Icons.event_busy_rounded,
                                size: 52, color: AppTheme.textLight),
                            const SizedBox(height: 10),
                            Text("No bookings found",
                                style: AppTheme.bodyText),
                          ],
                        ),
                      )
                    else
                      ...filteredBookings.map((b) => _buildBookingCard(b)),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeaderBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0277BD), Color(0xFF4FC3F7)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0277BD).withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.calendar_month_rounded,
                color: Colors.white, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Booking Management",
                    style: GoogleFonts.manrope(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
                const SizedBox(height: 4),
                Text("Manage all daycare bookings & update statuses",
                    style: GoogleFonts.manrope(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.85))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                icon: Icons.calendar_month_rounded,
                label: "Total Bookings",
                value: "${stats['total_bookings'] ?? 0}",
                color: const Color(0xFF0277BD),
                tint: const Color(0xFFE1F5FE),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _kpiCard(
                icon: Icons.today_rounded,
                label: "Today",
                value: "${stats['today'] ?? 0}",
                color: const Color(0xFF7C3AED),
                tint: const Color(0xFFF5F3FF),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                icon: Icons.event_available_rounded,
                label: "Booked",
                value: "${stats['booked'] ?? 0}",
                color: const Color(0xFFE65100),
                tint: const Color(0xFFFFF3E0),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _kpiCard(
                icon: Icons.play_circle_outline_rounded,
                label: "In Progress",
                value: "${stats['in_progress'] ?? 0}",
                color: const Color(0xFF1565C0),
                tint: const Color(0xFFE3F2FD),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                icon: Icons.check_circle_outline_rounded,
                label: "Completed",
                value: "${stats['completed'] ?? 0}",
                color: const Color(0xFF2E7D32),
                tint: const Color(0xFFE8F5E9),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _kpiCard(
                icon: Icons.cancel_outlined,
                label: "Cancelled",
                value: "${stats['cancelled'] ?? 0}",
                color: AppTheme.error,
                tint: const Color(0xFFFFEBEE),
              ),
            ),
          ],
        ),
      ],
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
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 10),
          Text(value,
              style: GoogleFonts.manrope(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 2),
          Text(label,
              style: GoogleFonts.manrope(
                  fontSize: 11, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildStatusChips() {
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: statuses.length,
        itemBuilder: (context, index) {
          final status = statuses[index];
          final isSelected = status == selectedStatus;
          final sColor = _statusColor(status);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => selectedStatus = status),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? sColor : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                  border: isSelected
                      ? null
                      : Border.all(
                          color: sColor.withValues(alpha: 0.3), width: 1),
                ),
                child: Text(status,
                    style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : sColor)),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBookingCard(Map<String, dynamic> b) {
    final status = b['status'] ?? 'Booked';
    final isCancelled = status == 'Cancelled';
    final isCompleted = status == 'Completed';
    final statusColor = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
        children: [
          // Main info
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                // Status icon
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    isCancelled
                        ? Icons.cancel_outlined
                        : isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.calendar_month_rounded,
                    color: statusColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                // Booking info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.pets_rounded,
                              size: 13, color: AppTheme.textLight),
                          const SizedBox(width: 4),
                          Text(b['pet_name'] ?? 'Pet',
                              style: GoogleFonts.manrope(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary)),
                          if (b['owner_name'] != null) ...[
                            const SizedBox(width: 8),
                            Icon(Icons.person_rounded,
                                size: 12, color: AppTheme.textLight),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(b['owner_name'],
                                  style: GoogleFonts.manrope(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF0277BD)),
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.calendar_today_rounded,
                              size: 11, color: AppTheme.textLight),
                          const SizedBox(width: 4),
                          Text(b['booking_date'] ?? '',
                              style: GoogleFonts.manrope(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary)),
                          const SizedBox(width: 10),
                          Icon(Icons.schedule_rounded,
                              size: 11, color: AppTheme.textLight),
                          const SizedBox(width: 4),
                          Text(b['duration'] ?? '',
                              style: GoogleFonts.manrope(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color:
                                  const Color(0xFF0277BD).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(b['service_type'] ?? '',
                                style: GoogleFonts.manrope(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF0277BD))),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(status,
                      style: GoogleFonts.manrope(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: statusColor)),
                ),
              ],
            ),
          ),

          // Action buttons (only if not completed/cancelled)
          if (!isCancelled && !isCompleted)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Row(
                children: [
                  if (status == 'Booked') ...[
                    _actionButton(
                      "Start",
                      Icons.play_arrow_rounded,
                      const Color(0xFF0277BD),
                      () => _confirmAction(
                          b['booking_id'], 'In Progress',
                          'Mark as In Progress?'),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (status == 'Booked' || status == 'In Progress') ...[
                    _actionButton(
                      "Complete",
                      Icons.check_circle_outline_rounded,
                      const Color(0xFF2E7D32),
                      () => _confirmAction(
                          b['booking_id'], 'Completed',
                          'Mark as Completed?'),
                    ),
                    const SizedBox(width: 8),
                    _actionButton(
                      "Cancel",
                      Icons.cancel_outlined,
                      AppTheme.error,
                      () => _confirmAction(
                          b['booking_id'], 'Cancelled',
                          'Cancel this booking?'),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _actionButton(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(label,
                  style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: color)),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmAction(int bookingId, String newStatus, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Confirm Action", style: AppTheme.heading3),
        content: Text(message, style: AppTheme.bodyText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("No",
                style: GoogleFonts.manrope(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _updateStatus(bookingId, newStatus);
            },
            child: Text("Yes",
                style: GoogleFonts.manrope(
                    color: AppTheme.primary, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Booked':
        return const Color(0xFFE65100);
      case 'In Progress':
        return const Color(0xFF0277BD);
      case 'Completed':
        return const Color(0xFF2E7D32);
      case 'Cancelled':
        return AppTheme.error;
      default:
        return AppTheme.primary;
    }
  }
}
