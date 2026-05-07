import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:festflow/core/theme/app_theme.dart';
import 'package:festflow/core/constants/app_constants.dart';
import 'package:festflow/providers/auth_provider.dart';
import 'package:festflow/presentation/widgets/common/common_widgets.dart';
import 'package:festflow/presentation/screens/auth/login_screen.dart';
import 'package:festflow/core/network/api_client.dart';
import 'package:festflow/core/services/local_alert_service.dart';
import 'package:festflow/core/services/local_user_service.dart';

const _blue  = Color(0xFF075B9D);
const _green = Color(0xFF00A86B);
const _amber = Color(0xFFD97706);
const _red   = Color(0xFFE53535);
const _dark  = Color(0xFF0B1929);
const _sub   = Color(0xFF94A3B8);
const _border= Color(0xFFE2EBF3);
const _bg    = Color(0xFFF0F5FA);

class SettingsScreen extends StatefulWidget {
  final bool isTab;
  const SettingsScreen({super.key, this.isTab = false});
  @override State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsOn = true;
  bool _vibrateOn       = true;
  bool _beepOn          = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _notificationsOn = prefs.getBool('setting_notifications') ?? true;
        _vibrateOn       = prefs.getBool('setting_vibrate')       ?? true;
        _beepOn          = prefs.getBool('setting_beep')          ?? true;
      });
    }
  }

  Future<void> _saveSetting(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        // NEW: use SizedBox.shrink() instead of null for isTab
        leading: widget.isTab
    ? null
    : IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: _dark),
        onPressed: () {
          final navigator = Navigator.of(context);

          if (navigator.canPop()) {
            navigator.pop(); // normal case
          } else {
            Navigator.pushReplacementNamed(context, '/home'); // fallback
          }
        },
      ),
        title: const Text('Settings',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _dark)),
      ),
      body: ListView(padding: const EdgeInsets.all(18), children: [

        // ── Profile card ────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFF042D52), Color(0xFF064B8A), Color(0xFF1E9DD8)],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [BoxShadow(
                color: _blue.withOpacity(0.3), blurRadius: 18, offset: const Offset(0, 6))],
          ),
          child: Row(children: [
            Container(
              width: 62, height: 62,
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withOpacity(0.25))),
              child: Center(child: Text(
                user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : '?',
                style: const TextStyle(
                    color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800))),
            ),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(user?.name ?? '',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 3),
              Text('@${user?.username ?? ''}',
                  style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.6))),
              const SizedBox(height: 8),
              RoleBadge(role: user?.role ?? ''),
            ])),
          ]),
        ),
        const SizedBox(height: 28),

        // ── Festival ────────────────────────────────────────────────────────
        _sectionLabel('Festival'),
        _tile(
          icon: Icons.festival_rounded,
          title: auth.festival?.name ?? '—',
          subtitle: auth.festival?.code,
          color: _blue,
        ),
        const SizedBox(height: 22),

        // ── App Settings ────────────────────────────────────────────────────
        _sectionLabel('App Settings'),
        _tile(
          icon: Icons.notifications_none_rounded,
          title: 'Notifications',
          trailing: Switch(
            value: _notificationsOn,
            activeColor: _blue,
            onChanged: (v) {
              setState(() => _notificationsOn = v);
              _saveSetting('setting_notifications', v);
            },
          ),
        ),
        _tile(
          icon: Icons.vibration_rounded,
          title: 'Vibration on Scan',
          trailing: Switch(
            value: _vibrateOn,
            activeColor: _blue,
            onChanged: (v) {
              setState(() => _vibrateOn = v);
              _saveSetting('setting_vibrate', v);
            },
          ),
        ),
        _tile(
          icon: Icons.volume_up_rounded,
          title: 'Beep on Scan',
          trailing: Switch(
            value: _beepOn,
            activeColor: _blue,
            onChanged: (v) {
              setState(() => _beepOn = v);
              _saveSetting('setting_beep', v);
            },
          ),
        ),
        const SizedBox(height: 22),

        // ── Admin Tools ─────────────────────────────────────────────────────
        if (auth.isAdmin) ...[
          _sectionLabel('Admin Tools'),
          _tile(
            icon: Icons.manage_accounts_rounded,
            title: 'Manage Users',
            arrow: true,
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const UserManagementScreen())),
          ),
          _tile(
            icon: Icons.notifications_active_rounded,
            title: 'Alert Messages',
            arrow: true,
            onTap: () => _openAlertManager(context),
          ),
          const SizedBox(height: 22),
        ],

        // ── Account ─────────────────────────────────────────────────────────
        _sectionLabel('Account'),
        _tile(
          icon: Icons.info_outline_rounded,
          title: 'App Version',
          subtitle: 'FestFlow v1.0.0',
        ),
        _tile(
          icon: Icons.logout_rounded,
          title: 'Sign Out',
          color: _red,
          onTap: () => _logoutDialog(context),
        ),
        const SizedBox(height: 40),
      ]),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Widget _sectionLabel(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(title, style: const TextStyle(
        fontSize: 12, fontWeight: FontWeight.w700,
        color: _sub, letterSpacing: 0.9)),
  );

  Widget _tile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    bool arrow = false,
    Color? color,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border),
          boxShadow: [BoxShadow(
              color: _blue.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: (color ?? _blue).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: color ?? _blue)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600,
                color: color ?? _dark)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: _sub)),
            ],
          ])),
          if (trailing != null) trailing,
          if (arrow) const Icon(Icons.chevron_right_rounded, size: 18, color: _sub),
        ]),
      ),
    );
  }

  // ── Change Password → volunteer: blocked alert ────────────────────────────
  void _changePasswordAlert(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        icon: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: _red.withOpacity(0.1), shape: BoxShape.circle),
          child: const Icon(Icons.lock_outline_rounded, color: _red, size: 28),
        ),
        title: const Text('Change Password',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _dark)),
        content: const Text(
          'You cannot change the Password.\nContact the Festival Admin.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: _sub, height: 1.5),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
                backgroundColor: _red, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('OK', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // ── Change Password → admin/super admin: actual form ──────────────────────
  void _changePasswordDialog(BuildContext context) {
    final currentCtrl = TextEditingController();
    final newCtrl     = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew     = true;
    bool obscureConfirm = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: Colors.white,
          icon: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: _blue.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.lock_reset_rounded, color: _blue, size: 28),
          ),
          title: const Text('Change Password',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _dark)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            _passField(
              controller: currentCtrl,
              label: 'Current Password',
              obscure: obscureCurrent,
              onToggle: () => setDlgState(() => obscureCurrent = !obscureCurrent),
            ),
            const SizedBox(height: 12),
            _passField(
              controller: newCtrl,
              label: 'New Password',
              obscure: obscureNew,
              onToggle: () => setDlgState(() => obscureNew = !obscureNew),
            ),
            const SizedBox(height: 12),
            _passField(
              controller: confirmCtrl,
              label: 'Confirm New Password',
              obscure: obscureConfirm,
              onToggle: () => setDlgState(() => obscureConfirm = !obscureConfirm),
            ),
          ]),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: _sub)),
            ),
            ElevatedButton(
              onPressed: () {
                if (newCtrl.text != confirmCtrl.text) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Passwords do not match'),
                    backgroundColor: _red,
                    behavior: SnackBarBehavior.floating,
                  ));
                  return;
                }
                if (newCtrl.text.length < 6) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Password must be at least 6 characters'),
                    backgroundColor: _red,
                    behavior: SnackBarBehavior.floating,
                  ));
                  return;
                }
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Password changed successfully'),
                  backgroundColor: _green,
                  behavior: SnackBarBehavior.floating,
                ));
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: _blue, foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              child: const Text('Update', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _passField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
  }) =>
      TextField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: _dark),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: _sub, fontSize: 13),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _blue, width: 2)),
          suffixIcon: IconButton(
            icon: Icon(obscure ? Icons.visibility_off : Icons.visibility,
                color: _sub, size: 20),
            onPressed: onToggle,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      );

  void _logoutDialog(BuildContext context) {
    showDialog(context: context, builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      title: const Text('Sign Out',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _dark)),
      content: const Text('Are you sure you want to sign out?',
          style: TextStyle(color: _sub, fontSize: 14)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: _sub))),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            await context.read<AuthProvider>().logout();
            if (context.mounted) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            }
          },
          style: ElevatedButton.styleFrom(
              backgroundColor: _red, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          child: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ));
  }

  // NEW: passes currentUserId and currentUserRole to the sheet
  void _openAlertManager(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        final auth = context.read<AuthProvider>();
        return _AdminAlertManagerSheet(
          currentUserId:   auth.user?.id.toString() ?? '',
          currentUserRole: auth.user?.role ?? 'ADMIN',
          onChanged: () => setState(() {}),
        );
      },
    );
  }
}

