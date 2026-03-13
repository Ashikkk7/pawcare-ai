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

class _RecommendationsScreenState extends State<RecommendationsScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> petRecommendations = [];
  bool isLoading = true;
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    _loadRecommendations();
  }

  Future<void> _loadRecommendations() async {
    setState(() => isLoading = true);
    try {
      final url = Uri.parse(
          '${AppConstants.baseUrl}/recommendations/${widget.user['user_id']}');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = List<Map<String, dynamic>>.from(jsonDecode(response.body));
        setState(() {
          petRecommendations = data;
          if (data.isNotEmpty) {
            _tabController?.dispose();
            _tabController = TabController(length: data.length, vsync: this);
          }
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController?.dispose();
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
        bottom: _tabController != null && petRecommendations.length > 1
            ? TabBar(
                controller: _tabController,
                isScrollable: true,
                labelColor: const Color(0xFF6A1B9A),
                unselectedLabelColor: AppTheme.textSecondary,
                indicatorColor: const Color(0xFF6A1B9A),
                indicatorWeight: 3,
                labelStyle: GoogleFonts.manrope(
                    fontSize: 14, fontWeight: FontWeight.w700),
                unselectedLabelStyle: GoogleFonts.manrope(
                    fontSize: 14, fontWeight: FontWeight.w500),
                tabs: petRecommendations.map((pr) {
                  final pet = pr['pet'] as Map<String, dynamic>;
                  return Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.pets, size: 16),
                        const SizedBox(width: 6),
                        Text(pet['name'] ?? 'Pet'),
                      ],
                    ),
                  );
                }).toList(),
              )
            : null,
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF6A1B9A)))
          : petRecommendations.isEmpty
              ? _emptyState()
              : petRecommendations.length == 1
                  ? _buildPetPage(petRecommendations[0])
                  : TabBarView(
                      controller: _tabController,
                      children: petRecommendations
                          .map((pr) => _buildPetPage(pr))
                          .toList(),
                    ),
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

  Widget _buildPetPage(Map<String, dynamic> data) {
    final pet = data['pet'] as Map<String, dynamic>;
    final daycareRecs = (data['daycare_recommendations'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final careTips = (data['care_tips'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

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

            const SizedBox(height: 24),

            // Recommended Daycares section
            Text("🏠 Recommended Daycares", style: AppTheme.heading3),
            const SizedBox(height: 6),
            Text(
              "Ranked by compatibility with ${pet['name'] ?? 'your pet'}",
              style: AppTheme.caption,
            ),
            const SizedBox(height: 12),

            if (daycareRecs.isEmpty)
              _emptySection(Icons.location_off_rounded, "No matching daycares found")
            else
              ...daycareRecs.asMap().entries.map((entry) =>
                  _daycareCard(entry.key, entry.value)),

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
            color: const Color(0xFF6A1B9A).withOpacity(0.3),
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
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.pets_rounded,
                color: Colors.white, size: 30),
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
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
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
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _daycareCard(int index, Map<String, dynamic> rec) {
    final center = Map<String, dynamic>.from(rec['center'] ?? {});
    final matchScore = (rec['match_score'] as num? ?? 0).toInt();
    final reasons = List<String>.from(rec['reasons'] ?? []);
    final rating = (center['rating'] as num? ?? 4.0).toDouble();
    final price = (center['price_per_day'] as num? ?? 0).toDouble();
    final specializations = (center['specializations'] ?? '') as String;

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

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: index == 0
            ? Border.all(color: const Color(0xFF6A1B9A).withOpacity(0.3), width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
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
                    color: matchColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: matchColor.withOpacity(0.3)),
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
                // Stars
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
                  "\$${price.toStringAsFixed(0)}/day",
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
            if (specializations.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: specializations.split(',').take(4).map((tag) {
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
                  color: matchColor.withOpacity(0.04),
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
              color: color.withOpacity(0.1),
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
                        color: priColor.withOpacity(0.1),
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
                color: color.withOpacity(0.1),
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
