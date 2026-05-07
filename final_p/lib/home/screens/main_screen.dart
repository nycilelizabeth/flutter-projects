import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/colors.dart';
import '../providers/favorites_provider.dart';
import 'home_page.dart';
import 'schedule_screen.dart';
import 'speakers_screen.dart';
import 'media_screen.dart';
import 'favorites_screen.dart';
import 'news_screen.dart';
import '../widgets/bottom_nav_bar.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  // Bottom nav indices: 0=Home 1=Schedule 2=Speakers 3=Media 4=Favorites
  int currentIndex = 0;

  // Route name → bottom nav index
  static const Map<String, int> _routeIndex = {
    'home': 0,
    'schedule': 1,
    'speakers': 2,
    'media': 3,
    'favorites': 4,
    'news': -1, // full-screen push
  };

  void navigateToRoute(String route) {
    final idx = _routeIndex[route];
    if (idx != null && idx >= 0) {
      setState(() => currentIndex = idx);
    } else if (route == 'news') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const NewsScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(onNavigate: navigateToRoute),
      ScheduleScreen(onNavigate: navigateToRoute),
      SpeakersScreen(onNavigate: navigateToRoute),
      MediaScreen(onNavigate: navigateToRoute),
      FavoritesScreen(onNavigate: navigateToRoute),
    ];

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Scaffold(
        backgroundColor: AppColors.bodyBg,
        body: IndexedStack(
          index: currentIndex,
          children: pages,
        ),
        bottomNavigationBar: BBLFBottomNavBar(
          currentIndex: currentIndex,
          onTap: (i) => setState(() => currentIndex = i),
        ),
      ),
    );
  }
}