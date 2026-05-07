import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:festflow/core/constants/app_constants.dart';
import 'package:festflow/core/network/api_client.dart';
import 'package:festflow/providers/auth_provider.dart';
import 'package:festflow/providers/dashboard_provider.dart';
import 'package:festflow/data/models/models.dart';
import 'package:festflow/presentation/screens/attendee/attendee_screen.dart';
import 'package:festflow/presentation/screens/scanner/scanner_screen.dart';
import 'package:festflow/presentation/screens/reports/reports_screen.dart';
import 'package:festflow/core/services/local_alert_service.dart';

const _blue   = Color(0xFF075B9D);
const _green  = Color(0xFF00A86B);
const _amber  = Color(0xFFD97706);
const _red    = Color(0xFFE53535);
const _bg     = Color(0xFFF0F5FA);
const _dark   = Color(0xFF0B1929);
const _sub    = Color(0xFF94A3B8);
const _border = Color(0xFFE2EBF3);

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<double> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<double>(begin: 28, end: 0)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final dp = context.read<DashboardProvider>();
      dp.fetchDashboard().then((_) { if (mounted) _animCtrl.forward(); });
      dp.startPolling();
    });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    context.read<DashboardProvider>().stopPolling();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final dp   = context.watch<DashboardProvider>();

    if (dp.loading && dp.data == null) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(child: CircularProgressIndicator(color: _blue)),
      );
    }
    if (dp.data == null) {
      return Scaffold(
        backgroundColor: _bg,
        body: _ErrorView(error: dp.error, onRetry: () => dp.fetchDashboard()),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _bg,
        body: AnimatedBuilder(
          animation: _animCtrl,
          builder: (_, child) => Opacity(
            opacity: _fadeAnim.value,
            child: Transform.translate(offset: Offset(0, _slideAnim.value), child: child),
          ),
          child: RefreshIndicator(
            color: _blue,
            onRefresh: () => dp.fetchDashboard(),
            child: CustomScrollView(slivers: [
              SliverToBoxAdapter(child: _Header(auth: auth, dp: dp)),
              SliverToBoxAdapter(child: _StatStrip(stats: dp.data!.stats, dp: dp)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 24, 18, 110),
                sliver: SliverList(delegate: SliverChildListDelegate([
                  if (dp.data!.stats != null) ...[
                    _secTitle('Check-in Progress'),
                    const SizedBox(height: 14),
                    _CheckInCard(stats: dp.data!.stats!),
                    const SizedBox(height: 28),
                  ],
                  _secTitle('Quick Actions'),
                  const SizedBox(height: 14),
                  const _QuickActions(),
                  const SizedBox(height: 28),
                  if (dp.data!.alerts.isNotEmpty) ...[
                    _secRow('Active Alerts', 'View all',
                        () => _showAlertsSheet(context, dp.data!.alerts)),
                    const SizedBox(height: 14),
                    _AlertStack(alerts: dp.data!.alerts),
                    const SizedBox(height: 28),
                  ],
                  if (dp.data!.recentRegistrations?.isNotEmpty == true) ...[
                    _secRow('Recent Registrations', 'See all',
                        () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const AttendeeScreen()))),
                    const SizedBox(height: 14),
                    _RegCards(registrations: dp.data!.recentRegistrations!),
                    const SizedBox(height: 28),
                  ],
                  if (dp.data!.liveStreams?.isNotEmpty == true) ...[
                    _secTitle('Live Now'),
                    const SizedBox(height: 14),
                    _LiveGrid(streams: dp.data!.liveStreams!),
                    const SizedBox(height: 12),
                  ],
                ])),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  void _showAlertsSheet(BuildContext ctx, List<AlertModel> alerts) {
    showModalBottomSheet(
      context: ctx, backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _AlertsSheet(alerts: alerts),
    );
  }
}

// ── HEADER ────────────────────────────────────────────────────────────────────
class _Header extends StatelessWidget {
  final AuthProvider auth;
  final DashboardProvider dp;
  const _Header({required this.auth, required this.dp});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF042D52), Color(0xFF064B8A), Color(0xFF0A72BB), Color(0xFF1E9DD8)],
          stops: [0.0, 0.4, 0.75, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(children: [
          _ring(300, top: -120, right: -80),
          _ring(170, top: -30, right: 40),
          Positioned(bottom: -30, left: 20,
            child: Container(width: 90, height: 90,
              decoration: BoxDecoration(shape: BoxShape.circle,
                  color: const Color(0xFF5CC3F0).withOpacity(0.08)))),
          Positioned.fill(child: CustomPaint(painter: _MeshPainter())),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.13),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.22), width: 1.5),
                  ),
                  child: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('FestFlow',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800,
                          color: Colors.white, letterSpacing: -0.3)),
                  Text(auth.festival?.name ?? '',
                      style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.55)),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ])),
                _RoleBadge(role: auth.user?.role ?? ''),
              ]),
              const SizedBox(height: 28),
              const Text('Book Brahma\nLiterature Festival',
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800,
                      color: Colors.white, letterSpacing: -1.0, height: 1.15)),
              const SizedBox(height: 10),
              Text('Operations Dashboard · Day 1 of 2',
                  style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.55))),
              const SizedBox(height: 18),
              const _LivePill(),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _ring(double size, {double? top, double? right}) => Positioned(
        top: top, right: right,
        child: Container(width: size, height: size,
          decoration: BoxDecoration(shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF5CC3F0).withOpacity(0.12)))));
}

