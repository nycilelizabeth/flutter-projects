// lib/presentation/screens/dashboard/volunteer_dashboard_screen.dart
//
// Fully redesigned professional volunteer dashboard.
// — Alerts: LocalAlertService (SharedPreferences), polled every 30 s
// — Today's Scans: live from ScannerProvider.todayScans (incremented on every scan)
// — Offline Queue: shows unsynced scans; auto-syncs when back online; tap to force-sync

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:festflow/core/theme/app_theme.dart';
import 'package:festflow/core/constants/app_constants.dart';
import 'package:festflow/core/services/local_alert_service.dart';
import 'package:festflow/providers/auth_provider.dart';
import 'package:festflow/providers/scanner_provider.dart';
import 'package:festflow/presentation/widgets/common/common_widgets.dart';
import 'package:festflow/presentation/screens/attendee/attendee_screen.dart';
import 'package:festflow/presentation/screens/scanner/scanner_screen.dart';

// ── Colours (match admin palette for consistency) ─────────────────────────────
const _blue   = Color(0xFF075B9D);
const _green  = Color(0xFF00A86B);
const _amber  = Color(0xFFD97706);
const _red    = Color(0xFFE53535);
const _dark   = Color(0xFF0B1929);
const _sub    = Color(0xFF94A3B8);
const _border = Color(0xFFE2EBF3);
const _bg     = Color(0xFFF0F5FA);

class VolunteerDashboardScreen extends StatefulWidget {
  final VoidCallback onScanTap;
  const VolunteerDashboardScreen({super.key, required this.onScanTap});
  @override
  State<VolunteerDashboardScreen> createState() => _VolunteerDashboardScreenState();
}

