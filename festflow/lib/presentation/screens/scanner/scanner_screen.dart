import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vibration/vibration.dart';
import 'package:festflow/core/theme/app_theme.dart';
import 'package:festflow/core/constants/app_constants.dart';
import 'package:festflow/core/network/api_client.dart';
import 'package:festflow/providers/scanner_provider.dart';
import 'package:festflow/providers/auth_provider.dart';
import 'package:festflow/data/models/models.dart';
import 'package:festflow/presentation/widgets/common/common_widgets.dart';

// ── colours (match dashboard palette) ─────────────────────────────────────────
const _blue  = Color(0xFF075B9D);
const _green = Color(0xFF00A86B);
const _amber = Color(0xFFD97706);
const _red   = Color(0xFFE53535);
const _dark  = Color(0xFF0B1929);
const _sub   = Color(0xFF94A3B8);

class ScannerScreen extends StatefulWidget {
  /// [isTab] = true when embedded in MainShell tab — hides the back button.
  /// [isTab] = false (default) when pushed via Navigator.push — shows back button.
  final bool isTab;
  const ScannerScreen({super.key, this.isTab = false});
  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with SingleTickerProviderStateMixin {
  // ── camera ─────────────────────────────────────────────────────────────────
  final MobileScannerController _cam = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    returnImage: false,
  );

  // ── audio ──────────────────────────────────────────────────────────────────
  final AudioPlayer _audio = AudioPlayer();

  // ── animation (scan line) ──────────────────────────────────────────────────
  late AnimationController _lineCtrl;

  // ── state ──────────────────────────────────────────────────────────────────
  bool _torchOn   = false;
  bool _scanning  = true; // gate — prevents double-scans
  bool _showSheet = false;
  Map<String, dynamic>? _scanData; // raw scan response

  // settings read from SharedPreferences (toggled in Settings screen)
  bool _beepEnabled    = true;
  bool _vibrateEnabled = true;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _lineCtrl = AnimationController(
      vsync: this, duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _beepEnabled    = prefs.getBool('setting_beep')    ?? true;
        _vibrateEnabled = prefs.getBool('setting_vibrate') ?? true;
      });
    }
  }

  @override
  void dispose() {
    _lineCtrl.dispose();
    _cam.dispose();
    _audio.dispose();
    super.dispose();
  }

  // ── on QR detected ─────────────────────────────────────────────────────────
  Future<void> _onDetect(BarcodeCapture capture) async {
    if (!_scanning) return;
    final code = capture.barcodes.first.rawValue;
    if (code == null || code.isEmpty) return;

    setState(() => _scanning = false); // gate

    // Vibrate on scan detection
    if (_vibrateEnabled) {
      final hasVibrator = await Vibration.hasVibrator() ?? false;
      if (hasVibrator) {
        Vibration.vibrate(duration: 200, amplitude: 200);
      } else {
        // fallback for devices without vibrator API
        HapticFeedback.mediumImpact();
      }
    }

    await _cam.stop();

    // API call → /scan.php
    setState(() => _showSheet = true);
    final res = await ApiClient.post(AppConstants.scanEndpoint, {
      'qr_string': code,
    });

    if (!mounted) return;

    if (res.success && res.data != null) {
      setState(() => _scanData = res.data);
    } else {
      setState(() => _scanData = {
        'status': false,
        'error': res.error ?? 'Scan failed. Try again.',
      });
    }
  }

  Future<void> _playBeep() async {
    try {
      await _audio.play(AssetSource('sounds/beep.mp3'), volume: 1.0);
    } catch (_) {
      // audio asset missing — silent fallback
    }
  }

  // ── Gallery: pick image and scan QR from it ────────────────────────────
  Future<void> _openGallery() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      // Pass image path to MobileScanner to decode
      final result = await _cam.analyzeImage(file.path);
      if (result == null || result.barcodes.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('No QR code found in image'),
            backgroundColor: Color(0xFFE53535),
            behavior: SnackBarBehavior.floating,
          ));
        }
        return;
      }
      final code = result.barcodes.first.rawValue;
      if (code != null) await _onDetect(result);
    } catch (e) {
      debugPrint('Gallery pick error: $e');
    }
  }

  void _resetScanner() {
    setState(() {
      _scanning  = true;
      _showSheet = false;
      _scanData  = null;
    });
    _cam.start();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final canChangeMode = auth.user?.role == AppConstants.roleEntryInfoVolunteer || auth.isAdmin;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          // ── Camera ──────────────────────────────────────────────────────
          MobileScanner(
            controller: _cam,
            onDetect: _onDetect,
          ),

          // ── Dark vignette ───────────────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 0.85,
                colors: [Colors.transparent, Colors.black.withOpacity(0.65)],
              ),
            ),
          ),

          // ── Viewfinder box ──────────────────────────────────────────────
          Center(child: _Viewfinder(lineCtrl: _lineCtrl)),

          // ── Top bar ─────────────────────────────────────────────────────
          SafeArea(child: Column(children: [
            _TopBar(
              // When used as a tab, hide the back button entirely
              showBack: !widget.isTab,
              onBack: () => Navigator.pop(context),
              torchOn: _torchOn,
              onTorch: () {
                _cam.toggleTorch();
                setState(() => _torchOn = !_torchOn);
              },
              canChangeMode: canChangeMode,
            ),
            if (!context.watch<ScannerProvider>().isOnline)
              const OfflineBanner(),
          ])),

          // ── Bottom bar ──────────────────────────────────────────────────
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: SafeArea(child: _BottomBar(
              onGallery: _openGallery,
            )),
          ),

          // ── Result sheet (overlay) ──────────────────────────────────────
          if (_showSheet)
            _ScanResultSheet(
              data:      _scanData,
              onDismiss: _resetScanner,
              onBeep:    _beepEnabled ? _playBeep : null,
            ),
        ]),
      ),
    );
  }
}