// ── ROLE BADGE ────────────────────────────────────────────────────────────────
class _RoleBadge extends StatelessWidget {
  final String role;
  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    if (role == 'SUPER_ADMIN') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFF7CE45), Color(0xFFE49008)],
              begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: const Color(0xFFE49008).withOpacity(0.5),
              blurRadius: 12, offset: const Offset(0, 3))],
        ),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Text('★ ', style: TextStyle(fontSize: 13, color: Color(0xFF3A1E00))),
          Text('SUPER ADMIN', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800,
              color: Color(0xFF3A1E00), letterSpacing: 0.5)),
        ]),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.3))),
      child: Text(role.replaceAll('_', ' '),
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
              color: Colors.white, letterSpacing: 0.5)),
    );
  }
}

// ── LIVE PILL ─────────────────────────────────────────────────────────────────
class _LivePill extends StatefulWidget {
  const _LivePill();
  @override State<_LivePill> createState() => _LivePillState();
}

class _LivePillState extends State<_LivePill> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _a;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _a = Tween<double>(begin: 1.0, end: 0.3)
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  }

  @override void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xFF00C47A).withOpacity(0.18),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: const Color(0xFF00C47A).withOpacity(0.35)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      FadeTransition(opacity: _a,
        child: Container(width: 9, height: 9,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF00C47A)))),
      const SizedBox(width: 8),
      const Text('Festival is Live',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF00C47A))),
    ]),
  );
}

// ── STAT STRIP — 3 cells only (delegates, checked in, progress) ───────────────
class _StatStrip extends StatelessWidget {
  final DashboardStats? stats;
  final DashboardProvider dp;
  const _StatStrip({this.stats, required this.dp});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: _blue.withOpacity(0.15),
            blurRadius: 40, spreadRadius: 0, offset: const Offset(0, 12))],
      ),
      child: Row(children: [
        _StatCell(
            label: 'DELEGATES',
            value: '${stats?.totalDelegates ?? 0}',
            color: _blue,
            isFirst: true,
            onTap: () => showModalBottomSheet(
              context: context, backgroundColor: Colors.transparent,
              isScrollControlled: true,
              builder: (_) => _DelegatesSheet(
                  title: 'Total Delegates',
                  count: dp.data?.stats?.totalDelegates ?? 0,
                  fallbackList: dp.data?.recentRegistrations ?? []),
            )),
        _StatCell(
            label: 'CHECKED IN',
            value: '${stats?.checkedIn ?? 0}',
            color: _green,
            onTap: () => showModalBottomSheet(
              context: context, backgroundColor: Colors.transparent,
              isScrollControlled: true,
              builder: (_) => _DelegatesSheet(
                  title: 'Checked In',
                  count: dp.data?.stats?.checkedIn ?? 0,
                  fallbackList: dp.data?.recentRegistrations ?? [],
                  checkedInOnly: true),
            )),
        _StatCell(
            label: 'PROGRESS',
            value: '${stats?.percentage?.toStringAsFixed(0) ?? '0'}%',
            color: _amber,
            isLast: true,
            // FIX: was onTap: () {} — now shows a breakdown dialog
            onTap: () {
              final total     = stats?.totalDelegates ?? 0;
              final checkedIn = stats?.checkedIn ?? 0;
              final pending   = total - checkedIn;
              final pct       = stats?.percentage?.toStringAsFixed(1) ?? '0.0';
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  backgroundColor: Colors.white,
                  title: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                          color: _amber.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.bar_chart_rounded, color: _amber, size: 20)),
                    const SizedBox(width: 10),
                    const Text('Check-in Progress',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _dark)),
                  ]),
                  content: Column(mainAxisSize: MainAxisSize.min, children: [
                    // Progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: total > 0 ? checkedIn / total : 0,
                        minHeight: 12,
                        backgroundColor: _amber.withOpacity(0.15),
                        valueColor: const AlwaysStoppedAnimation<Color>(_amber),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text('$pct% complete',
                          style: const TextStyle(fontSize: 12, color: _sub,
                              fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 16),
                    // Stat rows
                    _ProgressRow(label: 'Total Delegates', value: '$total',
                        color: _blue, icon: Icons.people_rounded),
                    const SizedBox(height: 10),
                    _ProgressRow(label: 'Checked In', value: '$checkedIn',
                        color: _green, icon: Icons.check_circle_rounded),
                    const SizedBox(height: 10),
                    _ProgressRow(label: 'Pending', value: '$pending',
                        color: _amber, icon: Icons.hourglass_top_rounded),
                  ]),
                  actions: [
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: _amber,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      child: const Text('Close',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              );
            }),
      ]),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label, value;
  final Color color;
  final bool isFirst, isLast;
  final VoidCallback onTap;

  const _StatCell({
    required this.label, required this.value, required this.color,
    required this.onTap, this.isFirst = false, this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    // Flutter throws if borderRadius + non-uniform border colors are combined.
    // Fix: use ClipRRect for corners, then plain Border (no radius) inside.
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.only(
            topLeft:     isFirst ? const Radius.circular(22) : Radius.zero,
            topRight:    isLast  ? const Radius.circular(22) : Radius.zero,
            bottomLeft:  isFirst ? const Radius.circular(22) : Radius.zero,
            bottomRight: isLast  ? const Radius.circular(22) : Radius.zero,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 4),
            decoration: BoxDecoration(
              // No borderRadius here — ClipRRect handles clipping above
              border: Border(
                bottom: BorderSide(color: color, width: 4),
                left: isFirst
                    ? BorderSide.none
                    : const BorderSide(color: _border, width: 1),
              ),
            ),
            child: Column(children: [
              Text(value,
                  style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      color: color,
                      letterSpacing: -1.5,
                      height: 1)),
              const SizedBox(height: 8),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _sub,
                      letterSpacing: 0.8)),
            ]),
          ),
        ),
      ),
    );
  }
}

