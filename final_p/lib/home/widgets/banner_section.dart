import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../theme/colors.dart';
import 'countdown_timer.dart';

class BannerSection extends StatelessWidget {
  final List<dynamic> banners;
  final Widget countdown;

  const BannerSection({super.key, required this.banners, required this.countdown});

  @override
  Widget build(BuildContext context) {
    if (banners.isEmpty) {
      return Container(
        height: 200,
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(child: Text('No banners available')),
      );
    }
    return Stack(
      children: [
        SizedBox(
          height: 200,
          child: PageView.builder(
            itemCount: banners.length,
            itemBuilder: (context, index) {
              final banner = banners[index];
              final imageUrl = banner['image'] ?? '';
              return Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  image: imageUrl.isNotEmpty
                      ? DecorationImage(
                          image: CachedNetworkImageProvider(imageUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                  color: BBLFColors.primaryGold.withOpacity(0.3),
                ),
              );
            },
          ),
        ),
        Positioned(bottom: 20, right: 20, child: countdown),
      ],
    );
  }
}