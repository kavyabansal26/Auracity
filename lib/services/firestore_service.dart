import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/issue_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<Issue>> getLiveIssues() {
    return _db.collection('issues').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Issue.fromFirestore(doc)).toList();
    });
  }

  Future<void> addIssue(Issue issue) async {
    await _db.collection('issues').doc(issue.id).set(issue.toMap());
  }

  Future<void> updateIssuePriority(String issueId, String newPriority, String newDepartment) async {
    await _db.collection('issues').doc(issueId).update({
      'priority': newPriority,
      'department': newDepartment,
    });
  }

  Future<void> resolveIssue(String issueId) async {
    await _db.collection('issues').doc(issueId).update({
      'status': 'resolved',
    });
  }
  
  Future<void> upvoteIssue(String issueId) async {
    await _db.collection('issues').doc(issueId).update({
      'upvotes': FieldValue.increment(1),
    });
  }
}