// ── User Management Screen ─────────────────────────────────────────────────────
// Fully local — no server needed. Uses LocalUserService (SharedPreferences).
// Super Admin: see all users, add any role, long-press non-super-admin to reset password.
// Admin: read-only view.
class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});
  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  List<LocalUser> _users = [];
  bool _loading = true;

  static const _roleOrder = [
    AppConstants.roleSuperAdmin,
    AppConstants.roleAdmin,
    AppConstants.roleVolunteer,
    AppConstants.roleEntryVolunteer,
    AppConstants.roleEntryInfoVolunteer,
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; });

    // 1. Load locally created users
    final localUsers = await LocalUserService.getUsers();
    final localUsernames = localUsers.map((u) => u.username.toLowerCase()).toSet();

    // 2. Try to fetch server users and merge
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(AppConstants.tokenKey) ?? '';

      final uri = Uri.parse('${AppConstants.baseUrl}${AppConstants.usersEndpoint}');
      final response = await http.get(uri, headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token.isNotEmpty && token != '__local__')
          'Authorization': 'Bearer $token',
      }).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        List<dynamic> items = [];
        if (decoded is List) {
          items = decoded;
        } else if (decoded is Map) {
          for (final key in ['users', 'data', 'list', 'records', 'result']) {
            if (decoded[key] is List) { items = decoded[key] as List; break; }
          }
          if (items.isEmpty) {
            for (final val in (decoded as Map).values) {
              if (val is List && val.isNotEmpty) { items = val; break; }
            }
          }
        }

        for (final item in items) {
          if (item is! Map) continue;
          final m     = item as Map<String, dynamic>;
          final uname = (m['username']?.toString() ?? '').toLowerCase();
          if (uname.isEmpty || localUsernames.contains(uname)) continue;

          String rawRole = (m['role']?.toString() ?? '').toUpperCase().trim();
          String role;
          if (rawRole.contains('SUPER'))        role = AppConstants.roleSuperAdmin;
          else if (rawRole == 'ADMIN')           role = AppConstants.roleAdmin;
          else if (rawRole.contains('INFO'))     role = AppConstants.roleEntryInfoVolunteer;
          else if (rawRole.contains('ENTRY'))    role = AppConstants.roleEntryVolunteer;
          else if (rawRole.contains('VOLUNTEER'))role = AppConstants.roleVolunteer;
          else                                   role = AppConstants.roleVolunteer;

          final isActive = (m['is_active'] ?? m['active'] ?? m['status'] ?? 1);
          localUsers.add(LocalUser(
            id:           'api_${m['id']?.toString() ?? uname}',
            name:         m['name']?.toString() ?? m['full_name']?.toString() ?? uname,
            username:     uname,
            role:         role,
            passwordHash: '',
            isActive:     isActive != 0 && isActive != false && isActive != 'false' && isActive != '0',
          ));
          localUsernames.add(uname);
        }
      }
    } catch (e) {
      debugPrint('Manage Users API fetch failed: $e');
    }

    localUsers.sort((a, b) {
      final ai = _roleOrder.indexOf(a.role);
      final bi = _roleOrder.indexOf(b.role);
      final ri = (ai < 0 ? 99 : ai).compareTo(bi < 0 ? 99 : bi);
      if (ri != 0) return ri;
      return a.name.compareTo(b.name);
    });

    if (mounted) setState(() { _users = localUsers; _loading = false; });
  }

  // ── Add user ───────────────────────────────────────────────────────────────
  void _addUser(BuildContext context) {
    final isSuperAdmin = context.read<AuthProvider>().isSuperAdmin;
    if (!isSuperAdmin) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _AddUserSheet(onAdded: _load),
    );
  }

  // ── Long-press → reset password ────────────────────────────────────────────
  void _onLongPress(BuildContext context, LocalUser user) {
    final me = context.read<AuthProvider>().user;
    final isSuperAdmin = context.read<AuthProvider>().isSuperAdmin;
    if (!isSuperAdmin) return;
    if (me?.id == user.id) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Use "Change Password" in Settings to change your own password.'),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ResetPasswordSheet(user: user, onReset: _load),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSuperAdmin = context.watch<AuthProvider>().isSuperAdmin;

    final Map<String, List<LocalUser>> grouped = {};
    for (final u in _users) {
      grouped.putIfAbsent(u.role, () => []).add(u);
    }
    final orderedRoles = _roleOrder.where(grouped.containsKey).toList();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: _dark),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Manage Users',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _dark)),
        actions: [
          if (isSuperAdmin)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: GestureDetector(
                onTap: () => _addUser(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                      color: _blue,
                      borderRadius: BorderRadius.circular(20)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.person_add_rounded, size: 16, color: Colors.white),
                    SizedBox(width: 5),
                    Text('Add', style: TextStyle(
                        fontSize: 13, color: Colors.white,
                        fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _blue))
          : _users.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.people_outline_rounded, size: 48, color: _sub),
                  const SizedBox(height: 12),
                  const Text('No users yet',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _dark)),
                  const SizedBox(height: 6),
                  if (isSuperAdmin)
                    const Text('Tap "+ Add" to create the first user.',
                        style: TextStyle(fontSize: 13, color: _sub)),
                ]))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: _blue,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      if (isSuperAdmin)
                        Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                              color: _blue.withOpacity(0.06),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _blue.withOpacity(0.15))),
                          child: const Row(children: [
                            Icon(Icons.info_outline_rounded, size: 15, color: _blue),
                            SizedBox(width: 8),
                            Expanded(child: Text(
                                'Long-press any Admin or Volunteer to reset their password.',
                                style: TextStyle(fontSize: 12, color: _blue))),
                          ]),
                        ),
                      for (final role in orderedRoles) ...[
                        _roleHeader(role),
                        ...grouped[role]!.map((u) => _UserTile(
                          user: u,
                          isSuperAdmin: isSuperAdmin,
                          onLongPress: () => _onLongPress(context, u),
                          onToggleActive: isSuperAdmin
                              ? (val) async {
                                  await LocalUserService.setActive(u.id, val);
                                  await _load();
                                }
                              : null,
                        )),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _roleHeader(String role) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(_roleLabel(role),
        style: const TextStyle(
            fontSize: 11, fontWeight: FontWeight.w700,
            color: _sub, letterSpacing: 0.9)),
  );

  static String _roleLabel(String role) => switch (role) {
    AppConstants.roleSuperAdmin         => 'SUPER ADMIN',
    AppConstants.roleAdmin              => 'ADMIN',
    AppConstants.roleVolunteer          => 'VOLUNTEER',
    AppConstants.roleEntryVolunteer     => 'ENTRY VOLUNTEER',
    AppConstants.roleEntryInfoVolunteer => 'ENTRY INFO VOLUNTEER',
    _                                   => role,
  };
}

