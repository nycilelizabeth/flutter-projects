import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../theme/colors.dart';
import '../screens/schedule_screen.dart';
import '../screens/speakers_screen.dart';

// ─── Models ──────────────────────────────────────────────────────────────────

class _SearchSession {
  final int id;
  final String title;
  final String description;
  final String timeDisplay;
  final String venueName;
  final String? venueMapLink;
  final bool isLive;
  final String? streamUrl;
  final String date;
  final List<Map<String, dynamic>> rawGuests;

  _SearchSession({
    required this.id,
    required this.title,
    required this.description,
    required this.timeDisplay,
    required this.venueName,
    this.venueMapLink,
    required this.isLive,
    this.streamUrl,
    required this.date,
    required this.rawGuests,
  });
}

class _SearchSpeaker {
  final int id;
  final String name;
  final String type;
  final String bio;
  final String? imageUrl;
  final String language;
  final List<Map<String, dynamic>> rawSessions;

  _SearchSpeaker({
    required this.id,
    required this.name,
    required this.type,
    required this.bio,
    this.imageUrl,
    required this.language,
    required this.rawSessions,
  });
}

// ─── Search Service ───────────────────────────────────────────────────────────

class _SearchService {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'https://api.bookbrahmalitfest.in',
    headers: {'Accept': 'application/json'},
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  List<_SearchSession> _cachedSessions = [];
  List<_SearchSpeaker> _cachedSpeakers = [];
  bool _loaded = false;

  Future<void> loadAll() async {
    if (_loaded) return;
    try {
      final results = await Future.wait([
        _dio.get('/app/sessions.php',
            queryParameters: {'festival': 'BBLF2026'}),
        _dio.get('/app/speakers.php',
            queryParameters: {'festival': 'BBLF2026', 'type': 'All'}),
      ]);

      final sessData = results[0].data as Map<String, dynamic>;
      if (sessData['success'] == true) {
        final raw = sessData['data'] as Map<String, dynamic>;
        _cachedSessions = [];
        raw.forEach((date, sessions) {
          for (final s in sessions as List) {
            final m = s as Map<String, dynamic>;
            final venue = m['venue'] as Map<String, dynamic>? ?? {};
            _cachedSessions.add(_SearchSession(
              id: m['id'] as int,
              title: m['title']?.toString() ?? '',
              description: m['description']?.toString() ?? '',
              timeDisplay: m['time_display']?.toString() ?? '',
              venueName: venue['name']?.toString() ?? '',
              venueMapLink: venue['map_link']?.toString(),
              isLive: m['is_live'] == true,
              streamUrl: m['stream_url']?.toString(),
              date: date,
              rawGuests: List<Map<String, dynamic>>.from(
                  m['guests'] as List? ?? []),
            ));
          }
        });
      }

      final spkData = results[1].data as Map<String, dynamic>;
      if (spkData['success'] == true) {
        _cachedSpeakers = (spkData['data'] as List).map((s) {
          final m = s as Map<String, dynamic>;
          return _SearchSpeaker(
            id: m['id'] as int,
            name: m['name']?.toString() ?? '',
            type: m['type']?.toString() ?? 'Speaker',
            bio: m['bio']?.toString() ?? '',
            imageUrl: (m['image_url'] != null &&
                    m['image_url'].toString() != 'null' &&
                    m['image_url'].toString().isNotEmpty)
                ? m['image_url'].toString()
                : null,
            language: m['language']?.toString() ?? '',
            rawSessions: List<Map<String, dynamic>>.from(
                m['sessions'] as List? ?? []),
          );
        }).toList();
      }

      _loaded = true;
    } catch (_) {}
  }

  List<_SearchSession> searchSessions(String q) {
    if (q.isEmpty) return [];
    final lower = q.toLowerCase();
    return _cachedSessions
        .where((s) =>
            s.title.toLowerCase().contains(lower) ||
            s.description.toLowerCase().contains(lower) ||
            s.venueName.toLowerCase().contains(lower))
        .take(5)
        .toList();
  }

  List<_SearchSpeaker> searchSpeakers(String q) {
    if (q.isEmpty) return [];
    final lower = q.toLowerCase();
    return _cachedSpeakers
        .where((s) =>
            s.name.toLowerCase().contains(lower) ||
            s.bio.toLowerCase().contains(lower) ||
            s.language.toLowerCase().contains(lower))
        .take(5)
        .toList();
  }
}

final globalSearchService = _SearchService();

// ─── Entry point ─────────────────────────────────────────────────────────────

void showSearchOverlay(BuildContext context) {
  // Store navigator BEFORE showing sheet
  final nav = Navigator.of(context);

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SearchOverlay(navigator: nav),
  );
}

// ─── Overlay ──────────────────────────────────────────────────────────────────

class _SearchOverlay extends StatefulWidget {
  final NavigatorState navigator;
  const _SearchOverlay({required this.navigator});

  @override
  State<_SearchOverlay> createState() => _SearchOverlayState();
}

