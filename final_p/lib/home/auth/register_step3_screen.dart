import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../theme/colors.dart';
import 'auth_service.dart';
import 'registration_data.dart';
import '../screens/main_screen.dart';

class RegisterStep3Screen extends StatefulWidget {
  final RegistrationData data;
  const RegisterStep3Screen({super.key, required this.data});

  @override
  State<RegisterStep3Screen> createState() => _RegisterStep3ScreenState();
}

class _RegisterStep3ScreenState extends State<RegisterStep3Screen> {
  bool _isLoading = true;
  String? _errorMessage;
  String? _registrationCode;
  String? _userName;

  @override
  void initState() {
    super.initState();
    // Call API for the FIRST and ONLY time here
    _submitRegistration();
  }

  Future<void> _submitRegistration() async {
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      // Step 1: Register user
      final result = await AuthService().register(
        name: widget.data.name,
        email: widget.data.email,
        password: widget.data.password,
        phone: widget.data.phone,
        city: widget.data.city,
        userType: widget.data.userType,
        languages: widget.data.languages,
      );

      if (!mounted) return;

      if (result['success'] != true) {
        setState(() {
          _isLoading = false;
          _errorMessage = result['message']?.toString() ?? 'Registration failed';
        });
        return;
      }

      final userId = result['user_id'] as int;
      final festivalId = result['festival_id'] as int;
      final regCode = result['registration_code'] as String;

      // Step 2: Update profile (optional — won't block if it fails)
      if (widget.data.interests.isNotEmpty ||
          widget.data.ageGroup != '18_25') {
        await AuthService().updateProfile(
          userId: userId,
          festivalId: festivalId,
          ageGroup: widget.data.ageGroup,
          interests: widget.data.interests,
          heardFrom: widget.data.heardFrom,
          attendsWith: widget.data.attendsWith,
        );
      }

      // Step 3: Login to get full user data from server and save it locally.
      final loginResult = await AuthService().login(
        email: widget.data.email,
        password: widget.data.password,
      );

      if (!mounted) return;

      if (loginResult['success'] != true) {
        setState(() {
          _isLoading = false;
          _errorMessage = loginResult['message']?.toString() ??
              'Registration succeeded but could not log in. Please sign in manually.';
        });
        return;
      }

      // Login succeeded — user is now saved in AuthService with real server data
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _registrationCode = regCode;
        _userName = widget.data.name;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Scaffold(
        backgroundColor: AppColors.bodyBg,
        body: SafeArea(
          child: Column(
            children: [
              // Top bar
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                child: Row(
                  children: [
                    // Only show back if error (not after success)
                    if (_errorMessage != null)
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            size: 20, color: AppColors.textPrimary),
                      )
                    else
                      const SizedBox(width: 16),
                    const Expanded(
                      child: Text('Your Festival Pass',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                    ),
                  ],
                ),
              ),

              // Progress
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 14),
                child: Row(children: [
                  _stepDot(1, true, 'Details'),
                  _stepLine(true),
                  _stepDot(2, true, 'Interests'),
                  _stepLine(_registrationCode != null),
                  _stepDot(3, _registrationCode != null, 'Your Pass'),
                ]),
              ),

              Expanded(
                child: _isLoading
                    ? _buildLoading()
                    : _errorMessage != null
                        ? _buildError()
                        : _buildSuccess(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              color: AppColors.periLight,
              shape: BoxShape.circle,
            ),
            child: const CircularProgressIndicator(
                color: AppColors.periwinkle, strokeWidth: 3),
          ),
          const SizedBox(height: 20),
          const Text('Setting up your account...',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          const Text('Please wait a moment',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Widget _buildError() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 40),
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
                color: AppColors.coralLight, shape: BoxShape.circle),
            child: const Icon(Icons.error_outline_rounded,
                color: AppColors.coral, size: 36),
          ),
          const SizedBox(height: 20),
          const Text('Registration Failed',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.coralLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.coral.withOpacity(0.3)),
            ),
            child: Text(_errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.coral,
                    fontSize: 13,
                    height: 1.5)),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _submitRegistration,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.heroBg,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Try Again',
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('← Go back to edit details',
                style: TextStyle(
                    color: AppColors.periwinkle,
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccess() {
    final code = _registrationCode!;
    final name = _userName ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Success banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.sageLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.sage.withOpacity(0.4)),
            ),
            child: Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                    color: AppColors.sage.withOpacity(0.2),
                    shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_rounded,
                    color: AppColors.sage, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Welcome, ${name.split(' ').first}! 🎉',
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    const Text('You\'re registered for BBLF 2026!',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textSecond)),
                  ],
                ),
              ),
            ]),
          ),

          const SizedBox(height: 24),

          // QR Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 20,
                    offset: const Offset(0, 8)),
              ],
            ),
            child: Column(
              children: [
                // Festival header
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                          color: AppColors.heroBg,
                          borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.menu_book_rounded,
                          color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('BBLF 2026',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary)),
                        Text('Book Brahma LitFest',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.textMuted)),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 20),
                _DashedDivider(),
                const SizedBox(height: 20),

                // QR Code
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border)),
                  child: QrImageView(
                    data: code,
                    version: QrVersions.auto,
                    size: 200,
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: AppColors.heroBg),
                    dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: AppColors.textPrimary),
                  ),
                ),

                const SizedBox(height: 16),

                // Code text
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                      color: AppColors.periLight,
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(code,
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.periwinkle,
                          letterSpacing: 2)),
                ),

                const SizedBox(height: 8),
                const Text('Show this QR at the festival entrance',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textMuted)),

                const SizedBox(height: 20),
                _DashedDivider(),
                const SizedBox(height: 16),

                // Details row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _passDetail(Icons.calendar_today_rounded, 'Date', 'Aug 21–23'),
                    _passDetail(Icons.location_on_rounded, 'Venue', 'Bengaluru'),
                    _passDetail(Icons.person_rounded, 'Name',
                        name.split(' ').first),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const MainScreen()),
                (_) => false,
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.heroBg,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: const Text('Go to Festival App',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _passDetail(IconData icon, String label, String value) => Column(
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(
                  fontSize: 10, color: AppColors.textMuted)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
        ],
      );

  Widget _stepDot(int step, bool active, String label) => Column(children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
              color: active ? AppColors.periwinkle : AppColors.border,
              shape: BoxShape.circle),
          child: Center(
            child: active
                ? const Icon(Icons.check_rounded,
                    color: Colors.white, size: 14)
                : Text('$step',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMuted)),
          ),
        ),
        const SizedBox(height: 4),
        Text(label,
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: active ? AppColors.periwinkle : AppColors.textMuted)),
      ]);

  Widget _stepLine(bool active) => Expanded(
        child: Container(
          height: 2,
          margin: const EdgeInsets.only(bottom: 18),
          color: active ? AppColors.periwinkle : AppColors.border,
        ),
      );
}

// ─── Dashed Divider ───────────────────────────────────────────────────────────

class _DashedDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dashWidth = 6.0;
        const dashSpace = 4.0;
        final count =
            (constraints.maxWidth / (dashWidth + dashSpace)).floor();
        return Row(
          children: List.generate(
            count,
            (_) => Row(children: [
              Container(
                  width: dashWidth,
                  height: 1.5,
                  color: AppColors.border),
              const SizedBox(width: dashSpace),
            ]),
          ),
        );
      },
    );
  }
}