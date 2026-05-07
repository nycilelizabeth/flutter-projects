# FestFlow - BBLF Festival Operations App

A Flutter-based Festival Management & Operations app for Book Brahma Literature Festival.

## Brand Colors
- Primary: `#5CC3F0` (Light Blue)
- Secondary: `#075B9D` (Deep Blue)
- Theme: Dark (Black background)

---

## Architecture

```
lib/
├── main.dart                          ← App entry point, Provider setup
├── core/
│   ├── constants/app_constants.dart   ← API endpoints, storage keys, roles
│   ├── network/api_client.dart        ← HTTP client with JWT auth
│   └── theme/app_theme.dart           ← Full MaterialTheme, colors, typography
├── data/
│   └── models/models.dart             ← All data models (User, Attendee, etc.)
├── providers/
│   ├── auth_provider.dart             ← Login, logout, session persistence
│   ├── dashboard_provider.dart        ← Dashboard data + polling
│   └── scanner_provider.dart          ← Online/offline scan logic
└── presentation/
    ├── screens/
    │   ├── splash_screen.dart         ← Animated splash + auth redirect
    │   ├── main_shell.dart            ← Bottom nav shell (role-aware)
    │   ├── auth/login_screen.dart     ← Login form → API auth
    │   ├── dashboard/
    │   │   ├── admin_dashboard_screen.dart     ← Full stats, demographics, streams
    │   │   └── volunteer_dashboard_screen.dart ← Simplified scan-focused home
    │   ├── scanner/scanner_screen.dart         ← QR scanner + offline queue
    │   ├── attendee/attendee_screen.dart       ← Search, detail, manual override
    │   ├── speaker/speaker_screen.dart         ← Speaker profiles + contact
    │   ├── reports/
    │   │   ├── reports_screen.dart             ← Daily + cumulative reports
    │   │   └── activity_logs_screen.dart       ← Full audit log
    │   └── settings/settings_screen.dart       ← App config + User Mgmt
    └── widgets/
        └── common/
            ├── ff_button.dart          ← Reusable button
            ├── ff_text_field.dart      ← Labeled text field
            └── common_widgets.dart     ← StatCard, AlertBanner, RoleBadge, etc.
```

---

## API Integration Status

| Screen | Endpoint | Status |
|---|---|---|
| Login | `POST /login.php` | ✅ Ready |
| Dashboard | `GET /dashboard_stats.php` | ✅ Ready |
| QR Scan | `POST /scan.php` | 🔌 Needs endpoint |
| Attendees | `GET /attendees.php` | 🔌 Needs endpoint |
| Speakers | `GET /speakers.php` | 🔌 Needs endpoint |
| Reports | `GET /reports.php` | 🔌 Needs endpoint |
| Activity Logs | `GET /activity_logs.php` | 🔌 Needs endpoint |
| User Mgmt | `GET/POST /users.php` | 🔌 Needs endpoint |

> Screens with 🔌 use **mock data** and are ready to be wired up once the endpoints are provided.

---

## Roles & Navigation

| Role | Dashboard | Scanner | Attendees | Speakers | Reports | Settings |
|---|---|---|---|---|---|---|
| SUPER_ADMIN | ✅ Full | ✅ Both modes | ✅ + Override | ✅ | ✅ + Logs | ✅ Kill switch |
| ADMIN | ✅ Full | ✅ Both modes | ✅ + Override | ✅ | ✅ + Logs | ✅ |
| ENTRY_INFO_VOLUNTEER | 🟡 Simple | ✅ Both modes | ❌ | ✅ | ❌ | 🟡 |
| ENTRY_VOLUNTEER | 🟡 Simple | 🟡 Check-in only | ❌ | 🟡 Read | ❌ | 🟡 |

---

## Key Features Implemented

### ✅ Authentication
- Username + password login via API
- JWT token stored in SharedPreferences
- Auto-login on app restart
- Role-based routing (SUPER_ADMIN → dashboard, VOLUNTEER → scanner view)

### ✅ QR Scanner
- Animated scanner UI with corner guides
- Check-in Mode + Info Mode toggle
- Colour-coded results: 🟢 Success · 🟡 Already checked-in · 🔴 Invalid/Blacklisted
- Vibration + beep hooks (implement with `vibration` package)
- **Offline-first**: scans queued to SharedPreferences, auto-synced on reconnect
- Offline banner displayed when no internet

### ✅ Dashboard
- Admin: live stats, progress bar, demographics, recent registrations, live streams
- Volunteer: greeting, scan CTA, offline queue counter, quick actions
- Auto-refresh polling every 30 seconds
- Alert banners (info = blue, urgent = red)

### ✅ Attendees
- Search by name, phone, email
- Check-in status, blacklist indicator
- Detail bottom sheet with full info
- Admin: Manual check-in (with mandatory reason), QR blacklist

### ✅ Speakers
- Speaker cards with sessions
- Full detail sheet: bio, accommodation, travel, sessions
- Call / WhatsApp action buttons
- Scan shows profile only (no check-in)

### ✅ Reports
- Per-day view with daily metrics
- Cumulative view with bar chart
- Metrics: total scans, unique attendees, invalid attempts, manual overrides

### ✅ Activity Logs
- Full audit trail with icons per action type
- User ID, role, timestamp, device ID per entry

### ✅ Settings
- App preferences (notifications, vibration, beep)
- Admin: User management, send notifications
- Super Admin: App kill switch
- Sign out with confirmation

---

## Dependencies

```yaml
provider: ^6.1.1        # State management
http: ^1.2.1            # API calls
shared_preferences: ^2.2.2  # Token + offline queue storage
url_launcher: ^6.2.5    # Speaker call/WhatsApp
```

### Recommended additions (not yet in pubspec):
```yaml
mobile_scanner: ^5.0.0  # Real QR scanning (replace simulator)
vibration: ^2.0.0       # Haptic feedback on scan
connectivity_plus: ^6.0.3  # Real-time online/offline detection
```

---

## Getting Started

```bash
# Install dependencies
flutter pub get

# Run on connected device
flutter run

# Build release APK
flutter build apk --release --target-platform android-arm64
```

---

## Next Steps

1. Add `mobile_scanner` package for real QR camera scanning
2. Wire up remaining endpoints (scan, attendees, speakers, reports, logs)
3. Add `connectivity_plus` for real offline detection
4. Add push notifications with Firebase Messaging
5. Add Inter font files to `assets/fonts/`
