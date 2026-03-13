import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/theme.dart';
import '../services/care_service.dart';
import '../services/pet_service.dart';

class CareServicesScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const CareServicesScreen({super.key, required this.user});

  @override
  State<CareServicesScreen> createState() => _CareServicesScreenState();
}

class _CareServicesScreenState extends State<CareServicesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<Map<String, dynamic>> pets = [];
  List<Map<String, dynamic>> services = [];
  bool isLoading = true;
  bool isBooking = false;

  // Form fields
  int? selectedPetId;
  DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
  String? selectedServiceType;
  String notes = '';

  // Service options per category
  static const Map<String, List<String>> serviceOptions = {
    'Vaccination': [
      'Rabies Vaccine',
      'Distemper Vaccine',
      'Parvovirus Vaccine',
      'Bordetella Vaccine',
      'Leptospirosis Vaccine',
      'Canine Influenza Vaccine',
    ],
    'Grooming': [
      'Bath & Brush',
      'Full Grooming',
      'Nail Trim',
      'De-shedding Treatment',
      'Teeth Cleaning',
      'Ear Cleaning',
    ],
    'Training': [
      'Basic Obedience',
      'Advanced Obedience',
      'Puppy Socialization',
      'Behavior Modification',
      'Agility Training',
      'Leash Training',
    ],
  };

  static const List<String> categories = ['Vaccination', 'Grooming', 'Training'];

  static const Map<String, IconData> categoryIcons = {
    'Vaccination': Icons.vaccines_rounded,
    'Grooming': Icons.content_cut_rounded,
    'Training': Icons.school_rounded,
  };

  static const Map<String, Color> categoryColors = {
    'Vaccination': Color(0xFF1565C0),
    'Grooming': Color(0xFF6A1B9A),
    'Training': Color(0xFFE65100),
  };

  static const Map<String, Color> categoryTints = {
    'Vaccination': Color(0xFFE3F2FD),
    'Grooming': Color(0xFFF3E5F5),
    'Training': Color(0xFFFFF3E0),
  };

  String get currentCategory => categories[_tabController.index];

  bool get isAdmin =>
      widget.user['role'] == 'staff' || widget.user['role'] == 'owner';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          selectedServiceType = null;
          notes = '';
        });
        _loadServices();
      }
    });
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      pets = await PetService.getPets(widget.user['user_id']);
      if (pets.isNotEmpty && selectedPetId == null) {
        selectedPetId = pets.first['pet_id'];
      }
      await _loadServices();
    } catch (_) {}
    setState(() => isLoading = false);
  }

  Future<void> _loadServices() async {
    try {
      if (isAdmin) {
        services = await CareService.getAllCareServices(
          widget.user['user_id'],
          category: currentCategory,
        );
      } else {
        services = await CareService.getCareServices(
          widget.user['user_id'],
          category: currentCategory,
        );
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _bookService() async {
    if (selectedPetId == null) {
      _showError("Please add a pet first");
      return;
    }
    if (selectedServiceType == null) {
      _showError("Please select a service type");
      return;
    }

    setState(() => isBooking = true);
    try {
      await CareService.bookCareService({
        'pet_id': selectedPetId,
        'user_id': widget.user['user_id'],
        'category': currentCategory,
        'service_type': selectedServiceType,
        'scheduled_date':
            '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
        'notes': notes,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("$currentCategory service booked!",
                style: GoogleFonts.manrope()),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        setState(() {
          selectedServiceType = null;
          notes = '';
          selectedDate = DateTime.now().add(const Duration(days: 1));
        });
        _loadServices();
      }
    } catch (e) {
      _showError("Booking failed. Please try again.");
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
        title: Text("Care Services",
            style: GoogleFonts.manrope(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 20)),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textLight,
          indicatorColor: AppTheme.primary,
          indicatorWeight: 3,
          labelStyle:
              GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 13),
          unselectedLabelStyle:
              GoogleFonts.manrope(fontWeight: FontWeight.w500, fontSize: 13),
          tabs: categories.map((c) {
            return Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(categoryIcons[c], size: 18),
                  const SizedBox(width: 6),
                  Text(c),
                ],
              ),
            );
          }).toList(),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : TabBarView(
              controller: _tabController,
              children: categories
                  .map((category) => _buildCategoryTab(category))
                  .toList(),
            ),
    );
  }

  Widget _buildCategoryTab(String category) {
    final options = serviceOptions[category]!;
    final color = categoryColors[category]!;
    final tint = categoryTints[category]!;
    final icon = categoryIcons[category]!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Category header card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color, color.withOpacity(0.75)],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "$category Services",
                        style: GoogleFonts.manrope(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _categoryDescription(category),
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Book New Service section
          Text("Book $category",
              style: GoogleFonts.manrope(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 14),

          // Select pet
          _sectionLabel("Select Pet"),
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
            _dropdownContainer(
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

          const SizedBox(height: 16),

          // Date picker
          _sectionLabel("Preferred Date"),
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
                  const Spacer(),
                  Icon(Icons.edit_calendar_rounded,
                      size: 18, color: color.withOpacity(0.7)),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Service type
          _sectionLabel("Service Type"),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((option) {
              final isSelected = selectedServiceType == option;
              return GestureDetector(
                onTap: () =>
                    setState(() => selectedServiceType = option),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? color : tint,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? color : Colors.transparent,
                      width: 1.5,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: color.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            )
                          ]
                        : [],
                  ),
                  child: Text(
                    option,
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : color,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 16),

          // Notes
          _sectionLabel("Additional Notes (optional)"),
          const SizedBox(height: 6),
          TextField(
            maxLines: 2,
            style: GoogleFonts.manrope(fontSize: 14),
            decoration: AppTheme.inputDecoration(
                hint: "Any special instructions...", icon: Icons.notes_rounded),
            onChanged: (v) => notes = v,
          ),

          const SizedBox(height: 24),

          // Book button
          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: isBooking ? null : _bookService,
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: isBooking
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5),
                    )
                  : Text("Confirm $category Booking",
                      style: AppTheme.buttonText),
            ),
          ),

          const SizedBox(height: 32),

          // Existing bookings section
          Row(
            children: [
              Text(
                isAdmin
                    ? "All $category Bookings"
                    : "My $category Bookings",
                style: GoogleFonts.manrope(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _loadServices,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.refresh_rounded, size: 14, color: color),
                      const SizedBox(width: 4),
                      Text("Refresh",
                          style: GoogleFonts.manrope(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: color)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (services.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(icon, size: 48, color: AppTheme.textLight),
                  const SizedBox(height: 10),
                  Text("No $category bookings yet",
                      style: AppTheme.bodyText),
                ],
              ),
            )
          else
            ...services.map((s) => _serviceCard(s, color, tint, icon)),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _serviceCard(Map<String, dynamic> s, Color color, Color tint,
      IconData icon) {
    final isCancelled = s['status'] == 'Cancelled';
    final isCompleted = s['status'] == 'Completed';

    Color statusColor = AppTheme.success;
    if (isCancelled) statusColor = AppTheme.error;
    if (s['status'] == 'Scheduled') statusColor = color;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isCancelled
                  ? AppTheme.error.withOpacity(0.1)
                  : tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isCancelled ? Icons.cancel_outlined : icon,
              color: isCancelled ? AppTheme.error : color,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s['service_type'] ?? '',
                        style: GoogleFonts.manrope(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  "${s['pet_name'] ?? 'Pet'} · ${s['scheduled_date']}",
                  style: AppTheme.caption,
                ),
                if (isAdmin && s['owner_name'] != null)
                  Text(
                    "Owner: ${s['owner_name']}",
                    style: AppTheme.caption
                        .copyWith(color: color, fontWeight: FontWeight.w600),
                  ),
                if (s['notes'] != null && s['notes'].toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      s['notes'],
                      style: AppTheme.caption.copyWith(
                          fontStyle: FontStyle.italic),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    s['status'] ?? '',
                    style: GoogleFonts.manrope(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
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
                  await CareService.cancelCareService(s['service_id']);
                  _loadServices();
                } catch (_) {
                  _showError("Failed to cancel service");
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Text(label,
        style: GoogleFonts.manrope(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary));
  }

  Widget _dropdownContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
  }

  String _categoryDescription(String category) {
    switch (category) {
      case 'Vaccination':
        return 'Keep your pet protected with up-to-date vaccinations during daycare';
      case 'Grooming':
        return 'Professional grooming to keep your pet clean and healthy';
      case 'Training':
        return 'Expert training programs to teach and improve pet behavior';
      default:
        return '';
    }
  }
}
