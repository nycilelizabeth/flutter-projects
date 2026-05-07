import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:provider/provider.dart';
import '../theme/colors.dart';
import '../providers/favorites_provider.dart';
import '../screens/profile_screen.dart';
import '../widgets/bblf_top_bar.dart';
import '../widgets/bblf_drawer.dart';

// ─── MODELS ──────────────────────────────────────────────────────────────────

class SessionGuest {
  final int id;
  final String name;
  final String role;
  final String type;
  final String? image;

  const SessionGuest({
    required this.id,
    required this.name,
    required this.role,
    required this.type,
    this.image,
  });

  factory SessionGuest.fromJson(Map<String, dynamic> json) => SessionGuest(
        id: json['id'] as int,
        name: json['name']?.toString() ?? '',
        role: json['role']?.toString() ?? '',
        type: json['type']?.toString() ?? '',
        image: json['image']?.toString(),
      );
}

class SessionVenue {
  final String name;
  final String? mapLink;

  const SessionVenue({required this.name, this.mapLink});

  factory SessionVenue.fromJson(Map<String, dynamic> json) => SessionVenue(
        name: json['name']?.toString() ?? '',
        mapLink: json['map_link']?.toString(),
      );
}

class Session {
  final int id;
  final String title;
  final String description;
  final String timeDisplay;
  final String startTimestamp;
  final String endTimestamp;
  final bool isLive;
  final String? streamUrl;
  final SessionVenue venue;
  final List<SessionGuest> guests;

  const Session({
    required this.id,
    required this.title,
    required this.description,
    required this.timeDisplay,
    required this.startTimestamp,
    required this.endTimestamp,
    required this.isLive,
    this.streamUrl,
    required this.venue,
    required this.guests,
  });

  factory Session.fromJson(Map<String, dynamic> json) => Session(
        id: json['id'] as int,
        title: json['title']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        timeDisplay: json['time_display']?.toString() ?? '',
        startTimestamp: json['start_timestamp']?.toString() ?? '',
        endTimestamp: json['end_timestamp']?.toString() ?? '',
        isLive: json['is_live'] == true,
        streamUrl: json['stream_url']?.toString(),
        venue: SessionVenue.fromJson(json['venue'] as Map<String, dynamic>),
        guests: (json['guests'] as List<dynamic>? ?? [])
            .map((g) => SessionGuest.fromJson(g as Map<String, dynamic>))
            .toList(),
      );
}

// ─── SERVICE ─────────────────────────────────────────────────────────────────

class ScheduleService {
  static const String _baseUrl = 'https://api.bookbrahmalitfest.in';

  final Dio _dio = Dio(BaseOptions(
    baseUrl: _baseUrl,
    headers: {'Accept': 'application/json'},
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  Future<Map<String, List<Session>>> getSessions({
    String festivalCode = 'BBLF2026',
  }) async {
    final response = await _dio.get(
      '/app/sessions.php',
      queryParameters: {'festival': festivalCode},
    );
    if (response.statusCode == 200 && response.data != null) {
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true) {
        final rawData = data['data'] as Map<String, dynamic>;
        return rawData.map((date, sessions) {
          final list = (sessions as List<dynamic>)
              .map((s) => Session.fromJson(s as Map<String, dynamic>))
              .toList();
          return MapEntry(date, list);
        });
      }
    }
    throw Exception('Failed to load sessions');
  }
}

// ─── URL HELPER ──────────────────────────────────────────────────────────────

Future<void> _launchLink(String url) async {
  try {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.inAppWebView);
    } catch (_) {}
  }
}

String? _extractYouTubeId(String url) => YoutubePlayer.convertUrlToId(url);

// ─── INLINE VIDEO POPUP — CENTERED DIALOG ────────────────────────────────────

void _showVideoPopup(BuildContext context, String url, String title) {
  final videoId = _extractYouTubeId(url);
  showDialog(
    context: context,
    barrierColor: Colors.black87,
    barrierDismissible: true,
    builder: (_) => _VideoDialog(url: url, videoId: videoId, title: title),
  );
}

class _VideoDialog extends StatefulWidget {
  final String url;
  final String? videoId;
  final String title;
  const _VideoDialog({required this.url, this.videoId, required this.title});

  @override
  State<_VideoDialog> createState() => _VideoDialogState();
}

