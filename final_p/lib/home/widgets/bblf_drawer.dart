import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../screens/profile_screen.dart';
import '../auth/auth_service.dart';

class BBLFDrawer extends StatelessWidget {
  final String activeRoute;
  final void Function(String route) onNavigate;

  const BBLFDrawer({
    super.key,
    required this.activeRoute,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    final initials = user?.initials ?? 'G';
    final displayName = user?.name ?? 'Guest';
    final displaySub = user != null ? user.city.isNotEmpty ? user.city : 'BBLF 2026 Attendee' : 'Book Brahma LitFest';

    return Drawer(
      child: Container(
        color: AppColors.heroBg,
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.heroBg, AppColors.heroBg.withOpacity(0.75)],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Avatar circle with initials
                      Container(
                        width: 72, height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.coral,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.gold.withOpacity(0.5), width: 2),
                        ),
                        child: Center(
                          child: Text(initials,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(user != null ? 'Welcome back,' : 'Welcome',
                          style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      Text(displayName,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(displaySub,
                          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
            // Menu — only 3 items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _item(context, Icons.home_rounded, 'Home', 'home'),
                  _item(context, Icons.calendar_month_rounded, 'Sessions', 'schedule'),
                  _item(context, Icons.qr_code_rounded, 'QR Pass', 'profile'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(BuildContext context, IconData icon, String title, String route) {
    final isActive = activeRoute == route;
    return ListTile(
      leading: Icon(icon,
          color: isActive ? AppColors.gold : Colors.white70, size: 24),
      title: Text(title,
          style: TextStyle(
              color: isActive ? AppColors.gold : Colors.white,
              fontSize: 16,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500)),
      tileColor: isActive ? Colors.white.withOpacity(0.08) : null,
      onTap: () {
        Navigator.pop(context);
        if (route == 'profile') {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()));
        } else {
          onNavigate(route);
        }
      },
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 3),
    );
  }
}