// ── User tile ─────────────────────────────────────────────────────────────────
class _UserTile extends StatelessWidget {
  final LocalUser  user;
  final bool       isSuperAdmin;
  final VoidCallback            onLongPress;
  final ValueChanged<bool>?     onToggleActive;
  const _UserTile({
    required this.user,
    required this.isSuperAdmin,
    required this.onLongPress,
    this.onToggleActive,
  });

  static Color _roleColor(String role) => switch (role) {
    AppConstants.roleSuperAdmin => const Color(0xFF7C3AED),
    AppConstants.roleAdmin      => _blue,
    _                           => _green,
  };

  @override
  Widget build(BuildContext context) {
    final color = _roleColor(user.role);
    final canLongPress =
        isSuperAdmin && user.role != AppConstants.roleSuperAdmin;

    return GestureDetector(
      onLongPress: canLongPress ? onLongPress : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border),
          boxShadow: [BoxShadow(
              color: _blue.withOpacity(0.04),
              blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          // Avatar
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(13)),
            child: Center(child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
              style: TextStyle(color: color,
                  fontWeight: FontWeight.w800, fontSize: 18),
            )),
          ),
          const SizedBox(width: 12),
          // Name + username
          Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(user.name,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700, color: _dark)),
            Text('@${user.username}',
                style: const TextStyle(fontSize: 12, color: _sub)),
          ])),
          // Role badge
          RoleBadge(role: user.role),
          const SizedBox(width: 8),
          // Active toggle (super admin only)
          if (onToggleActive != null)
            Switch(
              value: user.isActive,
              activeColor: _green,
              onChanged: onToggleActive,
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: user.isActive
                      ? _green.withOpacity(0.1)
                      : _sub.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8)),
              child: Text(user.isActive ? 'Active' : 'Inactive',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: user.isActive ? _green : _sub)),
            ),
        ]),
      ),
    );
  }
}

