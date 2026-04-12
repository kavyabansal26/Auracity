import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/firestore_service.dart';
import '../../models/issue_model.dart';
import '../../theme.dart';
import '../../services/local_image_service.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _aiPrioritized = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text('Admin Center', style: GoogleFonts.outfit(fontWeight: FontWeight.w900)),
        bottom: TabBar(
          controller: _tabController,
          indicatorWeight: 4,
          labelColor: AppTheme.primaryBlue,
          unselectedLabelColor: AppTheme.textLight,
          indicatorColor: AppTheme.primaryBlue,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Assigned'),
            Tab(text: 'Complete'),
          ],
        ),
      ),
      body: StreamBuilder<List<Issue>>(
        stream: context.read<FirestoreService>().getLiveIssues(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.dashboard_customize_outlined, size: 64, color: AppTheme.textLight.withOpacity(0.2)),
                  const SizedBox(height: 16),
                  const Text('No issues reported yet', style: TextStyle(color: AppTheme.textLight)),
                ],
              ),
            );
          }

          List<Issue> allIssues = snapshot.data!;
          List<Issue> pendingIssues = allIssues.where((i) => i.status == 'open').toList();
          List<Issue> dispatchedIssues = allIssues.where((i) => i.status == 'in_progress').toList();
          List<Issue> resolvedIssues = allIssues.where((i) => i.status == 'resolved').toList();

          return Column(
            children: [
              // Top Stats area
              Container(
                padding: const EdgeInsets.all(24),
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: AppTheme.softShadow,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatColumn('Pending', pendingIssues.length.toString(), AppTheme.priorityRed),
                    _StatColumn('Active', dispatchedIssues.length.toString(), AppTheme.priorityYellow),
                    _StatColumn('Fixed', resolvedIssues.length.toString(), AppTheme.priorityGreen),
                  ],
                ),
              ).animate().fadeIn().slideY(begin: -0.2, end: 0),
              
              // AI Prioritize Button
              AnimatedBuilder(
                animation: _tabController,
                builder: (context, child) {
                  if (_tabController.index == 0 && pendingIssues.isNotEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: GestureDetector(
                        onTap: () => setState(() => _aiPrioritized = !_aiPrioritized),
                        child: AnimatedContainer(
                          duration: 300.ms,
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                          decoration: BoxDecoration(
                            gradient: _aiPrioritized 
                              ? LinearGradient(colors: [AppTheme.primaryBlue, AppTheme.accentCyan])
                              : null,
                            color: _aiPrioritized ? null : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: AppTheme.softShadow,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.auto_awesome, color: _aiPrioritized ? Colors.white : AppTheme.primaryBlue, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                _aiPrioritized ? 'AI Sorting Active' : 'Sort by Priority (AI)',
                                style: TextStyle(color: _aiPrioritized ? Colors.white : AppTheme.primaryBlue, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ).animate().fadeIn(delay: 200.ms);
                  }
                  return const SizedBox.shrink();
                },
              ),

              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildDetailedIssueList(pendingIssues, isPendingView: true),
                    _buildDetailedIssueList(dispatchedIssues),
                    _buildDetailedIssueList(resolvedIssues),
                  ],
                ),
              )
            ],
          );
        },
      ),
    );
  }

  Widget _buildDetailedIssueList(List<Issue> issues, {bool isPendingView = false}) {
    if (issues.isEmpty) {
      return Center(child: Text('Category empty', style: TextStyle(color: AppTheme.textLight.withOpacity(0.5))));
    }

    if (isPendingView && _aiPrioritized) {
      issues.sort((a, b) {
        int weight(String p) {
          final lp = p.toLowerCase();
          if (lp.contains('critical') || lp.contains('emergency')) return 4;
          if (lp.contains('high') || lp.contains('major')) return 3;
          if (lp.contains('medium')) return 2;
          return 1;
        }
        return weight(b.priority).compareTo(weight(a.priority));
      });
    } else {
      issues.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 32),
      itemCount: issues.length,
      itemBuilder: (context, index) {
        final issue = issues[index];
        Color statusColor = issue.status == 'resolved' ? AppTheme.priorityGreen : AppTheme.priorityYellow;
        if (issue.status == 'open') statusColor = AppTheme.priorityRed;
        
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: AppTheme.softShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            shape: const RoundedRectangleBorder(side: BorderSide.none),
            collapsedShape: const RoundedRectangleBorder(side: BorderSide.none),
            leading: Text(issue.emoji, style: const TextStyle(fontSize: 32)),
            title: Text(issue.title, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(issue.department.toUpperCase(), style: TextStyle(color: AppTheme.primaryBlue, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(issue.status == 'open' ? 'PENDING' : issue.status.replaceAll('_',' ').toUpperCase(), style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10)),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(),
                    const SizedBox(height: 8),
                    Text('CITIZEN REPORT', style: TextStyle(color: AppTheme.textLight, fontSize: 10, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(issue.description, style: const TextStyle(height: 1.5)),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.backgroundLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          _buildAnalysisRow('Priority Level', issue.priority.toUpperCase()),
                          const SizedBox(height: 8),
                          _buildAnalysisRow('Smart ETA', issue.estimatedTime ?? 'Awaiting Data'),
                        ],
                      ),
                    ),
                    if (issue.status == 'open') ...[
                      const SizedBox(height: 24),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryBlue,
                          minimumSize: const Size.fromHeight(54),
                        ),
                        onPressed: () => _showDispatchDialog(context, issue),
                        child: const Text('DISPATCH RESOLVER'),
                      ),
                    ],
                    if (issue.status == 'in_progress') ...[
                      const SizedBox(height: 16),
                      Center(child: Text('Assigned to: ${issue.resolverId}', style: const TextStyle(color: AppTheme.priorityYellow, fontWeight: FontWeight.bold, fontSize: 12))),
                    ]
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: (index * 50).ms).slideX(begin: 0.1, end: 0);
      },
    );
  }

  Widget _StatColumn(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: color)),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textLight)),
      ],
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

  void _showDispatchDialog(BuildContext context, Issue issue) {
    String rId = 'roads_resolver';
    if (issue.department.toLowerCase().contains('water')) rId = 'water_resolver';
    if (issue.department.toLowerCase().contains('garbage') || issue.department.toLowerCase().contains('waste')) rId = 'garbage_resolver';
    if (issue.department.toLowerCase().contains('power')) rId = 'power_resolver';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
          title: Text('Assign Department', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppTheme.primaryBlue.withOpacity(0.05), borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    const Icon(Icons.auto_awesome, color: AppTheme.primaryBlue, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text('AI suggests: ${issue.department}', style: const TextStyle(color: AppTheme.primaryBlue, fontWeight: FontWeight.bold, fontSize: 12))),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                tileColor: AppTheme.backgroundLight,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                leading: const CircleAvatar(backgroundColor: AppTheme.primaryBlue, child: Icon(Icons.engineering, color: Colors.white)),
                title: Text(rId.toUpperCase().replaceAll('_', ' '), style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Department Lead Available'),
                trailing: const Icon(Icons.check_circle, color: AppTheme.priorityGreen),
              )
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context), 
              child: const Text('CANCEL', style: TextStyle(color: AppTheme.textLight))
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryBlue),
              onPressed: () {
                context.read<FirestoreService>().dispatchIssue(issue, '${rId}_001');
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppTheme.primaryBlue,
                  content: Text('Dispatched to $rId team!'),
                ));
              },
              child: const Text('CONFIRM ASSIGNMENT'),
            )
          ],
        );
      }
    );
  }
}
