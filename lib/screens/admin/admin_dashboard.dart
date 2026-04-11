import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/firestore_service.dart';
import '../../models/issue_model.dart';
import '../../theme.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard', style: TextStyle(color: AppTheme.accentNeon)),
        ),
        body: Column(
          children: [
            // Mock Heatmap / Stats area
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.accentNeon.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatColumn('Total\nOpen', '42', Colors.white),
                  _StatColumn('Critical\nPriority', '5', AppTheme.majorIssueColor),
                  _StatColumn('AI Detected\nFakes', '12', Colors.grey),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Priority Triage', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white70)),
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Issue>>(
                stream: context.read<FirestoreService>().getLiveIssues(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text('No issues reported!'));
                  }

                  // Sort by priority -> critical first, then major, then minor
                  List<Issue> issues = snapshot.data!;
                  issues.sort((a, b) {
                    int weight(String p) => p == 'critical' ? 3 : p == 'major' ? 2 : 1;
                    return weight(b.priority).compareTo(weight(a.priority));
                  });

                  return ListView.builder(
                    itemCount: issues.length,
                    itemBuilder: (context, index) {
                      final issue = issues[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: issue.priority == 'critical' || issue.priority == 'major' 
                                            ? AppTheme.majorIssueColor : AppTheme.minorIssueColor,
                            child: Icon(
                              issue.status == 'resolved' ? Icons.check : Icons.warning_amber_rounded,
                              color: Colors.white,
                            ),
                          ),
                          title: Text(issue.department),
                          subtitle: Text(
                            issue.description.length > 30 ? '\${issue.description.substring(0, 30)}...' : issue.description
                          ),
                          trailing: const Icon(Icons.chevron_right, color: Colors.white54),
                          onTap: () {
                            // Show assigning logic / resolving logic
                            _showAdminActions(context, issue);
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _StatColumn(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.white54)),
      ],
    );
  }

  void _showAdminActions(BuildContext context, Issue issue) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          title: const Text('Manage Issue'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Dept: \${issue.department}'),
              Text('Priority: \${issue.priority}'),
              Text('Fake Probability: \${issue.fakeProbability}'),
              const SizedBox(height: 16),
              const Text('Update Department:'),
              // Dropdowns could go here
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.resolvedColor),
              onPressed: () {
                context.read<FirestoreService>().resolveIssue(issue.id);
                Navigator.pop(context);
              },
              child: const Text('Mark Resolved'),
            )
          ],
        );
      },
    );
  }
}
