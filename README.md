# EcoSort AI — Mobile Application

**EcoSort AI** is a Flutter mobile application built for an IoT-based smart waste segregation and monitoring system. The physical system is operated by an **ESP32-S3 microcontroller**, featuring a conveyor belt, an inductive proximity sensor (metal detection), a capacitive moisture sensor (organic waste detection), an RGB colour/reflectance sensor (plastic/paper discrimination), 4-channel servo diverters, and an LCD display.

The application translates UI/UX reference designs created with Stitch AI into a responsive native Flutter architecture with a Supabase PostgreSQL backend, real-time telemetry subscriptions, and role-based data models.

---

## 1. Features & Screens Completed

### Primary Stitch Reference Screens
1. **Main Dashboard (`dashboard_screen.dart`)**
   - Active machine identification (`ECO-001`) with connection status.
   - Total waste items collected hero card with daily breakdowns.
   - 4-category summary cards (Metal, Plastic, Paper, Organic).
   - 4 Bin capacity indicator cards with progress bars and status badges.
   - Quick action shortcuts to Live Monitoring, Waste History, Bin Management, and Analytics.
   - Recent sorting activity feed with status badges (Success, Failed).

2. **Live Monitoring (`live_monitoring_screen.dart`)**
   - Live machine connection status with last-updated timestamp.
   - Current operation card displaying detected waste, classification, and sorting destination.
   - Machine subsystem health indicators: Conveyor Belt, Sensor Array, and Sorting Mechanism.
   - Interactive modal inspecting individual sensor telemetry (Inductive, Moisture, RGB).
   - Pull-to-refresh for real-time telemetry synchronization.

3. **Waste Management (`waste_management_screen.dart`)**
   - 4 detailed waste category cards with daily, weekly, and monthly totals.
   - Live search filter by category keyword and description.
   - Filter chips (`All`, `Metal`, `Plastic`, `Paper`, `Organic`).
   - Category detail bottom sheet with itemized classification logs.
   - Waste transaction history view with timestamps and sorting statuses.

4. **Bin Management (`bin_management_screen.dart`)**
   - Status summary strip showing count of Normal, Almost Full, and Full bins.
   - 4 collection bin cards with progress bars, last-emptied timestamps, and status tags.
   - Working "Confirm Bin Emptied" dialog with state reset to 0% and instant UI updates.
   - Clearly labeled demonstration indicators ensuring sample data is not misrepresented.

5. **Analytics Dashboard (`analytics_screen.dart`)**
   - Total waste collected and sorting success rate KPIs.
   - Interactive date timeframe filter tabs (`Today`, `This Week`, `Month`, `Custom`) updating KPIs in real time.
   - Native Flutter donut chart (`fl_chart`) showing waste category distribution.
   - Daily collection bar chart (Mon–Sun volume).
   - Weekly collection trend line chart (4-week progression).
   - Export reports dialog for CSV telemetry and PDF summary export.

### Supporting Screens & Architecture
6. **Splash Screen (`splash_screen.dart`)**: Environmental green branding, system intro, and initial session check.
7. **Login Screen (`login_screen.dart`)**: Email/password authentication, validation, error handling, and test access.
8. **Registration Screen (`register_screen.dart`)**: Account creation with validation and full name metadata.
9. **Forgot Password Screen (`forgot_password_screen.dart`)**: Password reset request with status feedback.
10. **Profile Screen (`profile_screen.dart`)**: User profile, active unit details, cloud connectivity status, editable name, and logout.
11. **Notifications Screen (`notifications_screen.dart`)**: Real-time alerts for bin full warnings, machine status changes, and sorting retries with "Mark all read".
12. **Bottom Navigation (`main_navigation_screen.dart`)**: Persistent 5-tab navigation bar (`Home`, `Monitor`, `Waste`, `Bins`, `Profile`) preserving screen state with `IndexedStack`.

---

## 2. Technology Stack

- **Framework**: Flutter 3.x (Dart 3.x)
- **UI Architecture**: Material 3, Responsive layout, custom `AppTheme` and `AppColors`
- **Backend**: Supabase (Auth, PostgreSQL Database, Realtime WebSockets)
- **State Management**: Service & Repository pattern with in-memory fallback for testing
- **Charts**: `fl_chart`
- **Hardware Integration**: ESP32-S3 over HTTPS / Supabase Edge Functions

---

## 3. Getting Started & Running the Application

### Prerequisites
- Flutter SDK (>= 3.9.2)
- Dart SDK
- Android Studio / VS Code / Flutter CLI

### Installation
```bash
# Clone or navigate to the project directory
cd ecosort_ai

# Install dependencies
flutter pub get

# Verify codebase with Flutter analyzer
flutter analyze

# Run unit and widget test suite
flutter test

# Launch application on an emulator or connected device
flutter run
```

---

## 4. Supabase Backend Setup

1. Create a project at [supabase.com](https://supabase.com).
2. Open the **SQL Editor** in your Supabase dashboard.
3. Run the migration script located at:
   - `supabase/migrations/001_initial_schema.sql` (Creates tables, triggers, and Row Level Security policies).
   - `supabase/migrations/002_seed_data.sql` (Inserts initial demo machine ECO-001, bins, and records).
4. Configure your Supabase credentials in [lib/core/constants/app_constants.dart](file:///e:/projects/EcoSort_AI/lib/core/constants/app_constants.dart):
   ```dart
   static const String supabaseUrl = 'https://YOUR_PROJECT_ID.supabase.co';
   static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
   ```
   *(Note: The application functions in demonstration mode with mock repositories if these credentials are not yet configured).*

---

## 5. Hardware Integration Status

### Features Implemented & Ready for Hardware
- Ingestion data models for `Machine`, `WasteRecord`, `BinStatus`, `SensorLog`, and `SortingLog`.
- Secure ingestion endpoint payload specification (see `esp32/README.md`).
- Sample Arduino/C++ firmware sketch demonstrating sensor acquisition and HTTP dispatch (`esp32/ecosort_esp32_firmware_sample.ino`).
- Realtime table replication enabled for live UI updates.

### Features Waiting for Hardware Integration
- **Physical Bin-Level Distance Sensor**: The current physical hardware prototype does not include an ultrasonic/laser bin fill-level sensor. Bin fill percentages are clearly marked as demonstration preview data until hardware sensors are mounted.
- **Physical ESP32 Wi-Fi Dispatch**: Connecting physical sensor pins and streaming live telemetry to Supabase.
