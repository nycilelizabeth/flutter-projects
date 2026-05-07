import 'dart:async';  // ✅ ADD THIS
import 'package:flutter/material.dart';
import '../theme/colors.dart';

class BBLFTimer extends StatefulWidget {
  final DateTime endDate;

  const BBLFTimer({super.key, required this.endDate});

  @override
  State<BBLFTimer> createState() => _BBLFTimerState();
}

class _BBLFTimerState extends State<BBLFTimer> {
  String days = '00';
  String hours = '00';
  String minutes = '00';
  String seconds = '00';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _updateTimer();
    });
  }

  void _updateTimer() {
    final diff = widget.endDate.difference(DateTime.now());
    if (diff.isNegative) {
      setState(() {
        days = hours = minutes = seconds = '--';
      });
      _timer?.cancel();
    } else {
      final totalSeconds = diff.inSeconds;
      days = (totalSeconds ~/ 86400).toString().padLeft(2, '0');
      hours = ((totalSeconds ~/ 3600) % 24).toString().padLeft(2, '0');
      minutes = ((totalSeconds ~/ 60) % 60).toString().padLeft(2, '0');
      seconds = (totalSeconds % 60).toString().padLeft(2, '0');
      
      setState(() {});
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
      decoration: BoxDecoration(
        color: BBLFColors.primaryGold,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: BBLFColors.primaryDarkBlue.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _TimeBox(value: days, label: 'DAYS'),
          _TimeSeparator(),
          _TimeBox(value: hours, label: 'HRS'),
          _TimeSeparator(),
          _TimeBox(value: minutes, label: 'MINS'),
          _TimeSeparator(),
          _TimeBox(value: seconds, label: 'SECS'),
        ],
      ),
    );
  }
}

class _TimeBox extends StatelessWidget {
  final String value;
  final String label;

  const _TimeBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: BBLFColors.primaryDarkBlue,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: BBLFColors.primaryDarkBlue,
          ),
        ),
      ],
    );
  }
}

class _TimeSeparator extends StatelessWidget {
  const _TimeSeparator({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        ':',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: BBLFColors.primaryDarkBlue,
        ),
      ),
    );
  }
}
