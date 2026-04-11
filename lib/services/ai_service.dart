import 'dart:io';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';

class AiService {
  static const String _apiKey = 'AIzaSyAUXeq0eQOcrJ72-L-vrYm3sKpGYumVHc0'; // Replace with a real API Key from Google AI Studio.

  static Future<Map<String, String>> analyzeIssue(String description, XFile? imageFile) async {
    if (_apiKey == 'YOUR_GEMINI_API_KEY') {
      // Return mock data if no key is provided
      return {
        'priority': 'minor',
        'department': 'General',
        'fakeProbability': 'Low',
        'clusterTags': 'pothole, road',
      };
    }

    try {
      final model = GenerativeModel(model: 'gemini-1.5-flash', apiKey: _apiKey);
      
      final prompt = '''
      You are an AI civic assistant evaluating a reported issue in a city.
      Based on the description and this image, output a JSON object exactly like this:
      {
        "priority": "critical" | "major" | "minor",
        "department": "Roads" | "Waste" | "Water" | "Power" | "Police" | "Parks",
        "fakeProbability": "High" | "Medium" | "Low",
        "clusterTags": "comma separated keywords like pothole, dirt, graffiti"
      }
      
      Description: $description
      ''';

      final content = [
        Content.multi([
          TextPart(prompt),
          if (imageFile != null)
            DataPart('image/jpeg', await File(imageFile.path).readAsBytes()),
        ])
      ];

      final response = await model.generateContent(content);
      final text = response.text ?? '{}';
      
      // Parse JSON from text, extracting the useful part. 
      // This is simplified. In a robust app, use jsonDecode and robust regex.
      // E.g.
      // return jsonDecode(text);
      if (text.contains('critical') || text.contains('major')) {
        return {
          'priority': text.contains('critical') ? 'critical' : text.contains('major') ? 'major' : 'minor',
          'department': 'Assigned Automatically',
          'fakeProbability': 'Low',
          'clusterTags': 'auto-generated',
        };
      }
      return {
        'priority': 'minor',
        'department': 'General',
        'fakeProbability': 'Low',
        'clusterTags': 'general',
      };
    } catch (e) {
      print('AI Error: \$e');
      return {
        'priority': 'minor',
        'department': 'General',
        'fakeProbability': 'Unknown',
        'clusterTags': '',
      };
    }
  }
}
