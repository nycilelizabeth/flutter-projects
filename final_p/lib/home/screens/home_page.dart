import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../theme/colors.dart';
import '../services/api_service.dart';
import '../models/home_response.dart';
import '../widgets/bblf_top_bar.dart';
import '../widgets/bblf_drawer.dart';
import 'news_screen.dart';
import 'schedule_screen.dart';
import 'dart:async';
import '../services/notification_service.dart';
import '../auth/auth_service.dart';
import '../auth/register_screen.dart';

class HomePage extends StatefulWidget {
  final void Function(String route)? onNavigate;
  const HomePage({super.key, this.onNavigate});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ApiService _apiService = ApiService();

  HomeResponse? _homeData;
  bool _isLoading = true;
  final DateTime _festivalStartDate = DateTime(2026, 8, 21, 10, 0, 0);
  String days = '00', hours = '00', minutes = '00', seconds = '00';
  Timer? _countdownTimer;
  String _lastUpdated = 'Never';
  bool _showRefreshIndicator = false;
  StreamSubscription<HomeResponse>? _dataSubscription;

  @override
  void initState() {
    super.initState();
    _fetchHomeData();
    _startCountdown();
    _startRealTimeUpdates();
    NotificationService().initialize();
  }

  void _startRealTimeUpdates() {
    _apiService.startRealTimePolling();
    _dataSubscription = _apiService.dataStream.listen((newData) {
      if (mounted) {
        setState(() {
          _homeData = newData;
          _lastUpdated = _formatTime(DateTime.now());
          _showRefreshIndicator = true;
        });
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) setState(() => _showRefreshIndicator = false);
        });
      }
    });
  }

  String _formatTime(DateTime t) =>
      '${t.hour.toString().padLeft(2, "0")}:${t.minute.toString().padLeft(2, "0")}';

  void _startCountdown() {
    _updateCountdown();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _updateCountdown();
    });
  }

  void _updateCountdown() {
    final diff = _festivalStartDate.difference(DateTime.now());
    if (diff.isNegative) {
      setState(() { days = hours = minutes = seconds = '--'; });
      _countdownTimer?.cancel();
    } else {
      final s = diff.inSeconds;
      setState(() {
        days    = (s ~/ 86400).toString().padLeft(2, '0');
        hours   = ((s ~/ 3600) % 24).toString().padLeft(2, '0');
        minutes = ((s ~/ 60) % 60).toString().padLeft(2, '0');
        seconds = (s % 60).toString().padLeft(2, '0');
      });
    }
  }

  @override
  void dispose() {
    _dataSubscription?.cancel();
    _apiService.stopPolling();
    _apiService.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchHomeData() async {
    setState(() => _isLoading = true);
    final data = await _apiService.getHomeData();
    if (mounted) {
      setState(() {
        _homeData = data;
        _isLoading = false;
        if (data != null) _lastUpdated = _formatTime(DateTime.now());
      });
    }
  }

  Future<void> _onRefresh() async {
    final fresh = await _apiService.refreshHomeData();
    if (mounted) setState(() {
      _homeData = fresh;
      _lastUpdated = _formatTime(DateTime.now());
    });
  }

  Block? _findBlock(String key) {
    try { return _homeData?.blocks.firstWhere((b) => b.key == key); }
    catch (_) { return null; }
  }

  // ── HERO ─────────────────────────────────────────────────────────────────

  Widget _buildHeroSection() {
    Block? heroBlock = _homeData?.blocks.firstWhere(
      (b) => ['hero', 'banner'].contains(b.key),
      orElse: () => Block(key: 'hero', title: 'Book Brahma Literary Festival', subtitle: null, data: {}),
    );
    List<dynamic> banners = [];
    if (heroBlock?.data['banners'] != null) banners = heroBlock!.data['banners'] as List<dynamic>;
    else if (heroBlock?.data['images'] != null) banners = heroBlock!.data['images'] as List<dynamic>;
    final hasImage = banners.isNotEmpty && (banners[0]['image']?.toString().isNotEmpty ?? false);
    final imageUrl = hasImage ? banners[0]['image'].toString() : null;

    return Column(
      children: [
        BBLFTopBar(scaffoldKey: _scaffoldKey),
        ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(24), bottomRight: Radius.circular(24),
          ),
          child: Stack(
            children: [
              Container(
                color: AppColors.heroBg,
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 230,
                      child: imageUrl != null
                          ? CachedNetworkImage(
                              imageUrl: imageUrl, fit: BoxFit.cover,
                              placeholder: (_, __) => _heroBrandedFallback(),
                              errorWidget: (_, __, ___) => _heroBrandedFallback())
                          : _heroBrandedFallback(),
                    ),
                    _buildCountdown(),
                  ],
                ),
              ),
              Positioned(bottom: -40, left: -30, child: _blob(160, AppColors.heroBlob2)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _heroBrandedFallback() {
    return SizedBox(
      width: double.infinity,
      child: Stack(
        children: [
          Container(width: double.infinity, color: AppColors.heroBg),
          Positioned(top: -20, right: -30, child: _blob(160, AppColors.heroBlob1)),
          Positioned(top: 60, left: -10, child: _blob(80, AppColors.heroBlob3)),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 32, 20, 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withOpacity(0.25)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 6, height: 6,
                              decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle)),
                          const SizedBox(width: 6),
                          const Text('Bengaluru · 2026',
                              style: TextStyle(color: Colors.white, fontSize: 11,
                                  fontWeight: FontWeight.w500, letterSpacing: 0.4)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Book Brahma \n Literary Festival',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800,
                          height: 1.15, letterSpacing: -0.5)),
                  const SizedBox(height: 10),
                  Center(child: RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 14, letterSpacing: 1.2, fontWeight: FontWeight.w500),
                      children: [
                        TextSpan(text: 'AUG 21 – 23  ·  ',
                            style: TextStyle(color: Colors.white.withOpacity(0.55))),
                        const TextSpan(text: 'BENGALURU',
                            style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _blob(double size, Color color) =>
      Container(width: size, height: size, decoration: BoxDecoration(color: color, shape: BoxShape.circle));

  Widget _buildCountdown() {
    return Container(
      color: AppColors.heroBg,
      padding: const EdgeInsets.fromLTRB(16, 1, 16, 22),
      child: Column(
        children: [
          Text('FESTIVAL BEGINS IN',
              style: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 10,
                  fontWeight: FontWeight.w700, letterSpacing: 2)),
          const SizedBox(height: 12),
          Row(children: [
            _ctBox(days, 'DAYS'), _ctColon(),
            _ctBox(hours, 'HRS'), _ctColon(),
            _ctBox(minutes, 'MINS'), _ctColon(),
            _ctBox(seconds, 'SECS'),
          ]),
        ],
      ),
    );
  }

  Widget _ctBox(String val, String unit) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withOpacity(0.18)),
        ),
        child: Column(children: [
          Text(val, style: const TextStyle(color: AppColors.gold, fontSize: 23, fontWeight: FontWeight.w800, height: 1)),
          const SizedBox(height: 4),
          Text(unit, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 9,
              fontWeight: FontWeight.w700, letterSpacing: 1.2)),
        ]),
      ),
    );
  }

  Widget _ctColon() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 5),
    child: Text(':', style: TextStyle(color: AppColors.gold.withOpacity(0.4), fontSize: 18, fontWeight: FontWeight.w800)),
  );

  // ── REGISTER CTA ──────────────────────────────────────────────────────────

  Widget _buildRegisterCTA() {
    final user = AuthService().currentUser;
    return GestureDetector(
      onTap: () {
        if (user != null) {
          // Already logged in — show snackbar
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
               content: Text('You are already registered as ' + user.name + '!'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const RegisterScreen()));
        }
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(color: AppColors.coral, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('FREE ENTRY  |  ALL WELCOME',
                    style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 10,
                        fontWeight: FontWeight.w600, letterSpacing: 1.2)),
                const SizedBox(height: 4),
                const Text('Register for BBLF 2026',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
              ]),
            ),
            Container(
              width: 34, height: 34,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(9)),
              child: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  // ── SECTION HEADER ────────────────────────────────────────────────────────

  Widget _sectionHeader(String title, {VoidCallback? onSeeAll}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 13),
      child: Row(
        children: [
          Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800,
              color: AppColors.textPrimary, letterSpacing: 0.1)),
          const Spacer(),
          if (onSeeAll != null)
            GestureDetector(onTap: onSeeAll,
                child: const Text('See all', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.periwinkle))),
        ],
      ),
    );
  }

  // ── ANNOUNCEMENTS ─────────────────────────────────────────────────────────

  Widget _buildAnnouncements() {
    final block = _findBlock('announcements');
    final items = block?.data['items'] as List<dynamic>? ?? <dynamic>[];
    if (items.isEmpty) return const SizedBox.shrink();
    // Check for new announcements and notify
    NotificationService().checkAndNotify(items);

    final accentColors = [AppColors.gold, AppColors.sage, AppColors.coral, AppColors.periwinkle];
    final iconBgs = [AppColors.goldLight, AppColors.sageLight, AppColors.coralLight, AppColors.periLight];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Announcements'),
        ...List.generate(items.length.clamp(0, 3), (i) {
          final ann = items[i];
          final title = ann['title']?.toString() ?? ann['text']?.toString() ?? 'Announcement';
          final subtitle = ann['subtitle']?.toString() ?? ann['description']?.toString() ?? '';
          final accent = accentColors[i % accentColors.length];
          final iconBg = iconBgs[i % iconBgs.length];

          return Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 9),
            decoration: BoxDecoration(
              color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(width: 3, color: accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                      Container(width: 36, height: 36,
                          decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(9)),
                          child: Center(child: Icon(Icons.notifications_rounded, color: accent, size: 18))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: AppColors.textMuted, height: 1.4)),
                          ],
                        ],
                      )),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20),
                    ]),
                  ),
                ),
              ]),
            ),
          );
        }),
      ],
    );
  }

  // ── SPEAKERS ──────────────────────────────────────────────────────────────

  Widget _buildSpeakers() {
    final speakers = _homeData?.blocks
            .firstWhere((b) => b.key == 'featured_speakers',
                orElse: () => Block(key: '', data: {}))
            .data['speakers'] as List<dynamic>? ?? <dynamic>[];
    final count = speakers.isEmpty ? 5 : speakers.length.clamp(3, 20);

    final barColors = [AppColors.sage, AppColors.periwinkle, AppColors.coral, AppColors.gold];
    final avatarBgs = [AppColors.sageLight, AppColors.periLight, AppColors.coralLight, AppColors.goldLight];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Featured Speakers',
            onSeeAll: widget.onNavigate != null ? () => widget.onNavigate!('speakers') : null),
        SizedBox(
          height: 180,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: count,
              itemBuilder: (_, i) {
                final barColor = barColors[i % barColors.length];
                final avatarBg = avatarBgs[i % avatarBgs.length];
                if (speakers.isEmpty || i >= speakers.length) {
                  return _speakerCard(name: 'Coming Soon', image: null, isPlaceholder: true,
                      barColor: barColor, avatarBg: avatarBg);
                }
                final s = speakers[i];
                return _speakerCard(name: s['name']?.toString(), image: s['image']?.toString(),
                    isPlaceholder: false, barColor: barColor, avatarBg: avatarBg);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _speakerCard({required String? name, required String? image,
      required bool isPlaceholder, required Color barColor, required Color avatarBg}) {
    const base = 'https://api.bookbrahmalitfest.in/';
    final url = (image != null && image.isNotEmpty && !isPlaceholder) ? base + image : null;
    return Container(
      width: 150,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(height: 4, color: barColor),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 16, 10, 14),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(width: 72, height: 72,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: avatarBg),
                  child: url != null
                      ? ClipOval(child: CachedNetworkImage(imageUrl: url, fit: BoxFit.cover))
                      : Icon(Icons.person_rounded, color: barColor.withOpacity(0.7), size: 36)),
              const SizedBox(height: 9),
              Text(name ?? 'Speaker', textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
                      color: AppColors.textSecond, height: 1.3)),
              const SizedBox(height: 3),
              Text('Speaker', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: barColor)),
            ]),
          ),
        ],
      ),
    );
  }

  // ── LAST UPDATED ──────────────────────────────────────────────────────────

  Widget _buildLastUpdated() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        const Icon(Icons.sync_rounded, size: 13, color: AppColors.textMuted),
        const SizedBox(width: 4),
        Text('Updated: $_lastUpdated', style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
        if (_showRefreshIndicator) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: AppColors.gold.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
            child: const Text('Live', style: TextStyle(fontSize: 10, color: AppColors.gold, fontWeight: FontWeight.w700)),
          ),
        ],
      ]),
    );
  }

  // ── BUILD ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.bodyBg,
        drawer: BBLFDrawer(
          activeRoute: 'home',
          onNavigate: widget.onNavigate ?? (_) {},
        ),
        appBar: PreferredSize(preferredSize: Size.zero, child: Container()),
        body: RefreshIndicator(
          onRefresh: _onRefresh,
          color: AppColors.coral,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.coral))
              : ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeroSection(),
                        _buildRegisterCTA(),
                        _buildAnnouncements(),
                        _buildSpeakers(),
                        _buildLastUpdated(),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}