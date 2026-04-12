import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';

class AiService {
  static const String _apiKey = 'AIzaSyAUXeq0eQOcrJ72-L-vrYm3sKpGYumVHc0';

  static Future<Map<String, String>> analyzeIssue(String description, XFile? imageFile) async {
    if (_apiKey == 'YOUR_GEMINI_API_KEY') {
      return _localSmartSimulation(description);
    }

    final prompt = '''
    Analyze this civic issue (2026 Analysis).
    Output JSON:
    {
      "detailedType": "Category -> Subtype",
      "estimatedTime": "X Hours/Days",
      "priority": "Urgent" | "General" | "Normal",
      "department": "Roads" | "Waste" | "Water" | "Power" | "Police" | "Parks",
      "suggestedEmoji": "emoji"
    }
    Description: $description
    ''';

    final List<String> modelIds = ['gemini-2.0-flash', 'gemini-1.5-flash', 'gemini-pro'];

    for (var modelId in modelIds) {
      try {
        debugPrint("AI Service: Probing $modelId...");
        final model = GenerativeModel(model: modelId, apiKey: _apiKey);
        final response = await model.generateContent([
          Content.multi([
            TextPart(prompt),
            if (imageFile != null) DataPart('image/jpeg', await imageFile.readAsBytes()),
          ])
        ]);
        final text = response.text ?? '{}';
        final jsonRegex = RegExp(r"\{[\s\S]*\}");
        final match = jsonRegex.firstMatch(text);
        if (match != null) {
          final Map<String, dynamic> data = jsonDecode(match.group(0)!);
          return {
            'priority': data['priority'] ?? 'General',
            'detailedType': data['detailedType'] ?? 'General Issue',
            'estimatedTime': data['estimatedTime'] ?? 'TBD',
            'department': data['department'] ?? 'General',
            'suggestedEmoji': data['suggestedEmoji'] ?? '📍',
            'isLocal': 'false',
          };
        }
      } catch (e) {
        debugPrint("AI Service: $modelId failed (Likely Quota)");
      }
    }

    debugPrint("AI Service: All Gemini models unreachable. Launching Local Smart Simulation...");
    return _localSmartSimulation(description);
  }

  static Map<String, String> _localSmartSimulation(String desc) {
    final text = desc.toLowerCase();
    
    // THE 120+ KEYWORD CIVIC KNOWLEDGE BASE
    final Map<List<String>, Map<String, String>> kb = {
      // 1. WATER & DRAINAGE (🚰)
      ['water', 'leak', 'pipe', 'burst', 'drain', 'flood', 'sewage', 'sewer', 'manhole', 'clog', 'blockage', 'tap', 'hydrant', 'sprinkler', 'overflow', 'puddle', 'canal', 'river', 'dam', 'drought', 'pressure', 'valve', 'pump', 'well', 'tank']: {
        'priority': text.contains('burst') || text.contains('flood') ? 'Urgent' : 'General',
        'detailedType': text.contains('sew') ? 'Water -> Sewage / Sanitation Leak' : 'Water -> Infrastructure Fault',
        'estimatedTime': '8-12 Hours',
        'department': 'Water',
        'suggestedEmoji': '🚰',
        'isLocal': 'true',
      },
      // 2. ROADS & TRANSPORT (🚧)
      ['road', 'pothole', 'crack', 'pavement', 'sidewalk', 'curb', 'asphalt', 'street', 'bridge', 'flyover', 'tunnel', 'divider', 'barrier', 'signal', 'light', 'sign', 'marker', 'paving', 'speed', 'bump', 'hump', 'sinkhole', 'landslide', 'paving', 'gutter']: {
        'priority': text.contains('sinkhole') || text.contains('bridge') ? 'Urgent' : 'General',
        'detailedType': text.contains('pothole') ? 'Road -> Pothole Damage' : 'Road -> Structural Fault',
        'estimatedTime': '2-3 Days',
        'department': 'Roads',
        'suggestedEmoji': '🚧',
        'isLocal': 'true',
      },
      // 3. POWER & LIGHTING (⚡)
      ['wire', 'cable', 'transformer', 'pole', 'spark', 'shock', 'blackout', 'outage', 'electricity', 'current', 'voltage', 'streetlamp', 'bulb', 'light', 'dark', 'short', 'circuit', 'fuse', 'box', 'panel', 'electric', 'grid', 'solar']: {
        'priority': text.contains('wire') || text.contains('spark') ? 'Urgent' : 'General',
        'detailedType': text.contains('lamp') ? 'Power -> Streetlight Outage' : 'Power -> Grid Infrastructure',
        'estimatedTime': '3-6 Hours',
        'department': 'Power',
        'suggestedEmoji': '⚡',
        'isLocal': 'true',
      },
      // 4. WASTE & ENVIRONMENT (🚮)
      ['garbage', 'trash', 'waste', 'litter', 'bin', 'dump', 'stench', 'smell', 'odor', 'plastic', 'debris', 'compost', 'insect', 'rat', 'fly', 'dead', 'animal', 'pollution', 'chemical', 'hazardous', 'spill', 'recycled', 'scraps']: {
        'priority': text.contains('chem') || text.contains('dead') ? 'Urgent' : 'Normal',
        'detailedType': 'Waste -> Collection Required',
        'estimatedTime': '24 Hours',
        'department': 'Waste',
        'suggestedEmoji': '🚮',
        'isLocal': 'true',
      },
      // 5. PUBLIC SAFETY & HEALTH (🚨)
      ['police', 'crime', 'robbery', 'theft', 'fight', 'violence', 'harassment', 'safety', 'accident', 'crash', 'medical', 'emergency', 'blood', 'injury', 'fire', 'smoke', 'flame', 'alarm', 'suspicious', 'drug', 'illegal', 'protest', 'crowd']: {
        'priority': 'Urgent',
        'detailedType': 'Public Safety -> Professional Triage',
        'estimatedTime': 'Immediate',
        'department': 'Police',
        'suggestedEmoji': '🚨',
        'isLocal': 'true',
      },
      // 6. NATURE & PARKS (🌳)
      ['tree', 'branch', 'fallen', 'leaf', 'grass', 'park', 'garden', 'bush', 'flower', 'fountain', 'bench', 'playground', 'swing', 'slide', 'lake', 'pond', 'bee', 'wasp', 'hive', 'nest', 'weed', 'forest', 'trail', 'statue']: {
        'priority': text.contains('tree') && text.contains('fallen') ? 'Urgent' : 'Normal',
        'detailedType': 'Parks -> Maintenance Required',
        'estimatedTime': '48 Hours',
        'department': 'Parks',
        'suggestedEmoji': '🌳',
        'isLocal': 'true',
      },
    };

    // SEARCH FOR BEST MATCH
    for (var entry in kb.entries) {
      if (entry.key.any((keyword) => text.contains(keyword))) {
        return entry.value;
      }
    }

    // DEFAULT CATCH-ALL
    return {
      'priority': 'Normal',
      'detailedType': 'City Mgmt -> General Monitoring',
      'estimatedTime': '48 Hours',
      'department': 'General',
      'suggestedEmoji': '📍',
      'isLocal': 'true',
    };
  }
}