class _VideoDialogState extends State<_VideoDialog> {
  YoutubePlayerController? _ytController;

  @override
  void initState() {
    super.initState();
    if (widget.videoId != null) {
      _ytController = YoutubePlayerController(
        initialVideoId: widget.videoId!,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          isLive: true,
          enableCaption: true,
        ),
      );
    }
  }

  @override
  void dispose() {
    _ytController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header ──
            Container(
              color: const Color(0xFF111111),
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(
                children: [
                  const Icon(Icons.live_tv_rounded,
                      color: AppColors.coral, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                  // Open in YouTube button
                  TextButton.icon(
                    onPressed: () => _launchLink(widget.url),
                    icon: const Icon(Icons.open_in_new_rounded,
                        color: AppColors.gold, size: 14),
                    label: const Text('YouTube',
                        style: TextStyle(
                            color: AppColors.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  // Close button
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 30, height: 30,
                      decoration: BoxDecoration(
                          color: Colors.white12, shape: BoxShape.circle),
                      child: const Icon(Icons.close_rounded,
                          color: Colors.white70, size: 16),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),

            // ── Player ──
            if (_ytController != null)
              YoutubePlayerBuilder(
                player: YoutubePlayer(
                  controller: _ytController!,
                  showVideoProgressIndicator: true,
                  progressIndicatorColor: AppColors.coral,
                  progressColors: const ProgressBarColors(
                    playedColor: AppColors.coral,
                    handleColor: AppColors.coral,
                  ),
                  onReady: () => _ytController!.play(),
                ),
                builder: (context, player) => player,
              )
            else
              // Fallback — not a YouTube URL
              Container(
                height: 180,
                color: const Color(0xFF1A1A1A),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.live_tv_rounded,
                        color: Colors.white24, size: 48),
                    const SizedBox(height: 12),
                    const Text('Cannot play inline',
                        style: TextStyle(
                            color: Colors.white54, fontSize: 13)),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _launchLink(widget.url);
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text('Open in Browser'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.coral,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
              ),

            // ── Footer ──
            Container(
              color: const Color(0xFF111111),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 7, height: 7,
                    decoration: const BoxDecoration(
                        color: AppColors.coral, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 7),
                  const Text('LIVE',
                      style: TextStyle(
                          color: AppColors.coral,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1)),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('BBLF 2026 · Live Stream',
                        style: TextStyle(
                            color: Colors.white54,
                            fontSize: 11,
                            fontWeight: FontWeight.w500)),
                  ),
                  GestureDetector(
                    onTap: () => _launchLink(widget.url),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.coral,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.open_in_new_rounded,
                              color: Colors.white, size: 12),
                          SizedBox(width: 5),
                          Text('Open',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── MAIN SCREEN ─────────────────────────────────────────────────────────────

class ScheduleScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;
  const ScheduleScreen({super.key, this.onNavigate});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen>
    with TickerProviderStateMixin {
  final ScheduleService _service = ScheduleService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  Map<String, List<Session>> _sessionsByDate = {};
  List<String> _sortedDates = [];
  bool _isLoading = true;
  String? _error;

  late TabController _tabController;
  int _selectedTab = 0;

  String _filterVenue = 'All';
  Set<String> _allVenues = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 1, vsync: this);
    _fetchSessions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchSessions() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await _service.getSessions();
      final sorted = data.keys.toList()..sort();
      final venues = <String>{};
      for (final sessions in data.values) {
        for (final s in sessions) venues.add(s.venue.name);
      }
      setState(() {
        _sessionsByDate = data;
        _sortedDates = sorted;
        _allVenues = venues;
        _isLoading = false;
        _tabController.dispose();
        _tabController = TabController(
          length: sorted.isNotEmpty ? sorted.length : 1,
          vsync: this,
        );
        _tabController.addListener(() {
          if (!_tabController.indexIsChanging) {
            setState(() => _selectedTab = _tabController.index);
          }
        });
      });
    } catch (e) {
      setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  String _formatDateLabel(String dateStr, int index) {
    try {
      final date = DateTime.parse(dateStr);
      const months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return 'Day ${index + 1}\n${date.day} ${months[date.month]}';
    } catch (_) { return 'Day ${index + 1}'; }
  }

  String _formatFullDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday',
          'Friday', 'Saturday', 'Sunday'];
      const months = ['', 'January', 'February', 'March', 'April', 'May',
          'June', 'July', 'August', 'September', 'October', 'November', 'December'];
      return '${days[date.weekday - 1]}, ${date.day} ${months[date.month]} ${date.year}';
    } catch (_) { return dateStr; }
  }

  List<Session> get _filteredSessions {
    if (_sortedDates.isEmpty) return [];
    final dateKey = _sortedDates[_selectedTab];
    final sessions = _sessionsByDate[dateKey] ?? [];
    if (_filterVenue == 'All') return sessions;
    return sessions.where((s) => s.venue.name == _filterVenue).toList();
  }

  Widget _buildDayTabs() {
    return Container(
      color: AppColors.heroBg,
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicatorColor: AppColors.gold,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: AppColors.gold,
        unselectedLabelColor: Colors.white.withOpacity(0.5),
        labelStyle: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w700, height: 1.3),
        unselectedLabelStyle: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w500, height: 1.3),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        tabs: _sortedDates.asMap().entries.map((e) {
          return Tab(text: _formatDateLabel(e.value, e.key), height: 52);
        }).toList(),
      ),
    );
  }

  Widget _buildVenueFilter() {
    if (_allVenues.isEmpty) return const SizedBox.shrink();
    final venues = ['All', ..._allVenues.toList()..sort()];
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SizedBox(
        height: 38,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: venues.length,
          itemBuilder: (context, i) {
            final v = venues[i];
            final selected = _filterVenue == v;
            return GestureDetector(
              onTap: () => setState(() => _filterVenue = v),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.periwinkle
                      : AppColors.periLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected
                        ? AppColors.periwinkle
                        : const Color(0xFFDDD8FF),
                  ),
                ),
                child: Center(
                  child: Text(v,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? Colors.white
                            : AppColors.periwinkle,
                      )),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSessionList() {
    final sessions = _filteredSessions;
    if (sessions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy_rounded,
                size: 60, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text('No sessions for this filter',
                style: TextStyle(
                    fontSize: 16,
                    color: AppColors.textSecond,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      );
    }
    final dateKey = _sortedDates[_selectedTab];
    return RefreshIndicator(
      onRefresh: _fetchSessions,
      color: AppColors.coral,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: sessions.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(_formatFullDate(dateKey),
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                      letterSpacing: 0.3)),
            );
          }
          final session = sessions[i - 1];
          return _SessionCard(session: session);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.bodyBg,
        drawer: BBLFDrawer(
          activeRoute: 'schedule',
          onNavigate: widget.onNavigate ?? (_) {},
        ),
        appBar: PreferredSize(preferredSize: Size.zero, child: Container()),
        body: Column(
          children: [
            BBLFTopBar(scaffoldKey: _scaffoldKey),
            // Schedule header
            ClipRRect(
              child: Container(
                color: AppColors.heroBg,
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                child: Row(
                  children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.white.withOpacity(0.2)),
                      ),
                      child: const Icon(Icons.calendar_month_rounded,
                          color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('FESTIVAL SCHEDULE',
                            style: TextStyle(
                                color: AppColors.gold,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.5)),
                        SizedBox(height: 3),
                        Text('BBLF 2026',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5)),
                      ],
                    ),
                    const Spacer(),
                    if (!_isLoading && _error == null)
                      GestureDetector(
                        onTap: _fetchSessions,
                        child: Container(
                          width: 42, height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.18)),
                          ),
                          child: const Icon(Icons.refresh_rounded,
                              color: Colors.white, size: 20),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              const Expanded(child: _LoadingWidget())
            else if (_error != null)
              Expanded(child: _ErrorWidget(onRetry: _fetchSessions))
            else if (_sortedDates.isEmpty)
              const Expanded(child: _EmptyWidget())
            else ...[
              _buildDayTabs(),
              _buildVenueFilter(),
              Expanded(child: _buildSessionList()),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── SESSION CARD ─────────────────────────────────────────────────────────────

class _SessionCard extends StatelessWidget {
  final Session session;
  const _SessionCard({required this.session});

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
    final favProvider = Provider.of<FavoritesProvider>(context);
    final isFav = favProvider.isFavorited(session.id);

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
            builder: (_) => SessionDetailScreen(session: session)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 3)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: _accentColor()),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(13, 12, 12, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  const Icon(Icons.schedule_rounded,
                                      size: 13, color: AppColors.textMuted),
                                  const SizedBox(width: 4),
                                  Text(session.timeDisplay,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textSecond)),
                                ]),
                                const SizedBox(height: 2),
                                Row(children: [
                                  const Icon(Icons.location_on_rounded,
                                      size: 13, color: AppColors.textMuted),
                                  const SizedBox(width: 4),
                                  Text(session.venue.name,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textMuted,
                                          fontWeight: FontWeight.w500)),
                                ]),
                              ],
                            ),
                          ),
                          if (session.isLive) ...[
                            const _LiveBadge(),
                            const SizedBox(width: 6),
                          ],
                          // Favorite icon
                          GestureDetector(
                            onTap: () {
                              final fs = FavoriteSession(
                                id: session.id,
                                title: session.title,
                                description: session.description,
                                timeDisplay: session.timeDisplay,
                                venueName: session.venue.name,
                                isLive: session.isLive,
                                streamUrl: session.streamUrl,
                                guestNames: session.guests
                                    .map((g) => g.name)
                                    .toList(),
                              );
                              favProvider.toggle(fs);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    favProvider.isFavorited(session.id)
                                        ? '${session.title} saved to favorites!'
                                        : 'Removed from favorites',
                                  ),
                                  duration: const Duration(seconds: 2),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                transitionBuilder: (child, anim) =>
                                    ScaleTransition(
                                        scale: anim, child: child),
                                child: Icon(
                                  isFav
                                      ? Icons.bookmark_rounded
                                      : Icons.bookmark_border_rounded,
                                  key: ValueKey(isFav),
                                  size: 22,
                                  color: isFav
                                      ? AppColors.periwinkle
                                      : AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(session.title,
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                  height: 1.3)),
                          if (session.description.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(session.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecond,
                                    height: 1.45)),
                          ],
                        ],
                      ),
                    ),
                    if (session.guests.isNotEmpty) ...[
                      const Divider(height: 1, color: AppColors.border),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(13, 9, 13, 9),
                        child: _GuestsRow(guests: session.guests),
                      ),
                    ],
                    if (session.isLive && session.streamUrl != null) ...[
                      const Divider(height: 1, color: AppColors.border),
                      _WatchNowButton(
                          url: session.streamUrl!,
                          sessionTitle: session.title),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── LIVE BADGE ───────────────────────────────────────────────────────────────

class _LiveBadge extends StatefulWidget {
  const _LiveBadge();
  @override
  State<_LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<_LiveBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.6, end: 1.0)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, __) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.coralLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.coral.withOpacity(0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7, height: 7,
              decoration: BoxDecoration(
                  color: AppColors.coral.withOpacity(_pulse.value),
                  shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            const Text('LIVE',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.coral,
                    letterSpacing: 1)),
          ],
        ),
      ),
    );
  }
}