class _VolunteerDashboardScreenState extends State<VolunteerDashboardScreen>
    with SingleTickerProviderStateMixin {
  List<LocalAlert> _localAlerts = [];
  Set<String>      _readIds    = {};   // IDs the volunteer has acknowledged
  Timer? _pollTimer;
  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<double>   _slideAnim;

  @override
  void initState() {
    super.initState();

    // Entry animation
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<double>(begin: 24, end: 0)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));

    _loadAlerts().then((_) => _animCtrl.forward());
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) => _loadAlerts());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAlerts() async {
    final auth    = context.read<AuthProvider>();
    final role    = auth.user?.role ?? 'VOLUNTEER';
    final userId  = auth.user?.id.toString() ?? '';
    final alerts  = await LocalAlertService.getAlertsFor(role);
    final readIds = await LocalAlertService.getReadIds(role);
    if (mounted) setState(() {
      _localAlerts = alerts;
      _readIds     = readIds;
    });
  }

  // Called when volunteer taps "Got it" on an alert
  Future<void> _markRead(String alertId) async {
    final auth   = context.read<AuthProvider>();
    final role   = auth.user?.role ?? 'VOLUNTEER';
    await LocalAlertService.markRead(alertId, role);
    final readIds = await LocalAlertService.getReadIds(role);
    if (mounted) setState(() => _readIds = readIds);
  }

  void _onSearchTap() =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AttendeeScreen()));

  void _onInfoScanTap() {
    context.read<ScannerProvider>().setMode(AppConstants.scannerModeInfo);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const ScannerScreen()));
  }

  void _onAlertsTap() => showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => _LocalAlertsSheet(
            initialAlerts: _localAlerts,
            readIds: _readIds,
            viewerRole: context.read<AuthProvider>().user?.role ?? 'VOLUNTEER',
            onRefresh: _loadAlerts,
            onMarkRead: _markRead),
      );

  @override
  Widget build(BuildContext context) {
    final auth    = context.watch<AuthProvider>();
    final scanner = context.watch<ScannerProvider>();
    final pending = scanner.offlineQueue.where((s) => !s.synced).length;
    final unread           = _localAlerts.where((a) => !_readIds.contains(a.id)).toList();
    final unreadCount      = unread.length;
    final hasUnreadUrgent  = unread.any((a) => a.isUrgent);
    // keep for backward compat with header
    final hasUrgent        = hasUnreadUrgent;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: _bg,
        body: AnimatedBuilder(
          animation: _animCtrl,
          builder: (_, child) => Opacity(
            opacity: _fadeAnim.value,
            child: Transform.translate(
                offset: Offset(0, _slideAnim.value), child: child),
          ),
          child: Column(children: [
            // ── Offline banner ─────────────────────────────────────────────
            if (!scanner.isOnline) const OfflineBanner(),

            // ── Gradient header ────────────────────────────────────────────
            _Header(
              auth:       auth,
              alertCount: unreadCount,
              hasUrgent:  hasUnreadUrgent,
              onAlertTap: _onAlertsTap,
            ),

            // ── Body ───────────────────────────────────────────────────────
            Expanded(
              child: RefreshIndicator(
                color: _blue,
                onRefresh: _loadAlerts,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 100),
                  children: [

                    // ── Stats row ─────────────────────────────────────────
                    _StatsRow(scanner: scanner, pending: pending),
                    const SizedBox(height: 20),

                    // ── Offline sync card (only when pending > 0) ─────────
                    if (pending > 0) ...[
                      _OfflineSyncCard(scanner: scanner, pending: pending),
                      const SizedBox(height: 20),
                    ],

                    // ── Big scan button ───────────────────────────────────
                    _ScanCTA(onTap: widget.onScanTap),
                    const SizedBox(height: 20),

                    // ── Quick actions ─────────────────────────────────────
                    _sectionLabel('Quick Actions'),
                    const SizedBox(height: 12),
                    _QuickActions(
                      onSearch:   _onSearchTap,
                      onInfoScan: _onInfoScanTap,
                      onAlerts:   _onAlertsTap,
                      alertCount: unreadCount,
                      hasUrgent:  hasUnreadUrgent,
                    ),

                    // ── Alert banners (urgent first, below quick actions) ──
                    if (_localAlerts.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      _sectionLabel('Alerts'),
                      const SizedBox(height: 12),
                      ...() {
                        final sorted = [..._localAlerts]
                          ..sort((a, b) => (b.isUrgent ? 1 : 0) - (a.isUrgent ? 1 : 0));
                        return sorted.take(2).map<Widget>((a) => _AlertRow(
                          alert: a,
                          isRead: _readIds.contains(a.id),
                          onTap: () => _showAlertDetail(
                            context, a,
                            onRead: () => _markRead(a.id),
                          ),
                        )).toList();
                      }(),
                      if (_localAlerts.length > 2)
                        _MoreAlertsChip(
                          count: _localAlerts.length - 2,
                          onTap: _onAlertsTap,
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── SECTION LABEL ─────────────────────────────────────────────────────────────
Widget _sectionLabel(String t) => Text(t,
    style: const TextStyle(
        fontSize: 13, fontWeight: FontWeight.w700,
        color: _sub, letterSpacing: 0.7));

// ── GRADIENT HEADER ───────────────────────────────────────────────────────────
class _Header extends StatelessWidget {
  final AuthProvider auth;
  final int          alertCount;
  final bool         hasUrgent;
  final VoidCallback onAlertTap;
  const _Header({
    required this.auth, required this.alertCount,
    required this.hasUrgent, required this.onAlertTap,
  });

  @override
  Widget build(BuildContext context) {
    final name = auth.user?.name ?? 'Volunteer';
    final fest = auth.festival?.name ?? '';
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good Morning' : hour < 17 ? 'Good Afternoon' : 'Good Evening';

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF042D52), Color(0xFF064B8A), Color(0xFF0A72BB)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(children: [
          // decorative rings
          Positioned(top: -60, right: -40,
              child: _ring(200)),
          Positioned(top: 10, right: 60,
              child: _ring(100)),
          Positioned.fill(child: CustomPaint(painter: _MeshPainter())),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Top row: avatar + festival name + alert bell
              Row(children: [
                // Avatar
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: Colors.white.withOpacity(0.25)),
                  ),
                  child: Center(child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'V',
                    style: const TextStyle(color: Colors.white,
                        fontSize: 20, fontWeight: FontWeight.w800),
                  )),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(greeting,
                      style: TextStyle(fontSize: 12,
                          color: Colors.white.withOpacity(0.55))),
                  Text(name,
                      style: const TextStyle(fontSize: 17,
                          fontWeight: FontWeight.w800, color: Colors.white),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ])),
                // Alert bell
                GestureDetector(
                  onTap: alertCount > 0 ? onAlertTap : null,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: alertCount > 0
                          ? (hasUrgent ? _red.withOpacity(0.25) : Colors.white.withOpacity(0.12))
                          : Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: Colors.white.withOpacity(0.15)),
                    ),
                    child: Stack(clipBehavior: Clip.none, children: [
                      Icon(
                        alertCount > 0
                            ? Icons.notifications_rounded
                            : Icons.notifications_none_rounded,
                        color: hasUrgent ? _red : Colors.white,
                        size: 22,
                      ),
                      if (alertCount > 0)
                        Positioned(
                          right: -4, top: -4,
                          child: Container(
                            width: 16, height: 16,
                            decoration: BoxDecoration(
                                color: hasUrgent ? _red : _amber,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: const Color(0xFF064B8A), width: 1.5)),
                            child: Center(child: Text(
                              alertCount > 9 ? '9+' : '$alertCount',
                              style: const TextStyle(
                                  fontSize: 8, color: Colors.white,
                                  fontWeight: FontWeight.w800),
                            )),
                          ),
                        ),
                    ]),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              // Festival name + role badge
              Row(children: [
                const Icon(Icons.festival_rounded,
                    size: 14, color: Color(0xFF5CC3F0)),
                const SizedBox(width: 6),
                Expanded(child: Text(fest,
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFF5CC3F0),
                        fontWeight: FontWeight.w600),
                    maxLines: 1, overflow: TextOverflow.ellipsis)),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.2))),
                  child: const Text('VOLUNTEER',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                          color: Colors.white, letterSpacing: 0.8)),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _ring(double size) => Container(
      width: size, height: size,
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
              color: const Color(0xFF5CC3F0).withOpacity(0.10))));
}

