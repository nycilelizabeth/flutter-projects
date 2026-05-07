// lib/presentation/screens/attendee/attendee_screen.dart
//
// Blacklist works 100% locally using SharedPreferences — no server needed.
// LocalBlacklistService stores a set of blacklisted IDs on-device.
// When attendees are loaded from the server, we overlay the local blacklist
// so blacklisted delegates show correctly everywhere in the app.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:festflow/core/constants/app_constants.dart';
import 'package:festflow/core/network/api_client.dart';
import 'package:festflow/core/services/local_blacklist_service.dart';
import 'package:festflow/data/models/models.dart';
import 'package:festflow/providers/auth_provider.dart';

const _blue  = Color(0xFF075B9D);
const _green = Color(0xFF00A86B);
const _amber = Color(0xFFD97706);
const _red   = Color(0xFFE53535);
const _dark  = Color(0xFF0B1929);
const _sub   = Color(0xFF94A3B8);
const _border= Color(0xFFE2EBF3);
const _bg    = Color(0xFFF0F5FA);

// ─────────────────────────────────────────────────────────────────────────────
class AttendeeScreen extends StatefulWidget {
  final String initialFilter;
  final bool isTab;
  const AttendeeScreen({super.key, this.initialFilter = 'All', this.isTab = false});

  @override
  State<AttendeeScreen> createState() => _AttendeeScreenState();
}

class _AttendeeScreenState extends State<AttendeeScreen> {
  final _searchCtrl = TextEditingController();

  List<AttendeeModel> _all      = [];   // raw from server + local blacklist applied
  List<AttendeeModel> _filtered = [];
  bool   _loading = true;
  String? _error;
  late String _activeFilter;