// ── VIEWFINDER ────────────────────────────────────────────────────────────────
class _Viewfinder extends StatelessWidget {
  final AnimationController lineCtrl;
  const _Viewfinder({required this.lineCtrl});

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 270, height: 270,
        child: Stack(children: [
          // corners
          ..._corners(),
          // scan line
          AnimatedBuilder(
            animation: lineCtrl,
            builder: (_, __) => Positioned(
              top: 16 + lineCtrl.value * 222, left: 16, right: 16,
              child: Container(
                height: 2,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    _blue.withOpacity(0),
                    _blue,
                    _blue.withOpacity(0),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 20),
      const Text(
        'Align QR code within the frame',
        style: TextStyle(color: Colors.white60, fontSize: 14, letterSpacing: 0.3),
      ),
    ]);
  }

  static List<Widget> _corners() {
    const s = 30.0; const t = 3.5;
    return [
      Positioned(top: 0,  left: 0,  child: _Corner(size: s, thick: t, top: true,  left: true)),
      Positioned(top: 0,  right: 0, child: _Corner(size: s, thick: t, top: true,  left: false)),
      Positioned(bottom: 0, left: 0,  child: _Corner(size: s, thick: t, top: false, left: true)),
      Positioned(bottom: 0, right: 0, child: _Corner(size: s, thick: t, top: false, left: false)),
    ];
  }
}

class _Corner extends StatelessWidget {
  final double size, thick;
  final bool top, left;
  const _Corner({required this.size, required this.thick, required this.top, required this.left});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size, height: size,
    child: CustomPaint(painter: _CornerPainter(color: _blue, thickness: thick, top: top, left: left)),
  );
}

class _CornerPainter extends CustomPainter {
  final Color color; final double thickness; final bool top, left;
  _CornerPainter({required this.color, required this.thickness, required this.top, required this.left});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color..strokeWidth = thickness..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final path = Path();
    final x = left ? 0.0 : size.width;
    final y = top  ? 0.0 : size.height;
    final dx = left ? size.width  * 0.7 : -size.width  * 0.7;
    final dy = top  ? size.height * 0.7 : -size.height * 0.7;
    path.moveTo(x + dx, y); path.lineTo(x, y); path.lineTo(x, y + dy);
    canvas.drawPath(path, p);
  }

  @override bool shouldRepaint(_) => false;
}