// ── STATS ROW ─────────────────────────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  final ScannerProvider scanner;
  final int pending;
  const _StatsRow({required this.scanner, required this.pending});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      // Today's Scans
      Expanded(child: _StatCard(
        icon: Icons.qr_code_rounded,
        label: "Today's Scans",
        value: '${scanner.todayScans}',
        color: _blue,
        subtitle: scanner.todayScans == 1 ? 'delegate' : 'delegates',
      )),
      const SizedBox(width: 12),
      // Offline Queue
      Expanded(child: _StatCard(
        icon: pending > 0 ? Icons.cloud_upload_rounded : Icons.cloud_done_rounded,
        label: 'Offline Queue',
        value: '$pending',
        color: pending > 0 ? _amber : _green,
        subtitle: pending > 0 ? 'pending sync' : 'all synced',
        pulse: pending > 0,
      )),
    ]);
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String   label;
  final String   value;
  final Color    color;
  final String   subtitle;
  final bool     pulse;
  const _StatCard({
    required this.icon, required this.label, required this.value,
    required this.color, required this.subtitle, this.pulse = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
        boxShadow: [BoxShadow(
            color: color.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 16, color: color),
          ),
          if (pulse) ...[
            const Spacer(),
            _PulseDot(color: color),
          ],
        ]),
        const SizedBox(height: 12),
        Text(value,
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900,
                color: color, height: 1, letterSpacing: -1)),
        const SizedBox(height: 2),
        Text(subtitle,
            style: const TextStyle(fontSize: 11, color: _sub,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(fontSize: 12, color: _dark,
                fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

// ── PULSING DOT for offline queue ─────────────────────────────────────────────
class _PulseDot extends StatefulWidget {
  final Color color;
  const _PulseDot({required this.color});
  @override State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
  }
  @override void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, __) => Container(
      width: 8, height: 8,
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color.withOpacity(0.4 + 0.6 * _c.value)),
    ),
  );
}

