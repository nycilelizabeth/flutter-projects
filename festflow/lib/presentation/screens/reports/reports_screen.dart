// lib/presentation/screens/reports/reports_screen.dart
//
// ┌─────────────────────────────────────────────────────────────────┐
// │  Reports — built entirely from EXISTING APIs                    │
// │                                                                 │
// │  Sources used:                                                  │
// │    GET /dashboard_stats.php  → overall check-in stats           │
// │    GET /attendees.php        → full delegate list               │
// │                                                                 │
// │  /reports.php does NOT exist on the server, so we derive        │
// │  all report data from the two working endpoints above.          │
// └─────────────────────────────────────────────────────────────────┘

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:festflow/core/constants/app_constants.dart';
import 'package:festflow/core/network/api_client.dart';
import 'package:festflow/data/models/models.dart';

// ── Colour tokens (match admin dashboard) ─────────────────────────────────────
const _blue   = Color(0xFF075B9D);
const _green  = Color(0xFF00A86B);
const _amber  = Color(0xFFD97706);
const _red    = Color(0xFFE53535);
const _bg     = Color(0xFFF0F5FA);
const _dark   = Color(0xFF0B1929);
const _sub    = Color(0xFF94A3B8);
const _border = Color(0xFFE2EBF3);

// ── Data container derived from live APIs ─────────────────────────────────────
class _ReportData {
  final int total;
  final int checkedIn;
  final int pending;
  final double checkInPct;
  final int blacklisted;
  final Map<String, int> byType;
  final List<AttendeeModel> attendees;
  final List<AttendeeModel> checkedInList;
  final List<AttendeeModel> pendingList;

  const _ReportData({
    required this.total,
    required this.checkedIn,
    required this.pending,
    required this.checkInPct,
    required this.blacklisted,
    required this.byType,
    required this.attendees,
    required this.checkedInList,
    required this.pendingList,
  });
}

// =============================================================================
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  _ReportData? _data;
  bool    _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _fetch();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  // ── Fetch from dashboard_stats + attendees in parallel ────────────────────
  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });

    final results = await Future.wait([
      ApiClient.get(AppConstants.dashboardEndpoint),
      ApiClient.get(AppConstants.attendeesEndpoint),
    ]);

    if (!mounted) return;

    final dashRes     = results[0];
    final attendeeRes = results[1];

    // ── Dashboard stats ──
    DashboardStats? stats;
    if (dashRes.success && dashRes.data != null) {
      final raw     = dashRes.data!;
      final dataMap = raw['data'] is Map
          ? raw['data'] as Map<String, dynamic>
          : <String, dynamic>{};
      if (dataMap['stats'] is Map) {
        stats = DashboardStats.fromJson(
            dataMap['stats'] as Map<String, dynamic>);
      }
    }

    // ── Attendee list ──
    List<AttendeeModel> attendees = [];
    if (attendeeRes.success && attendeeRes.data != null) {
      final raw = attendeeRes.data!;
      List<dynamic> items = [];
      if      (raw['data']      is List) items = raw['data']      as List;
      else if (raw['attendees'] is List) items = raw['attendees'] as List;
      else if (raw['delegates'] is List) items = raw['delegates'] as List;

      attendees = items
          .map((e) => AttendeeModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    // ── Derived values ──
    final checkedInList  = attendees.where((a) => a.checkedIn).toList();
    final pendingList    = attendees.where((a) => !a.checkedIn && !a.blacklisted).toList();
    final blacklistedCnt = attendees.where((a) => a.blacklisted).length;

    final byType = <String, int>{};
    for (final a in attendees) {
      final key = a.type.isEmpty ? 'Unspecified' : a.type;
      byType[key] = (byType[key] ?? 0) + 1;
    }

    // Use dashboard totals (authoritative) with attendee list as fallback
    final total     = (stats?.totalDelegates ?? 0) > 0
        ? stats!.totalDelegates
        : attendees.length;
    final checkedIn = (stats?.checkedIn ?? 0) > 0
        ? stats!.checkedIn
        : checkedInList.length;
    final pct = stats?.percentage ??
        (total > 0 ? checkedIn / total * 100 : 0.0);

    if (total == 0 && attendees.isEmpty) {
      setState(() {
        _error   = 'Could not load report data.\nPlease check your connection and try again.';
        _loading = false;
      });
      return;
    }

    setState(() {
      _data = _ReportData(
        total:         total,
        checkedIn:     checkedIn,
        pending:       total - checkedIn,
        checkInPct:    pct,
        blacklisted:   blacklistedCnt,
        byType:        byType,
        attendees:     attendees,
        checkedInList: checkedInList,
        pendingList:   pendingList,
      );
      _loading = false;
    });
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _blue))
          : _error != null
              ? _ErrorView(error: _error!, onRetry: _fetch)
              : TabBarView(
                  controller: _tab,
                  children: [
                    _OverviewTab(data: _data!),
                    _BreakdownTab(data: _data!),
                    _AttendeeListTab(data: _data!),
                  ],
                ),
    );
  }

  PreferredSizeWidget _buildAppBar() => AppBar(
    backgroundColor: Colors.white,
    elevation: 0,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _dark, size: 20),
      onPressed: () => Navigator.pop(context),
    ),
    title: const Text('Reports',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _dark)),
    actions: [
      IconButton(
        icon: const Icon(Icons.refresh_rounded, color: _blue),
        tooltip: 'Refresh',
        onPressed: _fetch,
      ),
    ],
    bottom: TabBar(
      controller: _tab,
      indicatorColor: _amber,
      indicatorWeight: 3,
      labelColor: _amber,
      unselectedLabelColor: _sub,
      labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      tabs: const [
        Tab(text: 'Overview'),
        Tab(text: 'Breakdown'),
        Tab(text: 'Attendees'),
      ],
    ),
  );
}

