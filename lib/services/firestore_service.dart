import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../models/issue_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadImage(XFile image) async {
    try {
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final Reference ref = _storage.ref().child('reports').child(fileName);
      final snapshot = await ref.putData(await image.readAsBytes()).timeout(const Duration(seconds: 5));
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      print("Image Upload Error/Timeout: \$e");
      return 'https://via.placeholder.com/400x300.png?text=Image+Unavailable';
    }
  }

  Stream<List<Issue>> getLiveIssues() {
    return _db.collection('issues').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Issue.fromFirestore(doc)).toList();
    });
  }

  Future<void> addIssue(Issue issue) async {
    await _db.collection('issues').doc(issue.id).set(issue.toMap()).timeout(const Duration(seconds: 10));
  }

  Future<void> updateIssuePriority(String issueId, String newPriority, String newDepartment) async {
    await _db.collection('issues').doc(issueId).update({
      'priority': newPriority,
      'department': newDepartment,
    });
  }

  Future<void> dispatchIssue(Issue issue, String resolverId) async {
    await _db.collection('issues').doc(issue.id).update({
      'status': 'in_progress',
      'resolverId': resolverId,
    });
  }

  Future<void> finalizeResolution(Issue issue, String imageUrl, String notes) async {
    final batch = _db.batch();
    batch.update(_db.collection('issues').doc(issue.id), {
      'status': 'resolved',
      'resolutionImage': imageUrl,
      'resolutionNotes': notes,
    });

    // Gamification: Reward the reporter
    if (issue.reporterId != 'anonymous_user') {
      final userRef = _db.collection('users').doc(issue.reporterId);
      final userDoc = await userRef.get();
      
      if (userDoc.exists) {
        final userData = userDoc.data()!;
        int points = (userData['points'] ?? 0) as int;
        List<String> badges = List<String>.from(userData['badges'] ?? []);
        int resolvedCount = (userData['resolvedCount'] ?? 0) as int;

        points += 1;
        resolvedCount += 1;

        String dept = issue.department.toLowerCase();
        String title = issue.title.toLowerCase();

        if ((dept.contains('water') || title.contains('water')) && !badges.contains('Water Saver')) badges.add('Water Saver');
        if ((dept.contains('road') || dept.contains('infrastructure') || title.contains('road')) && !badges.contains('Road Ranger')) badges.add('Road Ranger');
        if ((dept.contains('power') || dept.contains('electric') || title.contains('power')) && !badges.contains('Power Protector')) badges.add('Power Protector');
        if ((dept.contains('waste') || dept.contains('garbage') || dept.contains('sanitation')) && !badges.contains('Eco Warrior')) badges.add('Eco Warrior');
        if ((dept.contains('police') || title.contains('safe')) && !badges.contains('Safety Sentinel')) badges.add('Safety Sentinel');
        
        if (resolvedCount >= 10 && !badges.contains('Decade Achiever')) badges.add('Decade Achiever');

        batch.update(userRef, {
          'points': points,
          'badges': badges,
          'resolvedCount': resolvedCount,
        });
      }
    }

    // Gamification: Reward the resolver
    if (issue.resolverId != null) {
      final resRef = _db.collection('users').doc(issue.resolverId);
      final resDoc = await resRef.get();
      if (resDoc.exists) {
        final resData = resDoc.data()!;
        int points = (resData['points'] ?? 0) as int;
        int resolvedCount = (resData['resolvedCount'] ?? 0) as int;
        batch.update(resRef, {
          'points': points + 5, // Resolvers get 5 points per fix
          'resolvedCount': resolvedCount + 1
        });
      } else {
        // Auto-create mock resolver profile if it strictly relies on manual auth intercept
        batch.set(resRef, {
           'id': issue.resolverId,
           'name': 'Department Resolver',
           'role': 'resolver',
           'points': 5,
           'resolvedCount': 1,
           'email': '${issue.resolverId}@auracity.gov',
           'department': issue.department,
           'badges': ['Certified Responder'],
        });
      }
    }

    await batch.commit();
  }
  
  Future<void> upvoteIssue(String issueId) async {
    await _db.collection('issues').doc(issueId).update({
      'upvotes': FieldValue.increment(1),
    });
  }

  // --- USER PROFILE & LEADERBOARD ---

  Future<void> createUserProfile(UserModel user) async {
    await _db.collection('users').doc(user.id).set(user.toMap());
  }

  Stream<UserModel?> getUserProfile(String userId) {
    if (userId == 'admin_sys_001') {
      return Stream.value(UserModel(id: userId, name: 'Administrator', email: 'admin@auracity.gov', points: 9999, role: 'admin', badges: ['City Admin']));
    }
    if (userId.endsWith('_resolver_001')) {
      return _db.collection('users').doc(userId).snapshots().map((doc) {
        if (!doc.exists) {
           return UserModel(id: userId, name: 'Department Resolver', email: '$userId@auracity.gov', points: 0, role: 'resolver', badges: []);
        }
        return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      });
    }
    return _db.collection('users').doc(userId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  Stream<List<Issue>> getIssuesByUser(String userId) {
    return _db.collection('issues')
      .where('reporterId', isEqualTo: userId)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => Issue.fromFirestore(doc)).toList());
  }

  Stream<List<UserModel>> getTopUsers() {
    return _db.collection('users')
      .where('role', isEqualTo: 'user')
      .orderBy('points', descending: true)
      .limit(10)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => UserModel.fromMap(doc.data(), doc.id)).toList());
  }

  Stream<List<UserModel>> getTopResolvers() {
    return _db.collection('users')
      .where('role', isEqualTo: 'resolver')
      .orderBy('points', descending: true)
      .limit(10)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => UserModel.fromMap(doc.data(), doc.id)).toList());
  }
}
