import 'package:flutter/material.dart';
import '../theme/colors.dart';

class BBLFBottomNavBar extends StatelessWidget {
  final int currentIndex; // -1 means none active
  final Function(int) onTap;

  const BBLFBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _NavItem(icon: Icons.home_outlined,               activeIcon: Icons.home_rounded,              label: 'Home'),
      _NavItem(icon: Icons.calendar_today_outlined,     activeIcon: Icons.calendar_month_rounded,    label: 'Schedule'),
      _NavItem(icon: Icons.record_voice_over_outlined,  activeIcon: Icons.record_voice_over_rounded, label: 'Speakers'),
      _NavItem(icon: Icons.play_circle_outline_rounded, activeIcon: Icons.play_circle_rounded,       label: 'Media'),
      _NavItem(icon: Icons.bookmark_border_rounded,     activeIcon: Icons.bookmark_rounded,          label: 'Favorites'),
    ];

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: const Border(top: BorderSide(color: AppColors.border, width: 1)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, -3))],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: items.asMap().entries.map((e) {
                final i = e.key;
                final item = e.value;
                final active = currentIndex == i;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => onTap(i),
                    behavior: HitTestBehavior.opaque,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                          width: active ? 22 : 0,
                          height: 2,
                          margin: const EdgeInsets.only(bottom: 5),
                          decoration: BoxDecoration(
                            color: AppColors.periwinkle,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Icon(
                          active ? item.activeIcon : item.icon,
                          size: 22,
                          color: active ? AppColors.periwinkle : AppColors.textNavMute,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                            color: active ? AppColors.periwinkle : AppColors.textNavMute,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem({required this.icon, required this.activeIcon, required this.label});
}