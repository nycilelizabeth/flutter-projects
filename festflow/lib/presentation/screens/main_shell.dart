import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:festflow/core/theme/app_theme.dart';
import 'package:festflow/providers/auth_provider.dart';
import 'package:festflow/presentation/screens/dashboard/admin_dashboard_screen.dart';
import 'package:festflow/presentation/screens/dashboard/volunteer_dashboard_screen.dart';
import 'package:festflow/presentation/screens/scanner/scanner_screen.dart';
import 'package:festflow/presentation/screens/attendee/attendee_screen.dart';
import 'package:festflow/presentation/screens/speaker/speaker_screen.dart';
import 'package:festflow/presentation/screens/settings/settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  // Volunteer "Tap to Scan" launches scanner as a full pushed route (has back button)
  void _openScanner() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ScannerScreen()),
      );

  // Admin nav: Dashboard, Scan, Attendees, Speakers, Settings
  List<_NavItem> _navItems(bool isAdmin) => isAdmin
      ? [
          _NavItem(Icons.dashboard_rounded,      'Dashboard'),
          _NavItem(Icons.qr_code_scanner_rounded, 'Scan'),
          _NavItem(Icons.people_rounded,          'Attendees'),
          _NavItem(Icons.mic_rounded,             'Speakers'),
          _NavItem(Icons.settings_rounded,        'Settings'),
        ]
      : [
          _NavItem(Icons.home_rounded,            'Home'),
          _NavItem(Icons.qr_code_scanner_rounded, 'Scan'),
          _NavItem(Icons.mic_rounded,             'Speakers'),
          _NavItem(Icons.settings_rounded,        'Settings'),
        ];

  // isTab=true tells each screen it is embedded — it must NOT call Navigator.pop()
  Widget _screen(bool isAdmin) {
    if (isAdmin) {
      switch (_index) {
        case 0: return const AdminDashboardScreen();
        case 1: return const ScannerScreen();
        case 2: return const AttendeeScreen();
        case 3: return const SpeakerScreen();
        case 4: return const SettingsScreen();
        default: return const AdminDashboardScreen();
      }
    } else {
      switch (_index) {
        case 0: return VolunteerDashboardScreen(onScanTap: _openScanner);
        case 1: return const ScannerScreen();
        case 2: return const SpeakerScreen();
        case 3: return const SettingsScreen();
        default: return VolunteerDashboardScreen(onScanTap: _openScanner);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth    = context.watch<AuthProvider>();
    final isAdmin = auth.isAdmin;
    final items   = _navItems(isAdmin);

    return PopScope(
      // Android hardware back: if not on tab 0, go back to tab 0 instead of popping shell
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index != 0) {
          setState(() => _index = 0);
        }
      },
      child: Scaffold(
        body: _screen(isAdmin),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: AppColors.white,
            border: Border(top: BorderSide(color: AppColors.divider)),
            boxShadow: [BoxShadow(color: Color(0x0A000000), blurRadius: 12, offset: Offset(0, -4))],
          ),
          child: SafeArea(
            child: SizedBox(
              height: 64,
              child: Row(
                children: items.asMap().entries.map((e) {
                  final i = e.key; final item = e.value;
                  final isActive = _index == i;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _index = i),
                      behavior: HitTestBehavior.opaque,
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: isActive ? AppColors.primaryTint : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(item.icon, size: 22,
                              color: isActive ? AppColors.secondary : AppColors.textMuted),
                        ),
                        const SizedBox(height: 2),
                        Text(item.label, style: TextStyle(
                          fontSize: 10,
                          color: isActive ? AppColors.secondary : AppColors.textMuted,
                          fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                        )),
                      ]),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem { final IconData icon; final String label; _NavItem(this.icon, this.label); }