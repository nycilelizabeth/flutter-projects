import 'package:flutter/material.dart';
import '../theme/colors.dart';

class AnnouncementsSection extends StatelessWidget {
  final List<dynamic> announcements;

  const AnnouncementsSection({Key? key, required this.announcements})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Announcements',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: BBLFColors.primaryDarkBlue,
            ),
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: announcements.length > 3 ? 3 : announcements.length,
          itemBuilder: (context, index) {
            final ann = announcements[index];
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: BBLFColors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Text(
                ann['title'] ?? 'Announcement ${index + 1}',
                style: const TextStyle(fontSize: 16),
              ),
            );
          },
        ),
      ],
    );
  }
}
