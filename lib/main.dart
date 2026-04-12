import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:firebase_core/firebase_core.dart';
import 'theme.dart';
import 'services/firestore_service.dart';
import 'services/auth_service.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/home/map_screen.dart';
import 'screens/report/report_issue_screen.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/resolver/resolver_dashboard.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/profile/leaderboard_screen.dart';

import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("Firebase not initialized yet. Skipping... ${e}");
  }

  // Create AuthService singleton instance early for GoRouter
  final authService = AuthService();

  final GoRouter router = GoRouter(
    initialLocation: '/',
    refreshListenable: authService,
    redirect: (context, state) {
      final isAuth = authService.isAuthenticated;
      final isAuthRoute = state.uri.path == '/auth';

      if (!isAuth && !isAuthRoute) return '/auth';
      if (isAuth && isAuthRoute) return '/';
      
      return null;
    },
    routes: [
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const AppNavigationScaffold(),
      ),
      GoRoute(
        path: '/report',
        builder: (context, state) {
          final loc = state.extra as Map<String, double>?;
          return ReportIssueScreen(
            latitude: loc?['lat'] ?? 0.0,
            longitude: loc?['lng'] ?? 0.0,
          );
        },
      ),
    ],
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authService),
        Provider<FirestoreService>(create: (_) => FirestoreService()),
      ],
      child: AuraCityApp(router: router),
    ),
  );
}

class AuraCityApp extends StatelessWidget {
  final GoRouter router;
  
  const AuraCityApp({super.key, required this.router});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'AuraCity',
      theme: AppTheme.lightTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}

class AppNavigationScaffold extends StatefulWidget {
  const AppNavigationScaffold({super.key});

  @override
  State<AppNavigationScaffold> createState() => _AppNavigationScaffoldState();
}

class _AppNavigationScaffoldState extends State<AppNavigationScaffold> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final isAdmin = auth.isAdmin;
    final isResolver = auth.isResolver;

    final List<Widget> pages = [
      const MapScreen(),
      const ProfileScreen(),
      const LeaderboardScreen(),
      if (isAdmin) const AdminDashboard(),
      if (isResolver) const ResolverDashboard(),
    ];

    final List<BottomNavigationBarItem> navItems = [
      const BottomNavigationBarItem(icon: Icon(Icons.explore_outlined), activeIcon: Icon(Icons.explore), label: 'Explore'),
      const BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profile'),
      const BottomNavigationBarItem(icon: Icon(Icons.military_tech_outlined), activeIcon: Icon(Icons.military_tech), label: 'Honors'),
      if (isAdmin) const BottomNavigationBarItem(icon: Icon(Icons.admin_panel_settings_outlined), activeIcon: Icon(Icons.admin_panel_settings), label: 'Admin'),
      if (isResolver) const BottomNavigationBarItem(icon: Icon(Icons.engineering_outlined), activeIcon: Icon(Icons.engineering), label: 'Tasks'),
    ];

    if (_currentIndex >= pages.length) {
      _currentIndex = 0; // fallback in case of role switch
    }

    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -5))
          ]
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          items: navItems,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: AppTheme.primaryBlue,
          unselectedItemColor: AppTheme.textLight,
          selectedLabelStyle: GoogleFonts.inter(fontWeight: FontWeight.w900, fontSize: 10),
          unselectedLabelStyle: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 10),
          elevation: 0,
        ),
      ),
    );
  }
}
