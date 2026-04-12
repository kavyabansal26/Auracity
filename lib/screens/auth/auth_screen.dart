import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme.dart';
import '../../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameController = TextEditingController();
  bool _isSignUp = false;
  bool _isLoading = false;

  void _showStaffLogins() {
    bool isAdminLogin = true;
    final staffIdController = TextEditingController();
    final staffPassController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppTheme.surfaceColor,
              title: const Text('Authorized Access Only', style: TextStyle(color: AppTheme.priorityRed, fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    decoration: BoxDecoration(color: AppTheme.backgroundLight.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setDialogState(() => isAdminLogin = true),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: isAdminLogin ? AppTheme.accentCyan : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(child: Text('Admin', style: TextStyle(color: isAdminLogin ? Colors.black : Colors.white, fontWeight: FontWeight.bold))),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setDialogState(() => isAdminLogin = false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: !isAdminLogin ? AppTheme.accentCyan : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(child: Text('Resolver', style: TextStyle(color: !isAdminLogin ? Colors.black : Colors.white, fontWeight: FontWeight.bold))),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: staffIdController,
                    decoration: InputDecoration(
                      hintText: isAdminLogin ? 'Admin ID' : 'Resolver Dept ID',
                      prefixIcon: const Icon(Icons.badge, color: Colors.white54),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: staffPassController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: 'Passcode',
                      prefixIcon: Icon(Icons.lock, color: Colors.white54),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _emailController.text = staffIdController.text;
                      _passwordController.text = staffPassController.text;
                      _submit();
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryBlue, minimumSize: const Size.fromHeight(50)),
                    child: const Text('SYSTEM LOGIN'),
                  )
                ],
              ),
            );
          }
        );
      }
    );
  }

  Future<void> _submit() async {
    final email = _emailController.text;
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      final authService = context.read<AuthService>();
      if (_isSignUp) {
        if (_usernameController.text.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Username is required')));
          setState(() => _isLoading = false);
          return;
        }
        await authService.signUp(email, password, _usernameController.text.trim());
      } else {
        await authService.signIn(email, password);
      }
      
      if (mounted) {
        // Redirection gets handled automatically by GoRouter via AuthStream,
        // but we can enforce a navigation event here just in case.
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.primaryBlue.withOpacity(0.05),
              Colors.white,
            ],
          )
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo Branding
                  Hero(
                    tag: 'logo',
                    child: Image.asset(
                      'assets/images/logo.png',
                      height: 120,
                    ),
                  ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack).fadeIn(),
                  
                  const SizedBox(height: 12),
                  
                  Text('AuraCity', 
                    style: GoogleFonts.outfit(
                      fontSize: 42, 
                      fontWeight: FontWeight.w900, 
                      letterSpacing: -1,
                      foreground: Paint()..shader = LinearGradient(
                        colors: [AppTheme.primaryBlue, AppTheme.logoRed],
                      ).createShader(const Rect.fromLTWH(0.0, 0.0, 200.0, 70.0))
                    )
                  ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2, end: 0),
                  
                  Text('Making Civic Action Effortless', 
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)
                  ).animate().fadeIn(delay: 500.ms),
                  
                  const SizedBox(height: 48),

                  // Auth Card
                  Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: AppTheme.softShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _isSignUp ? 'Create Account' : 'Welcome Back',
                                style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 24),
                              ),
                            ),
                            if (!_isSignUp)
                              IconButton(
                                icon: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryBlue.withOpacity(0.1),
                                    shape: BoxShape.circle
                                  ),
                                  child: const Icon(Icons.engineering_outlined, color: AppTheme.primaryBlue, size: 20)
                                ),
                                tooltip: 'Staff Terminal',
                                onPressed: _showStaffLogins,
                              )
                          ],
                        ),
                        const SizedBox(height: 24),
                        if (_isSignUp)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: TextField(
                              controller: _usernameController,
                              decoration: const InputDecoration(
                                labelText: 'User Name',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                            ),
                          ),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email Address',
                            prefixIcon: Icon(Icons.alternate_email),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Security Password',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                        ),
                        const SizedBox(height: 32),
                        
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryBlue.withOpacity(0.3),
                                blurRadius: 20,
                                offset: const Offset(0, 10)
                              )
                            ]
                          ),
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryBlue,
                              minimumSize: const Size.fromHeight(60),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                            ),
                            child: _isLoading 
                              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                              : Text(_isSignUp ? 'CREATE ACCOUNT' : 'SECURE SIGN IN', style: const TextStyle(letterSpacing: 1)),
                          ),
                        ),
                        
                        const SizedBox(height: 24),
                        GestureDetector(
                          onTap: () => setState(() => _isSignUp = !_isSignUp),
                          child: RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              style: Theme.of(context).textTheme.bodyMedium,
                              children: [
                                TextSpan(text: _isSignUp ? 'Already a citizen? ' : "New here? "),
                                TextSpan(
                                  text: _isSignUp ? 'Login' : 'Join AuraCity',
                                  style: const TextStyle(color: AppTheme.primaryBlue, fontWeight: FontWeight.bold)
                                ),
                              ]
                            ),
                          ),
                        )
                      ],
                    ),
                  ).animate().slideY(begin: 0.1, end: 0, duration: 600.ms, curve: Curves.easeOutQuart).fadeIn(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