// =============================================================================
// TAB 1 — Overview
// =============================================================================
class _OverviewTab extends StatelessWidget {
  final _ReportData data;
  const _OverviewTab({required this.data});

  @override
  Widget build(BuildContext context) {
    final pct = (data.checkInPct / 100).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 40),
      children: [
        // ── Check-in hero card ──
        _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _CardTitle('Check-in Progress', Icons.how_to_reg_rounded, _blue),
          const SizedBox(height: 20),
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${data.checkInPct.toStringAsFixed(1)}%',
                  style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900,
                      color: _blue, height: 1)),
              const SizedBox(height: 4),
              const Text('of delegates checked in',
                  style: TextStyle(fontSize: 13, color: _sub)),
            ])),
            SizedBox(width: 88, height: 88,
                child: CustomPaint(painter: _RingPainter(pct, _blue))),
          ]),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct, minHeight: 10,
              backgroundColor: _blue.withOpacity(0.10),
              valueColor: const AlwaysStoppedAnimation<Color>(_blue),
            ),
          ),
          const SizedBox(height: 20),
          Row(children: [
            _PillStat('Total',      '${data.total}',     _blue),
            const SizedBox(width: 10),
            _PillStat('Checked In', '${data.checkedIn}', _green),
            const SizedBox(width: 10),
            _PillStat('Pending',    '${data.pending}',   _amber),
          ]),
        ])),
        const SizedBox(height: 16),

        // ── 4-stat mini grid ──
        Row(children: [
          Expanded(child: _MiniStat('Total Delegates', '${data.total}',
              Icons.people_rounded, _blue)),
          const SizedBox(width: 12),
          Expanded(child: _MiniStat('Checked In', '${data.checkedIn}',
              Icons.check_circle_rounded, _green)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _MiniStat('Still Pending', '${data.pending}',
              Icons.hourglass_top_rounded, _amber)),
          const SizedBox(width: 12),
          Expanded(child: _MiniStat('Blacklisted', '${data.blacklisted}',
              Icons.block_rounded, _red)),
        ]),
        const SizedBox(height: 16),

        // ── Entry breakdown bars ──
        _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _CardTitle('Entry Breakdown', Icons.bar_chart_rounded, _amber),
          const SizedBox(height: 18),
          _BarRow('Checked In',  data.checkedIn,   data.total, _green),
          const SizedBox(height: 14),
          _BarRow('Pending',     data.pending,      data.total, _amber),
          const SizedBox(height: 14),
          _BarRow('Blacklisted', data.blacklisted,  data.total, _red),
        ])),
      ],
    );
  }
}

// =============================================================================
// TAB 2 — Breakdown by type
// =============================================================================
class _BreakdownTab extends StatelessWidget {
  final _ReportData data;
  const _BreakdownTab({required this.data});

  Color _typeColor(String type) {
    switch (type.toLowerCase()) {
      case 'student':     return _blue;
      case 'working':     return _green;
      case 'media':       return _amber;
      case 'other':       return const Color(0xFF8B5CF6);
      case 'unspecified': return _sub;
      default:            return _sub;
    }
  }

  String _typeLabel(String key) =>
      key == 'Unspecified' ? 'Unspecified'
          : key[0].toUpperCase() + key.substring(1);