// ── CHECK-IN CARD ─────────────────────────────────────────────────────────────
class _CheckInCard extends StatelessWidget {
  final DashboardStats stats;
  const _CheckInCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final pct = (stats.percentage / 100).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF042D52), Color(0xFF075B9D), Color(0xFF1480C8)]),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(children: [
        Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(22),
            child: CustomPaint(painter: _DotPainter()))),
        Row(children: [
          SizedBox(width: 95, height: 95,
            child: CustomPaint(
              painter: _RingPainter(progress: pct),
              child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('${stats.percentage.toStringAsFixed(0)}%',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800,
                        color: Colors.white, height: 1)),
                Text('done', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.55))),
              ])),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${stats.checkedIn} of ${stats.totalDelegates} Delegates\nChecked In',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700,
                    color: Colors.white, height: 1.3)),
            const SizedBox(height: 5),
            Text('Last updated just now',
                style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.50))),
            const SizedBox(height: 14),
            ClipRRect(borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: pct, minHeight: 7,
                backgroundColor: Colors.white.withOpacity(0.18),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white))),
            const SizedBox(height: 12),
            Row(children: [
              _chip('Total', '${stats.totalDelegates}'),
              const SizedBox(width: 18),
              _chip('In', '${stats.checkedIn}'),
              const SizedBox(width: 18),
              _chip('Left', '${stats.totalDelegates - stats.checkedIn}'),
            ]),
          ])),
        ]),
      ]),
    );
  }

  Widget _chip(String l, String v) => RichText(text: TextSpan(
    style: TextStyle(fontSize: 15, color: Colors.white.withOpacity(0.60)),
    children: [TextSpan(text: '$l '),
      TextSpan(text: v, style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white))],
  ));
}

// ── QUICK ACTIONS ─────────────────────────────────────────────────────────────
// ── Quick Actions — stateful so the Alert tile can show an unread badge ───────
class _QuickActions extends StatefulWidget {
  const _QuickActions();
  @override
  State<_QuickActions> createState() => _QuickActionsState();
}

class _QuickActionsState extends State<_QuickActions> {
  int _unreadCount = 0;

  static const _items = [
    {'icon': Icons.qr_code_scanner_rounded, 'label': 'Scan QR',
     'bg': Color(0xFFE8F4FD), 'fg': Color(0xFF075B9D), 'route': 'scan'},
    {'icon': Icons.search_rounded, 'label': 'Search',
     'bg': Color(0xFFF0FDF4), 'fg': Color(0xFF059669), 'route': 'attendee'},
    {'icon': Icons.bar_chart_rounded, 'label': 'Reports',
     'bg': Color(0xFFFFFBEB), 'fg': Color(0xFFD97706), 'route': 'reports'},
    {'icon': Icons.notifications_rounded, 'label': 'Alert',
     'bg': Color(0xFFFFF1F2), 'fg': Color(0xFFE53535), 'route': 'alert'},
  ];

  @override
  void initState() {
    super.initState();
    _refreshUnread();
  }

  Future<void> _refreshUnread() async {
    final auth = context.read<AuthProvider>();
    final role   = auth.user?.role ?? 'ADMIN';
    final userId = auth.user?.id.toString() ?? '';
    final count  = await LocalAlertService.getUnreadCountFor(role, userId);
    if (mounted) setState(() => _unreadCount = count);
  }