// ── TOP BAR ───────────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final VoidCallback onBack, onTorch;
  final bool torchOn, canChangeMode, showBack;
  const _TopBar({required this.onBack, required this.onTorch,
    required this.torchOn, required this.canChangeMode,
    this.showBack = true});

  @override
  Widget build(BuildContext context) {
    final scanner = context.watch<ScannerProvider>();
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Colors.black.withOpacity(0.7), Colors.transparent],
        ),
      ),
      child: Row(children: [
        if (showBack)
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
            onPressed: onBack,
          )
        else
          const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('QR Scanner',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
          Text(scanner.isCheckinMode ? 'Check-in Mode' : 'Info Mode',
              style: const TextStyle(fontSize: 12, color: Colors.white60)),
        ])),
        // torch
        GestureDetector(
          onTap: onTorch,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: torchOn ? Colors.white.withOpacity(0.25) : Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: torchOn ? Colors.yellow : Colors.white60, size: 22,
            ),
          ),
        ),
        if (canChangeMode) ...[
          const SizedBox(width: 10),
          _ModeToggle(scanner: scanner),
        ],
      ]),
    );
  }
}

class _ModeToggle extends StatelessWidget {
  final ScannerProvider scanner;
  const _ModeToggle({required this.scanner});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
        color: Colors.white12, borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      _btn('Check-in', AppConstants.scannerModeCheckin),
      _btn('Info',     AppConstants.scannerModeInfo),
    ]),
  );

  Widget _btn(String label, String mode) {
    final active = scanner.mode == mode;
    return GestureDetector(
      onTap: () => scanner.setMode(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? _blue : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(label, style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600,
            color: active ? Colors.white : Colors.white60)),
      ),
    );
  }
}

// ── BOTTOM BAR — torch + gallery only (beep/vibrate in Settings) ─────────────
class _BottomBar extends StatelessWidget {
  final VoidCallback onGallery;
  const _BottomBar({required this.onGallery});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter, end: Alignment.topCenter,
          colors: [Colors.black.withOpacity(0.85), Colors.transparent],
        ),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _iconBtn(Icons.photo_library_rounded, 'Gallery', onGallery),
      ]),
    );
  }

  Widget _iconBtn(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withOpacity(0.15)),
          ),
          child: Icon(icon, color: Colors.white, size: 26),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(
            fontSize: 13, color: Colors.white60, fontWeight: FontWeight.w500)),
      ]),
    );
  }
}

// ── SCAN RESULT SHEET ─────────────────────────────────────────────────────────
class _ScanResultSheet extends StatefulWidget {
  final Map<String, dynamic>? data;
  final VoidCallback onDismiss;
  final Future<void> Function()? onBeep;
  const _ScanResultSheet({this.data, required this.onDismiss, this.onBeep});

  @override
  State<_ScanResultSheet> createState() => _ScanResultSheetState();
}

class _ScanResultSheetState extends State<_ScanResultSheet> {
  bool _actionLoading = false;
  String? _actionMessage;
  bool _actionSuccess  = false;

