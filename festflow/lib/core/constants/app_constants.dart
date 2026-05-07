// lib/core/constants/app_constants.dart

class AppConstants {
  static const String baseUrl    = 'https://api.bookbrahmalitfest.in/ops-app';
  static const String appName    = 'FestFlow';
  static const String appVersion = '1.0.0';

  // ── API Endpoints ──────────────────────────────────────────────────────────
  static const String loginEndpoint     = '/login.php';
  static const String dashboardEndpoint = '/dashboard_stats.php';
  static const String scanEndpoint      = '/scan.php';
  static const String actionEndpoint    = '/action.php';
  static const String attendeesEndpoint = '/attendees.php';
  static const String speakersEndpoint  = '/get_speakers.php';
  static const String reportsEndpoint   = '/reports.php';
  static const String logsEndpoint      = '/activity_logs.php';
  static const String usersEndpoint     = '/users.php';
  static const String sendAlertEndpoint = '/send_alert.php';

  // ── Storage Keys ───────────────────────────────────────────────────────────
  static const String tokenKey        = 'auth_token';
  static const String userKey         = 'user_data';
  static const String festivalKey     = 'festival_data';
  static const String configKey       = 'app_config';
  static const String offlineScansKey = 'offline_scans';
  static const String themeKey        = 'app_theme';
  static const String usernameKey     = 'auth_username';
  static const String passwordKey     = 'auth_password';

  // ── Roles ──────────────────────────────────────────────────────────────────
  static const String roleSuperAdmin         = 'SUPER_ADMIN';
  static const String roleAdmin              = 'ADMIN';
  static const String roleEntryVolunteer     = 'ENTRY_VOLUNTEER';
  static const String roleEntryInfoVolunteer = 'ENTRY_INFO_VOLUNTEER';
  static const String roleVolunteer          = 'VOLUNTEER';

  // ── Scanner Modes ──────────────────────────────────────────────────────────
  static const String scannerModeCheckin = 'checkin';
  static const String scannerModeInfo    = 'info';

  // ── Action strings sent to action.php ─────────────────────────────────────
  // These must match exactly what the server's action.php switch/case expects.
  static const String delegateCheckin   = 'delegate_checkin';
  static const String hotelCheckin      = 'hotel_checkin';
  static const String hotelCheckout     = 'hotel_checkout';
  static const String guestBagAllot     = 'guest_bag_allot';
  static const String manualCheckin     = 'manual_checkin';

  // FIX: Server returns "unknown action" for 'blacklist_delegate' /
  //      'unblock_delegate'. The correct strings the server recognises are
  //      'blacklist' and 'unblock' (matching the scan.php response vocabulary).
  static const String blacklistDelegate = 'blacklist';   // was: 'blacklist_delegate'
  static const String unblockDelegate   = 'unblock';     // was: 'unblock_delegate'

  // ── Scan Results ───────────────────────────────────────────────────────────
  static const String scanSuccess          = 'success';
  static const String scanAlreadyCheckedIn = 'already_checked_in';
  static const String scanInvalid          = 'invalid';
  static const String scanBlacklisted      = 'blacklisted';
  static const String scanSpeaker          = 'speaker';
  static const String scanOutsideWindow    = 'outside_window';

  // ── UI Modes ───────────────────────────────────────────────────────────────
  static const String uiModeAdminDashboard     = 'admin_dashboard';
  static const String uiModeVolunteerDashboard = 'volunteer_dashboard';

  // ── Dashboard poll interval ────────────────────────────────────────────────
  static const Duration dashboardPollInterval = Duration(seconds: 30);

  // ── Speakers pagination ────────────────────────────────────────────────────
  static const int speakersPageLimit = 20;
}