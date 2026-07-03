import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../models/user_model.dart';
import '../../models/issue_model.dart';
import '../../theme.dart';
import '../admin/admin_screen.dart'; 

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _showLogoutDialog(BuildContext context, AuthService authService) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text('Log Out', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          content: const Text('Are you sure you want to log out of your AuraCity account?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('CANCEL', style: TextStyle(color: AppTheme.textLight, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.priorityRed,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                Navigator.pop(dialogContext); // Close dialog
                Navigator.pop(context);       // Close profile screen
                
                // Trigger the sign out process
                await authService.signOut();
                
                // Redirect to login gate if auth listener doesn't trigger automatically
                if (context.mounted) {
                  context.go('/login'); 
                }
              },
              child: const Text('LOG OUT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final databaseService = context.read<DatabaseService>();
    final String userId = authService.currentUserId ?? '';

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text('City ID Profile', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textDark,
        actions: [
          // --- LOGOUT BUTTON IN APP BAR ---
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              icon: const Icon(Icons.logout_rounded, color: AppTheme.priorityRed, size: 24),
              onPressed: () => _showLogoutDialog(context, authService),
            ),
          ),
        ],
      ),
      body: StreamBuilder<UserModel?>(
        stream: databaseService.getUserProfile(userId),
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.primaryBlue));
          }

          final user = userSnapshot.data;
          
          return StreamBuilder<List<Issue>>(
            stream: databaseService.getIssuesByUser(userId),
            builder: (context, issuesSnapshot) {
              final resolvedIssues = issuesSnapshot.data?.where((i) => i.status == 'resolved').toList() ?? [];
              
              double totalEarnings = resolvedIssues.fold(0.0, (sum, item) => sum + (item.payoutAmount ?? 0.0));
              double averageRating = resolvedIssues.isEmpty 
                  ? 5.0 
                  : resolvedIssues.fold(0.0, (sum, item) => sum + (item.workRating ?? 0)) / resolvedIssues.length;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Profile Header Card
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: AppTheme.softShadow,
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 46,
                            backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.1),
                            child: Text(
                              user?.role == 'admin' ? '👑' : user?.role == 'resolver' ? '🛠️' : '🏙️',
                              style: const TextStyle(fontSize: 40),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            user?.name ?? 'Urban Resolver',
                            style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              (user?.role ?? 'citizen').toUpperCase(),
                              style: const TextStyle(color: AppTheme.primaryBlue, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 1),
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn().slideY(begin: 0.1, end: 0),

                    const SizedBox(height: 20),

                    // Metrics Grid Row
                    Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            title: 'EARNINGS',
                            value: '₹${totalEarnings.toStringAsFixed(0)}',
                            subtitle: 'Treasury Payouts',
                            icon: Icons.account_balance_wallet_rounded,
                            color: AppTheme.priorityGreen,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildMetricCard(
                            title: 'CREDIBILITY',
                            value: averageRating.toStringAsFixed(1),
                            subtitle: 'AI System Rating',
                            icon: Icons.stars_rounded,
                            color: AppTheme.priorityYellow,
                            isStars: true,
                            rating: averageRating.round(),
                          ),
                        ),
                      ],
                    ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.1, end: 0),

                    const SizedBox(height: 24),

                    // Resolution History List
                    Text(
                      'VERIFIED WORK HISTORY',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w900, color: AppTheme.textLight, fontSize: 11, letterSpacing: 1.5),
                    ),
                    const SizedBox(height: 12),

                    if (resolvedIssues.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.assignment_turned_in_outlined, size: 40, color: AppTheme.textLight),
                            SizedBox(height: 12),
                            Text(
                              'No resolved tasks found.\nSelect an issue on the map to start repairing.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppTheme.textLight, height: 1.4),
                            ),
                          ],
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: resolvedIssues.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final issue = resolvedIssues[index];
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: AppTheme.softShadow,
                            ),
                            child: Row(
                              children: [
                                Text(issue.emoji, style: const TextStyle(fontSize: 28)),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(issue.title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                                      const SizedBox(height: 4),
                                      Text(
                                        issue.resolutionNotes ?? 'Work approved by AI auditor.',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: AppTheme.textLight, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '+₹${issue.payoutAmount?.toStringAsFixed(0) ?? '0'}',
                                      style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.priorityGreen, fontSize: 16),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: List.generate(
                                        5,
                                        (starIndex) => Icon(
                                          Icons.star_rounded,
                                          size: 12,
                                          color: starIndex < (issue.workRating ?? 0) 
                                              ? AppTheme.priorityYellow 
                                              : Colors.grey.shade300,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ).animate().fadeIn(delay: 300.ms),

                    if (user?.role == 'admin') ...[
                      const SizedBox(height: 32),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.textDark,
                          minimumSize: const Size.fromHeight(60),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        icon: const Icon(Icons.admin_panel_settings_rounded, color: AppTheme.priorityYellow),
                        label: const Text('MAYOR\'S OFFICE (HR)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminScreen()));
                        },
                      ).animate().fadeIn(delay: 400.ms),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    bool isStars = false,
    int rating = 5,
  }) {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w900, color: AppTheme.textLight, letterSpacing: 1)),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w900, color: AppTheme.textDark)),
          const SizedBox(height: 2),
          if (isStars)
            Row(
              children: List.generate(
                5,
                (index) => Icon(
                  Icons.star_rounded,
                  size: 14,
                  color: index < rating ? AppTheme.priorityYellow : Colors.grey.shade300,
                ),
              ),
            )
          else
            Text(subtitle, style: const TextStyle(color: AppTheme.textLight, fontSize: 11, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}