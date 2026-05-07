import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:festflow/core/theme/app_theme.dart';
import 'package:festflow/providers/auth_provider.dart';
import 'package:festflow/providers/dashboard_provider.dart';
import 'package:festflow/providers/scanner_provider.dart';
import 'package:festflow/presentation/screens/splash_screen.dart';
import 'package:festflow/presentation/screens/auth/login_screen.dart';
import 'package:festflow/presentation/screens/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  runApp(const FestFlowApp());
}

class FestFlowApp extends StatelessWidget {
  const FestFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => ScannerProvider()..init()),
      ],
      child: MaterialApp(
        title: 'FestFlow',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,

        // 🔥 Important for global navigation (used in AuthProvider)
        navigatorKey: AuthProvider.navigatorKey,

        // 🔥 Start flow
        initialRoute: '/splash',

        // 🔥 ROUTES (already correct, just structured clearly)
        routes: {
          '/splash': (context) => const SplashScreen(),
          '/login':  (context) => const LoginScreen(),
          '/home':   (context) => const MainShell(), // <-- your main screen
        },
      ),
    );
  }
}