// ─── GUESTS ROW ───────────────────────────────────────────────────────────────

class _GuestsRow extends StatelessWidget {
  final List<SessionGuest> guests;
  const _GuestsRow({required this.guests});

  static const String _baseUrl = 'https://api.bookbrahmalitfest.in/';
  static const _avatarBgs = [
    AppColors.sageLight, AppColors.periLight,
    AppColors.coralLight, AppColors.goldLight
  ];
  static const _avatarFgs = [
    AppColors.sage, AppColors.periwinkle,
    AppColors.coral, AppColors.gold
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          height: 32,
          width: (guests.length.clamp(1, 4) * 22 + 10).toDouble(),
          child: Stack(
            children: guests.take(4).toList().asMap().entries.map((e) {
              final guest = e.value;
              final idx = e.key;
              final imageUrl =
                  guest.image != null ? '$_baseUrl${guest.image}' : null;
              return Positioned(
                left: idx * 22.0,
                child: Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _avatarBgs[idx % _avatarBgs.length],
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: ClipOval(
                    child: imageUrl != null
                        ? Image.network(imageUrl, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _initials(guest.name, idx))
                        : _initials(guest.name, idx),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: guests.length == 1
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(guests.first.name,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary),
                        overflow: TextOverflow.ellipsis),
                    Text(_capitalize(guests.first.role),
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textMuted)),
                  ],
                )
              : Text(
                  guests.map((g) => g.name).take(2).join(', ') +
                      (guests.length > 2
                          ? ' +${guests.length - 2} more'
                          : ''),
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
        ),
      ],
    );
  }

  Widget _initials(String name, int idx) {
    final parts = name.trim().split(' ');
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'
        : name.isNotEmpty ? name[0] : '?';
    return Container(
      color: _avatarBgs[idx % _avatarBgs.length],
      child: Center(
        child: Text(initials.toUpperCase(),
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: _avatarFgs[idx % _avatarFgs.length])),
      ),
    );
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

