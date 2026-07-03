class Issue {
  final String id;
  final String title;
  final String description;
  final double latitude;
  final double longitude;
  final String imageUrl;
  final String priority; // Urgent, General, Normal
  final String status; // open, in_progress, resolved
  final int upvotes;
  final String reporterId;
  final DateTime createdAt;
  final String department;
  final String? fakeProbability;
  final String emoji;
  final String? detailedType; 
  final String? estimatedTime; 
  final String? resolverId;
  final String? resolutionImage;
  final String? resolutionNotes;

  final int? points; 
  final String? aiSummary; 
  final String? aiResolutionFeedback; 
  final double? payoutAmount; 
  final String? paymentStatus; 
  final int? workRating; 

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
    required this.emoji,
    this.detailedType,
    this.estimatedTime,
    this.resolverId,
    this.resolutionImage,
    this.resolutionNotes,
    this.points,
    this.aiSummary,
    this.aiResolutionFeedback,
    this.payoutAmount,
    this.paymentStatus,
    this.workRating,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'initial_image_url': imageUrl, // FIXED: Reverted to your original Supabase naming
      'priority': priority,
      'status': status,
      'upvotes': upvotes,
      'reporter_id': reporterId,     
      'created_at': createdAt.toIso8601String(), 
      'department': department,
      'fake_probability': fakeProbability,
      'emoji': emoji,
      'detailed_type': detailedType,
      'estimated_time': estimatedTime,
      'resolver_id': resolverId,     
      'resolution_image': resolutionImage, 
      'resolution_notes': resolutionNotes,
      'points': points,
      'ai_summary': aiSummary,
      'ai_resolution_feedback': aiResolutionFeedback,
      'payout_amount': payoutAmount,
      'payment_status': paymentStatus,
      'work_rating': workRating,
    };
  }

  factory Issue.fromMap(Map<String, dynamic> data) {
    return Issue(
      id: data['id']?.toString() ?? '',
      title: data['title']?.toString() ?? '',
      description: data['description']?.toString() ?? '',
      latitude: (data['latitude'] ?? 0.0).toDouble(),
      longitude: (data['longitude'] ?? 0.0).toDouble(),
      imageUrl: data['initial_image_url'] ?? data['image_url'] ?? data['imageUrl'] ?? '',
      priority: data['priority']?.toString() ?? 'General',
      status: data['status']?.toString() ?? 'open',
      upvotes: data['upvotes'] ?? 0,
      reporterId: data['reporter_id'] ?? data['reporterId'] ?? '',
      createdAt: data['created_at'] != null 
          ? DateTime.tryParse(data['created_at'].toString()) ?? DateTime.now() 
          : DateTime.now(),
      department: data['department']?.toString() ?? 'General',
      fakeProbability: data['fake_probability'] ?? data['fakeProbability'],
      emoji: data['emoji']?.toString() ?? '📍',
      detailedType: data['detailed_type'] ?? data['detailedType'],
      estimatedTime: data['estimated_time'] ?? data['estimatedTime'],
      resolverId: data['resolver_id'] ?? data['resolverId'],
      resolutionImage: data['resolution_image'] ?? data['resolution_image_url'] ?? data['resolutionImage'],
      resolutionNotes: data['resolution_notes'] ?? data['resolutionNotes'],
      points: data['points'] ?? 0,
      aiSummary: data['ai_summary'] ?? data['aiSummary'],
      aiResolutionFeedback: data['ai_resolution_feedback'] ?? data['aiResolutionFeedback'],
      payoutAmount: (data['payout_amount'] ?? data['payoutAmount'] ?? 0.0).toDouble(),
      paymentStatus: data['payment_status'] ?? data['paymentStatus'],
      workRating: data['work_rating'] ?? data['workRating'],
    );
  }
}