  bool get _isLoading => widget.data == null;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _isLoading ? null : widget.onDismiss,
      child: Container(
        color: Colors.black.withOpacity(0.75),
        child: SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              onTap: () {}, // prevent sheet tap from dismissing
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B1929),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: _isLoading ? _loadingBody() : _resultBody(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _loadingBody() => const Padding(
    padding: EdgeInsets.all(40),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      CircularProgressIndicator(color: _blue, strokeWidth: 3),
      SizedBox(height: 18),
      Text('Verifying…', style: TextStyle(color: Colors.white70, fontSize: 15)),
    ]),
  );

  Widget _resultBody() {
    final d = widget.data!;
    final hasError = d['status'] == false || d.containsKey('error');

    if (hasError) return _ErrorResult(
        message: d['error'] ?? d['message'] ?? 'Unknown error',
        onDismiss: widget.onDismiss);

    final type = d['type']?.toString() ?? '';

    if (type == 'delegate') return _DelegateResult(
      data: d,
      onDismiss: widget.onDismiss,
      onAction: _doAction,
      actionLoading: _actionLoading,
      actionMessage: _actionMessage,
      actionSuccess: _actionSuccess,
    );

    if (type == 'guest') return _GuestResult(
      data: d,
      onDismiss: widget.onDismiss,
      onAction: _doAction,
      actionLoading: _actionLoading,
      actionMessage: _actionMessage,
      actionSuccess: _actionSuccess,
    );

    return _ErrorResult(message: 'Unrecognised QR code', onDismiss: widget.onDismiss);
  }

  Future<void> _doAction(int targetId, String action) async {
    setState(() { _actionLoading = true; _actionMessage = null; });
    final res = await ApiClient.post(AppConstants.actionEndpoint, {
      'target_id': targetId,
      'action':    action,
    });
    if (!mounted) return;
    setState(() {
      _actionLoading = false;
      _actionSuccess  = res.success;
      _actionMessage  = res.data?['message']?.toString()
          ?? res.error
          ?? (res.success ? 'Done!' : 'Action failed');
    });
    if (res.success) {
      // Beep on confirm/action success
      await widget.onBeep?.call();
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) widget.onDismiss();
    }
  }
}

// ── DELEGATE RESULT ───────────────────────────────────────────────────────────
class _DelegateResult extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onDismiss;
  final Future<void> Function(int, String) onAction;
  final bool actionLoading;
  final String? actionMessage;
  final bool actionSuccess;

  const _DelegateResult({
    required this.data, required this.onDismiss, required this.onAction,
    required this.actionLoading, this.actionMessage, required this.actionSuccess,
  });

  @override
  Widget build(BuildContext context) {
    final d       = data['data'] as Map<String, dynamic>? ?? {};
    final actions = data['ui_actions'] as Map<String, dynamic>? ?? {};
    final id      = d['id'] as int? ?? 0;
    final name    = d['name']?.toString() ?? '—';
    final code    = d['code']?.toString() ?? '—';
    final isIn    = d['is_checked_in'] == true || d['is_checked_in'] == 1;
    final canIn   = actions['can_check_in'] == true;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // handle
        _handle(),
        const SizedBox(height: 20),
        // avatar
        Container(width: 70, height: 70,
          decoration: BoxDecoration(
              color: _blue.withOpacity(0.15), borderRadius: BorderRadius.circular(22)),
          child: Center(child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: _blue)))),
        const SizedBox(height: 12),
        Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 4),
        Text(code, style: const TextStyle(fontSize: 13, color: _sub)),
        const SizedBox(height: 10),
        // status badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            color: isIn ? _green.withOpacity(0.15) : _amber.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: isIn ? _green.withOpacity(0.4) : _amber.withOpacity(0.4)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(isIn ? Icons.check_circle_rounded : Icons.schedule_rounded,
                size: 15, color: isIn ? _green : _amber),
            const SizedBox(width: 6),
            Text(isIn ? 'Already Checked In' : 'Not Yet Checked In',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                    color: isIn ? _green : _amber)),
          ]),
        ),
        const SizedBox(height: 24),
        // action message
        if (actionMessage != null) _ActionMsg(message: actionMessage!, success: actionSuccess),
        // action button
        if (canIn && actionMessage == null)
          _ActionBtn(
            label: 'Check In Delegate',
            icon: Icons.how_to_reg_rounded,
            color: _green,
            loading: actionLoading,
            onTap: () => onAction(id, AppConstants.delegateCheckin),
          ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: onDismiss,
          child: const Text('Scan Next',
              style: TextStyle(color: _sub, fontSize: 15)),
        ),
      ]),
    );
  }
}

