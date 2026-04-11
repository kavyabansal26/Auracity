import 'package:flutter/material.dart';
import '../../theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Good Samaritan Leaderboard', style: TextStyle(color: AppTheme.accentNeon, fontSize: 18)),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 40,
                    backgroundColor: AppTheme.accentNeon,
                    child: Icon(Icons.person, size: 40, color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  const Text('Alex Citizen', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.minorIssueColor),
                    ),
                    child: const Text('⭐ 1,450 Points', style: TextStyle(color: AppTheme.minorIssueColor, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Badge('First Reporter', Icons.campaign, Colors.orange),
                      const SizedBox(width: 8),
                      _Badge('Road Saver', Icons.add_road, Colors.grey),
                      const SizedBox(width: 8),
                      _Badge('Top 10%', Icons.emoji_events, Colors.yellow),
                    ],
                  )
                ],
              ),
            ),
            const Divider(color: Colors.white12),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: Text('City Leaderboard', style: TextStyle(fontSize: 18, color: Colors.white70)),
            ),
            Expanded(
              child: ListView(
                children: [
                  _LeaderboardItem('1', 'Sarah K.', '2,890', true),
                  _LeaderboardItem('2', 'Marcus T.', '2,100', false),
                  _LeaderboardItem('3', 'Jane D.', '1,950', false),
                  _LeaderboardItem('14', 'Alex Citizen', '1,450', false, isMe: true),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _Badge(String title, IconData icon, Color color) {
    return Column(
      children: [
        CircleAvatar(backgroundColor: color.withOpacity(0.2), child: Icon(icon, color: color)),
        const SizedBox(height: 4),
        Text(title, style: const TextStyle(fontSize: 10, color: Colors.white54)),
      ],
    );
  }

  Widget _LeaderboardItem(String rank, String name, String points, bool isTop, {bool isMe = false}) {
    return ListTile(
      tileColor: isMe ? AppTheme.surfaceColor : Colors.transparent,
      leading: CircleAvatar(
        backgroundColor: isTop ? AppTheme.minorIssueColor : Colors.white12,
        child: Text(rank, style: TextStyle(color: isTop ? Colors.black : Colors.white)),
      ),
      title: Text(name, style: TextStyle(fontWeight: isMe ? FontWeight.bold : FontWeight.normal)),
      trailing: Text('⭐ \$points', style: TextStyle(color: isMe ? AppTheme.accentNeon : Colors.white70)),
    );
  }
}
