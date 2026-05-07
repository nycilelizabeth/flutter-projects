import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:festflow/core/theme/app_theme.dart';
import 'package:festflow/providers/auth_provider.dart';
import 'package:festflow/presentation/widgets/common/ff_button.dart';
import 'package:festflow/presentation/widgets/common/ff_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;
  late AnimationController _slideCtrl;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _slideCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
        .animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) { _fadeCtrl.forward(); _slideCtrl.forward(); }
    });
    // Show amber banner if redirected back due to token expiry
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.error != null && auth.error!.toLowerCase().contains('expired')) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Row(children: [
            Icon(Icons.lock_clock_outlined, color: Colors.white, size: 18),
            SizedBox(width: 10),
            Expanded(child: Text('Session expired. Please log in again.',
                style: TextStyle(fontSize: 14))),
          ]),
          backgroundColor: const Color(0xFFD97706),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ));
      }
    });
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _slideCtrl.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final success = await auth.login(
      _usernameCtrl.text.trim(),
      _passwordCtrl.text,
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
    } else {
      // Show error snackbar
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(auth.error ?? 'Login failed. Please try again.'),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const SizedBox(height: 60),

              // Logo + branding
              FadeTransition(
                opacity: _fadeAnim,
                child: Column(children: [
                  Container(
                    width: 72, height: 72,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.secondary],
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(
                        color: AppColors.primary.withOpacity(0.35),
                        blurRadius: 20, offset: const Offset(0, 8),
                      )],
                    ),
                    child: const Icon(Icons.festival_rounded, color: Colors.white, size: 36),
                  ),
                  const SizedBox(height: 18),
                  const Text('FestFlow',
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary, letterSpacing: -1)),
                  const SizedBox(height: 4),
                  const Text('Festival Operations Platform',
                      style: TextStyle(fontSize: 14, color: AppColors.textMuted)),
                ]),
              ),

              const SizedBox(height: 48),

              // Login card
              SlideTransition(
                position: _slideAnim,
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.cardBorder),
                      boxShadow: [BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 20, offset: const Offset(0, 4),
                      )],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Welcome back',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        const SizedBox(height: 4),
                        const Text('Sign in to continue',
                            style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                        const SizedBox(height: 24),

                        FFTextField(
                          controller: _usernameCtrl,
                          label: 'Username',
                          hint: 'Enter your username',
                          prefixIcon: Icons.person_outline_rounded,
                          validator: (v) => (v == null || v.isEmpty) ? 'Username is required' : null,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),

                        FFTextField(
                          controller: _passwordCtrl,
                          label: 'Password',
                          hint: 'Enter your password',
                          prefixIcon: Icons.lock_outline_rounded,
                          obscureText: _obscure,
                          validator: (v) => (v == null || v.isEmpty) ? 'Password is required' : null,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _login(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: AppColors.textMuted, size: 20,
                            ),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Sign in button - watches auth for loading state
                        Consumer<AuthProvider>(
                          builder: (_, auth, __) => FFButton(
                            label: 'Sign In',
                            loading: auth.status == AuthStatus.loading,
                            onPressed: _login,
                            fullWidth: true,
                            icon: Icons.arrow_forward_rounded,
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
              FadeTransition(
                opacity: _fadeAnim,
                child: const Text(
                  'Forgot password? Contact your Super Admin.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ),

              const SizedBox(height: 32),
              FadeTransition(
                opacity: _fadeAnim,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _rolePill('Super Admin', Icons.shield_rounded, AppColors.errorTint, AppColors.error),
                  const SizedBox(width: 8),
                  _rolePill('Admin', Icons.manage_accounts_rounded, AppColors.secondaryTint, AppColors.secondary),
                  const SizedBox(width: 8),
                  _rolePill('Volunteer', Icons.badge_rounded, AppColors.successTint, AppColors.success),
                ]),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rolePill(String label, IconData icon, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withOpacity(0.2)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: fg),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: fg, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}