class _SearchOverlayState extends State<_SearchOverlay> {
  final TextEditingController _controller = TextEditingController();
  List<_SearchSession> _sessions = [];
  List<_SearchSpeaker> _speakers = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _preload();
    _controller.addListener(_onSearch);
  }

  Future<void> _preload() async {
    setState(() => _loading = true);
    await globalSearchService.loadAll();
    if (mounted) setState(() => _loading = false);
  }

  void _onSearch() {
    final q = _controller.text.trim();
    setState(() {
      _sessions = globalSearchService.searchSessions(q);
      _speakers = globalSearchService.searchSpeakers(q);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goToSession(_SearchSession s) {
    final session = Session(
      id: s.id,
      title: s.title,
      description: s.description,
      timeDisplay: s.timeDisplay,
      startTimestamp: '',
      endTimestamp: '',
      isLive: s.isLive,
      streamUrl: s.streamUrl,
      venue: SessionVenue(name: s.venueName, mapLink: s.venueMapLink),
      guests: s.rawGuests.map((g) => SessionGuest.fromJson(g)).toList(),
    );

    // 1. Pop the sheet
    widget.navigator.pop();
    // 2. Push detail using the stored navigator
    widget.navigator.push(
      MaterialPageRoute(
          builder: (_) => SessionDetailScreen(session: session)),
    );
  }

  void _goToSpeaker(_SearchSpeaker s) {
    final speaker = Speaker(
      id: s.id,
      code: '',
      type: s.type,
      name: s.name,
      bio: s.bio,
      imageUrl: s.imageUrl,
      language: s.language,
      sessions:
          s.rawSessions.map((r) => SpeakerSession.fromJson(r)).toList(),
    );

    // 1. Pop the sheet
    widget.navigator.pop();
    // 2. Push detail using the stored navigator
    widget.navigator.push(
      MaterialPageRoute(
          builder: (_) => SpeakerDetailScreen(speaker: speaker)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      margin: EdgeInsets.only(bottom: bottomInset),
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
            decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2)),
          ),
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F0EE),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFEDE8E4)),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 12),
                        const Icon(Icons.search_rounded,
                            color: AppColors.textMuted, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            autofocus: true,
                            style: const TextStyle(
                                color: AppColors.textPrimary, fontSize: 15),
                            decoration: const InputDecoration(
                              hintText: 'Search sessions, speakers...',
                              hintStyle: TextStyle(
                                  color: AppColors.textMuted, fontSize: 15),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        if (_controller.text.isNotEmpty)
                          GestureDetector(
                            onTap: () => _controller.clear(),
                            child: const Padding(
                              padding: EdgeInsets.only(right: 10),
                              child: Icon(Icons.close_rounded,
                                  color: AppColors.textMuted, size: 18),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Text('Cancel',
                      style: TextStyle(
                          color: AppColors.periwinkle,
                          fontSize: 14,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(child: _buildResults()),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.coral));
    }

    final query = _controller.text.trim();

    if (query.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
                color: AppColors.periLight, shape: BoxShape.circle),
            child: const Icon(Icons.search_rounded,
                color: AppColors.periwinkle, size: 36),
          ),
          const SizedBox(height: 16),
          const Text('Search sessions & speakers',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          const Text("Type to find what you're looking for",
              style:
                  TextStyle(fontSize: 13, color: AppColors.textSecond)),
        ]),
      );
    }

    if (_sessions.isEmpty && _speakers.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
                color: AppColors.goldLight, shape: BoxShape.circle),
            child: const Icon(Icons.search_off_rounded,
                color: AppColors.gold, size: 36),
          ),
          const SizedBox(height: 16),
          Text('No results for "$query"',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          const Text('Try a different keyword',
              style: TextStyle(
                  fontSize: 13, color: AppColors.textSecond)),
        ]),
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        if (_sessions.isNotEmpty) ...[
          _sectionHeader('Sessions',
              Icons.calendar_month_rounded, AppColors.periwinkle),
          ..._sessions.map((s) => _buildSessionTile(s)),
        ],
        if (_speakers.isNotEmpty) ...[
          _sectionHeader('Speakers & Artists',
              Icons.record_voice_over_rounded, AppColors.coral),
          ..._speakers.map((s) => _buildSpeakerTile(s)),
        ],
        const SizedBox(height: 32),
      ],
    );
  }

  // ── Session tile — GestureDetector with opaque hit test ──
  Widget _buildSessionTile(_SearchSession s) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque, // ← catches taps on empty space too
      onTap: () => _goToSession(s),
      child: Container(
        color: AppColors.surface, // ← solid color, not transparent
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: s.isLive ? AppColors.coralLight : AppColors.periLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                s.isLive ? Icons.live_tv_rounded : Icons.event_rounded,
                color: s.isLive ? AppColors.coral : AppColors.periwinkle,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text(s.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary)),
                    ),
                    if (s.isLive)
                      Container(
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                            color: AppColors.coral,
                            borderRadius: BorderRadius.circular(6)),
                        child: const Text('LIVE',
                            style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Colors.white)),
                      ),
                  ]),
                  const SizedBox(height: 4),
                  Text('${s.timeDisplay}  ·  ${s.venueName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textMuted, size: 18),
          ],
        ),
      ),
    );
  }

  // ── Speaker tile — GestureDetector with opaque hit test ──
  Widget _buildSpeakerTile(_SearchSpeaker s) {
    final isArtist = s.type == 'Artist';
    final parts = s.name.trim().split(' ');
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'
        : s.name.isNotEmpty ? s.name[0] : '?';

    return GestureDetector(
      behavior: HitTestBehavior.opaque, // ← catches taps on empty space too
      onTap: () => _goToSpeaker(s),
      child: Container(
        color: AppColors.surface, // ← solid color, not transparent
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: isArtist ? AppColors.sageLight : AppColors.goldLight,
                shape: BoxShape.circle,
              ),
              child: s.imageUrl != null
                  ? ClipOval(
                      child: Image.network(s.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                                child: Text(initials.toUpperCase(),
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: isArtist
                                            ? AppColors.sage
                                            : AppColors.gold)),
                              )),
                    )
                  : Center(
                      child: Text(initials.toUpperCase(),
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: isArtist
                                  ? AppColors.sage
                                  : AppColors.gold)),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 4),
                  Text(
                    s.language.isNotEmpty
                        ? '${s.type}  ·  ${s.language}'
                        : s.type,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textMuted, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Row(children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Text(title.toUpperCase(),
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: 1.5)),
      ]),
    );
  }
}