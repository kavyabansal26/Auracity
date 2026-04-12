import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/firestore_service.dart';
import '../../models/issue_model.dart';
import '../../theme.dart';
import '../../services/auth_service.dart';
import '../../services/local_image_service.dart';

class ResolverDashboard extends StatefulWidget {
  const ResolverDashboard({super.key});

  @override
  State<ResolverDashboard> createState() => _ResolverDashboardState();
}

class _ResolverDashboardState extends State<ResolverDashboard> {
  final ImagePicker _picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    final userId = context.read<AuthService>().currentUserId;
    
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', height: 28),
            const SizedBox(width: 8),
            Text('Resolver HQ', style: GoogleFonts.outfit(fontWeight: FontWeight.w900)),
          ],
        ),
      ),
      body: StreamBuilder<List<Issue>>(
        stream: context.read<FirestoreService>().getLiveIssues(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          List<Issue> myTasks = snapshot.data!
              .where((i) => i.resolverId == userId && i.status == 'in_progress')
              .toList();

          if (myTasks.isEmpty) {
             return Center(
               child: Column(
                 mainAxisAlignment: MainAxisAlignment.center,
                 children: [
                   const Text('🎯', style: TextStyle(fontSize: 64)),
                   const SizedBox(height: 16),
                   Text('All clear!', style: Theme.of(context).textTheme.displayMedium),
                   const Text('No assigned tasks pending at the moment.', style: TextStyle(color: AppTheme.textLight)),
                 ],
               ),
             ).animate().fadeIn();
          }

          return ListView.builder(
            itemCount: myTasks.length,
            padding: const EdgeInsets.only(top: 8, bottom: 32),
            itemBuilder: (context, index) {
              final issue = myTasks[index];
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppTheme.softShadow,
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(issue.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                Text('ID: ${issue.id.substring(0, 8)}', style: const TextStyle(color: AppTheme.textLight, fontSize: 10, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                          Text(issue.emoji, style: const TextStyle(fontSize: 32)),
                        ],
                      ),
                      const Divider(height: 32),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 16, color: AppTheme.primaryBlue),
                          const SizedBox(width: 8),
                          Expanded(child: Text('GPS: ${issue.latitude.toStringAsFixed(4)}, ${issue.longitude.toStringAsFixed(4)}', style: const TextStyle(color: AppTheme.textLight, fontSize: 12))),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text('DESCRIPTION', style: TextStyle(color: AppTheme.primaryBlue, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 1)),
                      const SizedBox(height: 4),
                      Text(issue.description, style: const TextStyle(fontSize: 15, height: 1.4)),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () => _showResolveDialog(issue),
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('SUBMIT RESOLUTION'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.priorityGreen, 
                          minimumSize: const Size.fromHeight(54),
                        ),
                      )
                    ],
                  ),
                ),
              ).animate().fadeIn(delay: (index * 100).ms).slideX(begin: 0.1, end: 0);
            },
          );
        },
      ),
    );
  }

  void _showResolveDialog(Issue issue) {
    TextEditingController notesController = TextEditingController();
    String? localImagePath;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
              title: Text('Complete Task', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (localImagePath == null)
                      GestureDetector(
                        onTap: () async {
                          final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
                          if (photo != null) {
                            String path = await LocalImageService.saveImage('resolved_${issue.id}', await photo.readAsBytes());
                            setState(() => localImagePath = path);
                          }
                        },
                        child: Container(
                          width: double.infinity,
                          height: 120,
                          decoration: BoxDecoration(
                            color: AppTheme.backgroundLight,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppTheme.primaryBlue.withOpacity(0.1), width: 2),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.add_a_photo_outlined, color: AppTheme.primaryBlue, size: 32),
                              const SizedBox(height: 8),
                              Text('Capture Evidence', style: TextStyle(color: AppTheme.primaryBlue, fontWeight: FontWeight.bold, fontSize: 12)),
                            ],
                          ),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(color: AppTheme.priorityGreen.withOpacity(0.05), borderRadius: BorderRadius.circular(16)),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle, color: AppTheme.priorityGreen),
                            SizedBox(width: 8),
                            Text('Evidence Locked', style: TextStyle(color: AppTheme.priorityGreen, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: notesController,
                      decoration: const InputDecoration(
                        labelText: 'Resolution Summary',
                        alignLabelWithHint: true,
                      ),
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context), 
                  child: const Text('BACK', style: TextStyle(color: AppTheme.textLight))
                ),
                ElevatedButton(
                  onPressed: () {
                    if (localImagePath == null) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo evidence required')));
                      return;
                    }
                    context.read<FirestoreService>().finalizeResolution(issue, localImagePath!, notesController.text);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: AppTheme.priorityGreen,
                      content: const Text('Resolution Verified! Points Awarded.'),
                    ));
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.priorityGreen),
                  child: const Text('FINALIZE'),
                )
              ],
            );
          }
        );
      }
    );
  }
}

