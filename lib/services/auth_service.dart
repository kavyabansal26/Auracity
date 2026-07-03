import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Check who is currently logged in
  User? get currentUser => _supabase.auth.currentUser;

  String? get currentUserId => currentUser?.id;
  bool get isAdmin => false; 
  bool get isResolver => false;

  // Sign Up a new user (NOW ACCEPTS NAME AND USERNAME!)
  Future<AuthResponse> signUpWithEmail({
    required String email, 
    required String password,
    required String name,
    required String username,
  }) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      // Instantly link them to the PostgreSQL 'users' table
      if (response.user != null) {
        await _supabase.from('users').insert({
          'id': response.user!.id,
          'role': 'citizen', // Everyone starts as a citizen
          'name': name,
          'username': username,
        });
      }
      
      return response;
    } catch (e) {
      throw Exception('Failed to sign up: $e');
    }
  }

  // Log In an existing user
  Future<AuthResponse> signInWithEmail({required String email, required String password}) async {
    try {
      return await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      throw Exception('Failed to sign in: $e');
    }
  }

  // Log Out
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }
}