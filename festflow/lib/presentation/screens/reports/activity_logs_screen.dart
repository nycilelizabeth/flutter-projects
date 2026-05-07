import 'package:flutter/material.dart';
import 'package:festflow/core/theme/app_theme.dart';
import 'package:festflow/data/models/models.dart';

// FIX: Converted from StatelessWidget → StatefulWidget so the filter
// button actually works. Filters by Role and Action Type client-side
// on the existing data. When activity_logs.php is ready, just replace
// the _allLogs list with an API call — the filter UI stays the same.
class ActivityLogsScreen extends StatefulWidget {
  const ActivityLogsScreen({super.key});
  @override
  State<ActivityLogsScreen> createState() => _ActivityLogsScreenState();
}

class _ActivityLogsScreenState extends State<ActivityLogsScreen> {
  // ── Mock data (replace with API call when activity_logs.php is ready) ──
  final List<ActivityLog> _allLogs = [
    ActivityLog(id: 1, userId: '1', role: 'SUPER_ADMIN', action: 'login',
        details: 'Logged in from device D001',
        timestamp: '2026-03-04 09:00:12', deviceId: 'D001'),
    ActivityLog(id: 2, userId: '3', role: 'VOLUNTEER', action: 'qr_scan',
        details: 'Scanned QR: QR001 → success',
        timestamp: '2026-03-04 09:15:44', deviceId: 'D003'),
    ActivityLog(id: 3, userId: '2', role: 'ADMIN', action: 'manual_override',
        details: 'Manual check-in for attendee #45 — "Lost phone"',
        timestamp: '2026-03-04 10:02:08', deviceId: 'D002'),
    ActivityLog(id: 4, userId: '2', role: 'ADMIN', action: 'qr_blacklist',
        details: 'Blacklisted QR: QR003',
        timestamp: '2026-03-04 10:30:21', deviceId: 'D002'),
    ActivityLog(id: 5, userId: '3', role: 'VOLUNTEER', action: 'qr_scan',
        details: 'Scanned QR: QR009 → already_checked_in',
        timestamp: '2026-03-04 11:05:33', deviceId: 'D003'),
    ActivityLog(id: 6, userId: '1', role: 'SUPER_ADMIN', action: 'password_reset',
        details: 'Reset password for user: volunteer2',
        timestamp: '2026-03-04 11:45:00', deviceId: 'D001'),
    ActivityLog(id: 7, userId: '1', role: 'SUPER_ADMIN', action: 'emergency_alert',
        details: 'Sent emergency alert: "Please evacuate Hall B"',
        timestamp: '2026-03-04 12:30:00', deviceId: 'D001'),
  ];

  // ── Filter state ──
  String _selectedRole   = 'All';
  String _selectedAction = 'All';

  // All unique roles and actions derived from the data
  List<String> get _roles   => ['All', ..._allLogs.map((l) => l.role).toSet().toList()..sort()];
  List<String> get _actions => ['All', ..._allLogs.map((l) => l.action).toSet().toList()..sort()];

  // Filtered list
  List<ActivityLog> get _filtered => _allLogs.where((log) {
    final matchRole   = _selectedRole   == 'All' || log.role   == _selectedRole;
    final matchAction = _selectedAction == 'All' || log.action == _selectedAction;
    return matchRole && matchAction;
  }).toList();

  bool get _hasFilter => _selectedRole != 'All' || _selectedAction != 'All';

  // ── Filter bottom sheet ──
  void _showFilterSheet() {
    // Local copies so Cancel discards changes
    String tempRole   = _selectedRole;
    String tempAction = _selectedAction;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            // Handle
            Center(child: Container(
              width: 44, height: 4,
              decoration: BoxDecoration(color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),

            // Header
            Row(children: [
              Container(padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.filter_list_rounded,
                    size: 18, color: AppColors.primary)),
              const SizedBox(width: 10),
              const Text('Filter Logs',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800,
                      color: Color(0xFF0B1929))),
              const Spacer(),
              // Clear all filters
              if (tempRole != 'All' || tempAction != 'All')
                TextButton(
                  onPressed: () => setSheet(() { tempRole = 'All'; tempAction = 'All'; }),
                  child: const Text('Clear all',
                      style: TextStyle(color: AppColors.error, fontSize: 13)),
                ),
            ]),
            const SizedBox(height: 20),

            // Role filter
            const Text('Role', style: TextStyle(fontSize: 13,
                fontWeight: FontWeight.w700, color: Color(0xFF475569))),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8,
              children: _roles.map((r) => _FilterChip(
                label: r.replaceAll('_', ' '),
                selected: tempRole == r,
                onTap: () => setSheet(() => tempRole = r),
              )).toList(),
            ),
            const SizedBox(height: 18),

