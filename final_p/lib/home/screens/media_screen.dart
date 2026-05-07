import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../theme/colors.dart';
import '../widgets/bblf_top_bar.dart';
import '../widgets/bblf_drawer.dart';

// ─── MODEL ────────────────────────────────────────────────────────────────────

class MediaItem {
  final int id;
  final String type;
  final String url;
  final String day;
  final String timestamp;

  const MediaItem({
    required this.id,
    required this.type,
    required this.url,
    required this.day,
    required this.timestamp,
  });

  factory MediaItem.fromJson(Map<String, dynamic> json) => MediaItem(
        id: json['id'] as int? ?? 0,
        type: json['type']?.toString() ?? 'photo',
        url: json['url']?.toString() ?? '',
        day: json['day']?.toString() ?? '',
        timestamp: json['timestamp']?.toString() ?? '',
      );

  bool get isVideo => type == 'video';
  String? get youtubeId => YoutubePlayer.convertUrlToId(url);
  String? get youtubeThumbnail {
    final id = youtubeId;
    if (id == null) return null;
    return 'https://img.youtube.com/vi/$id/mqdefault.jpg';
  }
}

// ─── SERVICE ─────────────────────────────────────────────────────────────────

class MediaService {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: 'https://api.bookbrahmalitfest.in',
    headers: {'Accept': 'application/json'},
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  Future<Map<String, dynamic>> getMedia({
    String festivalCode = 'BBLF2026',
    String? type,
    int limit = 20,
    int offset = 0,
  }) async {
    final params = <String, dynamic>{
      'festival': festivalCode,
      'limit': limit,
      'offset': offset,
    };
    if (type != null) params['type'] = type;
    final response = await _dio.get('/app/media.php', queryParameters: params);
    if (response.statusCode == 200 && response.data != null) {
      final data = response.data as Map<String, dynamic>;
      if (data['success'] == true) {
        return {
          'items': (data['data'] as List<dynamic>)
              .map((m) => MediaItem.fromJson(m))
              .toList(),
          'total': data['total_records'] as int? ?? 0,
          'count': data['count'] as int? ?? 0,
        };
      }
    }
    throw Exception('Failed to load media');
  }
}

// ─── SCREEN ───────────────────────────────────────────────────────────────────

class MediaScreen extends StatefulWidget {
  final void Function(String route)? onNavigate;
  const MediaScreen({super.key, this.onNavigate});

  @override
  State<MediaScreen> createState() => _MediaScreenState();
}