  @override
  void initState() {
    super.initState();
    _activeFilter = widget.initialFilter;
    _fetch();
    _searchCtrl.addListener(_applyFilters);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Load attendees from server + merge local blacklist ────────────────────
  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });

    final results = await Future.wait([
      ApiClient.get('${AppConstants.attendeesEndpoint}?page=1&limit=500'),
      LocalBlacklistService.getBlacklisted(),
    ]);

    if (!mounted) return;

    final res             = results[0] as ApiResponse<Map<String, dynamic>>;
    final localBlacklist  = results[1] as Set<int>;

    if (res.success && res.data != null) {
      final raw = res.data!;
      List<dynamic> items = [];
      if      (raw['data']      is List) items = raw['data']      as List;
      else if (raw['attendees'] is List) items = raw['attendees'] as List;
      else if (raw['delegates'] is List) items = raw['delegates'] as List;

      // Parse attendees and overlay local blacklist on top of server data
      final list = items.map((e) {
        final a = AttendeeModel.fromJson(e as Map<String, dynamic>);
        // If locally blacklisted, override whatever server says
        if (localBlacklist.contains(a.id)) {
          return _withBlacklisted(a, true);
        }
        return a;
      }).toList();

      setState(() { _all = list; _loading = false; });
      _applyFilters();
    } else {
      setState(() { _error = res.error ?? 'Failed to load attendees'; _loading = false; });
    }
  }

  // ── Re-apply local blacklist after a toggle (no full re-fetch needed) ─────
  Future<void> _refreshLocalBlacklist() async {
    final localBlacklist = await LocalBlacklistService.getBlacklisted();
    if (!mounted) return;
    setState(() {
      _all = _all.map((a) {
        final shouldBl = localBlacklist.contains(a.id);
        if (a.blacklisted != shouldBl) return _withBlacklisted(a, shouldBl);
        return a;
      }).toList();
    });
    _applyFilters();
  }

  void _applyFilters() {
    final q = _searchCtrl.text.toLowerCase();
    setState(() {
      _filtered = _all.where((a) {
        final matchFilter = switch (_activeFilter) {
          'Checked In'  => a.checkedIn && !a.blacklisted,
          'Pending'     => !a.checkedIn && !a.blacklisted,
          'Blacklisted' => a.blacklisted,
          _             => true,
        };
        final matchSearch = q.isEmpty ||
            a.name.toLowerCase().contains(q)  ||
            a.email.toLowerCase().contains(q) ||
            a.phone.contains(q);
        return matchFilter && matchSearch;
      }).toList();
    });
  }

  void _setFilter(String f) {
    setState(() => _activeFilter = f);
    _applyFilters();
  }

  // ── Copy an AttendeeModel with blacklisted overridden ─────────────────────
  AttendeeModel _withBlacklisted(AttendeeModel a, bool bl) => AttendeeModel(
    id:           a.id,
    name:         a.name,
    email:        a.email,
    phone:        a.phone,
    type:         a.type,
    ticketNo:     a.ticketNo,
    checkedIn:    a.checkedIn,
    checkedInAt:  a.checkedInAt,
    blacklisted:  bl,
    registeredOn: a.registeredOn,
  );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final checkedIn   = _all.where((a) => a.checkedIn && !a.blacklisted).length;
    final pending     = _all.where((a) => !a.checkedIn && !a.blacklisted).length;
    final blacklisted = _all.where((a) => a.blacklisted).length;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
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
        title: const Text('Attendees',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _dark)),
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh_rounded, color: _blue),
              tooltip: 'Refresh',
              onPressed: _fetch),
        ],
      ),
      body: Column(children: [

        // ── Stats row ──
        if (!_loading && _error == null)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Row(children: [
              _StatPill('Total',       '${_all.length}', _blue),
              const SizedBox(width: 8),
              _StatPill('Checked In',  '$checkedIn',     _green),
              const SizedBox(width: 8),
              _StatPill('Pending',     '$pending',       _amber),
              const SizedBox(width: 8),
              _StatPill('Blocked',     '$blacklisted',   _red),
            ]),
          ),

        // ── Search ──
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: TextField(
            controller: _searchCtrl,
            style: const TextStyle(fontSize: 15, color: _dark),
            decoration: InputDecoration(
              hintText: 'Search name, email or phone…',
              hintStyle: const TextStyle(color: _sub, fontSize: 14),
              prefixIcon: const Icon(Icons.search_rounded, color: _sub, size: 22),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: _sub, size: 18),
                      onPressed: () { _searchCtrl.clear(); _applyFilters(); })
                  : null,
              filled: true,
              fillColor: _bg,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
            ),
          ),
        ),

        // ── Filter chips ──
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              _FilterChip('All',         _activeFilter, _blue,  () => _setFilter('All')),
              const SizedBox(width: 8),
              _FilterChip('Checked In',  _activeFilter, _green, () => _setFilter('Checked In')),
              const SizedBox(width: 8),
              _FilterChip('Pending',     _activeFilter, _amber, () => _setFilter('Pending')),
              const SizedBox(width: 8),
              _FilterChip('Blacklisted', _activeFilter, _red,   () => _setFilter('Blacklisted')),
            ]),
          ),
        ),

        // ── Result count ──
        if (!_loading && _error == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 2),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('${_filtered.length} result${_filtered.length == 1 ? '' : 's'}',
                  style: const TextStyle(fontSize: 12,
                      color: _sub, fontWeight: FontWeight.w500)),
            ),
          ),

        // ── Body ──
        Expanded(child: _buildBody(auth)),
      ]),
    );
  }

  Widget _buildBody(AuthProvider auth) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _blue));
    }
    if (_error != null) {
      return Center(child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(color: Color(0xFFFEF2F2), shape: BoxShape.circle),
              child: const Icon(Icons.cloud_off_rounded, size: 38, color: _red)),
          const SizedBox(height: 14),
          Text(_error!, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: _sub)),
          const SizedBox(height: 16),
          ElevatedButton.icon(onPressed: _fetch,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(backgroundColor: _blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
        ]),
      ));
    }
    if (_filtered.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.people_outline_rounded, size: 44, color: _sub),
        const SizedBox(height: 10),
        Text('No ${_activeFilter == 'All' ? '' : '$_activeFilter '}attendees found',
            style: const TextStyle(color: _sub, fontSize: 14)),
      ]));
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 60),
      itemCount: _filtered.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _AttendeeCard(
        attendee:       _filtered[i],
        auth:           auth,
        onBlacklistToggled: _refreshLocalBlacklist,
        onCheckinDone:  _fetch,
      ),
    );
  }
}