// ── OFFLINE SYNC CARD ─────────────────────────────────────────────────────────
class _OfflineSyncCard extends StatelessWidget {
  final ScannerProvider scanner;
  final int pending;
  const _OfflineSyncCard({required this.scanner, required this.pending});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: scanner.isSyncing ? null : () => scanner.syncOfflineScans(),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _amber.withOpacity(0.06),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _amber.withOpacity(0.25)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: _amber.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12)),
            child: scanner.isSyncing
                ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: _amber))
                : const Icon(Icons.cloud_upload_rounded,
                    size: 20, color: _amber),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(scanner.isSyncing ? 'Syncing…' : '$pending Scan${pending == 1 ? '' : 's'} Pending',
                style: const TextStyle(fontSize: 14,
                    fontWeight: FontWeight.w700, color: _dark)),
            const SizedBox(height: 2),
            Text(scanner.isSyncing
                ? 'Uploading offline scans to server'
                : 'Tap to sync to server now',
                style: const TextStyle(fontSize: 12, color: _sub)),
          ])),
          if (!scanner.isSyncing)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: _amber,
                  borderRadius: BorderRadius.circular(20)),
              child: const Text('Sync',
                  style: TextStyle(fontSize: 12, color: Colors.white,
                      fontWeight: FontWeight.w700)),
            ),
        ]),
      ),
    );
  }
}

// ── SCAN CTA ──────────────────────────────────────────────────────────────────
class _ScanCTA extends StatefulWidget {
  final VoidCallback onTap;
  const _ScanCTA({required this.onTap});
  @override State<_ScanCTA> createState() => _ScanCTAState();
}

class _ScanCTAState extends State<_ScanCTA> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double>   _ring;

  @override
  void initState() {
    super.initState();
    _c    = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat();
    _ring = CurvedAnimation(parent: _c, curve: Curves.easeInOut);
  }
  @override void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        height: 160,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF042D52), Color(0xFF075B9D), Color(0xFF1480C8)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(
              color: _blue.withOpacity(0.35),
              blurRadius: 24, offset: const Offset(0, 10))],
        ),
        child: Stack(children: [
          // dot texture
          Positioned.fill(child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: CustomPaint(painter: _DotPainter()))),
          // animated ring behind icon
          Center(child: AnimatedBuilder(
            animation: _ring,
            builder: (_, child) => Stack(alignment: Alignment.center, children: [
              // outer pulsing ring
              Transform.scale(
                scale: 1.0 + 0.25 * _ring.value,
                child: Opacity(
                  opacity: 1.0 - _ring.value,
                  child: Container(
                    width: 90, height: 90,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2)),
                  ),
                ),
              ),
              child!,
            ]),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.3))),
                child: const Icon(Icons.qr_code_scanner_rounded,
                    size: 30, color: Colors.white),
              ),
              const SizedBox(height: 12),
              const Text('TAP TO SCAN',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900,
                      color: Colors.white, letterSpacing: 2.5)),
              const SizedBox(height: 3),
              Text('Check in delegates',
                  style: TextStyle(fontSize: 12,
                      color: Colors.white.withOpacity(0.6))),
            ]),
          )),
        ]),
      ),
    );
  }
}

