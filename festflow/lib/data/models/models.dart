// Helper to safely parse int from String or int
int _parseInt(dynamic val) {
  if (val == null) return 0;
  if (val is int) return val;
  if (val is double) return val.toInt();
  return int.tryParse(val.toString()) ?? 0;
}

// Helper to safely parse double from String or num
double _parseDouble(dynamic val) {
  if (val == null) return 0.0;
  if (val is double) return val;
  if (val is int) return val.toDouble();
  return double.tryParse(val.toString()) ?? 0.0;
}

// ─── User Model ───────────────────────────────────────────────────────────────
class UserModel {
  final int id;
  final String name;
  final String role;
  final String username;

  UserModel({required this.id, required this.name, required this.role, required this.username});

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: _parseInt(json['id']),
    name: json['name']?.toString() ?? '',
    role: json['role']?.toString() ?? '',
    username: json['username']?.toString() ?? '',
  );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'role': role, 'username': username};

  bool get isSuperAdmin => role == 'SUPER_ADMIN';
  bool get isAdmin => role == 'ADMIN' || role == 'SUPER_ADMIN';
  bool get isVolunteer => role.contains('VOLUNTEER');
  bool get canSeeMetrics => isAdmin;
  bool get canManualOverride => isAdmin;
  bool get canBlacklistQr => isAdmin;
}

// ─── Festival Model ────────────────────────────────────────────────────────────
class FestivalModel {
  final String code;
  final String name;

  FestivalModel({required this.code, required this.name});

  factory FestivalModel.fromJson(Map<String, dynamic> json) => FestivalModel(
    code: json['code']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
  );

  Map<String, dynamic> toJson() => {'code': code, 'name': name};
}

// ─── App Config Model ──────────────────────────────────────────────────────────
class AppConfigModel {
  final String homeScreen;
  final bool metrics;

  AppConfigModel({required this.homeScreen, required this.metrics});

  factory AppConfigModel.fromJson(Map<String, dynamic> json) => AppConfigModel(
    homeScreen: json['home_screen']?.toString() ?? '',
    metrics: json['metrics'] == true || json['metrics'] == 'true' || json['metrics'] == 1,
  );
}

// ─── Login Response Model ──────────────────────────────────────────────────────
class LoginResponse {
  final bool status;
  final String message;
  final String? token;
  final UserModel? user;
  final FestivalModel? festival;
  final AppConfigModel? config;

  LoginResponse({required this.status, required this.message, this.token, this.user, this.festival, this.config});

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map ? json['data'] as Map<String, dynamic> : json;
    return LoginResponse(
      status: json['status'] == true || json['status'] == 'true' || json['status'] == 1,
      message: json['message']?.toString() ?? '',
      token: data['token']?.toString(),
      user: data['user'] != null ? UserModel.fromJson(data['user'] as Map<String, dynamic>) : null,
      festival: data['festival'] != null ? FestivalModel.fromJson(data['festival'] as Map<String, dynamic>) : null,
      config: data['config'] != null ? AppConfigModel.fromJson(data['config'] as Map<String, dynamic>) : null,
    );
  }
}

// ─── Dashboard Stats Model ─────────────────────────────────────────────────────
class DashboardStats {
  final int totalDelegates;
  final int checkedIn;
  final double percentage;
  final Map<String, int> demographics;

  DashboardStats({required this.totalDelegates, required this.checkedIn, required this.percentage, required this.demographics});

  factory DashboardStats.fromJson(Map<String, dynamic> json) => DashboardStats(
    totalDelegates: _parseInt(json['total_delegates']),
    checkedIn: _parseInt(json['checked_in']),
    percentage: _parseDouble(json['percentage']),
    demographics: (json['demographics'] as Map<String, dynamic>? ?? {})
        .map((k, v) => MapEntry(k, _parseInt(v))),
  );
}

// ─── Recent Registration Model ─────────────────────────────────────────────────
class RecentRegistration {
  final String name;
  final String email;
  final String type;
  final String registeredOn;

  RecentRegistration({required this.name, required this.email, required this.type, required this.registeredOn});

  factory RecentRegistration.fromJson(Map<String, dynamic> json) => RecentRegistration(
    name: json['name']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    type: json['type']?.toString() ?? '',
    registeredOn: json['registered_on']?.toString() ?? '',
  );
}

// ─── Live Stream Model ─────────────────────────────────────────────────────────
class LiveStream {
  final String title;
  final String videoUrl;
  final String thumbnailUrl;

  LiveStream({required this.title, required this.videoUrl, required this.thumbnailUrl});

  factory LiveStream.fromJson(Map<String, dynamic> json) => LiveStream(
    title: json['title']?.toString() ?? '',
    videoUrl: json['video_url']?.toString() ?? '',
    thumbnailUrl: json['thumbnail_url']?.toString() ?? '',
  );
}

