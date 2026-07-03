import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../models/issue_model.dart';
import '../models/user_model.dart';
import '../models/transaction_model.dart';

class DatabaseService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // --- STORAGE ---
  Future<String> uploadImage(XFile image) async {
    try {
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final bytes = await image.readAsBytes();
      
      await _supabase.storage.from('reports').uploadBinary(fileName, bytes);
      return _supabase.storage.from('reports').getPublicUrl(fileName);
    } catch (e) {
      print("Image Upload Error: $e");
      return 'https://via.placeholder.com/400x300.png?text=Image+Unavailable';
    }
  }

  // --- ISSUES ---
  Stream<List<Issue>> getLiveIssues() {
    return _supabase.from('issues').stream(primaryKey: ['id']).map((snapshot) {
      return snapshot.map((doc) => Issue.fromMap(doc)).toList(); 
    });
  }

  Future<void> addIssue(Issue issue) async {
    await _supabase.from('issues').insert(issue.toMap());
  }

  Future<void> updateIssuePriority(String issueId, String newPriority, String newDepartment) async {
    await _supabase.from('issues').update({
      'priority': newPriority,
      'department': newDepartment,
    }).eq('id', issueId);
  }

  Future<void> upvoteIssue(String issueId) async {
    final data = await _supabase.from('issues').select('upvotes').eq('id', issueId).single();
    final currentUpvotes = (data['upvotes'] as num?)?.toInt() ?? 0;
    await _supabase.from('issues').update({'upvotes': currentUpvotes + 1}).eq('id', issueId);
  }

  Future<void> withdrawIssue(String issueId) async {
    await _supabase.from('issues').delete().eq('id', issueId);
  }

  // --- DISPATCH & PAYMENTS ---
  Future<void> dispatchBatch(List<Issue> issues, String resolverId) async {
    for (var issue in issues) {
      await _supabase.from('issues').update({
        'status': 'in_progress',
        'resolver_id': resolverId,
      }).eq('id', issue.id);
    }
  }

  Future<void> processManualPayment(Issue issue, double amount) async {
    await _supabase.from('issues').update({
      'payment_status': 'paid',
      'payout_amount': amount,
    }).eq('id', issue.id);
  }

  Future<void> initializeAdminBudget() async {
    print('Admin Budget Initialized');
  }

  // --- RESOLVER ACTIONS ---
  Future<void> finalizeResolutionBatch(List<Issue> issues, String resolutionImageUrl, String notes, double payout, int rating) async {
    for (var issue in issues) {
      await _supabase.from('issues').update({
        'status': 'resolved',
        'resolution_image': resolutionImageUrl,
        'resolution_notes': notes,
        'payout_amount': payout,
        'work_rating': rating,
        'payment_status': payout > 0 ? 'pending' : 'none',
      }).eq('id', issue.id);
    }
  }

  // --- AI CONTEXT HELPER ---
  Future<List<Issue>> getOpenIssuesForAI() async {
    try {
      final data = await _supabase
          .from('issues')
          .select()
          .eq('status', 'open')
          .order('created_at', ascending: false)
          .limit(10);
      return data.map((doc) => Issue.fromMap(doc)).toList();
    } catch (e) {
      print('AI Issue Fetch Error: $e');
      return [];
    }
  }

  // --- USERS & PROFILES ---
  Future<void> createUserProfile(UserModel user) async {
    await _supabase.from('users').insert(user.toMap());
  }

  Stream<UserModel?> getUserProfile(String userId) {
    return _supabase.from('users').stream(primaryKey: ['id']).eq('id', userId).map((snapshot) {
      if (snapshot.isEmpty) return null;
      return UserModel.fromMap(snapshot.first); 
    });
  }

  Future<void> updateUserProfile(UserModel user) async {
    await _supabase.from('users').update(user.toMap()).eq('id', user.id);
  }

  // --- NEW: ADMIN DASHBOARD HELPERS ---
  Stream<List<UserModel>> getAllUsers() {
    return _supabase
        .from('users')
        .stream(primaryKey: ['id'])
        .map((snapshot) => snapshot.map((doc) => UserModel.fromMap(doc)).toList());
  }

  Future<void> updateUserRole(String userId, String newRole) async {
    await _supabase.from('users').update({'role': newRole}).eq('id', userId);
  }

  // --- GLOBAL CITY METADATA ---
  Stream<String> getMajorityMoodStream() {
    return _supabase.from('system_metadata').stream(primaryKey: ['key']).eq('key', 'global_city_mood').map((snapshot) {
      if (snapshot.isEmpty) return '😊';
      return snapshot.first['value']?['emoji'] ?? '😊';
    });
  }

  Future<void> updateUserMoodVote(String userId, String emoji) async {
    int sentiment = 0;
    if (emoji == '😡' || emoji == '😠') sentiment = -1;
    if (emoji == '😊') sentiment = 1;

    await _supabase.from('mood_votes').insert({
      'user_id': userId,
      'sentiment_value': sentiment,
    });
  }

  // --- TRANSACTIONS & LEADERBOARDS ---
  Stream<List<TransactionModel>> getTransactions() {
    return _supabase
        .from('financials')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((snapshot) => snapshot.map((doc) => TransactionModel.fromMap(doc)).toList());
  }

  Stream<List<Issue>> getIssuesByUser(String userId) {
    return _supabase
        .from('issues')
        .stream(primaryKey: ['id'])
        .eq('reporter_id', userId)
        .map((snapshot) => snapshot.map((doc) => Issue.fromMap(doc)).toList());
  }

  Stream<List<UserModel>> getTopUsers() {
    return _supabase
        .from('users')
        .stream(primaryKey: ['id'])
        .eq('role', 'citizen')
        .order('engagement_points', ascending: false)
        .limit(10)
        .map((snapshot) => snapshot.map((doc) => UserModel.fromMap(doc)).toList());
  }

  Stream<List<UserModel>> getTopResolvers() {
    return _supabase
        .from('users')
        .stream(primaryKey: ['id'])
        .eq('role', 'resolver')
        .order('engagement_points', ascending: false)
        .limit(10)
        .map((snapshot) => snapshot.map((doc) => UserModel.fromMap(doc)).toList());
  }
}