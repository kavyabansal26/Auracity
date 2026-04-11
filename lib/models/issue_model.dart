import 'package:cloud_firestore/cloud_firestore.dart';

class Issue {
  final String id;
  final String title;
  final String description;
  final double latitude;
  final double longitude;
  final String imageUrl;
  final String priority; // minor, major, critical
  final String status; // open, in_progress, resolved
  final int upvotes;
  final String reporterId;
  final DateTime createdAt;
  final String department;
  final String? fakeProbability;

  Issue({
    required this.id,
    required this.title,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.imageUrl,
    required this.priority,
    required this.status,
    required this.upvotes,
    required this.reporterId,
    required this.createdAt,
    required this.department,
    this.fakeProbability,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'imageUrl': imageUrl,
      'priority': priority,
      'status': status,
      'upvotes': upvotes,
      'reporterId': reporterId,
      'createdAt': Timestamp.fromDate(createdAt),
      'department': department,
      'fakeProbability': fakeProbability,
    };
  }

  factory Issue.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Issue(
      id: data['id'] ?? doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      latitude: data['latitude'] ?? 0.0,
      longitude: data['longitude'] ?? 0.0,
      imageUrl: data['imageUrl'] ?? '',
      priority: data['priority'] ?? 'minor',
      status: data['status'] ?? 'open',
      upvotes: data['upvotes'] ?? 0,
      reporterId: data['reporterId'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      department: data['department'] ?? 'General',
      fakeProbability: data['fakeProbability'],
    );
  }
}
