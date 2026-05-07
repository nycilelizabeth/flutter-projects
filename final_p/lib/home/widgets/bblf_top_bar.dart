import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../widgets/search_overlay.dart';
import '../screens/profile_screen.dart';
import '../auth/auth_service.dart';

class BBLFTopBar extends StatelessWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  final String? searchHint;

  const BBLFTopBar({
    super.key,
    required this.scaffoldKey,
    this.searchHint,
  });

  Widget _hLine(double w) => Container(
        width: w,
        height: 2,
        decoration: BoxDecoration(
            color: AppColors.coral, borderRadius: BorderRadius.circular(2)));

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    final initials = user?.initials ?? 'U';

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            // Hamburger
            GestureDetector(
              onTap: () => scaffoldKey.currentState?.openDrawer(),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                
                padding: const EdgeInsets.all(8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_hLine(20), const SizedBox(height: 5), _hLine(14)],
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Search bar — tappable, opens overlay
            Expanded(
              child: GestureDetector(
                onTap: () => showSearchOverlay(context),
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F0EE),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFEDE8E4)),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        searchHint ?? 'Search sessions, speakers...',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Profile avatar — shows real user initials
            GestureDetector(
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(color: AppColors.coral, shape: BoxShape.circle),
                child: Center(
                  child: Text(initials,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}