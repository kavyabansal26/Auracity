import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../services/database_service.dart';
import '../../models/issue_model.dart';
import '../../theme.dart';

class ActivityFeedScreen extends StatelessWidget {
  const ActivityFeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = context.read<DatabaseService>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text('Live City Feed', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textDark,
      ),
      body: StreamBuilder<List<Issue>>(
        stream: db.getLiveIssues(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.primaryBlue));
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No recent activity in the city.'));
          }

          // Sort issues to show the newest activity at the top
          final allIssues = snapshot.data!;
          final recentActivity = allIssues.reversed.toList();

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: recentActivity.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final issue = recentActivity[index];
              return _buildFeedCard(issue);
            },
          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0);
        },
      ),
    );
  }

  Widget _buildFeedCard(Issue issue) {
    final isResolved = issue.status == 'resolved';
    final isTrending = issue.upvotes > 5 && !isResolved;

    String actionText = 'reported a new issue';
    Color badgeColor = AppTheme.primaryBlue;
    IconData actionIcon = Icons.campaign_rounded;

    if (isResolved) {
      actionText = 'was successfully resolved!';
      badgeColor = AppTheme.priorityGreen;
      actionIcon = Icons.check_circle_rounded;
    } else if (isTrending) {
      actionText = 'is trending in the community!';
      badgeColor = AppTheme.priorityYellow;
      actionIcon = Icons.local_fire_department_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(actionIcon, color: badgeColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.backgroundLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        issue.department.toUpperCase(), 
                        style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w900, color: AppTheme.textLight, letterSpacing: 1)
                      ),
                    ),
                    const Text(
                      'Just now', 
                      style: TextStyle(fontSize: 11, color: AppTheme.textLight, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                RichText(
                  text: TextSpan(
                    style: const TextStyle(color: AppTheme.textDark, fontSize: 14, height: 1.4),
                    children: [
                      TextSpan(text: '${issue.emoji} ', style: const TextStyle(fontSize: 18)),
                      TextSpan(text: issue.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                      TextSpan(text: ' $actionText'),
                    ],
                  ),
                ),
                if (isResolved) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.priorityGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.priorityGreen.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.verified_rounded, size: 14, color: AppTheme.priorityGreen),
                        const SizedBox(width: 6),
                        Text('CITY HR VERIFIED', style: GoogleFonts.inter(color: AppTheme.priorityGreen, fontWeight: FontWeight.w900, fontSize: 9, letterSpacing: 1)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}