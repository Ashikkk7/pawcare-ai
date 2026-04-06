import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../utils/theme.dart';
import '../utils/constants.dart';
import 'booking_screen.dart';
import 'care_services_screen.dart';

class RecommendationsScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const RecommendationsScreen({super.key, required this.user});

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  List<Map<String, dynamic>> petRecommendations = [];
  List<Map<String, dynamic>> districtDaycares = [];
  bool isLoading = true;
  bool isLoadingDistrict = false;
  int _selectedPetIndex = 0;

  // Kerala districts
  List<String> _districts = [];
  String? _selectedDistrict;

  @override
  void initState() {
    super.initState();
    _loadDistricts();
    _loadRecommendations();
  }

  Future<void> _loadDistricts() async {
    try {
      final url = Uri.parse('${AppConstants.baseUrl}/kerala_districts');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        setState(() {
          _districts = List<String>.from(jsonDecode(response.body));
        });
      }
    } catch (_) {
      // Fallback districts
      setState(() {
        _districts = [
          "Thiruvananthapuram", "Kollam", "Pathanamthitta", "Alappuzha",
          "Kottayam", "Idukki", "Ernakulam", "Thrissur",
          "Palakkad", "Malappuram", "Kozhikode", "Wayanad",
          "Kannur", "Kasaragod"
        ];
      });
    }
  }

  Future<void> _loadRecommendations() async {
    setState(() => isLoading = true);
    try {
      String urlStr =
          '${AppConstants.baseUrl}/recommendations/${widget.user['user_id']}';
      if (_selectedDistrict != null && _selectedDistrict!.isNotEmpty) {
        urlStr += '?district=$_selectedDistrict';
      }
      final url = Uri.parse(urlStr);
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as List?;
        final data = (decoded ?? [])
            .where((e) => e != null)
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();

        setState(() {
          petRecommendations = data;
          // Keep selected index in bounds
          if (_selectedPetIndex >= data.length) {
            _selectedPetIndex = 0;
          }
          isLoading = false;
        });
      } else {
        debugPrint('Recommendations API error: ${response.statusCode} ${response.body}');
        setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint('Recommendations exception: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _loadDistrictDaycares() async {
    if (_selectedDistrict == null) return;
    setState(() => isLoadingDistrict = true);
    try {
      final url = Uri.parse(
          '${AppConstants.baseUrl}/daycares_by_district?district=$_selectedDistrict');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        setState(() {
          final decoded = jsonDecode(response.body) as List?;
          districtDaycares = (decoded ?? [])
              .where((e) => e != null)
              .map((e) => (e as Map).cast<String, dynamic>())
              .toList();
          isLoadingDistrict = false;
        });
      } else {
        setState(() => isLoadingDistrict = false);
      }
    } catch (_) {
      setState(() => isLoadingDistrict = false);
    }
  }

  void _onDistrictSelected(String? district) {
    setState(() {
      _selectedDistrict = district;
      districtDaycares = [];
    });
    _loadRecommendations();
    if (district != null) {
      _loadDistrictDaycares();
    }
  }

  void _clearDistrict() {
    setState(() {
      _selectedDistrict = null;
      districtDaycares = [];
    });
    _loadRecommendations();
  }

  @override
  void dispose() {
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
          "Smart Recommendations",
          style: GoogleFonts.manrope(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF6A1B9A)))
          : petRecommendations.isEmpty
              ? _emptyState()
              : _buildPetPage(petRecommendations[_selectedPetIndex]),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Color(0xFFF5F3FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.pets_rounded,
                size: 56, color: Color(0xFF6A1B9A)),
          ),
          const SizedBox(height: 20),
          Text("No pets registered yet", style: AppTheme.heading3),
          const SizedBox(height: 8),
          Text(
            "Add a pet to get personalized\ndaycare recommendations",
            style: AppTheme.bodyText,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ── Kerala District Selector ──
  Widget _districtSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF3E5F5), Color(0xFFEDE7F6)],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_rounded,
                  color: Color(0xFF6A1B9A), size: 20),
              const SizedBox(width: 8),
              Text(
                "Select District in Kerala",
                style: GoogleFonts.manrope(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF6A1B9A),
                ),
              ),
              const Spacer(),
              if (_selectedDistrict != null)
                GestureDetector(
                  onTap: _clearDistrict,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.close, size: 12, color: Colors.red),
                        const SizedBox(width: 4),
                        Text(
                          "Clear",
                          style: GoogleFonts.manrope(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          // District dropdown
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: const Color(0xFF6A1B9A).withValues(alpha: 0.2)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedDistrict,
                isExpanded: true,
                hint: Text(
                  "Choose a district...",
                  style: GoogleFonts.manrope(
                      fontSize: 13, color: AppTheme.textLight),
                ),
                icon: const Icon(Icons.keyboard_arrow_down_rounded,
                    color: Color(0xFF6A1B9A)),
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
                items: _districts.map((d) {
                  return DropdownMenuItem<String>(
                    value: d,
                    child: Row(
                      children: [
                        const Icon(Icons.location_city_rounded,
                            size: 16, color: Color(0xFF6A1B9A)),
                        const SizedBox(width: 8),
                        Text(d),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: _onDistrictSelected,
              ),
            ),
          ),
          // Active district label
          if (_selectedDistrict != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF6A1B9A).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle_rounded,
                      size: 14, color: Color(0xFF2E7D32)),
                  const SizedBox(width: 6),
                  Text(
                    "Showing daycares in $_selectedDistrict",
                    style: GoogleFonts.manrope(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF6A1B9A),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPetPage(Map<String, dynamic> data) {
    final pet = (data['pet'] as Map?)?.cast<String, dynamic>() ?? {};
    
    final daycareList = data['daycare_recommendations'] as List? ?? [];
    final daycareRecs = daycareList
        .where((e) => e != null)
        .map((e) => (e as Map).cast<String, dynamic>())
        .toList();
        
    final tipsList = data['care_tips'] as List? ?? [];
    final careTips = tipsList
        .where((e) => e != null)
        .map((e) => (e as Map).cast<String, dynamic>())
        .toList();

    final behavior = (pet['behavior'] ?? '').toString().toLowerCase().trim();

    return RefreshIndicator(
      onRefresh: _loadRecommendations,
      color: const Color(0xFF6A1B9A),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pet summary card
            _petSummaryCard(pet, daycareRecs.length),
            const SizedBox(height: 12),

            // Pet selector (when multiple pets exist)
            if (petRecommendations.length > 1) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.swap_horiz_rounded, size: 16, color: Color(0xFF6A1B9A)),
                        const SizedBox(width: 6),
                        Text(
                          "Switch Pet",
                          style: GoogleFonts.manrope(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF6A1B9A),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: petRecommendations.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final petData = (entry.value['pet'] as Map?)?.cast<String, dynamic>() ?? {};
                          final isSelected = idx == _selectedPetIndex;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () {
                                if (idx != _selectedPetIndex) {
                                  setState(() => _selectedPetIndex = idx);
                                }
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: isSelected
                                      ? const LinearGradient(
                                          colors: [Color(0xFF6A1B9A), Color(0xFF8E24AA)],
                                        )
                                      : null,
                                  color: isSelected ? null : const Color(0xFFF5F3FF),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected
                                        ? Colors.transparent
                                        : const Color(0xFF6A1B9A).withValues(alpha: 0.2),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.pets,
                                      size: 14,
                                      color: isSelected ? Colors.white : const Color(0xFF6A1B9A),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      petData['name'] ?? 'Pet',
                                      style: GoogleFonts.manrope(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: isSelected ? Colors.white : const Color(0xFF6A1B9A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // District selector
            _districtSelector(),
            const SizedBox(height: 20),

            // District daycares section (horizontal scroll)
            if (_selectedDistrict != null && districtDaycares.isNotEmpty) ...[
              Row(
                children: [
                  Text("📍 Daycares in $_selectedDistrict",
                      style: AppTheme.heading3),
                  const Spacer(),
                  Text(
                    "${districtDaycares.length} found",
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 160,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: districtDaycares.length,
                  itemBuilder: (ctx, i) =>
                      _districtDaycareCard(districtDaycares[i]),
                ),
              ),
              const SizedBox(height: 24),
            ],

            if (isLoadingDistrict)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFF6A1B9A), strokeWidth: 2)),
              ),

            // Recommended daycares (behavior-ranked)
            Row(
              children: [
                Text("🏠 Best Daycares", style: AppTheme.heading3),
                if (behavior.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6A1B9A).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      "for ${_behaviorLabel(behavior)} pets",
                      style: GoogleFonts.manrope(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF6A1B9A),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _selectedDistrict != null
                  ? "Best matches in $_selectedDistrict for ${pet['name'] ?? 'your pet'}"
                  : "Ranked by compatibility with ${pet['name'] ?? 'your pet'}'s behavior",
              style: AppTheme.caption,
            ),
            const SizedBox(height: 12),

            if (daycareRecs.isEmpty)
              _emptySection(
                  Icons.location_off_rounded, "No matching daycares found")
            else
              ...daycareRecs
                  .take(10)
                  .toList()
                  .asMap()
                  .entries
                  .map((entry) => _daycareCard(entry.key, entry.value, pet)),

            const SizedBox(height: 24),

            // Care tips section
            Text("💡 Care Tips for ${pet['name'] ?? 'Your Pet'}",
                style: AppTheme.heading3),
            const SizedBox(height: 12),
            ...careTips.map((tip) => _careTipCard(tip)),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  String _behaviorLabel(String behavior) {
    if (behavior.contains("anxious") ||
        behavior.contains("nervous") ||
        behavior.contains("shy")) {
      return "anxious";
    }
    if (behavior.contains("aggressive") ||
        behavior.contains("reactive")) {
      return "reactive";
    }
    if (behavior.contains("energetic") ||
        behavior.contains("active") ||
        behavior.contains("playful")) {
      return "energetic";
    }
    if (behavior.contains("calm") ||
        behavior.contains("gentle") ||
        behavior.contains("friendly")) {
      return "calm";
    }
    return behavior;
  }

  Widget _districtDaycareCard(dynamic centerObj) {
    if (centerObj == null || centerObj is! Map) return const SizedBox();
    final center = (centerObj is Map) ? centerObj : {};
    final rating = (center['rating'] is num) ? (center['rating'] as num).toDouble() : 4.0;
    final price = (center['price_per_day'] is num) ? (center['price_per_day'] as num).toDouble() : 0.0;
    final districtStr = (center['district']?.toString()) ?? '';

    return Container(
      width: 220,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: const Color(0xFF1565C0).withValues(alpha: 0.15), width: 1),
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
          // District badge
          if (districtStr.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF1565C0).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_city_rounded,
                      size: 12, color: Color(0xFF1565C0)),
                  const SizedBox(width: 4),
                  Text(
                    districtStr,
                    style: GoogleFonts.manrope(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1565C0),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          Text(
            center['name']?.toString() ?? 'Unknown Daycare',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.location_on_outlined,
                  size: 12, color: AppTheme.textSecondary),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  center['location']?.toString() ?? '',
                  style: GoogleFonts.manrope(
                      fontSize: 10, color: AppTheme.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              ...List.generate(5, (i) {
                return Icon(
                  i < rating.round()
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 14,
                  color: const Color(0xFFFFB300),
                );
              }),
              const SizedBox(width: 4),
              Text(
                rating.toStringAsFixed(1),
                style: GoogleFonts.manrope(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary),
              ),
              const Spacer(),
              Text(
                "₹${price.toStringAsFixed(0)}/day",
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF6A1B9A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _petSummaryCard(Map<String, dynamic> pet, int matchCount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6A1B9A).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child:
                const Icon(Icons.pets_rounded, color: Colors.white, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pet['name'] ?? 'Your Pet',
                  style: GoogleFonts.manrope(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _buildPetInfo(pet),
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  "$matchCount",
                  style: GoogleFonts.manrope(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  "matches",
                  style: GoogleFonts.manrope(
                    fontSize: 10,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _daycareCard(
      int index, dynamic recObj, dynamic petObj) {
    if (recObj == null || recObj is! Map) return const SizedBox();
    final Map rec = recObj;
    final pet = (petObj is Map) ? petObj : {};
    
    final centerObj = rec['center'] ?? {};
    final center = (centerObj is Map) ? centerObj : {};
    
    final matchScore = (rec['match_score'] is num) ? (rec['match_score'] as num).toInt() : 0;
    
    final reasonsRaw = rec['reasons'];
    final reasons = (reasonsRaw is List) 
        ? reasonsRaw.map((e) => e?.toString() ?? '').where((e) => e.isNotEmpty).toList()
        : <String>[];
        
    final rating = (center['rating'] is num) ? (center['rating'] as num).toDouble() : 4.0;
    final price = (center['price_per_day'] is num) ? (center['price_per_day'] as num).toDouble() : 0.0;
    
    final specializationsStr = center['specializations']?.toString() ?? '';
    final districtStr = center['district']?.toString() ?? '';

    // Match color based on score
    Color matchColor;
    String matchLabel;
    if (matchScore >= 80) {
      matchColor = const Color(0xFF2E7D32);
      matchLabel = "Excellent";
    } else if (matchScore >= 60) {
      matchColor = const Color(0xFF1565C0);
      matchLabel = "Great";
    } else if (matchScore >= 40) {
      matchColor = const Color(0xFFE65100);
      matchLabel = "Good";
    } else {
      matchColor = AppTheme.textSecondary;
      matchLabel = "Fair";
    }

    // Medal for top 3
    String? medal;
    if (index == 0) medal = "🥇";
    if (index == 1) medal = "🥈";
    if (index == 2) medal = "🥉";

    final behavior = (pet['behavior']?.toString() ?? '').toLowerCase().trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: index == 0
            ? Border.all(
                color: const Color(0xFF6A1B9A).withValues(alpha: 0.3),
                width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // "Best Match" badge for #1
            if (index == 0 && behavior.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6A1B9A), Color(0xFF9C27B0)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded,
                        size: 14, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      "Best Match for ${_behaviorLabel(behavior)} pets",
                      style: GoogleFonts.manrope(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

            // Header: Name + match badge
            Row(
              children: [
                if (medal != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(medal, style: const TextStyle(fontSize: 20)),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        center['name'] ?? 'Unknown Daycare',
                        style: GoogleFonts.manrope(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 13, color: AppTheme.textSecondary),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              center['location'] ?? '',
                              style: AppTheme.caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // District badge
                          if (districtStr.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1565C0)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                districtStr,
                                style: GoogleFonts.manrope(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1565C0),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                // Match badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: matchColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border:
                        Border.all(color: matchColor.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        "$matchScore%",
                        style: GoogleFonts.manrope(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: matchColor,
                        ),
                      ),
                      Text(
                        matchLabel,
                        style: GoogleFonts.manrope(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: matchColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Description
            Text(
              center['description'] ?? '',
              style: GoogleFonts.manrope(
                fontSize: 12,
                height: 1.4,
                color: AppTheme.textSecondary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 10),

            // Rating + Price row
            Row(
              children: [
                ...List.generate(5, (i) {
                  return Icon(
                    i < rating.round()
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 16,
                    color: const Color(0xFFFFB300),
                  );
                }),
                const SizedBox(width: 6),
                Text(
                  rating.toStringAsFixed(1),
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  "₹${price.toStringAsFixed(0)}/day",
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF6A1B9A),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Specialization tags
            if (specializationsStr.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: specializationsStr.split(',').take(4).map((tag) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      tag.trim(),
                      style: GoogleFonts.manrope(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  );
                }).toList(),
              ),

            // Match reasons
            if (reasons.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: matchColor.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Why this daycare?",
                      style: GoogleFonts.manrope(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: matchColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...reasons.take(3).map(
                          (r) => Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.check_circle_rounded,
                                    size: 14, color: matchColor),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    r,
                                    style: GoogleFonts.manrope(
                                      fontSize: 11,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Book button
            SizedBox(
              width: double.infinity,
              height: 40,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookingScreen(user: widget.user),
                    ),
                  );
                },
                icon: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text("Book Daycare",
                    style: GoogleFonts.manrope(
                        fontSize: 12, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6A1B9A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const Map<String, Color> _tipCategoryColors = {
    'Vaccination': Color(0xFFC62828),
    'Grooming': Color(0xFF7C3AED),
    'Training': Color(0xFF1565C0),
  };

  static const Map<String, IconData> _tipCategoryIcons = {
    'Vaccination': Icons.vaccines_rounded,
    'Grooming': Icons.content_cut_rounded,
    'Training': Icons.school_rounded,
  };

  Widget _careTipCard(Map<String, dynamic> tip) {
    final category = tip['category'] as String? ?? 'Other';
    final priority = tip['priority'] as String? ?? 'Medium';
    final color = _tipCategoryColors[category] ?? AppTheme.textSecondary;
    final icon = _tipCategoryIcons[category] ?? Icons.info_outline;

    Color priColor;
    if (priority == 'High') {
      priColor = const Color(0xFFC62828);
    } else if (priority == 'Low') {
      priColor = const Color(0xFF2E7D32);
    } else {
      priColor = const Color(0xFFE65100);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tip['title'] ?? '',
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: priColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        priority,
                        style: GoogleFonts.manrope(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: priColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  tip['description'] ?? '',
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CareServicesScreen(user: widget.user),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.arrow_forward_rounded, size: 16, color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptySection(IconData icon, String text) {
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

  String _buildPetInfo(Map<String, dynamic> pet) {
    final parts = <String>[];
    if (pet['breed'] != null && pet['breed'].toString().isNotEmpty) {
      parts.add(pet['breed']);
    }
    if (pet['age'] != null) parts.add("${pet['age']} yrs");
    if (pet['size'] != null && pet['size'].toString().isNotEmpty) {
      parts.add(pet['size']);
    }
    if (pet['behavior'] != null && pet['behavior'].toString().isNotEmpty) {
      parts.add(pet['behavior']);
    }
    return parts.join(' · ');
  }
}