// ── GUEST RESULT ──────────────────────────────────────────────────────────────
class _GuestResult extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onDismiss;
  final Future<void> Function(int, String) onAction;
  final bool actionLoading;
  final String? actionMessage;
  final bool actionSuccess;

  const _GuestResult({
    required this.data, required this.onDismiss, required this.onAction,
    required this.actionLoading, this.actionMessage, required this.actionSuccess,
  });

  @override
  Widget build(BuildContext context) {
    final raw     = data['data'] as Map<String, dynamic>? ?? {};
    final profile = raw['profile'] as Map<String, dynamic>? ?? {};
    final actions = data['ui_actions'] as Map<String, dynamic>? ?? {};
    final hotel   = raw['hotel']   as Map<String, dynamic>?;
    final travel  = raw['travel']  as Map<String, dynamic>?;
    final sessions= raw['sessions'] as List<dynamic>? ?? [];

    final id      = profile['id'] as int? ?? 0;
    final name    = profile['fullname']?.toString() ?? '—';
    final gType   = profile['guest_type']?.toString() ?? 'Guest';
    final lang    = profile['language']?.toString();
    final imgPath = profile['image']?.toString();
    final bagGiven= profile['bag_alloted'] == true || profile['bag_alloted'] == 1;

    final canHotelIn  = actions['can_hotel_check_in']  == true;
    final canHotelOut = actions['can_hotel_check_out'] == true;
    final canBag      = actions['can_allot_bag']        == true;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        _handle(),
        const SizedBox(height: 20),
        // avatar
        Container(width: 80, height: 80,
          decoration: BoxDecoration(
            color: _amber.withOpacity(0.15), borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _amber.withOpacity(0.3), width: 2),
          ),
          child: imgPath != null && imgPath.isNotEmpty
              ? ClipRRect(borderRadius: BorderRadius.circular(22),
                  child: Image.network(
                    'https://api.bookbrahmalitfest.in/$imgPath',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _initials(name),
                  ))
              : _initials(name),
        ),
        const SizedBox(height: 12),
        Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 4),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(color: _amber.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
            child: Text(gType, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _amber))),
          if (lang != null) ...[
            const SizedBox(width: 8),
            Text(lang, style: const TextStyle(fontSize: 12, color: _sub)),
          ],
        ]),
        const SizedBox(height: 20),

        // sessions
        if (sessions.isNotEmpty) ...[
          _sectionTitle('Sessions'),
          ...sessions.map((s) {
            final sm = s as Map<String, dynamic>;
            return _infoRow(
              Icons.event_rounded,
              sm['title']?.toString() ?? '—',
              '${sm['start_time'] ?? ''} · ${sm['role'] ?? ''}',
              _blue,
            );
          }),
          const SizedBox(height: 12),
        ],

        // hotel
        if (hotel != null) ...[
          _sectionTitle('Accommodation'),
          _infoRow(Icons.hotel_rounded,
              hotel['hotel_name']?.toString() ?? '—',
              'Room ${hotel['room_no'] ?? '—'}',
              _green),
          const SizedBox(height: 12),
        ],

        // travel
        if (travel != null) ...[
          _sectionTitle('Travel'),
          if (travel['onward'] != null) _travelRow('Onward', travel['onward'] as Map),
          if (travel['return'] != null) _travelRow('Return', travel['return'] as Map),
          const SizedBox(height: 12),
        ],

        // action message
        if (actionMessage != null) _ActionMsg(message: actionMessage!, success: actionSuccess),

        // action buttons (from ui_actions only)
        if (actionMessage == null) ...[
          if (canHotelIn)
            _ActionBtn(label: 'Hotel Check-In', icon: Icons.login_rounded, color: _green,
                loading: actionLoading, onTap: () => onAction(id, AppConstants.hotelCheckin)),
          if (canHotelOut)
            Padding(padding: const EdgeInsets.only(top: 10),
              child: _ActionBtn(label: 'Hotel Check-Out', icon: Icons.logout_rounded, color: _amber,
                  loading: actionLoading, onTap: () => onAction(id, AppConstants.hotelCheckout))),
          if (canBag)
            Padding(padding: const EdgeInsets.only(top: 10),
              child: _ActionBtn(label: 'Allot Festival Kit Bag', icon: Icons.card_giftcard_rounded,
                  color: _blue, loading: actionLoading,
                  onTap: () => onAction(id, AppConstants.guestBagAllot))),
          if (!canHotelIn && !canHotelOut && !canBag)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: _green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _green.withOpacity(0.3))),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.check_circle_rounded, color: _green, size: 18),
                SizedBox(width: 8),
                Text('All tasks completed', style: TextStyle(color: _green, fontWeight: FontWeight.w600)),
              ]),
            ),
        ],
        const SizedBox(height: 16),
        TextButton(
          onPressed: onDismiss,
          child: const Text('Scan Next', style: TextStyle(color: _sub, fontSize: 15)),
        ),
      ]),
    );
  }

  Widget _initials(String name) => Center(child: Text(
    name.isNotEmpty ? name[0].toUpperCase() : '?',
    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: _amber),
  ));

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Align(alignment: Alignment.centerLeft,
        child: Text(t, style: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w700, color: _sub, letterSpacing: 0.5))),
  );

  Widget _infoRow(IconData icon, String title, String sub, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      Container(width: 38, height: 38,
        decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(11)),
        child: Icon(icon, size: 18, color: color)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
        if (sub.isNotEmpty)
          Text(sub, style: const TextStyle(fontSize: 12, color: _sub)),
      ])),
    ]),
  );

  Widget _travelRow(String label, Map t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      Container(width: 38, height: 38,
        decoration: BoxDecoration(color: _blue.withOpacity(0.12), borderRadius: BorderRadius.circular(11)),
        child: const Icon(Icons.flight_rounded, size: 18, color: _blue)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$label · ${t['from']} → ${t['to']}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
        Text('${t['date_time'] ?? ''} · ${t['status'] ?? ''}',
            style: const TextStyle(fontSize: 12, color: _sub)),
      ])),
    ]),
  );
}

