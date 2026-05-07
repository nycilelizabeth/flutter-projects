import 'package:flutter/material.dart';
import '../theme/colors.dart';
import 'auth_service.dart';
import 'login_screen.dart';
import 'registration_data.dart';
import 'register_step2_screen.dart';

class RegisterScreen extends StatefulWidget {
  /// Pass existing data when coming back from step 2
  final RegistrationData? existingData;
  const RegisterScreen({super.key, this.existingData});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _confirmPasswordController;
  late final TextEditingController _phoneController;
  late final TextEditingController _cityController;

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  late String _userType;
  late List<String> _selectedLanguages;

  final List<String> _userTypes = [
    'student', 'professional', 'author', 'educator', 'other'
  ];
  final List<String> _allLanguages = [
    'Kannada', 'English', 'Hindi', 'Tamil', 'Telugu', 'Malayalam'
  ];

  @override
  void initState() {
    super.initState();
    // Pre-fill from existing data if coming back from step 2
    final d = widget.existingData;
    _nameController = TextEditingController(text: d?.name ?? '');
    _emailController = TextEditingController(text: d?.email ?? '');
    _passwordController = TextEditingController(text: d?.password ?? '');
    _confirmPasswordController = TextEditingController(text: d?.password ?? '');
    _phoneController = TextEditingController(text: d?.phone ?? '');
    _cityController = TextEditingController(text: d?.city ?? '');
    _userType = d?.userType ?? 'student';
    _selectedLanguages = List<String>.from(d?.languages ?? []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _continue() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedLanguages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one language'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Save to data object — NO API call yet
    final data = widget.existingData ?? RegistrationData();
    data.name = _nameController.text.trim();
    data.email = _emailController.text.trim();
    data.password = _passwordController.text;
    data.phone = _phoneController.text.trim();
    data.city = _cityController.text.trim();
    data.userType = _userType;
    data.languages = List<String>.from(_selectedLanguages);

    // Go to step 2, passing the data object
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RegisterStep2Screen(data: data),
      ),
    );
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
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          size: 20, color: AppColors.textPrimary),
                    ),
                    const Expanded(
                      child: Text('Create Account',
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
                  _stepLine(false),
                  _stepDot(2, false, 'Interests'),
                  _stepLine(false),
                  _stepDot(3, false, 'Your Pass'),
                ]),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _InputField(
                          controller: _nameController,
                          label: 'Full Name',
                          hint: 'Enter your full name',
                          icon: Icons.person_outline_rounded,
                          validator: (v) => v == null || v.isEmpty
                              ? 'Name is required' : null,
                        ),
                        const SizedBox(height: 14),
                        _InputField(
                          controller: _emailController,
                          label: 'Email',
                          hint: 'Enter your email',
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Email is required';
                            if (!v.contains('@')) return 'Enter a valid email';
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        _InputField(
                          controller: _phoneController,
                          label: 'Phone Number',
                          hint: 'Enter your phone number',
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Phone is required';
                            if (v.length < 10) return 'Enter a valid phone number';
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        _InputField(
                          controller: _cityController,
                          label: 'City',
                          hint: 'Enter your city',
                          icon: Icons.location_city_outlined,
                          validator: (v) => v == null || v.isEmpty
                              ? 'City is required' : null,
                        ),
                        const SizedBox(height: 14),
                        _InputField(
                          controller: _passwordController,
                          label: 'Password',
                          hint: 'Min. 8 characters',
                          icon: Icons.lock_outline_rounded,
                          obscureText: _obscurePassword,
                          suffixIcon: GestureDetector(
                            onTap: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                            child: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: AppColors.textMuted, size: 20),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Password is required';
                            if (v.length < 8) return 'Minimum 8 characters';
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        _InputField(
                          controller: _confirmPasswordController,
                          label: 'Confirm Password',
                          hint: 'Re-enter your password',
                          icon: Icons.lock_outline_rounded,
                          obscureText: _obscureConfirm,
                          suffixIcon: GestureDetector(
                            onTap: () => setState(
                                () => _obscureConfirm = !_obscureConfirm),
                            child: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: AppColors.textMuted, size: 20),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty)
                              return 'Please confirm your password';
                            if (v != _passwordController.text)
                              return 'Passwords do not match';
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // User type
                        const Text('I am a',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary)),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8, runSpacing: 8,
                          children: _userTypes.map((type) {
                            final selected = _userType == type;
                            return GestureDetector(
                              onTap: () => setState(() => _userType = type),
                              child: _chip(
                                  _capitalize(type), selected,
                                  AppColors.periwinkle),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 20),

                        // Languages
                        const Text('Languages known',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary)),
                        const SizedBox(height: 4),
                        const Text('Select all that apply',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textMuted)),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8, runSpacing: 8,
                          children: _allLanguages.map((lang) {
                            final selected = _selectedLanguages.contains(lang);
                            return GestureDetector(
                              onTap: () => setState(() {
                                if (selected) {
                                  _selectedLanguages.remove(lang);
                                } else {
                                  _selectedLanguages.add(lang);
                                }
                              }),
                              child: _chip(lang, selected, AppColors.gold),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 32),

                        // Continue button
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _continue,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.heroBg,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                            ),
                            child: const Text('Continue',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ),

                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Already have an account? ',
                                style: TextStyle(
                                    fontSize: 14, color: AppColors.textSecond)),
                            GestureDetector(
                              onTap: () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const LoginScreen()),
                              ),
                              child: const Text('Sign In',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.periwinkle)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, bool selected, Color activeColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? activeColor.withOpacity(0.12) : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected ? activeColor : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selected) ...[
            Icon(Icons.check_rounded, size: 13, color: activeColor),
            const SizedBox(width: 4),
          ],
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? activeColor : AppColors.textSecond)),
        ],
      ),
    );
  }

  Widget _stepDot(int step, bool active, String label) => Column(children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
              color: active ? AppColors.periwinkle : AppColors.border,
              shape: BoxShape.circle),
          child: Center(
            child: Text('$step',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: active ? Colors.white : AppColors.textMuted)),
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

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

// ─── Input Field ──────────────────────────────────────────────────────────────

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;

  const _InputField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.suffixIcon,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          validator: validator,
          style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
            prefixIcon: Icon(icon, color: AppColors.textMuted, size: 20),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                    color: AppColors.periwinkle, width: 1.5)),
            errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.coral)),
            focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                    color: AppColors.coral, width: 1.5)),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }
}