// =============================================================================
// Attendee card
// =============================================================================
class _AttendeeCard extends StatelessWidget {
  final AttendeeModel attendee;
  final AuthProvider auth;
  final VoidCallback onBlacklistToggled;
  final VoidCallback onCheckinDone;

  const _AttendeeCard({
    required this.attendee,
    required this.auth,
    required this.onBlacklistToggled,
    required this.onCheckinDone,
  });

  static const _typeColors = {
    'student': Color(0xFF075B9D),
    'working': Color(0xFF059669),
    'media':   Color(0xFFD97706),
    'other':   Color(0xFF8B5CF6),
  };

  @override
  Widget build(BuildContext context) {
    final a  = attendee;
    final tc = _typeColors[a.type.toLowerCase()] ?? _sub;

    return GestureDetector(
      onTap: () => showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => _AttendeeDetailSheet(
          attendee:           a,
          auth:               auth,
          onBlacklistToggled: onBlacklistToggled,
          onCheckinDone:      onCheckinDone,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: a.blacklisted
              ? _red.withOpacity(0.4) : _border),
          boxShadow: [BoxShadow(color: _blue.withOpacity(0.04),
              blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          // Avatar
          Container(width: 48, height: 48,
            decoration: BoxDecoration(
                color: tc.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14)),
            child: Center(child: Text(
              a.name.isNotEmpty ? a.name[0].toUpperCase() : '?',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: tc)))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.name,
                style: const TextStyle(fontSize: 15,
                    fontWeight: FontWeight.w700, color: _dark),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(a.email,
                style: const TextStyle(fontSize: 12, color: _sub),
                maxLines: 1, overflow: TextOverflow.ellipsis),
          ])),
          const SizedBox(width: 10),
          // Status
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (a.type.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: tc.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(7)),
                child: Text(a.type.toUpperCase(),
                    style: TextStyle(fontSize: 9,
                        fontWeight: FontWeight.w800, color: tc))),
            const SizedBox(height: 5),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 7, height: 7,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: a.blacklisted ? _red
                          : a.checkedIn ? _green : _amber)),
              const SizedBox(width: 4),
              Text(
                a.blacklisted ? 'Blocked'
                    : a.checkedIn ? 'In' : 'Pending',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                    color: a.blacklisted ? _red
                        : a.checkedIn ? _green : _amber)),
            ]),
          ]),
        ]),
      ),
    );
  }
}

// =============================================================================
// Detail bottom sheet
// =============================================================================
class _AttendeeDetailSheet extends StatefulWidget {
  final AttendeeModel attendee;
  final AuthProvider auth;
  final VoidCallback onBlacklistToggled;
  final VoidCallback onCheckinDone;

  const _AttendeeDetailSheet({
    required this.attendee,
    required this.auth,
    required this.onBlacklistToggled,
    required this.onCheckinDone,
  });

  @override
  State<_AttendeeDetailSheet> createState() => _AttendeeDetailSheetState();
}

class _AttendeeDetailSheetState extends State<_AttendeeDetailSheet> {
  bool    _actionLoading = false;
  String? _message;
  bool    _success = false;

