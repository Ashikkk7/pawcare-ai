import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../utils/theme.dart';
import '../utils/constants.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _passwordController;
  late TextEditingController _phoneController;
  bool _isEditing = false;
  bool _isSaving = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user['name'] ?? '');
    _passwordController = TextEditingController();
    _phoneController = TextEditingController(text: widget.user['phone'] ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'owner':
        return '👑 Owner';
      case 'staff':
        return '👩‍⚕️ Staff';
      case 'shopkeeper':
        return '🏪 Shopkeeper';
      default:
        return '🐾 Pet Owner';
    }
  }

  Color _roleColor(String role) {
    switch (role) {
      case 'owner':
        return const Color(0xFF1E293B);
      case 'staff':
        return AppTheme.primary;
      case 'shopkeeper':
        return const Color(0xFF7C3AED);
      default:
        return const Color(0xFF2E7D32);
    }
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    final password = _passwordController.text.trim();
    final phone = _phoneController.text.trim();

    if (name.isEmpty) {
      _showSnackBar("Name cannot be empty", AppTheme.error);
      return;
    }
    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(name)) {
      _showSnackBar("Name can only contain letters and spaces", AppTheme.error);
      return;
    }
    if (name.length < 2) {
      _showSnackBar("Name must be at least 2 characters", AppTheme.error);
      return;
    }
    if (phone.isNotEmpty && (phone.length != 10 || int.tryParse(phone) == null)) {
      _showSnackBar("Mobile number must be exactly 10 digits", AppTheme.error);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final url = Uri.parse(
          '${AppConstants.baseUrl}/update_user/${widget.user['user_id']}');
      final body = <String, dynamic>{
        'name': name,
        'password': password.isNotEmpty ? password : 'unchanged',
      };
      if (phone.isNotEmpty) {
        body['phone'] = phone;
      }
      final response = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        widget.user['name'] = name;
        if (phone.isNotEmpty) widget.user['phone'] = phone;
        setState(() => _isEditing = false);
        _passwordController.clear();
        _showSnackBar("Profile updated successfully", AppTheme.success);
      } else {
        _showSnackBar("Failed to update profile", AppTheme.error);
      }
    } catch (e) {
      _showSnackBar("Failed to update profile", AppTheme.error);
    }

    if (mounted) setState(() => _isSaving = false);
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.manrope()),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Logout", style: AppTheme.heading3),
        content: Text("Are you sure you want to logout?",
            style: AppTheme.bodyText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("Cancel",
                style: GoogleFonts.manrope(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text("Logout",
                style: GoogleFonts.manrope(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.user['role'] ?? 'user';
    final roleColor = _roleColor(role);

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        title: Text(
          "Profile",
          style: GoogleFonts.manrope(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: AppTheme.textPrimary,
          ),
        ),
        actions: [
          if (!_isEditing)
            IconButton(
              onPressed: () => setState(() => _isEditing = true),
              icon: const Icon(Icons.edit_rounded, size: 20),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Avatar + name
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: roleColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        (widget.user['name'] ?? 'U')[0].toUpperCase(),
                        style: GoogleFonts.manrope(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: roleColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.user['name'] ?? 'User',
                    style: GoogleFonts.manrope(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: roleColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _roleLabel(role),
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: roleColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Info fields
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Account Details", style: AppTheme.heading3),
                  const SizedBox(height: 16),

                  // Email (read-only)
                  _infoRow(
                    icon: Icons.email_outlined,
                    label: "Email",
                    value: widget.user['email'] ?? '',
                  ),
                  const Divider(height: 24, color: Color(0xFFF1F5F9)),

                  if (_isEditing) ...[
                    Text("Name", style: AppTheme.caption),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _nameController,
                      style: GoogleFonts.manrope(fontSize: 14),
                      textCapitalization: TextCapitalization.words,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
                        LengthLimitingTextInputFormatter(50),
                      ],
                      decoration: AppTheme.inputDecoration(
                        hint: "Your name",
                        icon: Icons.person_outline,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text("New Password (optional)", style: AppTheme.caption),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      style: GoogleFonts.manrope(fontSize: 14),
                      decoration: AppTheme.inputDecoration(
                        hint: "Leave blank to keep current",
                        icon: Icons.lock_outline,
                      ).copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppTheme.textLight,
                            size: 20,
                          ),
                          onPressed: () {
                            setState(
                                () => _obscurePassword = !_obscurePassword);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text("Mobile Number", style: AppTheme.caption),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      style: GoogleFonts.manrope(fontSize: 14),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: AppTheme.inputDecoration(
                        hint: "10-digit mobile number",
                        icon: Icons.phone_outlined,
                      ).copyWith(
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setState(() {
                                _isEditing = false;
                                _nameController.text =
                                    widget.user['name'] ?? '';
                                _passwordController.clear();
                                _phoneController.text =
                                    widget.user['phone'] ?? '';
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: BorderSide(
                                  color: AppTheme.textLight.withValues(alpha: 0.5)),
                            ),
                            child: Text("Cancel",
                                style: GoogleFonts.manrope(
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _saveProfile,
                            style: AppTheme.primaryButton,
                            child: _isSaving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text("Save",
                                    style: GoogleFonts.manrope(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    _infoRow(
                      icon: Icons.person_outline,
                      label: "Name",
                      value: widget.user['name'] ?? '',
                    ),
                    const Divider(height: 24, color: Color(0xFFF1F5F9)),
                    _infoRow(
                      icon: Icons.badge_outlined,
                      label: "Role",
                      value: _roleLabel(role),
                    ),
                    const Divider(height: 24, color: Color(0xFFF1F5F9)),
                    _infoRow(
                      icon: Icons.phone_outlined,
                      label: "Mobile",
                      value: (widget.user['phone'] != null && widget.user['phone'].toString().isNotEmpty)
                          ? widget.user['phone'].toString()
                          : 'Not added',
                    ),
                    const Divider(height: 24, color: Color(0xFFF1F5F9)),
                    _infoRow(
                      icon: Icons.tag,
                      label: "User ID",
                      value: "${widget.user['user_id'] ?? ''}",
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Logout
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _confirmLogout,
                icon: const Icon(Icons.logout_rounded, color: AppTheme.error),
                label: Text(
                  "Logout",
                  style: GoogleFonts.manrope(
                    color: AppTheme.error,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  side: const BorderSide(color: AppTheme.error),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.textLight, size: 20),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTheme.caption),
            const SizedBox(height: 2),
            Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
