import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../services/firestore_service.dart';
import '../../services/ai_service.dart';
import '../../models/issue_model.dart';
import '../../theme.dart';

class ReportIssueScreen extends StatefulWidget {
  final double latitude;
  final double longitude;

  const ReportIssueScreen({super.key, required this.latitude, required this.longitude});

  @override
  State<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
  final _descriptionController = TextEditingController();
  XFile? _image;
  bool _isPredicting = false;
  Map<String, String>? _aiAnalysis;

  Future<void> _takePhoto() async {
    final ImagePicker picker = ImagePicker();
    final XFile? photo = await picker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      setState(() {
        _image = photo;
      });
      _analyzeImage();
    }
  }

  Future<void> _analyzeImage() async {
    if (_descriptionController.text.isEmpty && _image == null) return;

    setState(() => _isPredicting = true);
    final analysis = await AiService.analyzeIssue(_descriptionController.text, _image);
    setState(() {
      _aiAnalysis = analysis;
      _isPredicting = false;
    });
  }

  Future<void> _submitIssue() async {
    if (_aiAnalysis == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("AI Analysis pending...")));
      return;
    }

    // Usually you upload _image to Firebase storage here and get URL.
    // For MVP, we will use a placeholder or local file if we mock it.
    
    final issue = Issue(
      id: const Uuid().v4(),
      title: 'Reported Issue (\${_aiAnalysis!["department"]})',
      description: _descriptionController.text,
      latitude: widget.latitude,
      longitude: widget.longitude,
      imageUrl: 'placeholder_url', // TODO: Upload to Firebase Storage
      priority: _aiAnalysis!["priority"] ?? 'minor',
      status: 'open',
      upvotes: 1,
      reporterId: 'user_123', // Hardcoded user for prototype
      createdAt: DateTime.now(),
      department: _aiAnalysis!["department"] ?? 'General',
      fakeProbability: _aiAnalysis!["fakeProbability"] ?? 'Unknown',
    );

    await context.read<FirestoreService>().addIssue(issue);
    if (mounted) {
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Issue reported & processed by AI!")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report Issue')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: _takePhoto,
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  image: _image != null ? DecorationImage(image: FileImage(File(_image!.path)), fit: BoxFit.cover) : null,
                ),
                child: _image == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.camera_alt, size: 48, color: Colors.white54),
                          SizedBox(height: 8),
                          Text("Tap to take a photo of the issue", style: TextStyle(color: Colors.white54))
                        ],
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _descriptionController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Describe the issue...',
              ),
              onChanged: (_) {
                // Throttle this in production
                if (_image == null) _analyzeImage();
              },
            ),
            const SizedBox(height: 24),
            
            if (_isPredicting)
              const Center(child: CircularProgressIndicator(color: AppTheme.accentNeon)),
              
            if (_aiAnalysis != null && !_isPredicting)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('AI Analysis (Preview)', style: Theme.of(context).textTheme.titleLarge),
                      const Divider(color: Colors.white24),
                      Text('Priority: \${_aiAnalysis!["priority"]?.toUpperCase()}'),
                      Text('Assigned Dept: \${_aiAnalysis!["department"]}'),
                      Text('Fake Probability: \${_aiAnalysis!["fakeProbability"]}'),
                      Text('Tags: \${_aiAnalysis!["clusterTags"]}'),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _submitIssue,
              child: const Text('SUBMIT REPORT'),
            )
          ],
        ),
      ),
    );
  }
}