// ── Add User Sheet ─────────────────────────────────────────────────────────────
class _AddUserSheet extends StatefulWidget {
  final VoidCallback onAdded;
  const _AddUserSheet({required this.onAdded});
  @override
  State<_AddUserSheet> createState() => _AddUserSheetState();
}

class _AddUserSheetState extends State<_AddUserSheet> {
  final _nameCtrl     = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _passCtrl     = TextEditingController();
  final _confirmCtrl  = TextEditingController();
  String _role        = AppConstants.roleVolunteer;
  bool   _loading     = false;
  bool   _obscureP    = true;
  bool   _obscureC    = true;
  String? _error;

  static const _roles = [
    AppConstants.roleSuperAdmin,
    AppConstants.roleAdmin,
    AppConstants.roleVolunteer,
    AppConstants.roleEntryVolunteer,
    AppConstants.roleEntryInfoVolunteer,
  ];

  static String _roleLabel(String r) => switch (r) {
    AppConstants.roleSuperAdmin         => 'Super Admin',
    AppConstants.roleAdmin              => 'Admin',
    AppConstants.roleVolunteer          => 'Volunteer',
    AppConstants.roleEntryVolunteer     => 'Entry Volunteer',
    AppConstants.roleEntryInfoVolunteer => 'Entry Info Volunteer',
    _                                   => r,
  };

