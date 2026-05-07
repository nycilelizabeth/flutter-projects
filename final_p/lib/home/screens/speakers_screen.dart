import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../theme/colors.dart';
import '../widgets/bblf_top_bar.dart';
import '../widgets/bblf_drawer.dart';

// ─── MODELS ──────────────────────────────────────────────────────────────────

class SpeakerSession {
  final int id;
  final String title;
  final String role;
  final String timeDisplay;

  const SpeakerSession({
    required this.id,
    required this.title,
    required this.role,
    required this.timeDisplay,
  });

  factory SpeakerSession.fromJson(Map<String, dynamic> json) => SpeakerSession(
        id: json['id'] as int? ?? 0,
        title: json['title']?.toString() ?? '',
        role: json['role']?.toString() ?? '',
        timeDisplay: json['time_display']?.toString() ?? '',
      );
}

class Speaker {
  final int id;
  final String code;
  final String type;
  final String name;
  final String bio;
  final String? imageUrl;
  final String language;
  final List<SpeakerSession> sessions;

  const Speaker({
    required this.id,
    required this.code,
    required this.type,
    required this.name,
    required this.bio,
    this.imageUrl,
    required this.language,
    required this.sessions,
  });

  factory Speaker.fromJson(Map<String, dynamic> json) => Speaker(
        id: json['id'] as int? ?? 0,
        code: json['code']?.toString() ?? '',
        type: json['type']?.toString() ?? 'Speaker',
        name: json['name']?.toString() ?? '',
        bio: json['bio']?.toString() ?? '',
        imageUrl: (json['image_url'] != null &&
                json['image_url'].toString().isNotEmpty &&
                json['image_url'].toString() != 'null')
            ? Uri.encodeFull(json['image_url'].toString())
            : null,
        language: json['language']?.toString() ?? '',
        sessions: (json['sessions'] as List<dynamic>? ?? [])
            .map((s) => SpeakerSession.fromJson(s as Map<String, dynamic>))
            .toList(),
      );
}

// ─── SERVICE ─────────────────────────────────────────────────────────────────

class SpeakersService {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'https://api.bookbrahmalitfest.in',
    headers: {'Accept': 'application/json'},
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  Future<List<Speaker>> getSpeakers({
    String festivalCode = 'BBLF2026',
    String type = 'All',
  }) async {
    final response = await _dio.get(
      '/app/speakers.php',
      queryParameters: {'festival': festivalCode, 'type': type},
    );
    if (response.statusCode == 200 && response.data != null) {
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true) {
        return (data['data'] as List<dynamic>)
            .map((s) => Speaker.fromJson(s as Map<String, dynamic>))
            .toList();
      }
    }
    throw Exception('Failed to load speakers');
  }
}

// ─── SCREEN ───────────────────────────────────────────────────────────────────

class SpeakersScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;
  const SpeakersScreen({super.key, this.onNavigate});

  @override
  State<SpeakersScreen> createState() => _SpeakersScreenState();
}

