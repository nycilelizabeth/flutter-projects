import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart'; // FIX: added for Call & WhatsApp buttons
import 'package:festflow/core/constants/app_constants.dart';
import 'package:festflow/core/network/api_client.dart';
import 'package:festflow/data/models/models.dart';

const _blue  = Color(0xFF075B9D);
const _green = Color(0xFF00A86B);
const _amber = Color(0xFFD97706);
const _red   = Color(0xFFE53535);
const _dark  = Color(0xFF0B1929);
const _sub   = Color(0xFF94A3B8);
const _border= Color(0xFFE2EBF3);
const _bg    = Color(0xFFF0F5FA);
class SpeakerScreen extends StatefulWidget {
  final bool isTab;
  const SpeakerScreen({super.key, this.isTab = false});
  @override
  State<SpeakerScreen> createState() => _SpeakerScreenState();
}

class _SpeakerScreenState extends State<SpeakerScreen> {
  final _searchCtrl   = TextEditingController();
  final _scrollCtrl   = ScrollController();

  List<_SpeakerItem> _list       = [];
  bool  _loading                 = true;
  bool  _loadingMore             = false;
  String? _error;
  int   _page                    = 1;
  int   _totalPages              = 1;
  String _searchQuery            = '';

  @override
  void initState() {
    super.initState();
    _fetch(reset: true);
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >= _scrollCtrl.position.maxScrollExtent - 200
        && !_loadingMore && _page < _totalPages) {
      _fetch();
    }
  }

  Future<void> _fetch({bool reset = false}) async {
    if (reset) {
      setState(() { _loading = true; _error = null; _page = 1; _list = []; });
    } else {
      setState(() => _loadingMore = true);
    }

    final page = reset ? 1 : _page + 1;
    var endpoint = '${AppConstants.speakersEndpoint}?page=$page&limit=${AppConstants.speakersPageLimit}';
    if (_searchQuery.isNotEmpty) endpoint += '&search=${Uri.encodeComponent(_searchQuery)}';

    final res = await ApiClient.get(endpoint);
    if (!mounted) return;

    if (res.success && res.data != null) {
      final raw   = res.data!;
      final items = (raw['data'] as List? ?? [])
          .map((e) => _SpeakerItem.fromJson(e as Map<String, dynamic>))
          .toList();
      setState(() {
        _page       = raw['page'] as int? ?? page;
        _totalPages = raw['total_pages'] as int? ?? 1;
        _list       = reset ? items : [..._list, ...items];
        _loading    = false;
        _loadingMore= false;
      });
    } else {
      setState(() {
        _error      = res.error ?? 'Failed to load speakers';
        _loading    = false;
        _loadingMore= false;
      });
    }
  }

  void _onSearch(String q) {
    _searchQuery = q;
    _fetch(reset: true);
  }

  // ── "Invisible scan" trick: tap → pass code to scan.php ───────────────────
  void _onTap(_SpeakerItem s) {
    _showDetail(s);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: widget.isTab
    ? null
    : IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: _dark),
        onPressed: () {
          final navigator = Navigator.of(context);

          if (navigator.canPop()) {
            navigator.pop(); // normal case
          } else {
            Navigator.pushReplacementNamed(context, '/home'); // fallback
          }
        },
      ),
        title: const Text('Speakers & Artists',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _dark)),
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh_rounded, color: _blue),
              onPressed: () => _fetch(reset: true)),
        ],
      ),
      body: Column(children: [
        // Search bar
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: TextField(
            controller: _searchCtrl,
            onChanged: _onSearch,
            style: const TextStyle(fontSize: 15, color: _dark),
            decoration: InputDecoration(
              hintText: 'Search speakers…',
              hintStyle: const TextStyle(color: _sub, fontSize: 14),
              prefixIcon: const Icon(Icons.search_rounded, color: _sub, size: 22),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: _sub, size: 18),
                      onPressed: () { _searchCtrl.clear(); _onSearch(''); })
                  : null,
              filled: true, fillColor: const Color(0xFFF0F5FA),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        // Body
        Expanded(child: _buildBody()),
      ]),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: _blue));

    if (_error != null) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.cloud_off_rounded, color: _sub, size: 44),
      const SizedBox(height: 14),
      Text(_error!, style: const TextStyle(color: _sub, fontSize: 14), textAlign: TextAlign.center),
      const SizedBox(height: 16),
      ElevatedButton.icon(
          onPressed: () => _fetch(reset: true),
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Retry'),
          style: ElevatedButton.styleFrom(backgroundColor: _blue, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
    ]));

    if (_list.isEmpty) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.person_search_rounded, color: _sub, size: 44),
      const SizedBox(height: 14),
      const Text('No speakers found', style: TextStyle(color: _sub, fontSize: 15)),
    ]));

    return ListView.separated(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: _list.length + (_loadingMore ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        if (i == _list.length) {
          return const Center(child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(color: _blue, strokeWidth: 2)));
        }
        return _SpeakerCard(speaker: _list[i], onTap: () => _onTap(_list[i]));
      },
    );
  }

  void _showDetail(_SpeakerItem s) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _SpeakerDetailSheet(speaker: s),
    );
  }
}

