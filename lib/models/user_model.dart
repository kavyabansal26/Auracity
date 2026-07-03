class UserModel {
  final String id;
  final String name;
  final String email;
  final String role;
  final int engagementPoints;
  
  // --- EXTENDED PROFILE FIELDS ---
  final String? username;
  final String? photoUrl;
  final String? bio;
  final String? phoneNumber;
  final String? occupation;
  final String? location;
  final List<String>? badges;
  final int? resolvedCount;
  final String? department;

  UserModel({
    required this.id,
    this.name = '',
    this.email = '',
    this.role = 'citizen',
    this.engagementPoints = 0,
    this.username,
    this.photoUrl,
    this.bio,
    this.phoneNumber,
    this.occupation,
    this.location,
    this.badges,
    this.resolvedCount,
    this.department,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? 'citizen',
      // Safely parse the database column to an integer:
      engagementPoints: (map['engagement_points'] as num?)?.toInt() ?? 0,
      
      username: map['username'],
      photoUrl: map['photo_url'],
      bio: map['bio'],
      phoneNumber: map['phone_number'],
      occupation: map['occupation'],
      location: map['location'],
      
      // Safely handle lists from Supabase:
      badges: map['badges'] != null ? List<String>.from(map['badges']) : [],
      resolvedCount: (map['resolved_count'] as num?)?.toInt() ?? 0,
      department: map['department'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'engagement_points': engagementPoints,
      'username': username,
      'photo_url': photoUrl,
      'bio': bio,
      'phone_number': phoneNumber,
      'occupation': occupation,
      'location': location,
      'badges': badges,
      'resolved_count': resolvedCount,
      'department': department,
    };
  }
}