  // ── LOCAL blacklist toggle — no server call needed ─────────────────────────
  Future<void> _toggleBlacklist() async {
    final a          = widget.attendee;
    final willBlock  = !a.blacklisted;
    final label      = willBlock ? 'Blacklist' : 'Unblock';

    // Confirm dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(label,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800,
                color: willBlock ? _red : _green)),
        content: Text(
          willBlock
              ? '${a.name} will be blocked from scanning in.\nThis is stored locally on this device.'
              : '${a.name} will be unblocked and can scan in again.',
          style: const TextStyle(fontSize: 14, color: _sub, height: 1.5),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel', style: TextStyle(color: _sub))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: willBlock ? _red : _green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: Text('Yes, $label'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() { _actionLoading = true; _message = null; });

    // Save to SharedPreferences
    if (willBlock) {
      await LocalBlacklistService.blacklist(a.id);
    } else {
      await LocalBlacklistService.unblock(a.id);
    }

    if (!mounted) return;

    setState(() {
      _actionLoading = false;
      _success = true;
      _message = willBlock
          ? '${a.name} has been blacklisted on this device.'
          : '${a.name} has been unblocked.';
    });

    // Tell the list to re-read local blacklist
    widget.onBlacklistToggled();

    await Future.delayed(const Duration(seconds: 2));
    if (mounted) Navigator.pop(context);
  }

  // ── Manual check-in via action.php (this one DOES work on the server) ─────
  Future<void> _manualCheckin(String reason) async {
    setState(() { _actionLoading = true; _message = null; });

    final res = await ApiClient.post(AppConstants.actionEndpoint, {
      'target_id':   widget.attendee.id,
      'attendee_id': widget.attendee.id,
      'id':          widget.attendee.id,
      'action':      AppConstants.manualCheckin,
      'reason':      reason,
    });

    if (!mounted) return;

    setState(() {
      _actionLoading = false;
      _success       = res.success;
      _message       = res.data?['message']?.toString()
          ?? res.error
          ?? (res.success ? 'Checked in successfully!' : 'Check-in failed');
    });

    if (res.success) {
      widget.onCheckinDone();
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) Navigator.pop(context);
    }
  }

  void _manualCheckinDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Manual Check-in',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _dark)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Provide a reason for this manual override:',
              style: TextStyle(fontSize: 13, color: _sub)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            decoration: InputDecoration(
              hintText: 'e.g. Lost phone, gate issue…',
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _blue, width: 2)),
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: _sub))),
          ElevatedButton(
            onPressed: () {
              final r = ctrl.text.trim();
              if (r.isEmpty) return;
              Navigator.pop(ctx);
              _manualCheckin(r);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _blue, foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  static const _typeColors = {
    'student': Color(0xFF075B9D),
    'working': Color(0xFF059669),
    'media':   Color(0xFFD97706),
    'other':   Color(0xFF8B5CF6),
  };

  @override
  Widget build(BuildContext context) {
    final a  = widget.attendee;
    final tc = _typeColors[a.type.toLowerCase()] ?? _sub;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
          24, 14, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Handle
          Center(child: Container(width: 44, height: 4,
              decoration: BoxDecoration(
                  color: _border, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 24),

          // Avatar + name
          Center(child: Column(children: [
            Container(width: 72, height: 72,
              decoration: BoxDecoration(
                  color: tc.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(22)),
              child: Center(child: Text(
                a.name.isNotEmpty ? a.name[0].toUpperCase() : '?',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800,
                    color: tc)))),
            const SizedBox(height: 12),
            Text(a.name, style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.w800, color: _dark)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 6, children: [
              if (a.type.isNotEmpty)
                _badge(a.type.toUpperCase(), tc),
              if (a.checkedIn)
                _badge('✓ Checked In', _green),
              if (a.blacklisted)
                _badge('⛔ Blacklisted', _red),
            ]),
          ])),

          const SizedBox(height: 22),
          const Divider(color: _border),
          const SizedBox(height: 14),

          // Detail rows
          _row(Icons.email_outlined,          'Email',        a.email),
          _row(Icons.phone_outlined,          'Phone',        a.phone.isNotEmpty ? a.phone : '—'),
          _row(Icons.qr_code_rounded,         'Ticket No',    a.ticketNo.isNotEmpty ? a.ticketNo : '—'),
          _row(Icons.calendar_today_outlined, 'Registered',   a.registeredOn),
          if (a.checkedIn && a.checkedInAt != null)
            _row(Icons.login_rounded,         'Checked In At', a.checkedInAt!),

          const SizedBox(height: 20),

          // Action result message
          if (_message != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: (_success ? _green : _red).withOpacity(0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: (_success ? _green : _red).withOpacity(0.35)),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(_success
                    ? Icons.check_circle_rounded : Icons.error_rounded,
                    color: _success ? _green : _red, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(_message!,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                        color: _success ? _green : _red))),
              ]),
            ),
            const SizedBox(height: 12),
          ],

          // Admin action buttons
          if (widget.auth.isAdmin && _message == null) ...[
            Row(children: [
              // Manual check-in (only if not yet checked in)
              if (!a.checkedIn && !a.blacklisted) ...[
                Expanded(child: _ActionBtn(
                  label: 'Manual Check-in',
                  icon: Icons.how_to_reg_rounded,
                  color: _green,
                  loading: _actionLoading,
                  onTap: _manualCheckinDialog,
                )),
                const SizedBox(width: 10),
              ],
              // Blacklist / Unblock button
              Expanded(child: _ActionBtn(
                label: a.blacklisted ? 'Unblock' : 'Blacklist',
                icon: a.blacklisted
                    ? Icons.check_circle_outline_rounded
                    : Icons.block_rounded,
                color: a.blacklisted ? _green : _red,
                loading: _actionLoading,
                onTap: _toggleBlacklist,
              )),
            ]),
            const SizedBox(height: 8),
            // Small note about local storage
            Center(child: Text(
              a.blacklisted
                  ? 'Blocked on this device  •  tap to unblock'
                  : 'Blacklist is stored locally on this device',
              style: const TextStyle(fontSize: 11, color: _sub),
              textAlign: TextAlign.center,
            )),
          ],

          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  Widget _badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: TextStyle(
        fontSize: 12, fontWeight: FontWeight.w700, color: color)),
  );

  Widget _row(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(children: [
      Container(width: 36, height: 36,
        decoration: BoxDecoration(
            color: _bg, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 18, color: _sub)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(
            fontSize: 11, color: _sub, fontWeight: FontWeight.w500)),
        Text(value, style: const TextStyle(
            fontSize: 14, color: _dark, fontWeight: FontWeight.w600)),
      ])),
    ]),
  );
}

// =============================================================================
// Small shared widgets
// =============================================================================
class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool loading;
  final VoidCallback onTap;
  const _ActionBtn({required this.label, required this.icon,
      required this.color, required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) => ElevatedButton.icon(
    icon: loading
        ? const SizedBox(width: 16, height: 16,
            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
        : Icon(icon, size: 17),
    label: Text(label),
    onPressed: loading ? null : onTap,
    style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
  );
}

class _StatPill extends StatelessWidget {
  final String label, value;
  final Color color;
  const _StatPill(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Text(value, style: TextStyle(
          fontSize: 14, fontWeight: FontWeight.w800, color: color)),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(
          fontSize: 11, color: color.withOpacity(0.7))),
    ]),
  );
}

class _FilterChip extends StatelessWidget {
  final String label, active;
  final Color color;
  final VoidCallback onTap;
  const _FilterChip(this.label, this.active, this.color, this.onTap);

  @override
  Widget build(BuildContext context) {
    final sel = active == label;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: sel ? color : _bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: sel ? color : _border),
        ),
        child: Text(label, style: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600,
            color: sel ? Colors.white : _sub)),
      ),
    );
  }
}