// ── SPEAKER ITEM MODEL (lightweight list model) ───────────────────────────────
class _SpeakerItem {
  final int id;
  final String code, name, shortBio;
  final String? image;
  final List<String> tags;

  _SpeakerItem({required this.id, required this.code, required this.name,
    required this.shortBio, this.image, required this.tags});

  factory _SpeakerItem.fromJson(Map<String, dynamic> j) => _SpeakerItem(
    id:       j['id'] as int? ?? 0,
    code:     j['code']?.toString() ?? '',
    name:     j['name']?.toString() ?? '',
    shortBio: j['short_bio']?.toString() ?? '',
    image:    j['image']?.toString(),
    tags:     (j['tags'] as List?)?.map((e) => e.toString()).toList() ?? [],
  );
}

// ── SPEAKER CARD ──────────────────────────────────────────────────────────────
class _SpeakerCard extends StatelessWidget {
  final _SpeakerItem speaker;
  final VoidCallback onTap;
  const _SpeakerCard({required this.speaker, required this.onTap});

  static const _tagColors = [_blue, _green, _amber, Color(0xFF7C3AED)];

  @override
  Widget build(BuildContext context) {
    final s = speaker;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _border),
          boxShadow: [BoxShadow(
              color: _blue.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          // Avatar / photo
          _Avatar(name: s.name, imageUrl: s.image != null
              ? 'https://api.bookbrahmalitfest.in/${s.image}' : null),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.name,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _dark)),
            const SizedBox(height: 3),
            Text(s.shortBio,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: _sub)),
            if (s.tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 4, children: List.generate(s.tags.length, (i) =>
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: _tagColors[i % _tagColors.length].withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(s.tags[i], style: TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w700,
                      color: _tagColors[i % _tagColors.length])),
                ))),
            ],
          ])),
          const Icon(Icons.chevron_right_rounded, color: _sub, size: 20),
        ]),
      ),
    );
  }
}

// ── AVATAR WIDGET ─────────────────────────────────────────────────────────────
class _Avatar extends StatelessWidget {
  final String name;
  final String? imageUrl;
  const _Avatar({required this.name, this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56, height: 56,
      decoration: BoxDecoration(
          color: _blue.withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: imageUrl != null
            ? Image.network(imageUrl!, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _fallback())
            : _fallback(),
      ),
    );
  }

  Widget _fallback() => Center(child: Text(
    name.isNotEmpty ? name[0].toUpperCase() : '?',
    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _blue),
  ));
}

// ── SPEAKER DETAIL SHEET ──────────────────────────────────────────────────────
// Uses scan.php with speaker's code (the "invisible scan" trick from API docs)
class _SpeakerDetailSheet extends StatefulWidget {
  final _SpeakerItem speaker;
  const _SpeakerDetailSheet({required this.speaker});
  @override State<_SpeakerDetailSheet> createState() => _SpeakerDetailSheetState();
}