class _MediaScreenState extends State<MediaScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final MediaService _service = MediaService();
  final ScrollController _scrollController = ScrollController();

  List<MediaItem> _items = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  int _total = 0;
  int _offset = 0;
  static const int _limit = 20;

  String _typeFilter = 'All';
  late TabController _tabController;
  final _tabs = ['All', 'Photos', 'Videos'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        final filters = ['All', 'photo', 'video'];
        setState(() => _typeFilter = filters[_tabController.index]);
        _reload();
      }
    });
    _scrollController.addListener(_onScroll);
    _loadMedia();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _reload() async {
    setState(() { _items = []; _offset = 0; _isLoading = true; _error = null; });
    await _loadMedia();
  }

  Future<void> _loadMedia() async {
    try {
      final type = _typeFilter == 'All' ? null : _typeFilter;
      final result =
          await _service.getMedia(type: type, limit: _limit, offset: _offset);
      if (mounted) {
        setState(() {
          _items = result['items'] as List<MediaItem>;
          _total = result['total'] as int;
          _offset = _items.length;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _error = e.toString(); });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || _offset >= _total) return;
    setState(() => _isLoadingMore = true);
    try {
      final type = _typeFilter == 'All' ? null : _typeFilter;
      final result =
          await _service.getMedia(type: type, limit: _limit, offset: _offset);
      if (mounted) {
        setState(() {
          _items.addAll(result['items'] as List<MediaItem>);
          _offset = _items.length;
          _isLoadingMore = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.bodyBg,
        drawer: BBLFDrawer(
          activeRoute: 'media',
          onNavigate: widget.onNavigate ?? (_) {},
        ),
        appBar: PreferredSize(preferredSize: Size.zero, child: Container()),
        body: Column(
          children: [
            BBLFTopBar(scaffoldKey: _scaffoldKey, searchHint: 'Search photos, videos...'),
            Container(
              color: AppColors.heroBg,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                    child: Row(
                      children: [
                        Container(
                          width: 44, height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white.withOpacity(0.2)),
                          ),
                          child: const Icon(Icons.play_circle_rounded, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('FESTIVAL MEDIA',
                                style: TextStyle(color: AppColors.gold, fontSize: 11,
                                    fontWeight: FontWeight.w700, letterSpacing: 2.5)),
                            const SizedBox(height: 3),
                            Row(children: [
                              const Text('Photos & Videos',
                                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                              if (!_isLoading && _total > 0) ...[
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.gold.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.gold.withOpacity(0.4)),
                                  ),
                                  child: Text('$_total',
                                      style: const TextStyle(color: AppColors.gold, fontSize: 12, fontWeight: FontWeight.w800)),
                                ),
                              ],
                            ]),
                          ],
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
                      labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      unselectedLabelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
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
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: AppColors.coral));
    if (_error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.wifi_off_rounded, size: 56, color: AppColors.textMuted),
          const SizedBox(height: 16),
          const Text('Could not load media',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.periwinkle, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ]),
      );
    }
    if (_items.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(color: AppColors.periLight, shape: BoxShape.circle),
            child: const Icon(Icons.photo_library_outlined, color: AppColors.periwinkle, size: 40),
          ),
          const SizedBox(height: 20),
          const Text('No media yet',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          const Text('Festival photos & videos will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSecond, height: 1.5)),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: _reload,
      color: AppColors.coral,
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(12),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 1,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => _MediaTile(item: _items[i]),
                childCount: _items.length,
              ),
            ),
          ),
          if (_isLoadingMore)
            const SliverToBoxAdapter(
              child: Padding(padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator(color: AppColors.coral))),
            ),
          if (!_isLoadingMore && _offset < _total)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: Text('${_total - _offset} more items',
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

// ─── MEDIA TILE ───────────────────────────────────────────────────────────────

class _MediaTile extends StatelessWidget {
  final MediaItem item;
  const _MediaTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _onTap(context),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.periLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            item.isVideo ? _videoThumbnail() : _photoThumbnail(),
            if (item.isVideo)
              Center(
                child: Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: Colors.black54, shape: BoxShape.circle,
                    border: Border.all(color: Colors.white60, width: 2),
                  ),
                  child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 30),
                ),
              ),
            Positioned(
              bottom: 6, left: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
                child: Text(item.day,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ),
            Positioned(
              top: 6, right: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: item.isVideo ? AppColors.coral.withOpacity(0.9) : AppColors.periwinkle.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  item.isVideo ? Icons.videocam_rounded : Icons.photo_camera_rounded,
                  color: Colors.white, size: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photoThumbnail() => CachedNetworkImage(
        imageUrl: item.url, fit: BoxFit.cover,
        placeholder: (_, __) => Container(
          color: AppColors.periLight,
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.periwinkle)),
        ),
        errorWidget: (_, __, ___) => Container(
          color: AppColors.periLight,
          child: const Icon(Icons.image_not_supported_rounded, color: AppColors.periwinkle, size: 32),
        ),
      );

  Widget _videoThumbnail() {
    final thumb = item.youtubeThumbnail;
    if (thumb != null) {
      return CachedNetworkImage(
        imageUrl: thumb, fit: BoxFit.cover,
        placeholder: (_, __) => _videoFallback(),
        errorWidget: (_, __, ___) => _videoFallback(),
      );
    }
    return _videoFallback();
  }

  Widget _videoFallback() => Container(
        color: const Color(0xFF1A1A2E),
        child: const Center(child: Icon(Icons.ondemand_video_rounded, color: Colors.white30, size: 40)),
      );

  // ✅ KEY CHANGE: showDialog (centered) instead of showModalBottomSheet
  void _onTap(BuildContext context) {
    if (item.isVideo) {
      showDialog(
        context: context,
        barrierColor: Colors.black87,
        barrierDismissible: true,
        builder: (_) => _VideoPlayerDialog(item: item),
      );
    } else {
      showDialog(
        context: context,
        builder: (_) => _PhotoViewerDialog(item: item),
      );
    }
  }
}