  @override
  void dispose() {
    _nameCtrl.dispose(); _usernameCtrl.dispose();
    _passCtrl.dispose(); _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name     = _nameCtrl.text.trim();
    final username = _usernameCtrl.text.trim();
    final pass     = _passCtrl.text;
    final confirm  = _confirmCtrl.text;

    if (pass != confirm) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }

    setState(() { _loading = true; _error = null; });
    final err = await LocalUserService.addUser(
      name: name, username: username, role: _role, password: pass,
    );
    if (!mounted) return;

    if (err != null) {
      setState(() { _loading = false; _error = err; });
      return;
    }

    Navigator.pop(context);
    widget.onAdded();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: const [
        Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
        SizedBox(width: 10),
        Text('User added — they can now log in'),
      ]),
      backgroundColor: _green,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Handle
            Center(child: Container(width: 44, height: 4,
                decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            // Header
            Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: _blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.person_add_rounded, size: 18, color: _blue)),
              const SizedBox(width: 10),
              const Text('Add New User',
                  style: TextStyle(fontSize: 17,
                      fontWeight: FontWeight.w800, color: _dark)),
            ]),
            const SizedBox(height: 20),

            // Role dropdown
            DropdownButtonFormField<String>(
              value: _role,
              decoration: InputDecoration(
                labelText: 'Role',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _blue, width: 2)),
              ),
              items: _roles.map((r) => DropdownMenuItem(
                  value: r, child: Text(_roleLabel(r)))).toList(),
              onChanged: _loading ? null : (v) => setState(() => _role = v ?? _role),
            ),
            const SizedBox(height: 12),

            // Full name
            _field(_nameCtrl, 'Full Name', Icons.badge_outlined),
            const SizedBox(height: 12),

            // Username
            _field(_usernameCtrl, 'Username', Icons.alternate_email_rounded,
                hint: 'e.g. john_doe (lowercase)'),
            const SizedBox(height: 12),

            // Password
            TextField(
              controller: _passCtrl,
              obscureText: _obscureP,
              enabled: !_loading,
              decoration: InputDecoration(
                labelText: 'Password',
                hintText: 'At least 4 characters',
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                suffixIcon: IconButton(
                    icon: Icon(_obscureP
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined, size: 18),
                    onPressed: () => setState(() => _obscureP = !_obscureP)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _blue, width: 2)),
              ),
            ),
            const SizedBox(height: 12),

            // Confirm password
            TextField(
              controller: _confirmCtrl,
              obscureText: _obscureC,
              enabled: !_loading,
              decoration: InputDecoration(
                labelText: 'Confirm Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                suffixIcon: IconButton(
                    icon: Icon(_obscureC
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined, size: 18),
                    onPressed: () => setState(() => _obscureC = !_obscureC)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _blue, width: 2)),
              ),
            ),

            // Error
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: _red.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _red.withOpacity(0.3))),
                child: Row(children: [
                  const Icon(Icons.error_outline_rounded, color: _red, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_error!,
                      style: const TextStyle(
                          fontSize: 12, color: _red,
                          fontWeight: FontWeight.w500))),
                ]),
              ),
            ],
            const SizedBox(height: 20),

            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _save,
                style: ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14))),
                child: _loading
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Save & Create User',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, IconData icon,
      {String? hint}) =>
      TextField(
        controller: ctrl,
        enabled: !_loading,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 12, color: _sub),
          prefixIcon: Icon(icon, size: 18),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _blue, width: 2)),
        ),
      );
}

// ── Reset Password Sheet ───────────────────────────────────────────────────────
class _ResetPasswordSheet extends StatefulWidget {
  final LocalUser  user;
  final VoidCallback onReset;
  const _ResetPasswordSheet({required this.user, required this.onReset});
  @override
  State<_ResetPasswordSheet> createState() => _ResetPasswordSheetState();
}

class _ResetPasswordSheetState extends State<_ResetPasswordSheet> {
  final _newCtrl     = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool  _loading     = false;
  bool  _obscureN    = true;
  bool  _obscureC    = true;
  String? _error;

  @override
  void dispose() {
    _newCtrl.dispose(); _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final newPass = _newCtrl.text;
    final confirm = _confirmCtrl.text;

    if (newPass != confirm) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }

    setState(() { _loading = true; _error = null; });
    final err = await LocalUserService.resetPassword(widget.user.id, newPass);
    if (!mounted) return;

    if (err != null) {
      setState(() { _loading = false; _error = err; });
      return;
    }

    Navigator.pop(context);
    widget.onReset();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.lock_reset_rounded, color: Colors.white, size: 18),
        const SizedBox(width: 10),
        Text('Password reset for @${widget.user.username}'),
      ]),
      backgroundColor: _blue,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Handle
          Center(child: Container(width: 44, height: 4,
              decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 20),

          // Header
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: _amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.lock_reset_rounded, size: 18, color: _amber)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              const Text('Reset Password',
                  style: TextStyle(fontSize: 17,
                      fontWeight: FontWeight.w800, color: _dark)),
              Text('for @${widget.user.username}',
                  style: const TextStyle(fontSize: 12, color: _sub)),
            ])),
          ]),
          const SizedBox(height: 20),

          // New password
          TextField(
            controller: _newCtrl,
            obscureText: _obscureN,
            enabled: !_loading,
            decoration: InputDecoration(
              labelText: 'New Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
              suffixIcon: IconButton(
                  icon: Icon(_obscureN
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined, size: 18),
                  onPressed: () => setState(() => _obscureN = !_obscureN)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _blue, width: 2)),
            ),
          ),
          const SizedBox(height: 12),

          // Confirm
          TextField(
            controller: _confirmCtrl,
            obscureText: _obscureC,
            enabled: !_loading,
            decoration: InputDecoration(
              labelText: 'Confirm New Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
              suffixIcon: IconButton(
                  icon: Icon(_obscureC
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined, size: 18),
                  onPressed: () => setState(() => _obscureC = !_obscureC)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _blue, width: 2)),
            ),
          ),

          // Error
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: _red.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _red.withOpacity(0.3))),
              child: Row(children: [
                const Icon(Icons.error_outline_rounded, color: _red, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(_error!,
                    style: const TextStyle(
                        fontSize: 12, color: _red,
                        fontWeight: FontWeight.w500))),
              ]),
            ),
          ],
          const SizedBox(height: 20),

          // Two action buttons
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _loading ? null : () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                    foregroundColor: _sub,
                    side: BorderSide(color: _sub.withOpacity(0.4)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14))),
                child: const Text('Cancel',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _loading ? null : _save,
                style: ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14))),
                child: _loading
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Confirm Reset',
                        style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

// ── Admin Alert Manager Sheet ─────────────────────────────────────────────────
// NEW: role-aware alert manager.
// • Shows all alerts visible to the current user's role.
// • Only the creator can edit / delete their own alerts.
// • Alerts from other roles are shown read-only.
// • Opening the sheet marks all visible (non-own) alerts as read.
class _AdminAlertManagerSheet extends StatefulWidget {
  final String currentUserId;
  final String currentUserRole;
  final VoidCallback? onChanged;
  const _AdminAlertManagerSheet({
    required this.currentUserId,
    required this.currentUserRole,
    this.onChanged,
  });
  @override
  State<_AdminAlertManagerSheet> createState() => _AdminAlertManagerSheetState();
}