// ── QUICK ACTIONS ─────────────────────────────────────────────────────────────
class _QuickActions extends StatelessWidget {
  final VoidCallback onSearch, onInfoScan, onAlerts;
  final int  alertCount;
  final bool hasUrgent;
  const _QuickActions({
    required this.onSearch, required this.onInfoScan, required this.onAlerts,
    required this.alertCount, required this.hasUrgent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      _ActionTile(
        icon:  Icons.search_rounded,
        label: 'Search',
        bg:    const Color(0xFFEFF6FF),
        fg:    _blue,
        onTap: onSearch,
      ),
      const SizedBox(width: 10),
      _ActionTile(
        icon:  Icons.document_scanner_rounded,
        label: 'Info Scan',
        bg:    const Color(0xFFF0FDF4),
        fg:    _green,
        onTap: onInfoScan,
      ),
      const SizedBox(width: 10),
      // ── Redesigned Alerts tile ────────────────────────────────────────────
      Expanded(child: _AlertsActionTile(
        alertCount: alertCount,
        hasUrgent:  hasUrgent,
        onTap:      onAlerts,
      )),
    ]);
  }
}

// ── ALERTS ACTION TILE ────────────────────────────────────────────────────────
class _AlertsActionTile extends StatefulWidget {
  final int          alertCount;
  final bool         hasUrgent;
  final VoidCallback onTap;
  const _AlertsActionTile({
    required this.alertCount,
    required this.hasUrgent,
    required this.onTap,
  });
  @override State<_AlertsActionTile> createState() => _AlertsActionTileState();
}

class _AlertsActionTileState extends State<_AlertsActionTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  late Animation<double>   _scale;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _scale = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
    );
    if (widget.alertCount > 0) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_AlertsActionTile old) {
    super.didUpdateWidget(old);
    if (widget.alertCount > 0 && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (widget.alertCount == 0 && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.reset();
    }
  }

  @override
  void dispose() { _pulse.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final accentColor = widget.hasUrgent ? _red : _amber;
    final hasAlerts   = widget.alertCount > 0;

    // Gradient shifts: warm amber when calm, deeper red-amber when urgent
    final gradStart = widget.hasUrgent
        ? const Color(0xFFFFECEC)
        : const Color(0xFFFFF8EC);
    final gradEnd = widget.hasUrgent
        ? const Color(0xFFFFDEDE)
        : const Color(0xFFFFF3DC);

    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [gradStart, gradEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: accentColor.withOpacity(hasAlerts ? 0.30 : 0.15),
          ),
          boxShadow: hasAlerts
              ? [BoxShadow(
                  color: accentColor.withOpacity(0.14),
                  blurRadius: 10, offset: const Offset(0, 4))]
              : [],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [

          // ── Icon in glowing ring ─────────────────────────────────────
          Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
            // Outer glow ring (animated when alerts present)
            if (hasAlerts)
              AnimatedBuilder(
                animation: _scale,
                builder: (_, __) => Transform.scale(
                  scale: _scale.value,
                  child: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accentColor.withOpacity(
                          0.10 * (2.0 - _scale.value)), // fades as it grows
                    ),
                  ),
                ),
              ),

            // Inner filled circle
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    accentColor,
                    accentColor.withOpacity(0.75),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withOpacity(0.35),
                    blurRadius: 8, offset: const Offset(0, 3)),
                ],
              ),
              child: Icon(
                widget.hasUrgent
                    ? Icons.warning_amber_rounded
                    : Icons.notifications_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),

            // Count badge on top-right of the ring
            if (hasAlerts)
              Positioned(
                right: -2, top: -4,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 17),
                  height: 17,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: widget.hasUrgent ? _red : const Color(0xFF92400E),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: gradStart, width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      widget.alertCount > 9 ? '9+' : '${widget.alertCount}',
                      style: const TextStyle(
                          fontSize: 9, color: Colors.white,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ),
          ]),

          const SizedBox(height: 7),

          // ── Label ────────────────────────────────────────────────────
          Text('Alerts',
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w800,
                  color: widget.hasUrgent
                      ? const Color(0xFF7F1D1D)
                      : const Color(0xFF92400E))),

          // ── "NEW" pill, only when there are active alerts ────────────
          if (hasAlerts) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.hasUrgent ? 'URGENT' : 'NEW',
                style: const TextStyle(
                    fontSize: 8, color: Colors.white,
                    fontWeight: FontWeight.w900, letterSpacing: 0.5),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String   label;
  final Color    bg, fg;
  final VoidCallback onTap;
  const _ActionTile({
    required this.icon, required this.label,
    required this.bg, required this.fg, required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Expanded(child: GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border),
          boxShadow: [BoxShadow(
              color: fg.withOpacity(0.06), blurRadius: 8,
              offset: const Offset(0, 2))]),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
              color: bg, borderRadius: BorderRadius.circular(11)),
          child: Icon(icon, size: 20, color: fg),
        ),
        const SizedBox(height: 7),
        Text(label,
            style: TextStyle(fontSize: 11,
                fontWeight: FontWeight.w700, color: fg)),
      ]),
    ),
  ));
}