  @override
  Widget build(BuildContext context) {
    return Row(children: List.generate(_items.length, (i) {
      final d         = _items[i];
      final isAlert   = d['route'] == 'alert';
      final showBadge = isAlert && _unreadCount > 0;
      return Expanded(child: GestureDetector(
        onTap: () => _tap(context, d['route'] as String),
        child: Container(
          margin: EdgeInsets.only(left: i == 0 ? 0 : 5, right: i == _items.length - 1 ? 0 : 5),
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(color: Colors.white,
            borderRadius: BorderRadius.circular(18), border: Border.all(color: _border),
            boxShadow: [BoxShadow(color: _blue.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 2))]),
          child: Column(children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(width: 52, height: 52,
                decoration: BoxDecoration(color: d['bg'] as Color, borderRadius: BorderRadius.circular(14)),
                child: Icon(d['icon'] as IconData, color: d['fg'] as Color, size: 27)),
              if (showBadge)
                Positioned(
                  top: -4, right: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: _red,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text(
                      _unreadCount > 9 ? '9+' : '$_unreadCount',
                      style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 10),
            Text(d['label'] as String,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _dark),
                textAlign: TextAlign.center),
          ]),
        ),
      ));
    }));
  }

  void _tap(BuildContext ctx, String route) {
    switch (route) {
      case 'scan':
        Navigator.push(ctx, MaterialPageRoute(builder: (_) => const ScannerScreen()));
      case 'attendee':
        Navigator.push(ctx, MaterialPageRoute(builder: (_) => const AttendeeScreen()));
      case 'reports':
        Navigator.push(ctx, MaterialPageRoute(builder: (_) => const ReportsScreen()));
      case 'alert':
        _alertDialog(ctx);
    }
  }

  void _alertDialog(BuildContext ctx) {
    final auth   = ctx.read<AuthProvider>();
    final userId = auth.user?.id.toString() ?? '';
    final role   = auth.user?.role ?? 'ADMIN';
    showModalBottomSheet(
      context: ctx,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _AdminAlertManagerSheet(
        currentUserId: userId,
        currentUserRole: role,
        onChanged: _refreshUnread,
      ),
    ).then((_) => _refreshUnread());
  }
}

// ── ADMIN / SUPER-ADMIN ALERT MANAGER SHEET ───────────────────────────────────
// • Shows all alerts visible to the current user's role.
// • The user can only edit / delete alerts they created themselves.
// • Alerts from the other admin-level role are shown as read-only.
// • Opening the sheet auto-marks visible alerts as "read" for this role.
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
    // Mark all visible (non-own) alerts as read for this role
    for (final a in list) {
      if (a.createdByUserId != widget.currentUserId) {
        await LocalAlertService.markRead(a.id, widget.currentUserRole);
      }
    }
    widget.onChanged?.call();
  }

  bool _isOwner(LocalAlert a) => a.createdByUserId == widget.currentUserId;

  void _addAlert() => _showEditDialog(null);

  void _editAlert(LocalAlert alert) {
    if (!_isOwner(alert)) {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => _AlertReadOnlySheet(alert: alert),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _AlertActionSheet(
        alert: alert,
        onEdit: () {
          Navigator.pop(context);
          _showEditDialog(alert);
        },
        onDelete: () async {
          Navigator.pop(context);
          await LocalAlertService.deleteAlert(alert.id,
              requestingUserId: widget.currentUserId);
          await _load();
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: const Row(children: [
              Icon(Icons.delete_rounded, color: Colors.white, size: 18),
              SizedBox(width: 10),
              Text('Alert deleted'),
            ]),
            backgroundColor: _red, behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ));
        },
      ),
    );
  }

  void _showEditDialog(LocalAlert? existing) {
    final isNew   = existing == null;
    final msgCtrl = TextEditingController(text: existing?.message ?? '');
    String type   = existing?.type ?? 'info';
    bool saving   = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: Colors.white,
          title: Text(isNew ? 'New Alert' : 'Edit Alert',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _dark)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: type,
              decoration: InputDecoration(
                labelText: 'Type',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _blue, width: 2)),
              ),
              items: const [
                DropdownMenuItem(value: 'info',   child: Text('ℹ️  Info')),
                DropdownMenuItem(value: 'urgent', child: Text('⚠️  Urgent')),
              ],
              onChanged: saving ? null : (v) => setDlg(() => type = v ?? 'info'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: msgCtrl,
              maxLines: 3,
              enabled: !saving,
              decoration: InputDecoration(
                hintText: 'Message to all volunteers…',
                hintStyle: const TextStyle(color: _sub, fontSize: 13),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _blue, width: 2)),
              ),
            ),
          ]),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: _sub)),
            ),
            ElevatedButton(
              onPressed: saving ? null : () async {
                final msg = msgCtrl.text.trim();
                if (msg.isEmpty) return;
                setDlg(() => saving = true);
                if (isNew) {
                  await LocalAlertService.addAlert(
                    message:         msg,
                    type:            type,
                    createdByUserId: widget.currentUserId,
                    createdByRole:   widget.currentUserRole,
                  );
                } else {
                  await LocalAlertService.updateAlert(
                    id:               existing!.id,
                    message:          msg,
                    type:             type,
                    requestingUserId: widget.currentUserId,
                  );
                }
                await _load();
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Row(children: [
                    const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    Text(isNew ? 'Alert sent' : 'Alert updated'),
                  ]),
                  backgroundColor: isNew ? _green : _blue,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ));
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: _blue, foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: saving
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Save', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(context).viewInsets.bottom + 32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Center(child: Container(width: 44, height: 4,
            decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 20),
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: _amber.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.notifications_active_rounded, size: 18, color: _amber)),
          const SizedBox(width: 10),
          const Text('Alert Messages',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _dark)),
          const Spacer(),
          GestureDetector(
            onTap: _addAlert,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: _blue, borderRadius: BorderRadius.circular(20)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.add_rounded, size: 16, color: Colors.white),
                SizedBox(width: 4),
                Text('New', style: TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        const Text(
          'Your alerts: tap to edit/delete.  Others\': read-only.',
          style: TextStyle(fontSize: 12, color: _sub),
        ),
        const SizedBox(height: 16),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: CircularProgressIndicator(color: _blue),
          )
        else if (_alerts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(children: [
              Container(padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: _green.withOpacity(0.08), shape: BoxShape.circle),
                  child: Icon(Icons.check_circle_rounded, size: 32, color: _green)),
              const SizedBox(height: 12),
              const Text('No active alerts',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _dark)),
              const SizedBox(height: 4),
              const Text('Tap "+ New" to send an alert to all volunteers.',
                  style: TextStyle(fontSize: 13, color: _sub)),
            ]),
          )
        else
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _alerts.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final a       = _alerts[i];
                final isOwned = _isOwner(a);
                return GestureDetector(
                  onTap: () => _editAlert(a),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: a.isUrgent ? _red.withOpacity(0.06) : _blue.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: (a.isUrgent ? _red : _blue).withOpacity(0.2)),
                    ),
                    child: Row(children: [
                      Icon(a.isUrgent ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
                          size: 18, color: a.isUrgent ? _red : _blue),
                      const SizedBox(width: 10),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.message,
                              style: TextStyle(fontSize: 13,
                                  color: a.isUrgent ? _red : _dark,
                                  fontWeight: FontWeight.w500)),
                          const SizedBox(height: 2),
                          Text(
                            isOwned
                                ? 'You · tap to edit'
                                : '${a.createdByRole == "SUPER_ADMIN" ? "Super Admin" : "Admin"} · read-only',
                            style: TextStyle(fontSize: 11, color: isOwned ? _green : _sub),
                          ),
                        ],
                      )),
                      const SizedBox(width: 8),
                      Icon(
                        isOwned ? Icons.chevron_right_rounded : Icons.lock_outline_rounded,
                        size: 16, color: _sub,
                      ),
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

