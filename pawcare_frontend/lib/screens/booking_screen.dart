import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/theme.dart';
import '../services/booking_service.dart';
import '../services/pet_service.dart';

class BookingScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const BookingScreen({super.key, required this.user});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> bookings = [];
  List<Map<String, dynamic>> activeBookings = [];
  List<Map<String, dynamic>> historyBookings = [];
  List<Map<String, dynamic>> pets = [];
  bool isLoading = true;

  // Form fields
  int? selectedPetId;
  DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
  String selectedDuration = 'Full Day';
  String selectedService = 'Standard Daycare';
  bool isBooking = false;

  final durations = ['Half Day', 'Full Day', 'Overnight', 'Weekend'];
  final services = [
    'Standard Daycare',
    'Premium Daycare',
    'Grooming + Daycare',
    'Training + Care'
  ];

  bool get isAdmin =>
      widget.user['role'] == 'staff' || widget.user['role'] == 'owner';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      if (isAdmin) {
        bookings = await BookingService.getAllBookings(widget.user['user_id']);
      } else {
        bookings = await BookingService.getBookings(widget.user['user_id']);
      }
      activeBookings = bookings
          .where((b) => b['status'] == 'Booked')
          .toList();
      historyBookings = bookings
          .where((b) => b['status'] == 'Completed' || b['status'] == 'Cancelled')
          .toList();
      pets = await PetService.getPets(widget.user['user_id']);
      if (pets.isNotEmpty && selectedPetId == null) {
        selectedPetId = pets.first['pet_id'];
      }
    } catch (_) {}
    setState(() => isLoading = false);
  }

  Future<void> _updateStatus(int bookingId, String status) async {
    try {
      await BookingService.updateBookingStatus(
          bookingId, status, widget.user['user_id']);
      _loadData();
    } catch (e) {
      _showError("Failed to update status");
    }
  }

  Future<void> _bookDaycare() async {
    if (selectedPetId == null) {
      _showError("Please add a pet first");
      return;
    }

    setState(() => isBooking = true);
    try {
      await BookingService.bookDaycare({
        'pet_id': selectedPetId,
        'booking_date':
            '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
        'duration': selectedDuration,
        'service_type': selectedService,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Booking confirmed!", style: GoogleFonts.manrope()),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        _tabController.animateTo(1);
        _loadData();
      }
    } catch (e) {
      _showError("Booking failed");
    }
    setState(() => isBooking = false);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.manrope()),
      backgroundColor: AppTheme.error,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  void dispose() {
    _tabController.dispose();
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
        title: Text(isAdmin ? "Booking Management" : "Daycare Booking",
            style: GoogleFonts.manrope(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 20)),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textLight,
          indicatorColor: AppTheme.primary,
          labelStyle:
              GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 14),
          tabs: [
            const Tab(text: "Book Now"),
            Tab(text: isAdmin ? "All Bookings" : "My Bookings"),
            const Tab(text: "History"),
          ],
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildBookForm(),
                _buildBookingsList(),
                _buildHistoryList(),
              ],
            ),
    );
  }

  Widget _buildBookForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Select pet
          Text("Select Pet",
              style: GoogleFonts.manrope(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary)),
          const SizedBox(height: 6),
          if (pets.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.orangeTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                  "Please add a pet from the Pet Profile section first.",
                  style: AppTheme.bodyText),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: selectedPetId,
                  isExpanded: true,
                  style: GoogleFonts.manrope(
                      fontSize: 14, color: AppTheme.textPrimary),
                  items: pets
                      .map((p) => DropdownMenuItem<int>(
                          value: p['pet_id'],
                          child: Text("${p['name']} (${p['breed']})")))
                      .toList(),
                  onChanged: (v) => setState(() => selectedPetId = v),
                ),
              ),
            ),

          const SizedBox(height: 18),

          // Date picker
          Text("Booking Date",
              style: GoogleFonts.manrope(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary)),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 90)),
              );
              if (picked != null) setState(() => selectedDate = picked);
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today,
                      size: 18, color: AppTheme.textLight),
                  const SizedBox(width: 12),
                  Text(
                    '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                    style: GoogleFonts.manrope(fontSize: 14),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Duration
          Text("Duration",
              style: GoogleFonts.manrope(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: durations
                .map((d) => ChoiceChip(
                      label: Text(d),
                      selected: selectedDuration == d,
                      onSelected: (_) => setState(() => selectedDuration = d),
                      selectedColor: AppTheme.primary,
                      labelStyle: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selectedDuration == d
                            ? Colors.white
                            : AppTheme.textSecondary,
                      ),
                    ))
                .toList(),
          ),

          const SizedBox(height: 18),

          // Service type
          Text("Service Type",
              style: GoogleFonts.manrope(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(14),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selectedService,
                isExpanded: true,
                style: GoogleFonts.manrope(
                    fontSize: 14, color: AppTheme.textPrimary),
                items: services
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setState(() => selectedService = v!),
              ),
            ),
          ),

          const SizedBox(height: 32),

          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: isBooking ? null : _bookDaycare,
              style: AppTheme.primaryButton,
              child: isBooking
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5),
                    )
                  : Text("Confirm Booking", style: AppTheme.buttonText),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingsList() {
    final displayBookings = isAdmin ? bookings : activeBookings;
    if (displayBookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.calendar_today,
                size: 56, color: AppTheme.textLight),
            const SizedBox(height: 12),
            Text("No active bookings", style: AppTheme.heading3),
            const SizedBox(height: 6),
            Text(
                isAdmin
                    ? "Check back later for client bookings"
                    : "Book daycare from the 'Book Now' tab",
                style: AppTheme.bodyText),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppTheme.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: displayBookings.length,
        itemBuilder: (context, i) {
          final b = displayBookings[i];
          final isCancelled = b['status'] == 'Cancelled';
          final isCompleted = b['status'] == 'Completed';

          Color statusColor = AppTheme.success;
          if (isCancelled) statusColor = AppTheme.error;
          if (b['status'] == 'Booked') statusColor = AppTheme.primary;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.cardDecoration,
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: isCancelled
                            ? AppTheme.error.withValues(alpha: 0.1)
                            : AppTheme.blueTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isCancelled
                            ? Icons.cancel_outlined
                            : Icons.calendar_month,
                        color: isCancelled ? AppTheme.error : AppTheme.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                b['pet_name'] ?? 'Pet',
                                style: GoogleFonts.manrope(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary),
                              ),
                              if (isAdmin && b['owner_name'] != null)
                                Text(
                                  " (Owner: ${b['owner_name']})",
                                  style: AppTheme.caption.copyWith(fontSize: 11),
                                ),
                            ],
                          ),
                          Text(
                            "${b['booking_date']} · ${b['duration']}",
                            style: AppTheme.caption,
                          ),
                          Text(
                            "${b['service_type']} · ${b['status']}",
                            style: AppTheme.caption.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isCancelled && !isCompleted && !isAdmin)
                      IconButton(
                        icon: const Icon(Icons.cancel_outlined,
                            color: AppTheme.error, size: 20),
                        onPressed: () async {
                          try {
                            await BookingService.cancelBooking(b['booking_id']);
                            _loadData();
                          } catch (_) {}
                        },
                      ),
                  ],
                ),
                if (isAdmin && !isCancelled && !isCompleted)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () =>
                              _updateStatus(b['booking_id'], 'Completed'),
                          icon: const Icon(Icons.check_circle_outline,
                              size: 18, color: AppTheme.success),
                          label: Text("Mark Complete",
                              style: GoogleFonts.manrope(
                                  color: AppTheme.success,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () =>
                              _updateStatus(b['booking_id'], 'Cancelled'),
                          icon: const Icon(Icons.cancel_outlined,
                              size: 18, color: AppTheme.error),
                          label: Text("Cancel",
                              style: GoogleFonts.manrope(
                                  color: AppTheme.error,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHistoryList() {
    if (historyBookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.history_rounded,
                size: 56, color: AppTheme.textLight),
            const SizedBox(height: 12),
            Text("No booking history", style: AppTheme.heading3),
            const SizedBox(height: 6),
            Text("Completed and cancelled bookings will appear here",
                style: AppTheme.bodyText),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppTheme.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: historyBookings.length,
        itemBuilder: (context, i) {
          final b = historyBookings[i];
          final isCancelled = b['status'] == 'Cancelled';
          final isCompleted = b['status'] == 'Completed';

          Color statusColor = AppTheme.success;
          if (isCancelled) statusColor = AppTheme.error;

          IconData statusIcon = isCompleted
              ? Icons.check_circle_rounded
              : Icons.cancel_rounded;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: statusColor.withValues(alpha: 0.2),
                width: 1,
              ),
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
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(statusIcon, color: statusColor, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b['pet_name'] ?? 'Pet',
                        style: GoogleFonts.manrope(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "${b['booking_date']} · ${b['duration']}",
                        style: AppTheme.caption,
                      ),
                      Text(
                        "${b['service_type']}",
                        style: AppTheme.caption,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    b['status'],
                    style: GoogleFonts.manrope(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