// ── ALERT ROW (inline preview — rich card style) ─────────────────────────────
class _AlertRow extends StatelessWidget {
  final LocalAlert   alert;
  final bool         isRead;
  final VoidCallback onTap;
  const _AlertRow({required this.alert, required this.onTap, this.isRead = false});

  @override
  Widget build(BuildContext context) {
    final isUrgent = alert.isUrgent;
    // Read alerts use muted palette; unread use vivid
    final accentColor = isUrgent ? _red   : _blue;
    final fadedColor  = isUrgent ? const Color(0xFF9E4141) : const Color(0xFF4A7FAD);
    final iconBg      = isUrgent ? const Color(0xFFFFECEC) : const Color(0xFFE8F2FB);

    // Parse createdAt for a friendly time label
    String timeLabel = '';
    try {
      final dt  = DateTime.parse(alert.createdAt).toLocal();
      final now = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inMinutes < 1)       timeLabel = 'Just now';
      else if (diff.inMinutes < 60) timeLabel = '${diff.inMinutes}m ago';
      else if (diff.inHours   < 24) timeLabel = '${diff.inHours}h ago';
      else                          timeLabel = '${diff.inDays}d ago';
    } catch (_) {}

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: isRead ? Colors.white : (isUrgent ? const Color(0xFFFFF5F5) : const Color(0xFFF0F7FF)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isRead
                ? const Color(0xFFE2EBF3)
                : accentColor.withOpacity(isUrgent ? 0.30 : 0.22),
            width: isRead ? 1 : 1.5,
          ),
          boxShadow: isRead ? [] : [
            BoxShadow(
              color: accentColor.withOpacity(0.08),
              blurRadius: 12, offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // ── Icon column ────────────────────────────────────────────
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: isRead ? const Color(0xFFF4F6F9) : iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isUrgent ? Icons.warning_amber_rounded : Icons.campaign_rounded,
                size: 20,
                color: isRead ? _sub : accentColor,
              ),
            ),
            const SizedBox(width: 12),

            // ── Text column ────────────────────────────────────────────
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  // Type badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: isRead
                          ? const Color(0xFFF0F3F7)
                          : accentColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isUrgent ? 'URGENT' : 'INFO',
                      style: TextStyle(
                        fontSize: 9, fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: isRead ? _sub : accentColor,
                      ),
                    ),
                  ),
                  const Spacer(),
                  // Unread dot
                  if (!isRead)
                    Container(
                      width: 8, height: 8,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  if (timeLabel.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text(timeLabel,
                        style: const TextStyle(fontSize: 10, color: _sub,
                            fontWeight: FontWeight.w500)),
                  ],
                ]),
                const SizedBox(height: 6),
                Text(
                  alert.message,
                  style: TextStyle(
                    fontSize: 13,
                    color: isRead ? _sub : _dark,
                    fontWeight: isRead ? FontWeight.w500 : FontWeight.w600,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (isRead) ...[
                  const SizedBox(height: 6),
                  Row(children: [
                    Icon(Icons.check_circle_outline_rounded, size: 12, color: _green),
                    const SizedBox(width: 4),
                    const Text('Acknowledged', style: TextStyle(fontSize: 10,
                        color: _green, fontWeight: FontWeight.w600)),
                  ]),
                ],
              ],
            )),

            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, size: 18,
                color: isRead ? const Color(0xFFCCD6E0) : accentColor.withOpacity(0.5)),
          ]),
        ),
      ),
    );
  }
}