// ── Read-only alert detail sheet ──────────────────────────────────────────────
class _AlertReadOnlySheet extends StatelessWidget {
  final LocalAlert alert;
  const _AlertReadOnlySheet({required this.alert});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Center(child: Container(width: 44, height: 4,
            decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: alert.isUrgent ? _red.withOpacity(0.06) : _blue.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: (alert.isUrgent ? _red : _blue).withOpacity(0.2)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(alert.isUrgent ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
                size: 18, color: alert.isUrgent ? _red : _blue),
            const SizedBox(width: 10),
            Expanded(child: Text(alert.message,
                style: TextStyle(fontSize: 13, color: alert.isUrgent ? _red : _dark,
                    fontWeight: FontWeight.w500))),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          const Icon(Icons.lock_outline_rounded, size: 14, color: _sub),
          const SizedBox(width: 6),
          Text(
            'Sent by ${alert.createdByRole == "SUPER_ADMIN" ? "Super Admin" : "Admin"} — you can view only',
            style: const TextStyle(fontSize: 12, color: _sub),
          ),
        ]),
        const SizedBox(height: 20),
        SizedBox(width: double.infinity,
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: _border),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Close', style: TextStyle(fontWeight: FontWeight.w700, color: _dark)),
          ),
        ),
      ]),
    );
  }
}

// ── Alert action sheet (edit / delete) ───────────────────────────────────────
class _AlertActionSheet extends StatelessWidget {
  final LocalAlert alert;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _AlertActionSheet({required this.alert, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Center(child: Container(width: 44, height: 4,
            decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: alert.isUrgent ? _red.withOpacity(0.06) : _blue.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: (alert.isUrgent ? _red : _blue).withOpacity(0.2)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(alert.isUrgent ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
                size: 18, color: alert.isUrgent ? _red : _blue),
            const SizedBox(width: 10),
            Expanded(child: Text(alert.message,
                style: TextStyle(fontSize: 13, color: alert.isUrgent ? _red : _dark,
                    fontWeight: FontWeight.w500))),
          ]),
        ),
        const SizedBox(height: 20),
        SizedBox(width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: const Text('Update Message', style: TextStyle(fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _blue, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Delete Message', style: TextStyle(fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              foregroundColor: _red,
              side: BorderSide(color: _red.withOpacity(0.4)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ]),
    );
  }
}

// ── ALERT STACK ───────────────────────────────────────────────────────────────
class _AlertStack extends StatelessWidget {
  final List<AlertModel> alerts;
  const _AlertStack({required this.alerts});

  @override
  Widget build(BuildContext context) => Column(
    children: alerts.map((a) => Padding(
        padding: const EdgeInsets.only(bottom: 10), child: _AlertCard(alert: a))).toList());
}

class _AlertCard extends StatelessWidget {
  final AlertModel alert;
  const _AlertCard({required this.alert});