// ─── Alert Model ───────────────────────────────────────────────────────────────
class AlertModel {
  final String message;
  final String type;
  final String createdAt;

  AlertModel({required this.message, required this.type, required this.createdAt});

  factory AlertModel.fromJson(Map<String, dynamic> json) => AlertModel(
    message: json['message']?.toString() ?? '',
    type: json['type']?.toString() ?? 'info',
    createdAt: json['created_at']?.toString() ?? '',
  );

  bool get isUrgent => type == 'urgent';
}

// ─── Dashboard Response Model ──────────────────────────────────────────────────
class DashboardResponse {
  final bool status;
  final String role;
  final String festivalName;
  final List<AlertModel> alerts;
  final DashboardStats? stats;
  final List<RecentRegistration>? recentRegistrations;
  final List<LiveStream>? liveStreams;
  final String uiMode;
  final List<DashboardAction> actions;
  final String? bannerImage;

  DashboardResponse({
    required this.status, required this.role, required this.festivalName,
    required this.alerts, this.stats, this.recentRegistrations, this.liveStreams,
    required this.uiMode, required this.actions, this.bannerImage,
  });

  factory DashboardResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map ? json['data'] as Map<String, dynamic> : <String, dynamic>{};
    return DashboardResponse(
      status: json['status'] == true || json['status'] == 'true' || json['status'] == 1,
      role: json['role']?.toString() ?? '',
      festivalName: json['festival_name']?.toString() ?? '',
      alerts: (json['alerts'] as List? ?? [])
          .map((a) => AlertModel.fromJson(a as Map<String, dynamic>))
          .toList(),
      stats: data['stats'] != null && data['stats'] is Map
          ? DashboardStats.fromJson(data['stats'] as Map<String, dynamic>)
          : null,
      recentRegistrations: data['recent_registrations'] is List
          ? (data['recent_registrations'] as List)
              .map((r) => RecentRegistration.fromJson(r as Map<String, dynamic>))
              .toList()
          : null,
      liveStreams: data['live_streams'] is List
          ? (data['live_streams'] as List)
              .map((l) => LiveStream.fromJson(l as Map<String, dynamic>))
              .toList()
          : null,
      uiMode: data['ui_mode']?.toString() ?? '',
      actions: (data['actions'] as List? ?? [])
          .map((a) => DashboardAction.fromJson(a as Map<String, dynamic>))
          .toList(),
      bannerImage: data['banner_image']?.toString(),
    );
  }
}

// ─── Dashboard Action Model ────────────────────────────────────────────────────
class DashboardAction {
  final String label;
  final String action;
  final String icon;

  DashboardAction({required this.label, required this.action, required this.icon});

  factory DashboardAction.fromJson(Map<String, dynamic> json) => DashboardAction(
    label: json['label']?.toString() ?? '',
    action: json['action']?.toString() ?? '',
    icon: json['icon']?.toString() ?? '',
  );
}

// ─── Scan Result Model ─────────────────────────────────────────────────────────
class ScanResult {
  final String status;
  final String message;
  final AttendeeModel? attendee;
  final SpeakerModel? speaker;

  ScanResult({required this.status, required this.message, this.attendee, this.speaker});

  factory ScanResult.fromJson(Map<String, dynamic> json) => ScanResult(
    status: json['status']?.toString() ?? '',
    message: json['message']?.toString() ?? '',
    attendee: json['attendee'] != null ? AttendeeModel.fromJson(json['attendee'] as Map<String, dynamic>) : null,
    speaker: json['speaker'] != null ? SpeakerModel.fromJson(json['speaker'] as Map<String, dynamic>) : null,
  );

  bool get isSuccess => status == 'success';
  bool get isAlreadyCheckedIn => status == 'already_checked_in';
  bool get isInvalid => status == 'invalid' || status == 'blacklisted' || status == 'outside_window';
}

// ─── Offline Scan Model ────────────────────────────────────────────────────────
class OfflineScan {
  final String qrCode;
  final String mode;
  final String scannedAt;
  final String deviceId;
  bool synced;
  String? syncResult;

  OfflineScan({required this.qrCode, required this.mode, required this.scannedAt,
      required this.deviceId, this.synced = false, this.syncResult});

  Map<String, dynamic> toJson() => {
    'qr_code': qrCode, 'mode': mode, 'scanned_at': scannedAt,
    'device_id': deviceId, 'synced': synced, 'sync_result': syncResult,
  };

  factory OfflineScan.fromJson(Map<String, dynamic> json) => OfflineScan(
    qrCode: json['qr_code']?.toString() ?? '',
    mode: json['mode']?.toString() ?? '',
    scannedAt: json['scanned_at']?.toString() ?? '',
    deviceId: json['device_id']?.toString() ?? '',
    synced: json['synced'] == true || json['synced'] == 1,
    syncResult: json['sync_result']?.toString(),
  );
}