  @override
  Widget build(BuildContext context) {
    final sorted = data.byType.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 40),
      children: [
        // ── Distribution ──
        _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _CardTitle('By Registration Type', Icons.category_rounded, _blue),
          const SizedBox(height: 18),
          if (sorted.isEmpty)
            const Center(child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No type data available',
                  style: TextStyle(color: _sub)),
            ))
          else
            ...sorted.map((e) {
              final color = _typeColor(e.key);
              final label = _typeLabel(e.key);
              final ratio = data.total > 0 ? e.value / data.total : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 10, height: 10,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(label,
                        style: const TextStyle(fontSize: 13,
                            fontWeight: FontWeight.w600, color: _dark))),
                    Text('${e.value}',
                        style: TextStyle(fontSize: 13,
                            fontWeight: FontWeight.w800, color: color)),
                    const SizedBox(width: 6),
                    Text('(${(ratio * 100).toStringAsFixed(0)}%)',
                        style: const TextStyle(fontSize: 11, color: _sub)),
                  ]),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: ratio.clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: color.withOpacity(0.10),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                ]),
              );
            }),
        ])),
        const SizedBox(height: 16),

        // ── Check-in rate per type ──
        _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _CardTitle('Check-in Rate by Type', Icons.how_to_reg_rounded, _green),
          const SizedBox(height: 4),
          const Text('Derived from live attendee data',
              style: TextStyle(fontSize: 11, color: _sub)),
          const SizedBox(height: 18),
          if (data.attendees.isEmpty)
            const Center(child: Text('No attendee data',
                style: TextStyle(color: _sub)))
          else
            ...sorted.map((e) {
              final color = _typeColor(e.key);
              final label = _typeLabel(e.key);

              final typeAttendees = data.attendees.where((a) {
                final k = a.type.isEmpty ? 'Unspecified' : a.type;
                return k == e.key;
              }).toList();
              final typeIn  = typeAttendees.where((a) => a.checkedIn).length;
              final rate    = typeAttendees.isNotEmpty
                  ? typeIn / typeAttendees.length : 0.0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(children: [
                  SizedBox(width: 90,
                      child: Text(label, style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600, color: _sub))),
                  Expanded(child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: rate.clamp(0.0, 1.0),
                      minHeight: 14,
                      backgroundColor: color.withOpacity(0.08),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  )),
                  const SizedBox(width: 10),
                  SizedBox(width: 44,
                    child: Text('$typeIn/${typeAttendees.length}',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 11,
                            fontWeight: FontWeight.w700, color: color))),
                ]),
              );
            }),
        ])),
      ],
    );
  }
}

// =============================================================================
// TAB 3 — Filterable attendee list
// =============================================================================
class _AttendeeListTab extends StatefulWidget {
  final _ReportData data;
  const _AttendeeListTab({required this.data});

  @override
  State<_AttendeeListTab> createState() => _AttendeeListTabState();
}

class _AttendeeListTabState extends State<_AttendeeListTab> {
  String _filter = 'All';
  static const _filters = ['All', 'Checked In', 'Pending', 'Blacklisted'];

  List<AttendeeModel> get _list {
    switch (_filter) {
      case 'Checked In':  return widget.data.checkedInList;
      case 'Pending':     return widget.data.pendingList;
      case 'Blacklisted': return widget.data.attendees.where((a) => a.blacklisted).toList();
      default:            return widget.data.attendees;
    }
  }

  Color _filterColor(String f) {
    switch (f) {
      case 'Checked In':  return _green;
      case 'Pending':     return _amber;
      case 'Blacklisted': return _red;
      default:            return _blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return Column(children: [
      // Filter chips
      Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: _filters.map((f) {
            final sel   = _filter == f;
            final color = _filterColor(f);
            return GestureDetector(
              onTap: () => setState(() => _filter = f),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: sel ? color : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: sel ? color : _border, width: 1.5),
                ),
                child: Text(f, style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700,
                  color: sel ? Colors.white : _sub,
                )),
              ),
            );
          }).toList()),
        ),
      ),

      // Count label
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text('${list.length} delegate${list.length == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 12,
                  color: _sub, fontWeight: FontWeight.w600)),
        ),
      ),

      // List
      Expanded(
        child: list.isEmpty
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.people_outline_rounded, size: 44, color: _sub),
                const SizedBox(height: 10),
                Text('No $_filter delegates',
                    style: const TextStyle(color: _sub, fontSize: 14)),
              ]))
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _AttendeeRow(attendee: list[i]),
              ),
      ),
    ]);
  }
}

class _AttendeeRow extends StatelessWidget {
  final AttendeeModel attendee;
  const _AttendeeRow({required this.attendee});

  static const _typeColors = {
    'student': _blue,
    'working': _green,
    'media':   _amber,
    'other':   Color(0xFF8B5CF6),
  };