  @override
  Widget build(BuildContext context) {
    final urgent = alert.isUrgent;
    final strip  = urgent ? _red : _blue;
    final iconBg = urgent ? const Color(0xFFFEF2F2) : const Color(0xFFEBF5FF);
    final chipBg = urgent ? const Color(0xFFFEF2F2) : const Color(0xFFEBF5FF);
    final chipFg = urgent ? const Color(0xFFC41E1E) : const Color(0xFF064F8A);

    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [BoxShadow(color: _blue.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))]),
      child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(width: 4, decoration: BoxDecoration(color: strip,
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)))),
        const SizedBox(width: 14),
        Padding(padding: const EdgeInsets.symmetric(vertical: 15),
          child: Container(width: 44, height: 44,
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
            child: Icon(urgent ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
                color: strip, size: 24))),
        const SizedBox(width: 12),
        Expanded(child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(alert.message, style: const TextStyle(fontSize: 16,
                fontWeight: FontWeight.w600, color: _dark, height: 1.35)),
            const SizedBox(height: 4),
            Text(alert.createdAt.isEmpty ? 'Just now' : alert.createdAt,
                style: const TextStyle(fontSize: 13, color: _sub)),
          ]))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          child: Align(alignment: Alignment.topCenter,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: chipBg, borderRadius: BorderRadius.circular(20)),
              child: Text(urgent ? 'URGENT' : 'INFO',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800,
                      color: chipFg, letterSpacing: 0.5))))),
      ])),
    );
  }
}

// ── RECENT REG CARDS ──────────────────────────────────────────────────────────
class _RegCards extends StatelessWidget {
  final List<RecentRegistration> registrations;
  const _RegCards({required this.registrations});

  static const _grads = [
    [Color(0xFF5CC3F0), Color(0xFF075B9D)],
    [Color(0xFF34D399), Color(0xFF059669)],
    [Color(0xFFFCD34D), Color(0xFFD97706)],
    [Color(0xFFF87171), Color(0xFFDC2626)],
  ];

  static const _badges = {
    'student': [Color(0xFFEBF5FF), Color(0xFF064F8A)],
    'working': [Color(0xFFF0FDF4), Color(0xFF059669)],
    'media':   [Color(0xFFFFFBEB), Color(0xFFD97706)],
    'other':   [Color(0xFFFEF2F2), Color(0xFFDC2626)],
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 175,
      child: ListView.separated(scrollDirection: Axis.horizontal,
        itemCount: registrations.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final r     = registrations[i];
          final grad  = _grads[i % _grads.length];
          final badge = _badges[r.type.toLowerCase()] ?? _badges['other']!;
          return Container(width: 168, padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(color: Colors.white,
              borderRadius: BorderRadius.circular(18), border: Border.all(color: _border),
              boxShadow: [BoxShadow(color: _blue.withOpacity(0.07), blurRadius: 12, offset: const Offset(0, 2))]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(width: 44, height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: grad,
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(13)),
                child: Center(child: Text(
                  r.name.isNotEmpty ? r.name[0].toUpperCase() : '?',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)))),
              const SizedBox(height: 11),
              Text(r.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _dark),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 3),
              Text(r.email, style: const TextStyle(fontSize: 12, color: _sub),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 9),
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: badge[0], borderRadius: BorderRadius.circular(7)),
                child: Text(r.type.toUpperCase(),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                        color: badge[1], letterSpacing: 0.5))),
            ]),
          );
        },
      ),
    );
  }
}

// ── LIVE GRID — 1 stream = full width, 2+ = 2-column grid ───────────────────
class _LiveGrid extends StatelessWidget {
  final List<LiveStream> streams;
  const _LiveGrid({required this.streams});

  @override
  Widget build(BuildContext context) {
    if (streams.length == 1) {
      return _StreamCard(stream: streams.first);
    }
    // 2+ streams → 2-column grid
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: streams.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.85,   // slightly taller than wide for the card
      ),
      itemBuilder: (_, i) => _StreamCard(stream: streams[i], compact: true),
    );
  }
}

// ── STREAM CARD ───────────────────────────────────────────────────────────────
class _StreamCard extends StatelessWidget {
  final LiveStream stream;
  final bool compact; // true when shown in 2-col grid
  const _StreamCard({required this.stream, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          color: const Color(0xFF0B1929),
          borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Thumbnail
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: stream.thumbnailUrl.isNotEmpty
                ? Image.network(
                    stream.thumbnailUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _fallbackThumb(),
                    loadingBuilder: (_, child, progress) =>
                        progress == null ? child : _fallbackThumb(loading: true),
                  )
                : _fallbackThumb(),
          ),
        ),
        // Info row
        Padding(
          padding: EdgeInsets.all(compact ? 10 : 16),
          child: Row(children: [
            Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(stream.title,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: compact ? 13 : 17,
                      fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 3),
              Text('500 watching', style: TextStyle(
                  fontSize: compact ? 11 : 13,
                  color: Colors.white.withOpacity(0.45))),
            ])),
            const SizedBox(width: 6),
            Container(
              padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 12,
                  vertical: compact ? 4 : 6),
              decoration: BoxDecoration(color: _red, borderRadius: BorderRadius.circular(8)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.circle, color: Colors.white, size: 6),
                const SizedBox(width: 4),
                Text('LIVE', style: TextStyle(
                    fontSize: compact ? 10 : 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.white, letterSpacing: 1)),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _fallbackThumb({bool loading = false}) => Container(
        color: const Color(0xFF1A3558),
        child: Center(
          child: loading
              ? const CircularProgressIndicator(color: Colors.white54, strokeWidth: 2)
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 48, height: 48,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [_blue, Color(0xFF5CC3F0)],
                          begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.live_tv_rounded, color: Colors.white, size: 24)),
                  const SizedBox(height: 8),
                  Text('Live Stream', style: TextStyle(
                      fontSize: 12, color: Colors.white.withOpacity(0.5))),
                ]),
        ),
      );
}