class _SpeakersScreenState extends State<SpeakersScreen>
    with SingleTickerProviderStateMixin {
  final SpeakersService _service = SpeakersService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  List<Speaker> _all = [];
  List<Speaker> _filtered = [];
  bool _isLoading = true;
  String? _error;
  String _typeFilter = 'All';

  late TabController _tabController;
  final List<String> _tabs = ['All', 'Speakers', 'Artists'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _typeFilter = ['All', 'Speaker', 'Artist'][_tabController.index];
          _applyFilters('');
        });
      }
    });
    _loadSpeakers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadSpeakers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await _service.getSpeakers(type: 'All');
      if (mounted) {
        setState(() {
          _all = data;
          _isLoading = false;
          _applyFilters('');
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = e.toString();
        });
      }
    }
  }

  void _applyFilters(String query) {
    final lower = query.toLowerCase();
    _filtered = _all.where((s) {
      final matchType = _typeFilter == 'All' || s.type == _typeFilter;
      final matchSearch = lower.isEmpty ||
          s.name.toLowerCase().contains(lower) ||
          s.bio.toLowerCase().contains(lower) ||
          s.language.toLowerCase().contains(lower);
      return matchType && matchSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.bodyBg,
        drawer: BBLFDrawer(
          activeRoute: 'speakers',
          onNavigate: widget.onNavigate ?? (_) {},
        ),
        appBar: PreferredSize(preferredSize: Size.zero, child: Container()),
        body: Column(
          children: [
            BBLFTopBar(
              scaffoldKey: _scaffoldKey,
              searchHint: 'Search speakers, artists...',
            ),
            Container(
              color: AppColors.heroBg,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                    child: Row(
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('BBLF 2026',
                                style: TextStyle(
                                    color: AppColors.gold,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.5)),
                            SizedBox(height: 3),
                            Text('Speakers & Artists',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800)),
                          ],
                        ),
                        const Spacer(),
                        if (!_isLoading && _error == null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 13, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.gold.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: AppColors.gold.withOpacity(0.35)),
                            ),
                            child: Text(
                              '${_filtered.length}',
                              style: const TextStyle(
                                  color: AppColors.gold,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: TabBar(
                      controller: _tabController,
                      indicatorColor: AppColors.gold,
                      indicatorWeight: 3,
                      indicatorSize: TabBarIndicatorSize.label,
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.white54,
                      labelStyle: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700),
                      unselectedLabelStyle: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500),
                      tabs: _tabs.map((t) => Tab(text: t)).toList(),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.coral));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 56, color: AppColors.textMuted),
            const SizedBox(height: 16),
            const Text('Could not load speakers',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadSpeakers,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.periwinkle,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      );
    }
    if (_filtered.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.person_search_rounded,
                size: 56, color: AppColors.textMuted),
            SizedBox(height: 16),
            Text('No results found',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            SizedBox(height: 8),
            Text('Try a different name or filter.',
                style: TextStyle(fontSize: 14, color: AppColors.textSecond)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadSpeakers,
      color: AppColors.coral,
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.65,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: _filtered.length,
        itemBuilder: (_, i) => _SpeakerCard(
          speaker: _filtered[i],
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SpeakerDetailScreen(speaker: _filtered[i]),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── SPEAKER CARD ─────────────────────────────────────────────────────────────

class _SpeakerCard extends StatelessWidget {
  final Speaker speaker;
  final VoidCallback onTap;
  const _SpeakerCard({required this.speaker, required this.onTap});

  Color _accentColor() {
    const colors = [
      AppColors.periwinkle,
      AppColors.sage,
      AppColors.coral,
      AppColors.gold,
    ];
    return colors[
        speaker.name.codeUnits.fold(0, (a, b) => a + b) % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final isArtist = speaker.type == 'Artist';
    final accent = _accentColor();
    final hasImage = speaker.imageUrl != null && speaker.imageUrl!.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasImage)
                Image.network(
                  speaker.imageUrl!,
                  fit: BoxFit.cover,
                  headers: const {
                    'Accept': 'image/*',
                    'Referer': 'https://bookbrahmalitfest.in/',
                  },
                  loadingBuilder: (_, child, progress) =>
                      progress == null ? child : _gradientBg(accent),
                  errorBuilder: (_, __, ___) => _gradientBg(accent),
                )
              else
                _gradientBg(accent),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.35, 0.7, 1.0],
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.4),
                        Colors.black.withOpacity(0.78),
                      ],
                    ),
                  ),
                ),
              ),
              if (!hasImage) Center(child: _buildInitials(accent)),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: isArtist
                        ? AppColors.sage.withOpacity(0.9)
                        : AppColors.gold.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    speaker.type,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: isArtist
                            ? const Color(0xFF1A4035)
                            : const Color(0xFF5A3800)),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        speaker.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.3,
                            shadows: [
                              Shadow(color: Colors.black38, blurRadius: 4)
                            ]),
                      ),
                      if (speaker.language.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          speaker.language,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 10,
                              color: Colors.white.withOpacity(0.7),
                              fontWeight: FontWeight.w500),
                        ),
                      ],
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

  Widget _gradientBg(Color accent) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [accent, accent.withOpacity(0.55)],
          ),
        ),
      );

  Widget _buildInitials(Color accent) {
    final parts = speaker.name.trim().split(' ');
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'
        : speaker.name.isNotEmpty
            ? speaker.name[0]
            : '?';
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.18),
        border: Border.all(color: Colors.white.withOpacity(0.38), width: 2),
      ),
      child: Center(
        child: Text(
          initials.toUpperCase(),
          style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white),
        ),
      ),
    );
  }
}

