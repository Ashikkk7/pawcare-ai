import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/theme.dart';
import '../services/pet_service.dart';

class PetProfileScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const PetProfileScreen({super.key, required this.user});

  @override
  State<PetProfileScreen> createState() => _PetProfileScreenState();
}

class _PetProfileScreenState extends State<PetProfileScreen> {
  List<Map<String, dynamic>> pets = [];
  bool isLoading = true;

  bool get isAdmin =>
      widget.user['role'] == 'staff' || widget.user['role'] == 'owner';

  @override
  void initState() {
    super.initState();
    _loadPets();
  }

  Future<void> _loadPets() async {
    setState(() => isLoading = true);
    try {
      if (isAdmin) {
        pets = await PetService.getAllPets(widget.user['user_id']);
      } else {
        pets = await PetService.getPets(widget.user['user_id']);
      }
    } catch (_) {}
    setState(() => isLoading = false);
  }

  void _showAddEditDialog({Map<String, dynamic>? pet}) {
    final nameC = TextEditingController(text: pet?['name'] ?? '');
    final ageC = TextEditingController(text: pet?['age']?.toString() ?? '');
    final breedC = TextEditingController(text: pet?['breed'] ?? '');
    final sizeC = TextEditingController(text: pet?['size'] ?? '');
    
    final List<String> behaviorOptions = [
      'Friendly', 'Playful', 'Calm', 'Energetic', 'Gentle', 
      'Shy', 'Anxious', 'Aggressive', 'Reactive', 'Independent', 
      'Stubborn', 'Affectionate', 'Protective'
    ];
    
    String currentBehavior = pet?['behavior']?.toString() ?? '';
    if (currentBehavior.isNotEmpty && !behaviorOptions.contains(currentBehavior)) {
      behaviorOptions.insert(0, currentBehavior);
    }
    String selectedBehavior = currentBehavior.isNotEmpty ? currentBehavior : behaviorOptions.first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.fromLTRB(
              24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.textLight,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(pet == null ? "Add New Pet" : "Edit Pet",
                    style: AppTheme.heading2),
                const SizedBox(height: 20),
                _field("Pet Name", nameC, Icons.pets,
                    formatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
                      LengthLimitingTextInputFormatter(30),
                    ]),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _field("Age (yrs)", ageC, Icons.cake,
                        isNum: true,
                        formatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(2),
                        ])),
                    const SizedBox(width: 12),
                    Expanded(child: _field("Size", sizeC, Icons.straighten,
                        formatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
                          LengthLimitingTextInputFormatter(20),
                        ])),
                  ],
                ),
                const SizedBox(height: 12),
                _field("Breed", breedC, Icons.category,
                    formatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s\-]')),
                      LengthLimitingTextInputFormatter(40),
                    ]),
                const SizedBox(height: 12),
                
                // Behavior Dropdown
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.textLight.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.psychology, color: AppTheme.textSecondary, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedBehavior,
                            isExpanded: true,
                            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.textSecondary),
                            style: GoogleFonts.manrope(
                              fontSize: 14,
                              color: AppTheme.textPrimary,
                            ),
                            items: behaviorOptions.map((b) {
                              return DropdownMenuItem<String>(
                                value: b,
                                child: Text(b),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() {
                                  selectedBehavior = val;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (nameC.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Pet name is required", style: GoogleFonts.manrope()),
                            backgroundColor: AppTheme.error,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        return;
                      }
                      if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(nameC.text.trim())) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Pet name can only contain letters", style: GoogleFonts.manrope()),
                            backgroundColor: AppTheme.error,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        return;
                      }
                      final data = {
                        'name': nameC.text.trim(),
                        'age': int.tryParse(ageC.text.trim()) ?? 0,
                        'breed': breedC.text.trim(),
                        'size': sizeC.text.trim(),
                        'behavior': selectedBehavior,
                        'user_id': pet?['user_id'] ?? widget.user['user_id'],
                      };
                      try {
                        if (pet == null) {
                          await PetService.addPet(data);
                        } else {
                          await PetService.updatePet(pet['pet_id'], data);
                        }
                        Navigator.pop(ctx);
                        _loadPets();
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Failed: $e"),
                            backgroundColor: AppTheme.error,
                          ),
                        );
                      }
                    },
                    style: AppTheme.primaryButton,
                    child: Text(pet == null ? "Add Pet" : "Update Pet",
                        style: AppTheme.buttonText),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController c, IconData icon,
      {bool isNum = false, int maxLines = 1, List<TextInputFormatter>? formatters}) {
    return TextField(
      controller: c,
      maxLines: maxLines,
      keyboardType: isNum ? TextInputType.number : TextInputType.text,
      textCapitalization: isNum ? TextCapitalization.none : TextCapitalization.words,
      inputFormatters: formatters,
      style: GoogleFonts.manrope(fontSize: 14),
      decoration: AppTheme.inputDecoration(hint: label, icon: icon),
    );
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
        title: Text(isAdmin ? "All Pets" : "My Pets",
            style: GoogleFonts.manrope(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 20)),
      ),
      floatingActionButton: isAdmin
          ? null
          : FloatingActionButton(
              onPressed: () => _showAddEditDialog(),
              backgroundColor: AppTheme.primary,
              child: const Icon(Icons.add, color: Colors.white),
            ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : pets.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.pets, size: 64, color: AppTheme.textLight),
                      const SizedBox(height: 12),
                      Text("No pets found", style: AppTheme.heading3),
                      const SizedBox(height: 6),
                      Text(
                          isAdmin
                              ? "The database is currently empty"
                              : "Tap + to add your first pet",
                          style: AppTheme.bodyText),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadPets,
                  color: AppTheme.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: pets.length,
                    itemBuilder: (context, i) => _petCard(pets[i]),
                  ),
                ),
    );
  }

  Widget _petCard(Map<String, dynamic> pet) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration,
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.greenTint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.pets, color: AppTheme.primary, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pet['name'] ?? '',
                  style: GoogleFonts.manrope(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${pet['breed'] ?? 'Unknown'} · Age ${pet['age'] ?? '?'} · ${pet['size'] ?? ''}",
                  style: AppTheme.caption,
                ),
                if (isAdmin && pet['owner_name'] != null)
                  Text(
                    "Owner: ${pet['owner_name']}",
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined,
                size: 20, color: AppTheme.primary),
            onPressed: () => _showAddEditDialog(pet: pet),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline_rounded,
                size: 20, color: AppTheme.error),
            onPressed: () => _confirmDelete(pet),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(Map<String, dynamic> pet) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Delete ${pet['name']}?",
            style: GoogleFonts.manrope(fontWeight: FontWeight.w700)),
        content: Text(
          "This will permanently remove ${pet['name']}'s profile and all associated bookings and services.",
          style: GoogleFonts.manrope(fontSize: 14, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("Cancel",
                style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await PetService.deletePet(pet['pet_id']);
                _loadPets();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("${pet['name']} deleted"),
                      backgroundColor: AppTheme.success,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Failed: $e"),
                      backgroundColor: AppTheme.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text("Delete",
                style: GoogleFonts.manrope(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