// ── BOTTOM SHEETS ─────────────────────────────────────────────────────────────

// Delegates sheet — fetches all from /attendees.php
class _DelegatesSheet extends StatefulWidget {
  final String title;
  final int count;
  final bool checkedInOnly;
  final List<RecentRegistration> fallbackList;
  const _DelegatesSheet({
    required this.title,
    required this.count,
    required this.fallbackList,
    this.checkedInOnly = false,
  });

  @override
  State<_DelegatesSheet> createState() => _DelegatesSheetState();
}

class _DelegatesSheetState extends State<_DelegatesSheet> {
  List<_PersonRow> _list = [];
  bool _loading = true;
  String? _error;
  bool _usingFallback = false;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; _usingFallback = false; });

    // Try real API
    final endpoint = widget.checkedInOnly
        ? '${AppConstants.attendeesEndpoint}?filter=checked_in'
        : AppConstants.attendeesEndpoint;

    final res = await ApiClient.get(endpoint);
    if (!mounted) return;

    if (res.success && res.data != null) {
      final raw = res.data!;
      List<dynamic> items = [];
      if      (raw['data']      is List) items = raw['data']      as List;
      else if (raw['attendees'] is List) items = raw['attendees'] as List;
      else if (raw['delegates'] is List) items = raw['delegates'] as List;

      if (items.isNotEmpty) {
        final attendees = items
            .map((e) => AttendeeModel.fromJson(e as Map<String, dynamic>))
            .toList();
        final filtered = widget.checkedInOnly
            ? attendees.where((a) => a.checkedIn).toList()
            : attendees;
        setState(() {
          _list    = filtered.map((a) => _PersonRow(
              name: a.name, email: a.email,
              type: a.type, checkedIn: a.checkedIn)).toList();
          _loading = false;
        });
        return;
      }
    }

    // Fallback to dashboard recent_registrations
    if (!widget.checkedInOnly) {
      setState(() {
        _list = widget.fallbackList.map((r) => _PersonRow(
            name: r.name, email: r.email,
            type: r.type, checkedIn: false)).toList();
        _loading       = false;
        _usingFallback = true;
      });
    } else {
      // For checked-in, we can't filter from recent_registrations (no flag)
      setState(() {
        _list    = [];
        _loading = false;
        _error   = 'Full attendee list not available yet.\nAsk your backend dev to build /attendees.php';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayCount = widget.checkedInOnly ? widget.count
        : (_usingFallback ? widget.count : _list.length);

    return Container(
      decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      padding: EdgeInsets.fromLTRB(22, 14, 22, 22 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 44, height: 4,
            decoration: BoxDecoration(color: _border, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 22),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(widget.title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _dark)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
                color: widget.checkedInOnly ? const Color(0xFFECFDF5) : const Color(0xFFEBF5FF),
                borderRadius: BorderRadius.circular(22)),
            child: Text('$displayCount total',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                    color: widget.checkedInOnly ? _green : _blue))),
        ]),
        if (_usingFallback) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
                color: _amber.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: const Row(children: [
              Icon(Icons.info_outline_rounded, size: 14, color: _amber),
              SizedBox(width: 6),
              Expanded(child: Text('Showing recent registrations only',
                  style: TextStyle(fontSize: 12, color: _amber))),
            ]),
          ),
        ],
        const SizedBox(height: 16),
        Flexible(child: _loading
            ? const Center(child: Padding(padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: _blue)))
            : _error != null
                ? Center(child: Padding(padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.cloud_off_rounded, color: _sub, size: 40),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center,
                          style: const TextStyle(color: _sub, fontSize: 13, height: 1.5)),
                      const SizedBox(height: 16),
                      TextButton(onPressed: _fetch,
                          child: const Text('Retry', style: TextStyle(color: _blue))),
                    ])))
                : _list.isEmpty
                    ? const Center(child: Padding(padding: EdgeInsets.all(40),
                        child: Text('No data available',
                            style: TextStyle(color: _sub, fontSize: 15))))
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: _list.length,
                        separatorBuilder: (_, __) => const Divider(height: 1, color: _border),
                        itemBuilder: (_, i) => _PersonRowWidget(p: _list[i]))),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(
                  builder: (_) => AttendeeScreen(
                      initialFilter: widget.checkedInOnly ? 'Checked In' : 'All')));
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: widget.checkedInOnly ? _green : _blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            child: Text(widget.checkedInOnly ? 'View Checked In' : 'View All Attendees',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)))),
      ]),
    );
  }
}

