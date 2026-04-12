import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/firestore_service.dart';
import '../../models/user_model.dart';
import '../../theme.dart';
import '../../services/auth_service.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  bool _showResolvers = false;

  @override
  Widget build(BuildContext context) {
    final db = context.watch<FirestoreService>();
    final auth = context.watch<AuthService>();
    final isAdmin = auth.isAdmin;
    final isResolver = auth.isResolver;

    bool displayResolvers = _showResolvers;
    if (!isAdmin) {
      displayResolvers = isResolver;
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                children: [
                  const Icon(Icons.stars_rounded, size: 60, color: Color(0xFFFFD700))
                    .animate().scale(duration: 500.ms, curve: Curves.easeOutBack),
                  const SizedBox(height: 16),
                  Text(displayResolvers ? 'Honor Roll' : 'Leaderboard', 
                    style: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.w900)
                  ),
                  const SizedBox(height: 8),
                  Text('Celebrating the heroes of AuraCity', 
                    style: TextStyle(color: AppTheme.textLight, fontWeight: FontWeight.bold)
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: 32),
                    // Toggle TabBar
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: AppTheme.softShadow),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _showResolvers = false),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: !_showResolvers ? AppTheme.primaryBlue : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(child: Text('Citizens', style: TextStyle(color: !_showResolvers ? Colors.white : AppTheme.textLight, fontWeight: FontWeight.bold))),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _showResolvers = true),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: _showResolvers ? AppTheme.primaryBlue : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(child: Text('Resolvers', style: TextStyle(color: _showResolvers ? Colors.white : AppTheme.textLight, fontWeight: FontWeight.bold))),
                              ),
                            ),
                          )
                        ],
                      ),
                    )
                  ]
                ],
              ),
            ),
          ),
          StreamBuilder<List<UserModel>>(
            stream: displayResolvers ? db.getTopResolvers() : db.getTopUsers(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SliverFillRemaining(child: Center(child: CircularProgressIndicator()));
              }
              final users = snapshot.data ?? [];
              if (users.isEmpty) {
                return const SliverFillRemaining(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 48.0),
                      child: Text('No entries yet. Be the first to contribute!', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.textLight, fontWeight: FontWeight.bold))
                    )
                  )
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final user = users[index];
                      final isTop3 = index < 3;
                      Color rankColor;
                      IconData? rankIcon;
                      
                      if (index == 0) {
                        rankColor = const Color(0xFFFFD700);
                        rankIcon = Icons.workspace_premium;
                      } else if (index == 1) {
                        rankColor = const Color(0xFFC0C0C0);
                        rankIcon = Icons.military_tech;
                      } else if (index == 2) {
                        rankColor = const Color(0xFFCD7F32);
                        rankIcon = Icons.military_tech;
                      } else {
                        rankColor = AppTheme.textLight.withOpacity(0.5);
                        rankIcon = null;
                      }

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: isTop3 ? [BoxShadow(color: rankColor.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 5))] : AppTheme.softShadow,
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: rankColor.withOpacity(0.1),
                              shape: BoxShape.circle
                            ),
                            child: Center(
                              child: rankIcon != null 
                                ? Icon(rankIcon, color: rankColor, size: 24)
                                : Text('${index + 1}', style: TextStyle(color: rankColor, fontWeight: FontWeight.w900, fontSize: 18))
                            ),
                          ),
                          title: Text(user.name, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16)),
                          subtitle: Text(displayResolvers ? 'Master Resolver' : 'Active Citizen', style: TextStyle(color: AppTheme.textLight, fontSize: 12, fontWeight: FontWeight.w600)),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('${user.points}', style: GoogleFonts.outfit(color: AppTheme.primaryBlue, fontWeight: FontWeight.w900, fontSize: 18)),
                              const Text('POINTS', style: TextStyle(color: AppTheme.textLight, fontWeight: FontWeight.w900, fontSize: 8, letterSpacing: 1)),
                            ],
                          ),
                        ),
                      ).animate().fadeIn(delay: (index * 50).ms).slideX(begin: 0.1, end: 0, duration: 400.ms, curve: Curves.easeOutCubic);
                    },
                    childCount: users.length,
                  ),
                ),
              );
            },
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
        ],
      ),
    );
  }
}
