import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/colors.dart';
import '../providers/favorites_provider.dart';
import '../widgets/bblf_top_bar.dart';
import '../widgets/bblf_drawer.dart';

class FavoritesScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;
  const FavoritesScreen({super.key, this.onNavigate});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final favProvider = Provider.of<FavoritesProvider>(context);
    final favorites = favProvider.favorites;

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.bodyBg,
        drawer: BBLFDrawer(
          activeRoute: 'favorites',
          onNavigate: widget.onNavigate ?? (_) {},
        ),
        appBar: PreferredSize(preferredSize: Size.zero, child: Container()),
        body: Column(
          children: [
            BBLFTopBar(
              scaffoldKey: _scaffoldKey,
              searchHint: 'Search saved items...',
            ),
            // Header banner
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
                    child: const Icon(Icons.bookmark_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('MY COLLECTION',
                          style: TextStyle(
                              color: AppColors.gold, fontSize: 11,
                              fontWeight: FontWeight.w700, letterSpacing: 2.5)),
                      const SizedBox(height: 3),
                      Row(children: [
                        const Text('Favorites',
                            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                        if (favorites.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.gold.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.gold.withOpacity(0.4)),
                            ),
                            child: Text('${favorites.length}',
                                style: const TextStyle(
                                    color: AppColors.gold, fontSize: 13, fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ]),
                    ],
                  ),
                ],
              ),
            ),
            // Body
            Expanded(
              child: favorites.isEmpty
                  ? _buildEmpty()
                  : _buildList(favorites, favProvider),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(color: AppColors.goldLight, shape: BoxShape.circle),
            child: const Icon(Icons.bookmark_border_rounded, color: AppColors.gold, size: 40),
          ),
          const SizedBox(height: 20),
          const Text('Nothing saved yet',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          const Text('Bookmark sessions\nto find them here.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSecond, height: 1.5)),
          const SizedBox(height: 24),
          const Text('Tap the 🔖 icon on any session card',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Widget _buildList(List<FavoriteSession> favorites, FavoritesProvider provider) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: favorites.length,
      itemBuilder: (context, i) {
        final fav = favorites[i];
        return _FavoriteCard(
          session: fav,
          onRemove: () => provider.remove(fav.id),
        );
      },
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  final FavoriteSession session;
  final VoidCallback onRemove;

  const _FavoriteCard({required this.session, required this.onRemove});

  Color _accentColor() {
    if (session.isLive) return AppColors.coral;
    final h = session.id % 4;
    if (h == 0) return AppColors.periwinkle;
    if (h == 1) return AppColors.gold;
    if (h == 2) return AppColors.sage;
    return AppColors.coral;
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accentColor();
    return Container(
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
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: accent),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(13, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                const Icon(Icons.schedule_rounded, size: 13, color: AppColors.textMuted),
                                const SizedBox(width: 4),
                                Text(session.timeDisplay,
                                    style: const TextStyle(
                                        fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecond)),
                              ]),
                              const SizedBox(height: 2),
                              Row(children: [
                                const Icon(Icons.location_on_rounded, size: 13, color: AppColors.textMuted),
                                const SizedBox(width: 4),
                                Text(session.venueName,
                                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                              ]),
                            ],
                          ),
                        ),
                        if (session.isLive)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.coralLight,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.coral.withOpacity(0.3)),
                            ),
                            child: const Text('LIVE',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.coral)),
                          ),
                        const SizedBox(width: 8),
                        // Remove from favorites
                        GestureDetector(
                          onTap: () {
                            onRemove();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${session.title} removed from favorites'),
                                duration: const Duration(seconds: 2),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          child: const Icon(Icons.bookmark_rounded, color: AppColors.periwinkle, size: 22),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(session.title,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary, height: 1.3)),
                    if (session.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(session.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecond, height: 1.4)),
                    ],
                    if (session.guestNames.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(children: [
                        const Icon(Icons.people_rounded, size: 13, color: AppColors.textMuted),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            session.guestNames.take(3).join(', ') +
                                (session.guestNames.length > 3 ? ' +${session.guestNames.length - 3} more' : ''),
                            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ]),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
