# EcoSort AI — Quality Assurance & Test Execution Report

**Execution Date**: 2026-12-01  
**Target Branch**: `main`

---

## 1. Executive Summary & Metrics

| Check / Suite | Command | Total | Passed | Failed | Skipped | Status |
|---|---|---|---|---|---|---|
| Static Analysis | `flutter analyze` | — | — | 0 | — | **PASS** (No issues found) |
| Unit & Widget Tests | `flutter test test/unit/ test/widget/ test/widget_test.dart` | 73 | 73 | 0 | 0 | **PASS** |
| Integration Tests | `flutter test test/integration/` | 9 | 8 | 0 | 1 | **PASS** (1 guarded live-DB test skipped) |
| **Combined Total** | — | **82** | **81** | **0** | **1** | **PASS** |

---

## 2. Bugs Discovered & Fixes Applied During Testing

1. **Unmodifiable List Crash in Bin Emptying (`BinService` & `BinManagementScreen`)**
   - **Discovery**: `BinManagementScreen` widget test (`bin_management_test.dart`) threw `UnsupportedError: Cannot modify an unmodifiable list` when tapping **Confirm Empty**.
   - **Root Cause**: `BinService.fetchAll()` returned `List.unmodifiable(...)`, and `_BinManagementScreenState` mutated `_bins[index] = updated` in place.
   - **Fix Applied**: Updated `BinService.fetchAllWithStatus()` and `_BinManagementScreenState._loadBins()` to copy into a fresh modifiable `List<BinStatus>.from(...)`, and wrapped the empty action in `try/catch` with error SnackBar feedback.

2. **Modal Layout Overflows in `LiveMonitoringScreen`**
   - **Discovery**: `monitoring_screen_test.dart` caught two `RenderFlex` layout overflows inside `_showSensorDetailsDialog`: horizontal overflow (`47px` / `25px`) in `_buildSensorTile`, and vertical overflow (`32px`) inside the bottom sheet `Column`.
   - **Fix Applied**: Enabled `isScrollControlled: true`, wrapped the modal in `SingleChildScrollView`, and added `Expanded` / `Flexible` constraints to `_buildSensorTile`.

3. **Machine Stream Initial Emission Timeout**
   - **Discovery**: `machine_service_test.dart` timed out waiting 30 seconds for `Stream.periodic` in `MachineService.subscribeToChanges`.
   - **Fix Applied**: Changed fallback stream to emit the initial `MockData.machine` snapshot immediately before periodic 30s heartbeat emissions.

4. **Missing Offline / Stale Write Protection**
   - **Discovery**: Offline state needed explicit write locks and clear visual indicators.
   - **Fix Applied**: Added `CachedDataResult`, `AppMessageBanner` (with `Semantics` labels and non-color icons), and disabled `"Mark as Emptied"` when `_isStale` is true in `BinManagementScreen`.

---

## 3. Known Limitations & Remaining Risks

- **Skipped Live Supabase Test (`1` skipped)**: `live Supabase project smoke check` in `test/integration/supabase_integration_test.dart` is intentionally skipped unless `--dart-define=RUN_LIVE_SUPABASE_TESTS=true` is passed against a dedicated test/dev Supabase project, protecting production data.
- **Physical Hardware Verification Pending**: The 15-case ESP32 test plan (`docs/ESP32_HARDWARE_TEST_PLAN.md`) still requires physical bench testing with the ESP32-S3, inductive proximity, capacitive moisture, TCS3200 RGB sensors, motor driver, and servos.
- **Bin Fill-Level Sensors Absent on Current Prototype**: Ultrasonic/laser bin fill sensors are not yet physically mounted; bin fill levels remain clearly labeled as demonstration preview data.
- **Groq & Supabase Key Security**: `GROQ_API_KEY` is stored solely as a Supabase Edge Function secret (`ecosort-ai-assistant`) and is never included in the Flutter client binary; only the public Supabase URL and publishable key remain in `lib/core/constants/app_constants.dart`.