  @override
  Widget build(BuildContext context) {
    final tc      = _typeColors[attendee.type.toLowerCase()] ?? _sub;
    final initial = attendee.name.isNotEmpty ? attendee.name[0].toUpperCase() : '?';
    final avatarColor = attendee.blacklisted ? _red : tc;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
        boxShadow: [BoxShadow(color: _blue.withOpacity(0.04),
            blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: avatarColor.withOpacity(0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(child: Text(initial,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800,
                  color: avatarColor))),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(attendee.name,
              style: const TextStyle(fontSize: 14,
                  fontWeight: FontWeight.w700, color: _dark),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(attendee.email,
              style: const TextStyle(fontSize: 11, color: _sub),
              maxLines: 1, overflow: TextOverflow.ellipsis),
        ])),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (attendee.type.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: tc.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(6)),
              child: Text(attendee.type.toUpperCase(),
                  style: TextStyle(fontSize: 9,
                      fontWeight: FontWeight.w800, color: tc)),
            ),
          const SizedBox(height: 4),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 7, height: 7,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    color: attendee.blacklisted ? _red
                        : attendee.checkedIn ? _green : _amber)),
            const SizedBox(width: 5),
            Text(
              attendee.blacklisted ? 'Blacklisted'
                  : attendee.checkedIn ? 'Checked In' : 'Pending',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                  color: attendee.blacklisted ? _red
                      : attendee.checkedIn ? _green : _amber),
            ),
          ]),
        ]),
      ]),
    );
  }
}

// =============================================================================
// Shared widgets
// =============================================================================

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _border),
      boxShadow: [BoxShadow(color: _blue.withOpacity(0.06),
          blurRadius: 16, offset: const Offset(0, 4))],
    ),
    child: child,
  );
}

class _CardTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  const _CardTitle(this.title, this.icon, this.color);

  @override
  Widget build(BuildContext context) => Row(children: [
    Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, size: 18, color: color),
    ),
    const SizedBox(width: 10),
    Text(title, style: const TextStyle(
        fontSize: 16, fontWeight: FontWeight.w800, color: _dark)),
  ]);
}

class _PillStat extends StatelessWidget {
  final String label, value;
  final Color color;
  const _PillStat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(children: [
        Text(value, style: TextStyle(fontSize: 22,
            fontWeight: FontWeight.w900, color: color, height: 1)),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(
            fontSize: 10, fontWeight: FontWeight.w600, color: _sub)),
      ]),
    ),
  );
}

class _MiniStat extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _MiniStat(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _border),
      boxShadow: [BoxShadow(color: color.withOpacity(0.06),
          blurRadius: 10, offset: const Offset(0, 3))],
    ),
    child: Row(children: [
      Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
            color: color.withOpacity(0.10),
            borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: color, size: 20),
      ),
      const SizedBox(width: 12),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: TextStyle(fontSize: 24,
            fontWeight: FontWeight.w900, color: color, height: 1)),
        Text(label, style: const TextStyle(
            fontSize: 11, color: _sub, fontWeight: FontWeight.w500)),
      ]),
    ]),
  );
}

class _BarRow extends StatelessWidget {
  final String label;
  final int value, total;
  final Color color;
  const _BarRow(this.label, this.value, this.total, this.color);

  @override
  Widget build(BuildContext context) {
    final ratio = total > 0 ? value / total : 0.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(width: 9, height: 9,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600, color: _dark))),
        Text('$value', style: TextStyle(
            fontSize: 14, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(width: 6),
        Text('(${(ratio * 100).toStringAsFixed(0)}%)',
            style: const TextStyle(fontSize: 11, color: _sub)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: LinearProgressIndicator(
          value: ratio.clamp(0.0, 1.0),
          minHeight: 10,
          backgroundColor: color.withOpacity(0.08),
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ),
    ]);
  }
}

// ── Animated ring progress painter ───────────────────────────────────────────
class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  const _RingPainter(this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r  = size.width / 2 - 6;

    // Track
    canvas.drawCircle(
        Offset(cx, cy), r,
        Paint()
          ..color = color.withOpacity(0.12)
          ..strokeWidth = 8
          ..style = PaintingStyle.stroke);

    // Arc
    if (progress > 0) {
      canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy), radius: r),
          -math.pi / 2,
          2 * math.pi * progress,
          false,
          Paint()
            ..color = color
            ..strokeWidth = 8
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.progress != progress;
}

// ── Error view ────────────────────────────────────────────────────────────────
class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: const BoxDecoration(
              color: Color(0xFFFEF2F2), shape: BoxShape.circle),
          child: const Icon(Icons.cloud_off_rounded, size: 44, color: _red),
        ),
        const SizedBox(height: 18),
        Text(error, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: _sub, height: 1.5)),
        const SizedBox(height: 22),
        ElevatedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 20),
          label: const Text('Retry'),
          style: ElevatedButton.styleFrom(
            backgroundColor: _blue,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ]),
    ),
  );
}