class _PersonRow {
  final String name, email, type;
  final bool checkedIn;
  const _PersonRow({required this.name, required this.email,
      required this.type, required this.checkedIn});
}

class _PersonRowWidget extends StatelessWidget {
  final _PersonRow p;
  const _PersonRowWidget({required this.p});

  static const _typeColors = {
    'student': Color(0xFF075B9D),
    'working': Color(0xFF059669),
    'media':   Color(0xFFD97706),
    'other':   Color(0xFFE53535),
  };

  @override
  Widget build(BuildContext context) {
    final tc = _typeColors[p.type.toLowerCase()] ?? _sub;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Container(width: 44, height: 44,
          decoration: BoxDecoration(
              color: tc.withOpacity(0.12), borderRadius: BorderRadius.circular(13)),
          child: Center(child: Text(
            p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tc)))),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.name, style: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w600, color: _dark)),
          Text(p.email, style: const TextStyle(fontSize: 12, color: _sub),
              maxLines: 1, overflow: TextOverflow.ellipsis),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
                color: tc.withOpacity(0.10), borderRadius: BorderRadius.circular(8)),
            child: Text(p.type.toUpperCase(),
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: tc))),
          const SizedBox(height: 4),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 7, height: 7,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    color: p.checkedIn ? _green : _sub)),
            const SizedBox(width: 5),
            Text(p.checkedIn ? 'Checked In' : 'Pending',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                    color: p.checkedIn ? _green : _sub)),
          ]),
        ]),
      ]),
    );
  }
}

class _AlertsSheet extends StatelessWidget {
  final List<AlertModel> alerts;
  const _AlertsSheet({required this.alerts});

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    padding: const EdgeInsets.fromLTRB(22, 14, 22, 32),
    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.78),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Center(child: Container(width: 44, height: 4,
          decoration: BoxDecoration(color: _border, borderRadius: BorderRadius.circular(2)))),
      const SizedBox(height: 22),
      const Text('Active Alerts', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _dark)),
      const SizedBox(height: 18),
      Flexible(child: ListView.separated(shrinkWrap: true,
        itemCount: alerts.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _AlertCard(alert: alerts[i]))),
    ]),
  );
}

// ── HELPERS ───────────────────────────────────────────────────────────────────
Widget _secTitle(String t) => Text(t,
    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _dark));

Widget _secRow(String title, String link, VoidCallback onTap) =>
    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _dark)),
      GestureDetector(onTap: onTap,
          child: Text(link, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600,
              color: Color(0xFF5CC3F0)))),
    ]);

class _ErrorView extends StatelessWidget {
  final String? error;
  final VoidCallback onRetry;
  const _ErrorView({this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(padding: const EdgeInsets.all(22),
          decoration: const BoxDecoration(color: Color(0xFFFEF2F2), shape: BoxShape.circle),
          child: const Icon(Icons.cloud_off_rounded, size: 44, color: _red)),
      const SizedBox(height: 18),
      Text(error ?? 'Failed to load dashboard',
          style: const TextStyle(fontSize: 16, color: _sub), textAlign: TextAlign.center),
      const SizedBox(height: 22),
      ElevatedButton.icon(onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 20), label: const Text('Retry'),
          style: ElevatedButton.styleFrom(backgroundColor: _blue, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
    ]),
  ));
}

// ── PAINTERS ──────────────────────────────────────────────────────────────────
class _MeshPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withOpacity(0.04)..strokeWidth = 1.5;
    for (int i = 0; i < 6; i++) {
      final x = size.width * 0.6 + i * 18.0;
      canvas.drawLine(Offset(x, -40), Offset(x - 80, size.height + 40), p);
    }
  }
  @override bool shouldRepaint(_) => false;
}

class _DotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF5CC3F0).withOpacity(0.10);
    const s = 18.0;
    for (double x = 0; x < size.width; x += s)
      for (double y = 0; y < size.height; y += s)
        canvas.drawCircle(Offset(x, y), 1, p);
  }
  @override bool shouldRepaint(_) => false;
}

class _RingPainter extends CustomPainter {
  final double progress;
  const _RingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2, r = size.width / 2 - 5;
    canvas.drawCircle(Offset(cx, cy), r, Paint()
      ..color = Colors.white.withOpacity(0.15)
      ..strokeWidth = 8 ..style = PaintingStyle.stroke);
    if (progress > 0) {
      canvas.drawArc(Rect.fromCircle(center: Offset(cx, cy), radius: r),
        -math.pi / 2, 2 * math.pi * progress, false,
        Paint()..color = Colors.white ..strokeWidth = 8
            ..style = PaintingStyle.stroke ..strokeCap = StrokeCap.round);
    }
  }
  @override bool shouldRepaint(_RingPainter o) => o.progress != progress;
}
// ── Progress Row Widget ───────────────────────────────────────────────────────
// Used in the PROGRESS stat card dialog to show Total / Checked In / Pending
class _ProgressRow extends StatelessWidget {
  final String label, value;
  final Color color;
  final IconData icon;
  const _ProgressRow({
    required this.label, required this.value,
    required this.color, required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                color: _dark))),
        Text(value,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800,
                color: color)),
      ]),
    );
  }
}