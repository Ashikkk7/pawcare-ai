import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/theme.dart';
import '../../services/user_service.dart';

class ManageUsersScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const ManageUsersScreen({super.key, required this.user});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  List<Map<String, dynamic>> users = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => isLoading = true);
    try {
      users = await UserService.getUsers(widget.user['user_id']);
    } catch (e) {
      _showError("Failed to load users: $e");
    }
    setState(() => isLoading = false);
  }

  Future<void> _changeRole(int targetUserId, String newRole) async {
    try {
      await UserService.setUserRole(widget.user['user_id'], targetUserId, newRole);
      _loadUsers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Role updated to $newRole")),
        );
      }
    } catch (e) {
      _showError("Failed to update role: $e");
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppTheme.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: Text("Manage Users",
            style: GoogleFonts.manrope(
                color: AppTheme.textPrimary, fontWeight: FontWeight.w800)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : RefreshIndicator(
              onRefresh: _loadUsers,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: users.length,
                itemBuilder: (context, i) {
                  final u = users[i];
                  final isMe = u['user_id'] == widget.user['user_id'];
                  
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: AppTheme.cardDecoration,
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                          child: Text(u['name'][0].toUpperCase(),
                              style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u['name'], style: GoogleFonts.manrope(fontWeight: FontWeight.w700)),
                              Text(u['email'], style: AppTheme.caption),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.blueTint,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(u['role'].toUpperCase(),
                                    style: GoogleFonts.manrope(fontSize: 10, fontWeight: FontWeight.w800, color: AppTheme.primary)),
                              ),
                            ],
                          ),
                        ),
                        if (!isMe)
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert, color: AppTheme.textLight),
                            onSelected: (role) => _changeRole(u['user_id'], role),
                            itemBuilder: (context) => [
                              const PopupMenuItem(value: 'user', child: Text("Set as User")),
                              const PopupMenuItem(value: 'staff', child: Text("Set as Staff")),
                              const PopupMenuItem(value: 'shopkeeper', child: Text("Set as Shopkeeper")),
                              const PopupMenuItem(value: 'owner', child: Text("Set as Owner")),
                            ],
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}
