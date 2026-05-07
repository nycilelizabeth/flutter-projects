import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../theme/colors.dart';
import '../widgets/bblf_top_bar.dart';
import '../widgets/bblf_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _currentNavIndex = -1; // -1 = none active (news is not in bottom nav)

  final List<Map<String, dynamic>> newsItems = [
    {
      'title': 'Festival Lineup Announced!',
      'subtitle': 'Over 50 renowned authors and speakers confirmed for BBLF 2026',
      'image': 'https://images.unsplash.com/photo-1512820790803-83ca734?ixlib=rb-4.0.3&auto=format&fit=crop&w=1000&q=80',
      'date': 'Jan 5, 2026',
      'isNew': true,
    },
    {
      'title': 'Registration Now Open',
      'subtitle': 'Secure your spot for Book Brahma 2026 — free entry for all',
      'image': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?ixlib=rb-4.0.3&auto=format&fit=crop&w=1000&q=80',
      'date': 'Jan 3, 2026',
      'isNew': false,
    },
    {
      'title': 'Special Guest Announcement',
      'subtitle': 'Award-winning author joins the lineup for a keynote session',
      'image': 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?ixlib=rb-4.0.3&auto=format&fit=crop&w=1000&q=80',
      'date': 'Dec 28, 2025',
      'isNew': true,
    },
    {
      'title': 'Venue Updates',
      'subtitle': 'New seating arrangements and accessibility features announced',
      'image': 'https://images.unsplash.com/photo-1560472354-b33ff0c44a43?ixlib=rb-4.0.3&auto=format&fit=crop&w=1000&q=80',
      'date': 'Dec 25, 2025',
      'isNew': false,
    },
    {
      'title': 'Volunteer Applications Open',
      'subtitle': 'Join our amazing team of festival volunteers for BBLF 2026',
      'image': 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?ixlib=rb-4.0.3&auto=format&fit=crop&w=1000&q=80',
      'date': 'Dec 20, 2025',
      'isNew': false,
    },
  ];

  void _onNavTap(int index) {
    // Bottom nav items: 0=Home 1=Schedule 2=Speakers 3=Media 4=Favorites
    // Since NewsScreen is pushed separately, we pop back and let MainScreen handle
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.bodyBg,
        drawer: BBLFDrawer(
          activeRoute: 'news',
          onNavigate: (route) {
            Navigator.pop(context); // close drawer
            Navigator.pop(context); // go back to MainScreen
            // MainScreen will handle the route via onNavigate if needed
          },
        ),
        appBar: PreferredSize(preferredSize: Size.zero, child: Container()),
        bottomNavigationBar: BBLFBottomNavBar(
          currentIndex: -1, // none selected
          onTap: _onNavTap,
        ),
        body: Column(
          children: [
            BBLFTopBar(scaffoldKey: _scaffoldKey, searchHint: 'Search news...'),
            // Header
            Container(
              color: AppColors.heroBg,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
              child: Row(
                children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withOpacity(0.2)),
                    ),
                    child: const Icon(Icons.newspaper_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('BBLF 2026', style: TextStyle(
                          color: AppColors.gold, fontSize: 11,
                          fontWeight: FontWeight.w700, letterSpacing: 2.5)),
                      SizedBox(height: 3),
                      Text('News & Updates',
                          style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ],
              ),
            ),
            // News list
            Expanded(
              child: RefreshIndicator(
                onRefresh: _onRefresh,
                color: AppColors.coral,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  itemCount: newsItems.length,
                  itemBuilder: (context, index) => _buildNewsCard(newsItems[index]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewsCard(Map<String, dynamic> news) {
    return GestureDetector(
      onTap: () => _showNewsDetails(news),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 3)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            ClipRRect(
              borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)),
              child: CachedNetworkImage(
                imageUrl: news['image'],
                width: 90, height: 90,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  width: 90, height: 90,
                  color: AppColors.periLight,
                  child: const Icon(Icons.image_rounded, color: AppColors.periwinkle, size: 28),
                ),
                errorWidget: (_, __, ___) => Container(
                  width: 90, height: 90,
                  color: AppColors.periLight,
                  child: const Icon(Icons.newspaper_rounded, color: AppColors.periwinkle, size: 28),
                ),
              ),
            ),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(news['title'],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary, height: 1.3)),
                        ),
                        if (news['isNew'] == true) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                                color: AppColors.coral, borderRadius: BorderRadius.circular(8)),
                            child: const Text('NEW',
                                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(news['subtitle'],
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecond, height: 1.4)),
                    const SizedBox(height: 8),
                    Row(children: [
                      const Icon(Icons.access_time_rounded, size: 12, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(news['date'],
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNewsDetails(Map<String, dynamic> news) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NewsDetailSheet(news: news),
    );
  }

  Future<void> _onRefresh() async {
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('News updated!'), behavior: SnackBarBehavior.floating),
      );
    }
  }
}

class _NewsDetailSheet extends StatelessWidget {
  final Map<String, dynamic> news;
  const _NewsDetailSheet({required this.news});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 10),
            width: 40, height: 4,
            decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(news['title'],
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.access_time_rounded, size: 13, color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Text(news['date'], style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    if (news['isNew'] == true) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: AppColors.coral, borderRadius: BorderRadius.circular(8)),
                        child: const Text('NEW',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CachedNetworkImage(
                      imageUrl: news['image'],
                      height: 200, width: double.infinity,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        height: 200,
                        color: AppColors.periLight,
                        child: const Center(child: Icon(Icons.image_rounded, color: AppColors.periwinkle, size: 48)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(news['subtitle'],
                      style: const TextStyle(fontSize: 15, color: AppColors.textSecond, height: 1.6)),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}