class _AdminAlertManagerSheetState extends State<_AdminAlertManagerSheet> {
  List<LocalAlert> _alerts = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final list = await LocalAlertService.getAlertsFor(widget.currentUserRole);
    if (mounted) setState(() { _alerts = list; _loading = false; });
    // Mark non-own alerts as read
    for (final a in list) {
      if (a.createdByUserId != widget.currentUserId) {
        await LocalAlertService.markRead(a.id, widget.currentUserRole);
      }
    }
    widget.onChanged?.call();
  }

  bool _isOwner(LocalAlert a) => a.createdByUserId == widget.currentUserId;

  // ── Add new alert ────────────────────────────────────────────────────────
  void _addAlert() {
    _showAlertDialog(
      title: 'New Alert',
      initialMessage: '',
      initialType: 'info',
      existingId: null,
      onSave: (msg, type) async {
        await LocalAlertService.addAlert(
          message:         msg,
          type:            type,
          createdByUserId: widget.currentUserId,
          createdByRole:   widget.currentUserRole,
        );
        await _load();
        widget.onChanged?.call();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: const Row(children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              SizedBox(width: 10),
              Text('Alert sent to all volunteers'),
            ]),
            backgroundColor: _green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ));
        }
      },
    );
  }

  // ── Tap an existing alert ────────────────────────────────────────────────
  void _editAlert(LocalAlert alert) {
    // Read-only view for alerts not created by this user
    if (!_isOwner(alert)) {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => Container(
          decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Center(child: Container(width: 44, height: 4,
                decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: alert.isUrgent
                    ? _red.withOpacity(0.06)
                    : _blue.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: (alert.isUrgent ? _red : _blue).withOpacity(0.2)),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(
                    alert.isUrgent
                        ? Icons.warning_amber_rounded
                        : Icons.info_outline_rounded,
                    size: 18,
                    color: alert.isUrgent ? _red : _blue),
                const SizedBox(width: 10),
                Expanded(child: Text(alert.message,
                    style: TextStyle(
                        fontSize: 13,
                        color: alert.isUrgent ? _red : _dark,
                        fontWeight: FontWeight.w500))),
              ]),
            ),
            const SizedBox(height: 12),
            Row(children: [
              const Icon(Icons.lock_outline_rounded, size: 14, color: _sub),
              const SizedBox(width: 6),
              Text(
                'Sent by ${alert.createdByRole == "SUPER_ADMIN" ? "Super Admin" : "Admin"} — read-only',
                style: const TextStyle(fontSize: 12, color: _sub),
              ),
            ]),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFE2EBF3)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Close',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Color(0xFF0B1929))),
              ),
            ),
          ]),
        ),
      );
      return;
    }

    // Editable: show action sheet for own alerts
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _AlertActionSheet(
        alert: alert,
        onEdit: () {
          Navigator.pop(context);
          _showAlertDialog(
            title: 'Edit Alert',
            initialMessage: alert.message,
            initialType: alert.type,
            existingId: alert.id,
            onSave: (msg, type) async {
              await LocalAlertService.updateAlert(
                id:               alert.id,
                message:          msg,
                type:             type,
                requestingUserId: widget.currentUserId,
              );
              await _load();
              widget.onChanged?.call();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: const Row(children: [
                    Icon(Icons.edit_rounded, color: Colors.white, size: 18),
                    SizedBox(width: 10),
                    Text('Alert updated'),
                  ]),
                  backgroundColor: _blue,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ));
              }
            },
          );
        },
        onDelete: () async {
          Navigator.pop(context);
          await LocalAlertService.deleteAlert(
              alert.id, requestingUserId: widget.currentUserId);
          await _load();
          widget.onChanged?.call();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: const Row(children: [
                Icon(Icons.delete_rounded, color: Colors.white, size: 18),
                SizedBox(width: 10),
                Text('Alert deleted'),
              ]),
              backgroundColor: _red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ));
          }
        },
      ),
    );
  }

  // ── Shared add/edit dialog ───────────────────────────────────────────────
  void _showAlertDialog({
    required String title,
    required String initialMessage,
    required String initialType,
    required String? existingId,
    required Future<void> Function(String msg, String type) onSave,
  }) {
    showDialog(
      context: context,
      builder: (_) => _AlertEditDialog(
        title: title,
        initialMessage: initialMessage,
        initialType: initialType,
        onSave: onSave,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.fromLTRB(
          20, 14, 20, MediaQuery.of(context).viewInsets.bottom + 32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Handle
        Center(child: Container(width: 44, height: 4,
            decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 20),

        // Header row
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: _amber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.notifications_active_rounded,
                size: 18, color: _amber)),
          const SizedBox(width: 10),
          const Text('Alert Messages',
              style: TextStyle(fontSize: 17,
                  fontWeight: FontWeight.w800, color: _dark)),
          const Spacer(),
          GestureDetector(
            onTap: _addAlert,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                  color: _blue,
                  borderRadius: BorderRadius.circular(20)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.add_rounded, size: 16, color: Colors.white),
                SizedBox(width: 4),
                Text('New', style: TextStyle(
                    fontSize: 13, color: Colors.white,
                    fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        const Text('Tap any alert to edit or delete it.',
            style: TextStyle(fontSize: 12, color: _sub)),
        const SizedBox(height: 16),

        // List
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: CircularProgressIndicator(color: _blue),
          )
        else if (_alerts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: _green.withOpacity(0.08), shape: BoxShape.circle),
                child: Icon(Icons.check_circle_rounded, size: 32, color: _green)),
              const SizedBox(height: 12),
              const Text('No active alerts',
                  style: TextStyle(fontSize: 15,
                      fontWeight: FontWeight.w700, color: _dark)),
              const SizedBox(height: 4),
              const Text('Tap "+ New" to send an alert to all volunteers.',
                  style: TextStyle(fontSize: 13, color: _sub)),
            ]),
          )
        else
          ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _alerts.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final a = _alerts[i];
                final isOwn = _isOwner(a);
                return GestureDetector(
                  onTap: () => _editAlert(a),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: a.isUrgent
                          ? _red.withOpacity(0.06)
                          : _blue.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: (a.isUrgent ? _red : _blue).withOpacity(0.2)),
                    ),
                    child: Row(children: [
                      Icon(
                          a.isUrgent
                              ? Icons.warning_amber_rounded
                              : Icons.info_outline_rounded,
                          size: 18,
                          color: a.isUrgent ? _red : _blue),
                      const SizedBox(width: 10),
                      Expanded(child: Text(a.message,
                          style: TextStyle(
                              fontSize: 13,
                              color: a.isUrgent ? _red : _dark,
                              fontWeight: FontWeight.w500))),
                      const SizedBox(width: 8),
                      // Show lock icon for read-only alerts, chevron for own
                      Icon(
                          isOwn
                              ? Icons.chevron_right_rounded
                              : Icons.lock_outline_rounded,
                          size: 16,
                          color: _sub),
                    ]),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 8),
      ]),
    );
  }
}