// ── ERROR RESULT ──────────────────────────────────────────────────────────────
class _ErrorResult extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;
  const _ErrorResult({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(28),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      _handle(),
      const SizedBox(height: 24),
      Container(width: 70, height: 70,
        decoration: BoxDecoration(color: _red.withOpacity(0.15), borderRadius: BorderRadius.circular(22)),
        child: const Icon(Icons.qr_code_2_rounded, size: 34, color: _red)),
      const SizedBox(height: 14),
      const Text('Scan Failed', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
      const SizedBox(height: 8),
      Text(message, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: _sub, height: 1.4)),
      const SizedBox(height: 24),
      SizedBox(width: double.infinity,
        child: ElevatedButton(
          onPressed: onDismiss,
          style: ElevatedButton.styleFrom(
              backgroundColor: _red, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          child: const Text('Try Again', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        )),
    ]),
  );
}

// ── SHARED WIDGETS ────────────────────────────────────────────────────────────
Widget _handle() => Center(child: Container(
    width: 44, height: 4,
    decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(2))));

class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool loading;
  final VoidCallback onTap;
  const _ActionBtn({required this.label, required this.icon, required this.color,
    required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: ElevatedButton.icon(
      onPressed: loading ? null : onTap,
      icon: loading
          ? const SizedBox(width: 18, height: 18,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
          : Icon(icon, size: 20),
      label: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color, foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
      ),
    ),
  );
}

class _ActionMsg extends StatelessWidget {
  final String message;
  final bool success;
  const _ActionMsg({required this.message, required this.success});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: (success ? _green : _red).withOpacity(0.12),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: (success ? _green : _red).withOpacity(0.35)),
    ),
    child: Row(children: [
      Icon(success ? Icons.check_circle_rounded : Icons.error_rounded,
          color: success ? _green : _red, size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(message,
          style: TextStyle(fontSize: 14, color: success ? _green : _red,
              fontWeight: FontWeight.w600))),
    ]),
  );
}