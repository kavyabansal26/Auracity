import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../services/database_service.dart';
import '../../models/user_model.dart';
import '../../theme.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = context.read<DatabaseService>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text('City HR Portal', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textDark,
      ),
      body: StreamBuilder<List<UserModel>>(
        stream: db.getAllUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.primaryBlue));
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No users found in database.'));
          }

          final users = snapshot.data!;

          return ListView.separated(
            padding: const EdgeInsets.all(24),
            itemCount: users.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final user = users[index];
              return _buildUserCard(context, user, db);
            },
          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0);
        },
      ),
    );
  }

  Widget _buildUserCard(BuildContext context, UserModel user, DatabaseService db) {
    // SAFETY FIX: Ensure the role matches the dropdown perfectly
    final validRoles = ['citizen', 'resolver', 'admin'];
    final safeRole = validRoles.contains(user.role) ? user.role : 'citizen';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.1),
                child: Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : '?', 
                  style: const TextStyle(color: AppTheme.primaryBlue, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name.isEmpty ? 'Unknown User' : user.name, 
                      style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                    Text(user.email, style: const TextStyle(color: AppTheme.textLight, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('ASSIGN ROLE', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w900, color: AppTheme.textLight, letterSpacing: 1.5)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.1)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: safeRole,
                    icon: const Icon(Icons.arrow_drop_down, color: AppTheme.primaryBlue),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryBlue, fontSize: 14),
                    items: const [
                      DropdownMenuItem(value: 'citizen', child: Text('🏙️ Citizen')),
                      DropdownMenuItem(value: 'resolver', child: Text('🛠️ Resolver')),
                      DropdownMenuItem(value: 'admin', child: Text('👑 Admin')),
                    ],
                    onChanged: (newRole) {
                      if (newRole != null && newRole != user.role) {
                        db.updateUserRole(user.id, newRole);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${user.name} promoted to ${newRole.toUpperCase()}'),
                            backgroundColor: AppTheme.priorityGreen,
                            behavior: SnackBarBehavior.floating,
                          )
                        );
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}