// ─── WATCH NOW BUTTON ─────────────────────────────────────────────────────────

class _WatchNowButton extends StatelessWidget {
  final String url;
  final String sessionTitle;
  const _WatchNowButton({required this.url, required this.sessionTitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(13, 8, 13, 12),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _showVideoPopup(context, url, sessionTitle),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: AppColors.coral,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                        color: AppColors.coral.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3)),
                  ],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.play_circle_filled_rounded,
                        color: Colors.white, size: 19),
                    SizedBox(width: 7),
                    Text('Watch Live Now',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _launchLink(url),
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.coralLight,
                borderRadius: BorderRadius.circular(10),
                border:
                    Border.all(color: AppColors.coral.withOpacity(0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.open_in_new_rounded,
                      color: AppColors.coral, size: 16),
                  SizedBox(width: 5),
                  Text('YouTube',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.coral)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── SESSION DETAIL SCREEN ────────────────────────────────────────────────────

class SessionDetailScreen extends StatelessWidget {
  final Session session;
  const SessionDetailScreen({super.key, required this.session});

  static const String _baseUrl = 'https://api.bookbrahmalitfest.in/';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bodyBg,
      appBar: AppBar(
        backgroundColor: AppColors.heroBg,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
        ),
        title: Text(session.title,
            style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                height: 1.25),
            maxLines: 2,
            overflow: TextOverflow.ellipsis),
        titleSpacing: 8,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoCard(),
            const SizedBox(height: 14),
            
            if (session.description.isNotEmpty) ...[
              _buildDescriptionCard(),
              const SizedBox(height: 14),
            ],
            if (session.guests.isNotEmpty) ...[
              _buildGuestsCard(context),
              const SizedBox(height: 14),
            ],
            if (session.isLive && session.streamUrl != null)
              _buildWatchCard(context),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return _card(
      child: Column(
        children: [
          _infoRow(Icons.schedule_rounded, 'Time', session.timeDisplay),
          const Divider(height: 22, color: AppColors.border),
          _infoRow(
            Icons.location_on_rounded,
            'Venue',
            session.venue.name,
            trailing: session.venue.mapLink != null
                ? GestureDetector(
                    onTap: () => _launchLink(session.venue.mapLink!),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                          color: AppColors.periLight,
                          borderRadius: BorderRadius.circular(8)),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.map_rounded,
                              size: 14, color: AppColors.periwinkle),
                          SizedBox(width: 4),
                          Text('Map',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.periwinkle)),
                        ],
                      ),
                    ),
                  )
                : null,
          ),
          if (session.isLive) ...[
            const Divider(height: 20, color: AppColors.border),
            Row(children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                    color: AppColors.coralLight,
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.fiber_manual_record_rounded,
                    color: AppColors.coral, size: 18),
              ),
              const SizedBox(width: 12),
              const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Status',
                        style: TextStyle(
                            fontSize: 14, color: AppColors.textMuted)),
                    SizedBox(height: 2),
                    Text('Session is LIVE now',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.coral)),
                  ]),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value,
      {Widget? trailing}) {
    return Row(
      children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
              color: AppColors.periLight,
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: AppColors.periwinkle, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 14, color: AppColors.textMuted)),
                const SizedBox(height: 2),
                Text(value,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
              ]),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildDescriptionCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('About this session',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  letterSpacing: 0.5)),
          const SizedBox(height: 9),
          Text(session.description,
              style: const TextStyle(
                  fontSize: 18,
                  color: AppColors.textSecond,
                  height: 1.6)),
        ],
      ),
    );
  }

  Widget _buildGuestsCard(BuildContext context) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(session.guests.length == 1 ? 'Guest' : 'Guests',
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  letterSpacing: 0.5)),
          const SizedBox(height: 13),
          ...session.guests.asMap().entries.map((e) {
            final guest = e.value;
            final isLast = e.key == session.guests.length - 1;
            final imageUrl =
                guest.image != null ? '$_baseUrl${guest.image}' : null;
            final idx = e.key;
            const bgs = [
              AppColors.sageLight, AppColors.periLight,
              AppColors.coralLight, AppColors.goldLight
            ];
            const fgs = [
              AppColors.sage, AppColors.periwinkle,
              AppColors.coral, AppColors.gold
            ];
            return Column(
              children: [
                Row(children: [
                  Container(
                    width: 50, height: 50,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: bgs[idx % bgs.length],
                        border: Border.all(
                            color: AppColors.border, width: 1.5)),
                    child: ClipOval(
                      child: imageUrl != null
                          ? Image.network(imageUrl, fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  _guestInitials(guest.name, idx))
                          : _guestInitials(guest.name, idx),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(guest.name,
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 12),
                      Row(children: [
                        _pill(guest.role, fgs[idx % fgs.length],
                            bgs[idx % bgs.length]),
                        const SizedBox(width: 6),
                        _pill(guest.type, AppColors.coral,
                            AppColors.coralLight),
                      ]),
                    ],
                  )),
                ]),
                if (!isLast)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 11),
                    child: Divider(height: 1, color: AppColors.border),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _guestInitials(String name, int idx) {
    const bgs = [
      AppColors.sageLight, AppColors.periLight,
      AppColors.coralLight, AppColors.goldLight
    ];
    const fgs = [
      AppColors.sage, AppColors.periwinkle,
      AppColors.coral, AppColors.gold
    ];
    final parts = name.trim().split(' ');
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'
        : name.isNotEmpty ? name[0] : '?';
    return Container(
      color: bgs[idx % bgs.length],
      child: Center(
        child: Text(initials.toUpperCase(),
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: fgs[idx % fgs.length])),
      ),
    );
  }

  Widget _pill(String text, Color fg, Color bg) {
    final label =
        text.isNotEmpty ? text[0].toUpperCase() + text.substring(1) : text;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(label,
          style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700, color: fg)),
    );
  }

  Widget _buildWatchCard(BuildContext context) {
    return GestureDetector(
      onTap: () =>
          _showVideoPopup(context, session.streamUrl!, session.title),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.coral,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: AppColors.coral.withOpacity(0.3),
                blurRadius: 14,
                offset: const Offset(0, 6))
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.play_circle_filled_rounded,
                  color: Colors.white, size: 28),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Watch Live Stream',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                    Text('Plays in center · tap YouTube to open externally',
                        style:
                            TextStyle(fontSize: 12, color: Colors.white70)),
                  ]),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: Colors.white60, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 3))
        ],
      ),
      child: child,
    );
  }
}

