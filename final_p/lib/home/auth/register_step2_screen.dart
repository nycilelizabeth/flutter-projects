import 'package:flutter/material.dart';
import '../theme/colors.dart';
import 'registration_data.dart';
import 'register_step3_screen.dart';

class RegisterStep2Screen extends StatefulWidget {
  final RegistrationData data;
  const RegisterStep2Screen({super.key, required this.data});

  @override
  State<RegisterStep2Screen> createState() => _RegisterStep2ScreenState();
}

class _RegisterStep2ScreenState extends State<RegisterStep2Screen> {
  late String _ageGroup;
  late String _heardFrom;
  late String _attendsWith;
  late List<String> _selectedInterests;

  final List<String> _ageGroups = [
    'under_18', '18_25', '26_35', '36_50', 'above_50'
  ];
  final List<String> _ageLabels = [
    'Under 18', '18–25', '26–35', '36–50', 'Above 50'
  ];
  final List<String> _allInterests = [
    'Literature', 'Cinema', 'Technology', 'Music',
    'Art', 'Science', 'Politics', 'History', 'Philosophy', 'Theatre',
  ];
  final List<String> _heardFromOptions = [
    'Social Media', 'Friend / Family', 'Newspaper',
    'Poster / Banner', 'Online Search', 'Other',
  ];
  final List<String> _attendsWithOptions = [
    'alone', 'friends', 'family', 'colleagues',
  ];

  @override
  void initState() {
    super.initState();
    // Pre-fill from existing data (if user came back from step 3)
    _ageGroup = widget.data.ageGroup;
    _heardFrom = widget.data.heardFrom;
    _attendsWith = widget.data.attendsWith;
    _selectedInterests = List<String>.from(widget.data.interests);
  }

  void _continue() {
    // Save to data object — NO API call yet
    widget.data.ageGroup = _ageGroup;
    widget.data.interests = List<String>.from(_selectedInterests);
    widget.data.heardFrom = _heardFrom;
    widget.data.attendsWith = _attendsWith;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RegisterStep3Screen(data: widget.data),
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
                      child: Text('Your Interests',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                    ),
                    TextButton(
                      onPressed: _continue,
                      child: const Text('Skip',
                          style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 14,
                              fontWeight: FontWeight.w600)),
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
                  _stepLine(false),
                  _stepDot(3, false, 'Your Pass'),
                ]),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Info banner
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.goldLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppColors.gold.withOpacity(0.3)),
                        ),
                        child: Row(children: [
                          const Icon(Icons.info_outline_rounded,
                              color: AppColors.gold, size: 18),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'This step is optional. Tap Skip to continue.',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecond,
                                  height: 1.4),
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 22),

                      // Age group
                      _sectionTitle('Age Group'),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8, runSpacing: 8,
                        children: List.generate(_ageGroups.length, (i) {
                          final selected = _ageGroup == _ageGroups[i];
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _ageGroup = _ageGroups[i]),
                            child: _chip(
                                _ageLabels[i], selected, AppColors.periwinkle),
                          );
                        }),
                      ),
                      const SizedBox(height: 22),

                      // Interests
                      _sectionTitle('Interests'),
                      const SizedBox(height: 4),
                      const Text('Select all that apply',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8, runSpacing: 8,
                        children: _allInterests.map((interest) {
                          final selected =
                              _selectedInterests.contains(interest);
                          return GestureDetector(
                            onTap: () => setState(() {
                              if (selected) {
                                _selectedInterests.remove(interest);
                              } else {
                                _selectedInterests.add(interest);
                              }
                            }),
                            child: _chip(
                                interest, selected, AppColors.periwinkle),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 22),

                      // How did you hear
                      _sectionTitle('How did you hear about us?'),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8, runSpacing: 8,
                        children: _heardFromOptions.map((opt) {
                          final selected = _heardFrom == opt;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _heardFrom = opt),
                            child: _chip(opt, selected, AppColors.coral),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 22),

                      // Attending with
                      _sectionTitle('I am attending with'),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8, runSpacing: 8,
                        children: _attendsWithOptions.map((opt) {
                          final selected = _attendsWith == opt;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _attendsWith = opt),
                            child: _chip(
                                _capitalize(opt), selected, AppColors.sage),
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
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(title,
      style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary));

  Widget _chip(String label, bool selected, Color activeColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? activeColor.withOpacity(0.12) : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: selected ? activeColor : AppColors.border),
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
            child: active && step < 3
                ? const Icon(Icons.check_rounded,
                    color: Colors.white, size: 14)
                : Text('$step',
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