// ── Action sheet: Edit / Delete ───────────────────────────────────────────────
class _AlertActionSheet extends StatelessWidget {
  final LocalAlert alert;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _AlertActionSheet({
    required this.alert,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Handle
        Center(child: Container(width: 44, height: 4,
            decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 20),

        // Alert preview
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: alert.isUrgent
                ? _red.withOpacity(0.06)
                : _blue.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: (alert.isUrgent ? _red : _blue).withOpacity(0.2)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(
                alert.isUrgent
                    ? Icons.warning_amber_rounded
                    : Icons.info_outline_rounded,
                size: 18,
                color: alert.isUrgent ? _red : _blue),
            const SizedBox(width: 10),
            Expanded(child: Text(alert.message,
                style: TextStyle(
                    fontSize: 13,
                    color: alert.isUrgent ? _red : _dark,
                    fontWeight: FontWeight.w500))),
          ]),
        ),
        const SizedBox(height: 20),

        // Edit button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: const Text('Update Message',
                style: TextStyle(fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Delete button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Delete Message',
                style: TextStyle(fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              foregroundColor: _red,
              side: BorderSide(color: _red.withOpacity(0.4)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ]),
    );
  }
}

// ── Shared add / edit dialog ──────────────────────────────────────────────────
class _AlertEditDialog extends StatefulWidget {
  final String title;
  final String initialMessage;
  final String initialType;
  final Future<void> Function(String msg, String type) onSave;
  const _AlertEditDialog({
    required this.title,
    required this.initialMessage,
    required this.initialType,
    required this.onSave,
  });
  @override
  State<_AlertEditDialog> createState() => _AlertEditDialogState();
}

class _AlertEditDialogState extends State<_AlertEditDialog> {
  late final TextEditingController _ctrl;
  late String _type;
  bool _loading = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialMessage);
    _type = widget.initialType;
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _save() async {
    final msg = _ctrl.text.trim();
    if (msg.isEmpty) {
      setState(() => _errorMsg = 'Please enter a message.');
      return;
    }
    setState(() { _loading = true; _errorMsg = null; });
    await widget.onSave(msg, _type);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      title: Text(widget.title,
          style: const TextStyle(
              fontSize: 18, fontWeight: FontWeight.w800, color: _dark)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        // Type dropdown
        DropdownButtonFormField<String>(
          value: _type,
          decoration: InputDecoration(
            labelText: 'Type',
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _blue, width: 2)),
          ),
          items: const [
            DropdownMenuItem(value: 'info',   child: Text('ℹ️  Info')),
            DropdownMenuItem(value: 'urgent', child: Text('⚠️  Urgent')),
          ],
          onChanged: _loading
              ? null
              : (v) => setState(() => _type = v ?? 'info'),
        ),
        const SizedBox(height: 12),

        // Message field
        TextField(
          controller: _ctrl,
          maxLines: 3,
          enabled: !_loading,
          decoration: InputDecoration(
            hintText: 'Message to all volunteers…',
            hintStyle: const TextStyle(color: _sub, fontSize: 13),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _blue, width: 2)),
          ),
        ),

        // Error
        if (_errorMsg != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _red.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _red.withOpacity(0.3)),
            ),
            child: Row(children: [
              const Icon(Icons.error_outline_rounded, color: _red, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text(_errorMsg!,
                  style: const TextStyle(
                      fontSize: 12, color: _red,
                      fontWeight: FontWeight.w500))),
            ]),
          ),
        ],
      ]),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: _sub)),
        ),
        ElevatedButton(
          onPressed: _loading ? null : _save,
          style: ElevatedButton.styleFrom(
              backgroundColor: _blue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
          child: _loading
              ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2))
              : const Text('Save',
                  style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}