// ─── Attendee Model ────────────────────────────────────────────────────────────
class AttendeeModel {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String type;
  final String ticketNo;   // API sends 'ticket_no'  (was 'qr_code' — field renamed)
  final bool checkedIn;
  final String? checkedInAt;
  final bool blacklisted;
  final String registeredOn;

  AttendeeModel({
    required this.id, required this.name, required this.email, required this.phone,
    required this.type, required this.ticketNo, required this.checkedIn,
    this.checkedInAt, required this.blacklisted, required this.registeredOn,
  });

  factory AttendeeModel.fromJson(Map<String, dynamic> json) => AttendeeModel(
    id:    _parseInt(json['id']),
    name:  json['name']?.toString()  ?? '',
    email: json['email']?.toString() ?? '',
    phone: json['phone']?.toString() ?? '',
    type:  json['type']?.toString()  ?? '',

    // FIX: API sends 'ticket_no' not 'qr_code'
    ticketNo: json['ticket_no']?.toString() ?? json['qr_code']?.toString() ?? '',

    // FIX: API sends status: "Checked In" | "Pending" — not checked_in: 0/1
    // Support both formats so it works even if server changes field name later
    checkedIn: json['status']?.toString() == 'Checked In' ||
               json['checked_in'] == true ||
               json['checked_in'] == 1    ||
               json['checked_in'] == '1',

    checkedInAt: json['checked_in_at']?.toString(),

    // API doc doesn't send blacklisted — default false, support it if added later
    blacklisted: json['blacklisted'] == true ||
                 json['blacklisted'] == 1    ||
                 json['blacklisted'] == '1',

    // FIX: API sends 'registered_at' not 'registered_on'
    // Support both so it works regardless of which the server sends
    registeredOn: json['registered_at']?.toString() ??
                  json['registered_on']?.toString() ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'email': email, 'phone': phone, 'type': type,
    'ticket_no': ticketNo, 'checked_in': checkedIn, 'checked_in_at': checkedInAt,
    'blacklisted': blacklisted, 'registered_on': registeredOn,
  };

  // Convenience getter — keeps old code that used .qrCode working
  String get qrCode => ticketNo;
}

// ─── Speaker Model ─────────────────────────────────────────────────────────────
class SpeakerModel {
  final int id;
  final String name;
  final String? photo;
  final String? accommodation;
  final String? travel;
  final List<String> sessions;
  final String? phone;
  final String? whatsapp;
  final String bio;

  SpeakerModel({
    required this.id, required this.name, this.photo, this.accommodation,
    this.travel, required this.sessions, this.phone, this.whatsapp, required this.bio,
  });

  factory SpeakerModel.fromJson(Map<String, dynamic> json) => SpeakerModel(
    id: _parseInt(json['id']),
    name: json['name']?.toString() ?? '',
    photo: json['photo']?.toString(),
    accommodation: json['accommodation']?.toString(),
    travel: json['travel']?.toString(),
    sessions: (json['sessions'] as List? ?? []).map((s) => s.toString()).toList(),
    phone: json['phone']?.toString(),
    whatsapp: json['whatsapp']?.toString(),
    bio: json['bio']?.toString() ?? '',
  );
}

// ─── Activity Log Model ────────────────────────────────────────────────────────
class ActivityLog {
  final int id;
  final String userId;
  final String role;
  final String action;
  final String details;
  final String timestamp;
  final String deviceId;

  ActivityLog({
    required this.id, required this.userId, required this.role,
    required this.action, required this.details, required this.timestamp, required this.deviceId,
  });

  factory ActivityLog.fromJson(Map<String, dynamic> json) => ActivityLog(
    id: _parseInt(json['id']),
    userId: json['user_id']?.toString() ?? '',
    role: json['role']?.toString() ?? '',
    action: json['action']?.toString() ?? '',
    details: json['details']?.toString() ?? '',
    timestamp: json['timestamp']?.toString() ?? '',
    deviceId: json['device_id']?.toString() ?? '',
  );
}

// ─── Report Model ──────────────────────────────────────────────────────────────
class DailyReport {
  final String date;
  final int totalScans;
  final int uniqueAttendees;
  final int invalidAttempts;
  final int manualOverrides;

  DailyReport({
    required this.date, required this.totalScans, required this.uniqueAttendees,
    required this.invalidAttempts, required this.manualOverrides,
  });

  factory DailyReport.fromJson(Map<String, dynamic> json) => DailyReport(
    date: json['date']?.toString() ?? '',
    totalScans: _parseInt(json['total_scans']),
    uniqueAttendees: _parseInt(json['unique_attendees']),
    invalidAttempts: _parseInt(json['invalid_attempts']),
    manualOverrides: _parseInt(json['manual_overrides']),
  );
}