// ─── VIDEO PLAYER — CENTERED DIALOG ──────────────────────────────────────────

class _VideoPlayerDialog extends StatefulWidget {
  final MediaItem item;
  const _VideoPlayerDialog({required this.item});

  @override
  State<_VideoPlayerDialog> createState() => _VideoPlayerDialogState();
}

class _VideoPlayerDialogState extends State<_VideoPlayerDialog> {
  YoutubePlayerController? _controller;
  bool _isYouTube = false;

  @override
  void initState() {
    super.initState();
    final videoId = widget.item.youtubeId;
    if (videoId != null) {
      _isYouTube = true;
      _controller = YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          enableCaption: true,
          isLive: false,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _openExternal() async {
    try {
      await launchUrl(Uri.parse(widget.item.url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      child: Container(
        decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(16)),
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
                  const Icon(Icons.videocam_rounded, color: AppColors.coral, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(widget.item.day,
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                  // Open in YouTube
                  TextButton.icon(
                    onPressed: _openExternal,
                    icon: const Icon(Icons.open_in_new_rounded, color: AppColors.gold, size: 14),
                    label: const Text('YouTube',
                        style: TextStyle(color: AppColors.gold, fontSize: 11, fontWeight: FontWeight.w700)),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  // Close
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 30, height: 30,
                      decoration: const BoxDecoration(color: Colors.white12, shape: BoxShape.circle),
                      child: const Icon(Icons.close_rounded, color: Colors.white70, size: 16),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),

            // ── Player ──
            if (_isYouTube && _controller != null)
              YoutubePlayerBuilder(
                player: YoutubePlayer(
                  controller: _controller!,
                  showVideoProgressIndicator: true,
                  progressIndicatorColor: AppColors.coral,
                  progressColors: const ProgressBarColors(
                    playedColor: AppColors.coral,
                    handleColor: AppColors.coral,
                  ),
                  onReady: () => _controller!.play(),
                ),
                builder: (context, player) => player,
              )
            else
              Container(
                height: 200,
                color: const Color(0xFF111111),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.videocam_off_rounded, color: Colors.white24, size: 52),
                    const SizedBox(height: 14),
                    const Text('Cannot play this video inline',
                        style: TextStyle(color: Colors.white54, fontSize: 13)),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: _openExternal,
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text('Open in Browser'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.coral, foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
              ),

            // ── Footer ──
            Container(
              color: const Color(0xFF111111),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 7, height: 7,
                    decoration: const BoxDecoration(color: AppColors.coral, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 7),
                  const Text('Festival Video',
                      style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.w500)),
                  const Spacer(),
                  GestureDetector(
                    onTap: _openExternal,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: AppColors.coral, borderRadius: BorderRadius.circular(8)),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.open_in_new_rounded, color: Colors.white, size: 12),
                          SizedBox(width: 5),
                          Text('Open', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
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

// ─── PHOTO VIEWER DIALOG ──────────────────────────────────────────────────────

class _PhotoViewerDialog extends StatelessWidget {
  final MediaItem item;
  const _PhotoViewerDialog({required this.item});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: EdgeInsets.zero,
      child: Stack(
        children: [
          Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: CachedNetworkImage(
                imageUrl: item.url,
                fit: BoxFit.contain,
                placeholder: (_, __) => const Center(
                    child: CircularProgressIndicator(color: AppColors.coral)),
                errorWidget: (_, __, ___) =>
                    const Icon(Icons.broken_image, color: Colors.white54, size: 48),
              ),
            ),
          ),
          Positioned(
            top: 44, right: 16,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
              ),
            ),
          ),
          Positioned(
            bottom: 28, left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                child: Text(item.day,
                    style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}