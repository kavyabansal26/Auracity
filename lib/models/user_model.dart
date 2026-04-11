class UserModel {
  final String id;
  final String name;
  final String email;
  final int points;
  final String role; // 'user' or 'admin'
  final List<String> badges;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.points,
    required this.role,
    required this.badges,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'points': points,
      'role': role,
      'badges': badges,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String docId) {
    return UserModel(
      id: docId,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      points: map['points'] ?? 0,
      role: map['role'] ?? 'user',
      badges: List<String>.from(map['badges'] ?? []),
    );
  }
}