// ─── SPEAKER DETAIL SCREEN ────────────────────────────────────────────────────

class SpeakerDetailScreen extends StatelessWidget {
  final Speaker speaker;
  const SpeakerDetailScreen({super.key, required this.speaker});

  @override
  Widget build(BuildContext context) {
    final isArtist = speaker.type == 'Artist';
    final hasImage = speaker.imageUrl != null && speaker.imageUrl!.isNotEmpty;

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Scaffold(
        backgroundColor: AppColors.bodyBg,
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 430,
              pinned: true,
              backgroundColor: AppColors.heroBg,
              leading: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white, size: 18),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  color: AppColors.heroBg,
                  child: Stack(
                    children: [
                      // Decorative blob
                      Positioned(
                        top: -20,
                        right: -30,
                        child: Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),

                      // Main content column
                      Positioned.fill(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(height: 56),

                            // ── Image — fixed size, BoxFit.cover, topCenter ──
                            Container(
                              width: 180,
                              height: 220,
                              decoration: BoxDecoration(
                                color: AppColors.heroBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.gold.withOpacity(0.5),
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.3),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: hasImage
                                    ? Image.network(
                                        speaker.imageUrl!,
                                        width: 180,
                                        height: 220,
                                        fit: BoxFit.cover,
                                        alignment: Alignment.topCenter,
                                        headers: const {
                                          'Accept': 'image/*',
                                          'Referer':
                                              'https://bookbrahmalitfest.in/',
                                        },
                                        errorBuilder: (_, __, ___) =>
                                            _initialsWidget(),
                                      )
                                    : _initialsWidget(),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // ── Name ──
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              child: Text(
                                speaker.name,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800),
                              ),
                            ),

                            const SizedBox(height: 10),

                            // ── Line 1: Speaker / Artist badge ──
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 5),
                              decoration: BoxDecoration(
                                color: isArtist
                                    ? AppColors.sage.withOpacity(0.25)
                                    : AppColors.gold.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isArtist
                                      ? AppColors.sage.withOpacity(0.5)
                                      : AppColors.gold.withOpacity(0.45),
                                ),
                              ),
                              child: Text(
                                speaker.type,
                                style: TextStyle(
                                    color: isArtist
                                        ? AppColors.sage
                                        : AppColors.gold,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),

                            // ── Line 2: Language ──
                            if (speaker.language.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.translate_rounded,
                                      size: 14, color: Colors.white54),
                                  const SizedBox(width: 5),
                                  Text(
                                    speaker.language,
                                    style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Body ──
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (speaker.bio.isNotEmpty) ...[
                    _sectionLabel('About'),
                    _bodyCard(
                      child: Text(
                        speaker.bio,
                        style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.textSecond,
                            height: 1.6),
                      ),
                    ),
                  ],
                  if (speaker.sessions.isNotEmpty) ...[
                    _sectionLabel('Speaking At'),
                    ...speaker.sessions.map((s) => _SessionItem(session: s)),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _initialsWidget() {
    final parts = speaker.name.trim().split(' ');
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'
        : speaker.name.isNotEmpty
            ? speaker.name[0]
            : '?';
    return Container(
      color: AppColors.heroBg,
      child: Center(
        child: Text(
          initials.toUpperCase(),
          style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w800,
              color: Colors.white70),
        ),
      ),
    );
  }

  Widget _sectionLabel(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            margin: const EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              color: AppColors.coral,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Text(
            title,
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _bodyCard({required Widget child}) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      child: child,
    );
  }
}

// ─── SESSION ITEM ─────────────────────────────────────────────────────────────

class _SessionItem extends StatelessWidget {
  final SpeakerSession session;
  const _SessionItem({required this.session});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(13),
          bottomRight: Radius.circular(13),
        ),
        border: const Border(
          left: BorderSide(color: AppColors.periwinkle, width: 3),
        ),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(2, 2)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.periLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.mic_rounded,
                  color: AppColors.periwinkle, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.title,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.access_time_rounded,
                          size: 11, color: AppColors.textMuted),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          session.timeDisplay,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.textSecond),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.periLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _capitalize(session.role),
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.periwinkle),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}