import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/issue_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../theme.dart';
import '../../services/local_image_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final db = context.read<FirestoreService>();
    final userId = authService.currentUserId;

    if (userId == null) {
      return const Scaffold(body: Center(child: Text("Access Denied")));
    }

    return StreamBuilder<UserModel?>(
      stream: db.getUserProfile(userId),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        
        final user = userSnapshot.data;
        if (user == null) {
          return const Scaffold(body: Center(child: Text("Portal unreachable")));
        }

        return Scaffold(
          backgroundColor: AppTheme.backgroundLight,
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                backgroundColor: AppTheme.primaryBlue,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.logout, color: Colors.white),
                    onPressed: () => context.read<AuthService>().signOut(),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [AppTheme.primaryBlue, AppTheme.primaryBlue.withOpacity(0.8)],
                      )
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 60),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: CircleAvatar(
                            radius: 50,
                            backgroundColor: AppTheme.backgroundLight,
                            child: Icon(
                              user.role == 'admin' ? Icons.admin_panel_settings : Icons.person_rounded, 
                              size: 50, 
                              color: AppTheme.primaryBlue
                            ),
                          ),
                        ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
                        const SizedBox(height: 16),
                        Text(
                          user.name,
                          style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white),
                        ),
                        Text(
                          user.role == 'admin' ? 'CITY ADMINISTRATION' : 'ELITE CITIZEN',
                          style: GoogleFonts.inter(color: Colors.white.withOpacity(0.8), fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 2),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20)
                          ),
                          child: Text('${user.points} CONTRIBUTOR POINTS', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10)),
                        )
                      ],
                    ),
                  ),
                ),
              ),
              
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Badges & Honors', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
                          const Icon(Icons.arrow_forward_ios, size: 14, color: AppTheme.textLight),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: user.badges.map((b) => Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: AppTheme.softShadow,
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.verified, color: AppTheme.primaryBlue, size: 16),
                                const SizedBox(width: 6),
                                Text(b, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              ],
                            ),
                          )).toList(),
                        ),
                      ),
                      const SizedBox(height: 40),
                      Text('Recent Activity', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
                    ],
                  ),
                ),
              ),

              StreamBuilder<List<Issue>>(
                stream: authService.isResolver 
                  ? db.getLiveIssues() 
                  : db.getIssuesByUser(userId),
                builder: (context, issueSnapshot) {
                  if (issueSnapshot.connectionState == ConnectionState.waiting) {
                    return const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()));
                  }
                  
                  List<Issue> issues = issueSnapshot.data ?? [];
                  if (authService.isResolver) {
                    issues = issues.where((i) => i.resolverId == userId && i.status == 'resolved').toList();
                  }

                  if (issues.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(Icons.history_rounded, size: 48, color: AppTheme.textLight.withOpacity(0.2)),
                              const SizedBox(height: 12),
                              Text("No activity found yet", style: TextStyle(color: AppTheme.textLight, fontWeight: FontWeight.bold)),
                            ],
                          )
                        ),
                      )
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final issue = issues[index];
                          Color statusColor = issue.status == 'resolved' ? AppTheme.priorityGreen : AppTheme.priorityYellow;
                          
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: AppTheme.softShadow,
                            ),
                            child: ExpansionTile(
                              leading: Text(issue.emoji, style: const TextStyle(fontSize: 28)),
                              title: Text(issue.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              subtitle: Text(issue.status.toUpperCase(), style: TextStyle(color: statusColor, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1)),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('REPORT DETAILS', style: TextStyle(color: AppTheme.textLight, fontSize: 10, fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 4),
                                      Text(issue.description, style: const TextStyle(fontSize: 13, height: 1.5)),
                                      const Divider(height: 32),
                                      _buildAnalysisRow('Report Time', 'Just now'),
                                      const SizedBox(height: 8),
                                      _buildAnalysisRow('Estimated Value', '${issue.points} pts'),
                                    ],
                                  ),
                                )
                              ],
                            ),
                          ).animate().fadeIn(delay: (index * 50).ms).slideY(begin: 0.1, end: 0);
                        },
                        childCount: issues.length,
                      ),
                    ),
                  );
                },
              ),
              const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAnalysisRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textLight, fontSize: 12, fontWeight: FontWeight.bold)),
        Text(value, style: const TextStyle(color: AppTheme.textDark, fontWeight: FontWeight.bold, fontSize: 12)),
      ],
    );
  }
}
