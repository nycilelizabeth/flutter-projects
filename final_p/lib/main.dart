import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'home/screens/main_screen.dart';
import 'home/theme/colors.dart';
import 'home/providers/favorites_provider.dart';
import 'home/auth/auth_service.dart';
import 'home/auth/login_screen.dart';
import 'home/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().initialize();
  runApp(const BBLFApp());
}

class BBLFApp extends StatelessWidget {
  const BBLFApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => FavoritesProvider(),
      child: MaterialApp(
        title: 'BBLF',
        theme: ThemeData(
          useMaterial3: true,
          primarySwatch: _createMaterialColor(BBLFColors.primaryGold),
          scaffoldBackgroundColor: Colors.grey[50],
        ),
        // Use splash screen to check auth state
        home: const _SplashRouter(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }

  MaterialColor _createMaterialColor(Color color) {
    List<double> strengths = [.05];
    Map<int, Color> swatch = {};
    final int r = color.red, g = color.green, b = color.blue;
    for (int i = 1; i < 10; i++) strengths.add(0.1 * i);
    for (var strength in strengths) {
      final double ds = 0.5 - strength;
      swatch[(strength * 1000).round()] = Color.fromRGBO(
        r + ((ds < 0 ? r : (255 - r)) * ds).round(),
        g + ((ds < 0 ? g : (255 - g)) * ds).round(),
        b + ((ds < 0 ? b : (255 - b)) * ds).round(),
        1,
      );
    }
    return MaterialColor(color.value, swatch);
  }
}

// ─── Splash Router — checks if user is logged in ──────────────────────────────

class _SplashRouter extends StatefulWidget {
  const _SplashRouter();

  @override
  State<_SplashRouter> createState() => _SplashRouterState();
}

class _SplashRouterState extends State<_SplashRouter> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final user = await AuthService().loadSavedUser();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => user != null ? const MainScreen() : const LoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Splash screen while checking auth
    return Scaffold(
      backgroundColor: AppColors.heroBg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(Icons.menu_book_rounded,
                  color: Colors.white, size: 40),
            ),
            const SizedBox(height: 20),
            const Text('Book Brahma',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800)),
            const Text('LitFest 2026',
                style: TextStyle(
                    color: AppColors.gold,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 40),
            const CircularProgressIndicator(
                color: Colors.white54, strokeWidth: 2),
          ],
        ),
      ),
    );
  }
}