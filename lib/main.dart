import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

// --- SERVICES ---
import 'services/auth_service.dart';
import 'services/database_service.dart';

// --- SCREENS ---
import 'screens/splash/splash_screen.dart';
import 'screens/home/map_screen.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/report/report_issue_screen.dart'; 
import 'chat_screen.dart'; 

// --- NEW SCREENS WE BUILT ---
import 'screens/profile/profile_screen.dart'; 
import 'screens/admin/admin_screen.dart';
import 'screens/leaderboard/leaderboard_screen.dart';
// Note: Ensure your badges file is saved as badges_milestones_screen.dart in the profile folder
import 'screens/profile/badges_milestones_screen.dart'; 

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Supabase.initialize(
    url: 'https://iwpzuvakibokgfnwwwvx.supabase.co', 
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Iml3cHp1dmFraWJva2dmbnd3d3Z4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODE4NTEzMjgsImV4cCI6MjA5NzQyNzMyOH0.QjZuPluyoF-WOzvxVNERg3bwfx0CCfMFqzGtXwuCRNU', 
  );

  runApp(
    MultiProvider(
      providers: [
        Provider<AuthService>(create: (_) => AuthService()),
        Provider<DatabaseService>(create: (_) => DatabaseService()),
      ],
      child: const AuracityApp(),
    ),
  );
}

final GoRouter _router = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/',
      builder: (context, state) => const MapScreen(),
    ),
    // Standard Auth Route
    GoRoute(
      path: '/auth',
      builder: (context, state) => const AuthScreen(),
    ),
    // ALIAS FOR LOGOUT FIX: Maps /login directly to the AuthScreen
    GoRoute(
      path: '/login',
      builder: (context, state) => const AuthScreen(),
    ),
    GoRoute(
      path: '/report',
      builder: (context, state) {
        final Map<String, dynamic> params = state.extra as Map<String, dynamic>;
        return ReportIssueScreen(
          latitude: params['latitude'],
          longitude: params['longitude'],
        );
      },
    ),
    GoRoute(
      path: '/chat',
      builder: (context, state) => const ChatScreen(),
    ),
    
    // --- NEW ROUTE REGISTRATIONS ---
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      // This matches the context.push('/profile/badges') from your Leaderboard!
      path: '/profile/badges', 
      builder: (context, state) => const BadgesMilestonesScreen(),
    ),
    GoRoute(
      path: '/leaderboard',
      builder: (context, state) => const LeaderboardScreen(),
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) => const AdminScreen(),
    ),
  ],
);

class AuracityApp extends StatelessWidget {
  const AuracityApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Auracity',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      routerConfig: _router,
    );
  }
}