            // Action filter
            const Text('Action Type', style: TextStyle(fontSize: 13,
                fontWeight: FontWeight.w700, color: Color(0xFF475569))),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8,
              children: _actions.map((a) => _FilterChip(
                label: _label(a),
                selected: tempAction == a,
                onTap: () => setSheet(() => tempAction = a),
              )).toList(),
            ),
            const SizedBox(height: 24),

            // Apply button
            SizedBox(width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // Apply to main state and close sheet
                  setState(() {
                    _selectedRole   = tempRole;
                    _selectedAction = tempAction;
                  });
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Apply Filters',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              )),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final logs = _filtered;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Activity Logs'),
        backgroundColor: AppColors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // FIX: was onPressed: () {} — now opens filter sheet
          Stack(children: [
            IconButton(
              icon: const Icon(Icons.filter_list_rounded),
              onPressed: _showFilterSheet,
            ),
            // Red dot badge when filter is active
            if (_hasFilter)
              Positioned(
                right: 10, top: 10,
                child: Container(width: 8, height: 8,
                  decoration: const BoxDecoration(
                      color: AppColors.error, shape: BoxShape.circle)),
              ),
          ]),
        ],
      ),
      body: Column(children: [
        // Active filter chips row
        if (_hasFilter)
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(children: [
              const Text('Filters: ',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              if (_selectedRole != 'All')
                _ActiveChip(
                  label: _selectedRole.replaceAll('_', ' '),
                  onRemove: () => setState(() => _selectedRole = 'All'),
                ),
              if (_selectedAction != 'All')
                _ActiveChip(
                  label: _label(_selectedAction),
                  onRemove: () => setState(() => _selectedAction = 'All'),
                ),
            ]),
          ),

        // Results count
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(children: [
            Text('${logs.length} result${logs.length == 1 ? '' : 's'}',
                style: const TextStyle(fontSize: 12,
                    color: AppColors.textMuted, fontWeight: FontWeight.w500)),
          ]),
        ),

        // Log list
        Expanded(
          child: logs.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: AppColors.surfaceLight,
                        shape: BoxShape.circle),
                    child: const Icon(Icons.filter_list_off_rounded,
                        size: 32, color: AppColors.textMuted)),
                  const SizedBox(height: 12),
                  const Text('No logs match your filters',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => setState(() {
                      _selectedRole   = 'All';
                      _selectedAction = 'All';
                    }),
                    child: const Text('Clear filters'),
                  ),
                ]))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  itemCount: logs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _logTile(logs[i]),
                ),
        ),
      ]),
    );
  }

  Widget _logTile(ActivityLog log) {
    final (icon, color, bg) = _style(log.action);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03),
            blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 16, color: color)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(_label(log.action),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
            const Spacer(),
            Text(log.timestamp.substring(11, 16),
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ]),
          const SizedBox(height: 2),
          Text(log.details,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(6)),
              child: Text(log.role.replaceAll('_', ' '),
                  style: const TextStyle(fontSize: 10, color: AppColors.textMuted))),
            const SizedBox(width: 6),
            Text('User #${log.userId} · ${log.deviceId}',
                style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
          ]),
        ])),
      ]),
    );
  }

  (IconData, Color, Color) _style(String action) {
    switch (action) {
      case 'login':           return (Icons.login_rounded,       AppColors.secondary,     AppColors.secondaryTint);
      case 'logout':          return (Icons.logout_rounded,      AppColors.textSecondary,  AppColors.surfaceLight);
      case 'qr_scan':         return (Icons.qr_code_rounded,     AppColors.success,        AppColors.successTint);
      case 'manual_override': return (Icons.edit_rounded,        AppColors.warning,        AppColors.warningTint);
      case 'qr_blacklist':    return (Icons.block_rounded,       AppColors.error,          AppColors.errorTint);
      case 'emergency_alert': return (Icons.warning_rounded,     AppColors.error,          AppColors.errorTint);
      case 'password_reset':  return (Icons.lock_reset_rounded,  AppColors.secondary,      AppColors.secondaryTint);
      default:                return (Icons.info_outline_rounded, AppColors.textSecondary, AppColors.surfaceLight);
    }
  }

  String _label(String action) => action == 'All' ? 'All' :
      action.replaceAll('_', ' ').split(' ')
          .map((w) => w[0].toUpperCase() + w.substring(1)).join(' ');
}

// ── Filter Chip (in bottom sheet) ────────────────────────────────────────────
class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? AppColors.primary : AppColors.cardBorder),
        ),
        child: Text(label, style: TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600,
          color: selected ? Colors.white : AppColors.textSecondary,
        )),
      ),
    );
  }
}

// ── Active Filter Chip (shown in header when filter is applied) ───────────────
class _ActiveChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;
  const _ActiveChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: const TextStyle(fontSize: 11,
            color: AppColors.primary, fontWeight: FontWeight.w600)),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: onRemove,
          child: const Icon(Icons.close_rounded,
              size: 14, color: AppColors.primary),
        ),
      ]),
    );
  }
}