import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:festflow/core/theme/app_theme.dart';
import 'package:festflow/providers/auth_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _scale = Tween<double>(begin: 0.75, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _fade  = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _ctrl, curve: const Interval(0, 0.5)));
    _ctrl.forward();
    _init();
  }

  Future<void> _init() async {
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    await context.read<AuthProvider>().init();
    if (!mounted) return;
    final authed = context.read<AuthProvider>().isAuthenticated;
    Navigator.of(context).pushReplacementNamed(authed ? '/home' : '/login');
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Center(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) => FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 88, height: 88,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.secondary],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.35),
                        blurRadius: 28, offset: const Offset(0, 10))],
                  ),
                  child: const Icon(Icons.festival_rounded, color: Colors.white, size: 44),
                ),
                const SizedBox(height: 20),
                const Text('FestFlow', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary, letterSpacing: -1.5)),
                const SizedBox(height: 6),
                const Text('Festival Operations Platform',
                    style: TextStyle(fontSize: 14, color: AppColors.textMuted)),
                const SizedBox(height: 40),
                SizedBox(width: 24, height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}