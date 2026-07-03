import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../services/ai_service.dart';
import '../../services/database_service.dart';
import '../../models/issue_model.dart';
import '../../theme.dart';

class ResolveIssueScreen extends StatefulWidget {
  final Issue issue;

  const ResolveIssueScreen({super.key, required this.issue});

  @override
  State<ResolveIssueScreen> createState() => _ResolveIssueScreenState();
}

class _ResolveIssueScreenState extends State<ResolveIssueScreen> {
  final TextEditingController _notesController = TextEditingController();
  XFile? _proofImage;
  bool _isVerifying = false;
  String? _errorMessage;
  Map<String, dynamic>? _auditResult;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickProofImage(ImageSource source) async {
    try {
      final XFile? photo = await _picker.pickImage(source: source, imageQuality: 50, maxWidth: 800, maxHeight: 800);
      if (photo != null && mounted) {
        setState(() {
          _proofImage = photo;
          _auditResult = null;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _errorMessage = "Failed to pick image: $e");
    }
  }

  Future<void> _runAIAuditor() async {
    if (_proofImage == null) return;

    setState(() {
      _isVerifying = true;
      _auditResult = null;
      _errorMessage = null;
    });

    try {
      final proofBytes = await _proofImage!.readAsBytes();
      
      // Sending Original Title, Desc, Original Image, and the New Proof Image to Groq!
      final result = await AiService.verifyResolution(
        widget.issue.title,
        widget.issue.description,
        widget.issue.imageUrl,
        proofBytes,
      );

      setState(() {
        _auditResult = result;
        _isVerifying = false;
      });

    } catch (e) {
      setState(() {
        _errorMessage = "AI Auditor Failed: $e";
        _isVerifying = false;
      });
    }
  }

  Future<void> _finalizeResolution() async {
    if (_auditResult == null || _auditResult!['isResolved'] == false) return;
    
    setState(() => _isVerifying = true);

    try {
      // 1. Upload the proof image to Supabase
      final String proofUrl = await context.read<DatabaseService>().uploadImage(_proofImage!);
      
      // 2. Update the issue in Supabase with the AI's payout and rating
      await context.read<DatabaseService>().finalizeResolutionBatch(
        [widget.issue], 
        proofUrl, 
        _notesController.text.isNotEmpty ? _notesController.text : _auditResult!['feedback'], 
        _auditResult!['payoutReward']?.toDouble() ?? 0.0, 
        _auditResult!['workRating'] ?? 3,
      );

      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.priorityGreen,
            content: Text("Verified! ₹${_auditResult!['payoutReward']} sent to your account.", style: const TextStyle(fontWeight: FontWeight.bold)),
          )
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = "Database Sync Failed: $e";
        _isVerifying = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isApproved = _auditResult != null && _auditResult!['isResolved'] == true;
    bool isRejected = _auditResult != null && _auditResult!['isResolved'] == false;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text('Resolve Issue', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Original Issue Context
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: AppTheme.softShadow),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("ORIGINAL REPORT", style: GoogleFonts.inter(color: AppTheme.textLight, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 1)),
                  const SizedBox(height: 8),
                  Text(widget.issue.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textDark)),
                  const SizedBox(height: 4),
                  Text(widget.issue.description, style: const TextStyle(color: AppTheme.textLight, fontSize: 14)),
                ],
              ),
            ),
            
            const SizedBox(height: 24),

            // Proof Image Upload
            GestureDetector(
              onTap: _isVerifying ? null : () => _pickProofImage(ImageSource.camera),
              child: Container(
                height: 220,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppTheme.softShadow,
                  image: _proofImage != null ? DecorationImage(
                    image: kIsWeb ? NetworkImage(_proofImage!.path) : FileImage(File(_proofImage!.path)) as ImageProvider, 
                    fit: BoxFit.cover
                  ) : null,
                ),
                child: _proofImage == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(color: AppTheme.priorityGreen.withValues(alpha: 0.1), shape: BoxShape.circle),
                            child: const Icon(Icons.verified_user_rounded, size: 32, color: AppTheme.priorityGreen),
                          ),
                          const SizedBox(height: 12),
                          const Text("UPLOAD PROOF OF FIX", style: TextStyle(color: AppTheme.priorityGreen, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1))
                        ],
                      )
                    : Align(
                        alignment: Alignment.bottomRight,
                        child: Container(margin: const EdgeInsets.all(12), padding: const EdgeInsets.all(8), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.refresh, size: 20, color: AppTheme.textDark)),
                      ),
              ),
            ),

            const SizedBox(height: 24),

            // Analysis Loading State
            if (_isVerifying)
              Center(
                child: Column(
                  children: [
                    const CircularProgressIndicator(color: AppTheme.primaryBlue),
                    const SizedBox(height: 16),
                    Text("AI Auditor cross-referencing photos...", style: TextStyle(color: AppTheme.primaryBlue, fontWeight: FontWeight.bold)),
                  ],
                ),
              ).animate().fadeIn(),

            // Error State
            if (_errorMessage != null)
              Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16)), child: Text(_errorMessage!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),

            // Audit Result Card
            if (_auditResult != null && !_isVerifying)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isApproved ? AppTheme.priorityGreen.withValues(alpha: 0.05) : AppTheme.priorityRed.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: isApproved ? AppTheme.priorityGreen : AppTheme.priorityRed, width: 2),
                ),
                child: Column(
                  children: [
                    Icon(isApproved ? Icons.check_circle_rounded : Icons.cancel_rounded, size: 48, color: isApproved ? AppTheme.priorityGreen : AppTheme.priorityRed),
                    const SizedBox(height: 12),
                    Text(isApproved ? "WORK APPROVED" : "WORK REJECTED", style: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 18, color: isApproved ? AppTheme.priorityGreen : AppTheme.priorityRed, letterSpacing: 1)),
                    const SizedBox(height: 16),
                    Text(_auditResult!['feedback'], textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textDark, height: 1.4)),
                    const Divider(height: 32),
                    if (isApproved) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Treasury Payout:", style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textLight)),
                          Text("₹${_auditResult!['payoutReward']}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: AppTheme.priorityGreen)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Work Rating:", style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textLight)),
                          Row(
                            children: List.generate(5, (index) => Icon(Icons.star_rounded, color: index < _auditResult!['workRating'] ? AppTheme.priorityYellow : Colors.grey.shade300, size: 20)),
                          )
                        ],
                      ),
                    ]
                  ],
                ),
              ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),

            const SizedBox(height: 40),

            // Action Buttons
            SizedBox(
              height: 60,
              child: ElevatedButton(
                onPressed: _proofImage == null || _isVerifying 
                    ? null 
                    : (_auditResult == null || isRejected ? _runAIAuditor : _finalizeResolution),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isApproved ? AppTheme.priorityGreen : AppTheme.primaryBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                child: Text(
                  isApproved ? 'CLAIM PAYOUT & CLOSE' : 'RUN AI AUDIT',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}