// ── MORE ALERTS CHIP ──────────────────────────────────────────────────────────
class _MoreAlertsChip extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _MoreAlertsChip({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border)),
      child: Row(children: [
        const Icon(Icons.expand_more_rounded, size: 16, color: _sub),
        const SizedBox(width: 8),
        Text('+$count more alert${count == 1 ? '' : 's'} — tap to view all',
            style: const TextStyle(fontSize: 12, color: _sub,
                fontWeight: FontWeight.w600)),
      ]),
    ),
  );
}

// ── ALERT DETAIL DIALOG ───────────────────────────────────────────────────────
// [onRead] is called when the volunteer taps "Got it", marking the alert read.
void _showAlertDetail(BuildContext context, LocalAlert a, {VoidCallback? onRead}) {
  bool _acknowledged = false;

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocalState) {
        final color     = _acknowledged ? _green : (a.isUrgent ? _red : _blue);
        final iconColor = _acknowledged ? _green : (a.isUrgent ? _red : _blue);
        final bgColor   = _acknowledged
            ? _green.withOpacity(0.08)
            : (a.isUrgent ? _red.withOpacity(0.08) : _blue.withOpacity(0.08));

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: Colors.white,
          contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          title: Column(children: [
            // Animated icon container
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              width: 64, height: 64,
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Icon(
                  _acknowledged
                      ? Icons.check_circle_rounded
                      : (a.isUrgent ? Icons.warning_amber_rounded : Icons.campaign_rounded),
                  key: ValueKey(_acknowledged),
                  size: 30, color: iconColor,
                ),
              ),
            ),
            const SizedBox(height: 14),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 300),
              style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800,
                color: _acknowledged ? _green : _dark,
              ),
              child: Text(_acknowledged
                  ? 'Acknowledged!'
                  : (a.isUrgent ? 'Urgent Alert' : 'Info Alert')),
            ),
          ]),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            // Type badge
            if (!_acknowledged)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (a.isUrgent ? _red : _blue).withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  a.isUrgent ? '⚠ URGENT' : 'ℹ INFO',
                  style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w800,
                    color: a.isUrgent ? _red : _blue,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            // Message in a card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2EBF3)),
              ),
              child: Text(
                a.message,
                style: const TextStyle(fontSize: 14, color: _dark, height: 1.6),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
            // Got it / Close button
            SizedBox(
              width: double.infinity,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _acknowledged
                        ? [_green, const Color(0xFF00875A)]
                        : (a.isUrgent
                            ? [_red, const Color(0xFFC42B2B)]
                            : [_blue, const Color(0xFF054E8A)]),
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: (_acknowledged ? _green : (a.isUrgent ? _red : _blue))
                          .withOpacity(0.30),
                      blurRadius: 12, offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      if (!_acknowledged) {
                        setLocalState(() => _acknowledged = true);
                        onRead?.call(); // mark as read in parent state
                        // Auto-close after short delay
                        Future.delayed(const Duration(milliseconds: 900), () {
                          if (ctx.mounted) Navigator.pop(ctx);
                        });
                      } else {
                        Navigator.pop(ctx);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Row(
                          key: ValueKey(_acknowledged),
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _acknowledged ? Icons.check_rounded : Icons.thumb_up_rounded,
                              size: 16, color: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _acknowledged ? 'Done!' : 'Got it',
                              style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        );
      },
    ),
  );
}