// ─── LOADING / ERROR / EMPTY ──────────────────────────────────────────────────

class _LoadingWidget extends StatelessWidget {
  const _LoadingWidget();
  @override
  Widget build(BuildContext context) => ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      itemBuilder: (_, i) => const _SkeletonCard());
}

class _SkeletonCard extends StatefulWidget {
  const _SkeletonCard();
  @override
  State<_SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<_SkeletonCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.5, end: 1.0).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _anim,
        builder: (_, __) => Opacity(
          opacity: _anim.value,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border)),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _bar(100, 12),
                  const SizedBox(height: 10),
                  _bar(double.infinity, 18),
                  const SizedBox(height: 8),
                  _bar(180, 14),
                ]),
          ),
        ),
      );

  Widget _bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(6)));
}

class _ErrorWidget extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorWidget({required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.wifi_off_rounded,
                    size: 56, color: AppColors.textMuted),
                const SizedBox(height: 16),
                const Text('Unable to load schedule',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 8),
                const Text('Check your connection and try again.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14, color: AppColors.textSecond)),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Try Again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.periwinkle,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 26, vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ]),
        ),
      );
}

class _EmptyWidget extends StatelessWidget {
  const _EmptyWidget();
  @override
  Widget build(BuildContext context) => const Center(
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.event_note_rounded,
                  size: 56, color: AppColors.textMuted),
              SizedBox(height: 16),
              Text('Schedule coming soon',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              SizedBox(height: 8),
              Text('Check back closer to the festival.',
                  style: TextStyle(
                      fontSize: 14, color: AppColors.textSecond)),
            ]),
      );
}