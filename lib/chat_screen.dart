import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart'; // ADDED
import '../../services/location_service.dart';
import '../../services/database_service.dart'; // ADDED

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;
  bool _isInitializing = true;
  late GenerativeModel _model;
  ChatSession? _chatSession;

  final String _apiKey = "AQ.Ab8RN6LdLEbSQLpThgcF7MQx22F4KkO978USFK5p8ZwBp1pjaA";

  @override
  void initState() {
    super.initState();
    _initializeGemini();
  }

  Future<void> _initializeGemini() async {
    String locationContext = "User location is currently unavailable.";
    String databaseContext = "Live city data is currently unavailable.";

    // 1. Fetch GPS Data
    try {
      final position = await LocationService.getCurrentLocation();
      final address = await LocationService.getAddressFromLatLng(position.latitude, position.longitude);
      locationContext = "The user is currently located at: $address (Lat: ${position.latitude}, Lng: ${position.longitude}). "
                        "Use this location to provide hyper-local advice and reference nearby landmarks.";
    } catch (e) {
      debugPrint("Could not fetch location for AuraBot: $e");
    }

    // 2. Fetch Live Database Data
    try {
      final db = context.read<DatabaseService>();
      final issues = await db.getOpenIssuesForAI();
      
      if (issues.isNotEmpty) {
        databaseContext = "LIVE OPEN ISSUES IN THE CITY:\n";
        for (var issue in issues) {
          databaseContext += "- [${issue.department.toUpperCase()}] ${issue.title} (Priority: ${issue.priority}, Location: ${issue.latitude}, ${issue.longitude})\n";
        }
      } else {
        databaseContext = "There are currently 0 open issues in the city. Everything is running smoothly!";
      }
    } catch (e) {
      debugPrint("Could not fetch DB context for AuraBot: $e");
    }

    // 3. Boot up the AI with full awareness
    _model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: _apiKey,
      systemInstruction: Content.system(
        "You are AuraBot, an advanced AI urban intelligence assistant for this smart city app. "
        "Your job is to help citizens report infrastructure issues, explain local civic updates, "
        "and provide polite, insightful, and constructive answers about neighborhood complaints, "
        "traffic, sustainability, and community rules. Keep your tone futuristic, helpful, and energetic.\n\n"
        "--- CRITICAL SYSTEM CONTEXT ---\n"
        "$locationContext\n\n"
        "$databaseContext\n"
        "If a user asks about active issues or problems in the city, reference the LIVE OPEN ISSUES above."
      ),
    );
    
    _chatSession = _model.startChat();
    
    if (mounted) {
      setState(() {
        _isInitializing = false;
      });
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();
    setState(() {
      _messages.add({'text': text, 'isUser': true});
      _isLoading = true;
    });

    try {
      final response = await _chatSession?.sendMessage(Content.text(text));
      
      setState(() {
        _messages.add({
          'text': response?.text ?? "I couldn't generate a response. Please try again.",
          'isUser': false
        });
      });
    } catch (e) {
      setState(() {
        _messages.add({
          'text': "Error connecting to AuraBot: $e",
          'isUser': false
        });
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161626),
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Colors.cyan.withValues(alpha: 0.5), blurRadius: 10, spreadRadius: 1)
                ],
              ),
              child: const Icon(Icons.psychology, color: Colors.cyanAccent),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("AuraBot", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                Text("Urban Intelligence AI", style: TextStyle(color: Colors.cyanAccent, fontSize: 12, letterSpacing: 0.5)),
              ],
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isInitializing 
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(color: Colors.cyanAccent),
                const SizedBox(height: 16),
                Text("Syncing to City Database...", style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontWeight: FontWeight.bold)),
              ],
            ),
          )
        : Column(
            children: [
              Expanded(
                child: _messages.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.blur_on, size: 80, color: Colors.cyan.withValues(alpha: 0.3)),
                            const SizedBox(height: 16),
                            const Text("Systems Operational", style: TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.w500)),
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 40),
                              child: Text("I am synced to the live city grid. Ask me about active infrastructure issues or local updates!", textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 14)),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final message = _messages[index];
                          final isUser = message['isUser'] as bool;
                          return Align(
                            alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: isUser ? const Color(0xFF311B92) : const Color(0xFF1E1E30),
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft: Radius.circular(isUser ? 16 : 0),
                                  bottomRight: Radius.circular(isUser ? 0 : 16),
                                ),
                                border: isUser ? null : Border.all(color: Colors.white.withValues(alpha: 0.05)),
                              ),
                              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
                              child: MarkdownBody(
                                data: message['text'],
                                styleSheet: MarkdownStyleSheet(
                                  p: const TextStyle(color: Colors.white, fontSize: 15, height: 1.4),
                                  strong: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                  listBullet: const TextStyle(color: Colors.cyanAccent),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (_isLoading)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Row(
                    children: [
                      const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyanAccent)),
                      const SizedBox(width: 12),
                      Text("AuraBot is analyzing data...", style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13)),
                    ],
                  ),
                ),
              Container(
                padding: const EdgeInsets.all(16),
                color: const Color(0xFF161626),
                child: SafeArea(
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: "Query AuraBot system...",
                            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                            filled: true,
                            fillColor: const Color(0xFF0F0F1A),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: _sendMessage,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Colors.cyan, Colors.deepPurpleAccent])),
                          child: const Icon(Icons.send_rounded, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
    );
  }
}