// ── ALERTS BOTTOM SHEET ───────────────────────────────────────────────────────
class _LocalAlertsSheet extends StatefulWidget {
  final List<LocalAlert> initialAlerts;
  final Set<String>      readIds;
  final String           viewerRole;
  final VoidCallback     onRefresh;
  final Future<void> Function(String) onMarkRead;
  const _LocalAlertsSheet({
    required this.initialAlerts,
    required this.readIds,
    required this.viewerRole,
    required this.onRefresh,
    required this.onMarkRead,
  });
  @override
  State<_LocalAlertsSheet> createState() => _LocalAlertsSheetState();
}

class _LocalAlertsSheetState extends State<_LocalAlertsSheet> {
  late List<LocalAlert> _alerts;
  late Set<String>      _readIds;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _alerts  = widget.initialAlerts;
    _readIds = Set.from(widget.readIds);
  }

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    widget.onRefresh();
    final fresh   = await LocalAlertService.getAlertsFor(widget.viewerRole);
    final readIds = await LocalAlertService.getReadIds(widget.viewerRole);
    if (mounted) setState(() {
      _alerts    = fresh;
      _readIds   = readIds;
      _refreshing = false;
    });
  }

  Future<void> _handleMarkRead(String id) async {
    await widget.onMarkRead(id);
    final readIds = await LocalAlertService.getReadIds(widget.viewerRole);
    if (mounted) setState(() => _readIds = readIds);
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _alerts.where((a) => !_readIds.contains(a.id)).length;

    return Container(
      decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      padding: EdgeInsets.fromLTRB(
          20, 14, 20, MediaQuery.of(context).viewInsets.bottom + 32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Handle
        Center(child: Container(width: 44, height: 4,
            decoration: BoxDecoration(
                color: _border, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 20),

        // Header
        Row(children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
                color: _amber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(11)),
            child: const Icon(Icons.notifications_rounded,
                size: 18, color: _amber)),
          const SizedBox(width: 10),
          const Text('Alerts',
              style: TextStyle(fontSize: 17,
                  fontWeight: FontWeight.w800, color: _dark)),
          const SizedBox(width: 8),
          if (unreadCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _amber,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('$unreadCount unread',
                  style: const TextStyle(fontSize: 10, color: Colors.white,
                      fontWeight: FontWeight.w800)),
            ),
          const Spacer(),
          GestureDetector(
            onTap: _refreshing ? null : _refresh,
            child: _refreshing
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: _blue))
                : const Icon(Icons.refresh_rounded, size: 20, color: _sub),
          ),
        ]),
        const SizedBox(height: 16),

        // List
        if (_alerts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: _green.withOpacity(0.08), shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_rounded,
                    size: 36, color: _green)),
              const SizedBox(height: 14),
              const Text('All Clear',
                  style: TextStyle(fontSize: 16,
                      fontWeight: FontWeight.w800, color: _dark)),
              const SizedBox(height: 4),
              const Text('No alerts from admin right now.',
                  style: TextStyle(fontSize: 13, color: _sub)),
            ]),
          )
        else
          ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.55),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _alerts.length,
              itemBuilder: (_, i) {
                final a      = _alerts[i];
                final isRead = _readIds.contains(a.id);
                return _AlertRow(
                  alert:  a,
                  isRead: isRead,
                  onTap:  () => _showAlertDetail(
                    context, a,
                    onRead: () => _handleMarkRead(a.id),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 4),
      ]),
    );
  }
}

// ── PAINTERS ──────────────────────────────────────────────────────────────────
class _MeshPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..strokeWidth = 1.2;
    for (int i = 0; i < 5; i++) {
      final x = size.width * 0.55 + i * 20.0;
      canvas.drawLine(Offset(x, -30), Offset(x - 70, size.height + 30), p);
    }
  }
  @override bool shouldRepaint(_) => false;
}

class _DotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF5CC3F0).withOpacity(0.10);
    const s = 16.0;
    for (double x = 0; x < size.width; x += s)
      for (double y = 0; y < size.height; y += s)
        canvas.drawCircle(Offset(x, y), 1, p);
  }
  @override bool shouldRepaint(_) => false;
}