class _SpeakerDetailSheetState extends State<_SpeakerDetailSheet> {
  Map<String, dynamic>? _scanData;
  bool _loading    = true;
  bool _actionLoading = false;
  String? _actionMessage;
  bool _actionSuccess = false;

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    final res = await ApiClient.post(AppConstants.scanEndpoint, {
      'qr_string': widget.speaker.code,
    });
    if (!mounted) return;
    setState(() {
      _loading  = false;
      _scanData = res.success ? res.data : null;
    });
  }

  Future<void> _doAction(int id, String action) async {
    setState(() { _actionLoading = true; _actionMessage = null; });
    final res = await ApiClient.post(AppConstants.actionEndpoint, {
      'target_id': id,
      'action':    action,
    });
    if (!mounted) return;
    setState(() {
      _actionLoading  = false;
      _actionSuccess  = res.success;
      _actionMessage  = res.data?['message']?.toString()
          ?? res.error
          ?? (res.success ? 'Done!' : 'Action failed');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
          color: Color(0xFF0B1929),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
      child: _loading
          ? const Padding(padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator(color: _blue)))
          : _buildContent(),
    );
  }

  Widget _buildContent() {
    final s = widget.speaker;
    final raw     = _scanData?['data'] as Map<String, dynamic>?;
    final profile = raw?['profile'] as Map<String, dynamic>? ?? {};
    final actions = _scanData?['ui_actions'] as Map<String, dynamic>? ?? {};
    final hotel   = raw?['hotel']   as Map<String, dynamic>?;
    final travel  = raw?['travel']  as Map<String, dynamic>?;
    final sessions= raw?['sessions'] as List? ?? [];

    final id          = profile['id'] as int? ?? 0;
    final gType       = profile['guest_type']?.toString() ?? 'Guest';
    final lang        = profile['language']?.toString();
    final phone       = profile['phone']?.toString();
    final whatsapp    = profile['whatsapp']?.toString();
    final imgPath     = profile['image']?.toString();
    final canHotelIn  = actions['can_hotel_check_in']  == true;
    final canHotelOut = actions['can_hotel_check_out'] == true;
    final canBag      = actions['can_allot_bag']        == true;

    final imageUrl = (imgPath != null && imgPath.isNotEmpty)
        ? 'https://api.bookbrahmalitfest.in/$imgPath'
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Handle
        Center(child: Container(width: 44, height: 4,
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 24),

        // Profile header
        Center(child: Column(children: [
          Container(width: 88, height: 88,
            decoration: BoxDecoration(
              color: _amber.withOpacity(0.15),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: _amber.withOpacity(0.3), width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: imageUrl != null
                  ? Image.network(imageUrl, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _initials(s.name))
                  : _initials(s.name),
            ),
          ),
          const SizedBox(height: 14),
          Text(s.name,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
              textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                  color: _amber.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
              child: Text(gType,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _amber))),
            if (lang != null) ...[
              const SizedBox(width: 8),
              Text(lang, style: const TextStyle(fontSize: 12, color: _sub)),
            ],
          ]),
          const SizedBox(height: 10),
          // bio
          Text(s.shortBio,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.6), height: 1.5)),
          // tags
          if (s.tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center,
              children: s.tags.map((t) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                    color: _blue.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                child: Text(t, style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700, color: _blue)))).toList()),
          ],
        ])),

        const SizedBox(height: 24),

        // Contact buttons — FIX: pass actual number so url_launcher can dial/open WA
        if (phone != null || whatsapp != null)
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (phone != null)
              _contactBtn(Icons.phone_rounded, 'Call', _green, phone!),
            if (phone != null && whatsapp != null) const SizedBox(width: 12),
            if (whatsapp != null)
              _contactBtn(Icons.chat_rounded, 'WhatsApp', const Color(0xFF25D366), whatsapp!),
          ]),

        const SizedBox(height: 24),
        const Divider(color: Color(0xFF1A3558)),
        const SizedBox(height: 16),

        // Sessions
        if (sessions.isNotEmpty) ...[
          _sectionTitle('Sessions'),
          ...sessions.map((ss) {
            final sm = ss as Map<String, dynamic>;
            return _infoRow(Icons.event_rounded,
                sm['title']?.toString() ?? '—',
                '${sm['start_time'] ?? ''} · ${sm['role'] ?? ''}', _blue);
          }),
          const SizedBox(height: 16),
        ],

        // Hotel
        if (hotel != null) ...[
          _sectionTitle('Accommodation'),
          _infoRow(Icons.hotel_rounded,
              hotel['hotel_name']?.toString() ?? '—',
              'Room ${hotel['room_no'] ?? '—'} · Check-in ${hotel['checkin_datetime'] ?? ''}',
              _green),
          const SizedBox(height: 16),
        ],

        // Travel
        if (travel != null) ...[
          _sectionTitle('Travel'),
          if (travel['onward'] != null) _travelRow('Onward', travel['onward'] as Map),
          if (travel['return'] != null) _travelRow('Return', travel['return'] as Map),
          const SizedBox(height: 16),
        ],

        // Action message
        if (_actionMessage != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: (_actionSuccess ? _green : _red).withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: (_actionSuccess ? _green : _red).withOpacity(0.35)),
            ),
            child: Row(children: [
              Icon(_actionSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
                  color: _actionSuccess ? _green : _red, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(_actionMessage!,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                      color: _actionSuccess ? _green : _red))),
            ]),
          ),

        // Action buttons (from ui_actions)
        if (_actionMessage == null) ...[
          if (canHotelIn)
            _actionBtn('Hotel Check-In', Icons.login_rounded, _green,
                () => _doAction(id, AppConstants.hotelCheckin)),
          if (canHotelOut)
            Padding(padding: const EdgeInsets.only(top: 10),
              child: _actionBtn('Hotel Check-Out', Icons.logout_rounded, _amber,
                  () => _doAction(id, AppConstants.hotelCheckout))),
          if (canBag)
            Padding(padding: const EdgeInsets.only(top: 10),
              child: _actionBtn('Allot Festival Kit Bag', Icons.card_giftcard_rounded,
                  _blue, () => _doAction(id, AppConstants.guestBagAllot))),
        ],
      ]),
    );
  }

  Widget _initials(String name) => Center(child: Text(
    name.isNotEmpty ? name[0].toUpperCase() : '?',
    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: _amber),
  ));

  // FIX: _contactBtn now accepts the phone/whatsapp number and launches the URL.
  // Call  → tel:+91XXXXXXXXXX
  // WhatsApp → https://wa.me/91XXXXXXXXXX
  Widget _contactBtn(IconData icon, String label, Color color, String number) {
    Future<void> launch() async {
      // Normalise: strip spaces/dashes, ensure starts with country code
      final digits = number.replaceAll(RegExp(r'[^0-9]'), '');
      final e164   = digits.startsWith('91') ? digits : '91$digits';

      final uri = label == 'Call'
          ? Uri.parse('tel:+$e164')
          : Uri.parse('https://wa.me/$e164');

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        // Silently fail — number may be invalid
        debugPrint('Could not launch $uri');
      }
    }

    return ElevatedButton.icon(
      onPressed: launch,
      icon: Icon(icon, size: 17),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      style: ElevatedButton.styleFrom(
          backgroundColor: color, foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    );
  }

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(t, style: const TextStyle(
        fontSize: 13, fontWeight: FontWeight.w700, color: _sub, letterSpacing: 0.5)),
  );

  Widget _infoRow(IconData icon, String title, String sub, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(children: [
      Container(width: 38, height: 38,
        decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(11)),
        child: Icon(icon, size: 18, color: color)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
        if (sub.isNotEmpty)
          Text(sub, style: const TextStyle(fontSize: 12, color: _sub)),
      ])),
    ]),
  );

  Widget _travelRow(String label, Map t) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(children: [
      Container(width: 38, height: 38,
        decoration: BoxDecoration(color: _blue.withOpacity(0.12), borderRadius: BorderRadius.circular(11)),
        child: const Icon(Icons.flight_rounded, size: 18, color: _blue)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$label · ${t['from']} → ${t['to']}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
        Text('${t['date_time'] ?? ''} · ${t['status'] ?? ''}',
            style: const TextStyle(fontSize: 12, color: _sub)),
      ])),
    ]),
  );

  Widget _actionBtn(String label, IconData icon, Color color, VoidCallback onTap) =>
    SizedBox(width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _actionLoading ? null : onTap,
        icon: _actionLoading
            ? const SizedBox(width: 18, height: 18,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : Icon(icon, size: 20),
        label: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        style: ElevatedButton.styleFrom(
            backgroundColor: color, foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      ));
}