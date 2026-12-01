# EcoSort AI — ESP32-S3 Hardware & IoT Test Plan

## 1. Pre-Test Pin & Wiring Verification
Before powering the ESP32-S3 board, verify physical wiring matches [esp32/ecosort_esp32_firmware_sample.ino](../esp32/ecosort_esp32_firmware_sample.ino):

| Component | Pin | Expected Electrical Signal |
|---|---|---|
| Inductive Proximity Sensor (`LJ12A3-4-Z/BX`) | `GPIO 32` | Digital `LOW` when ferrous/non-ferrous metal within ~4mm (via optocoupler / voltage divider to 3.3V) |
| Capacitive Soil Moisture Sensor v1.2 | `GPIO 34` (`ADC1_CH6`) | Analog 12-bit ADC `0–4095` (Dry ~800–1400; Wet organic > `MOISTURE_WET_THRESHOLD`) |
| TCS3200 Colour Sensor (`S0,S1,S2,S3,OUT`) | `GPIO 14, 27, 26, 25, 33` | 20% frequency scaling (`S0=HIGH, S1=LOW`); pulse width via `pulseIn` |
| Conveyor Belt Motor Driver (`IN1, IN2`) | `GPIO 18, 19` | PWM / Digital drive to L298N / TB6612FNG |
| 4-Channel Servo Diverters | `GPIO 4, 16, 17, 23` | 50Hz PWM (`500–2400 µs` pulse) |
| 16x2 I2C LCD Display (`SDA, SCL`) | `GPIO 21, 22` | I2C address `0x27` or `0x3F` at 100kHz |

> **Calibration Notice**: Thresholds (e.g., `MOISTURE_WET_THRESHOLD = 2400`, colour reflectance ratios) are configurable firmware constants and must be calibrated under actual ambient lighting and material samples prior to evaluation. Never hardcode uncalibrated lab values as universal constants.

> **Groq Independence**: The physical sorting loop on the ESP32 **must operate 100% independently of the Groq API**. Groq is strictly an application-layer assistant and must never sit in the real-time sensor-to-servo control path.

---

## 2. Hardware & Firmware Test Cases

| ID | Test Scenario | Procedure | Expected Result | Status |
|---|---|---|---|---|
| **HW-01** | ESP32 Boot & LCD Init | Power ESP32-S3 via USB / regulated 5V supply. | Serial logs `115200` baud clean boot; I2C LCD displays `EcoSort AI Unit`. | Pending Hardware |
| **HW-02** | Wi-Fi Connection | Boot with valid campus/hotspot SSID & password. | Connects within 10s; LCD updates to `EcoSort Online / Unit: ECO-001`. | Pending Hardware |
| **HW-03** | Sensor Initialization | Run startup self-test routine on GPIO 32, 34, 33. | ADC reads non-zero baseline; TCS3200 returns finite pulse periods (`> 0`). | Pending Hardware |
| **HW-04** | Inductive Sensor Reading | Place aluminium can & steel bolt 3mm from sensor face. | `GPIO 32` pulls `LOW`; firmware classifies `metal` and activates Bin #1 servo. | Pending Hardware |
| **HW-05** | Capacitive Moisture Reading | Place wet fruit peel / damp paper towel on moisture probe. | ADC reading rises above calibrated threshold (`> 2400`); classifies `organic`. | Pending Hardware |
| **HW-06** | RGB Colour Sensor Reading | Place blue PET bottle & white dry paper under white LEDs. | Distinct red/blue pulse frequency ratio separates `plastic` from `paper`. | Pending Hardware |
| **HW-07** | Missing / Disconnected Sensor | Unplug TCS3200 `OUT` (`GPIO 33`) or moisture `ADC` wire. | `pulseIn` returns `0` (timeout) or ADC floats to `0/4095`; validation flags sensor fault and **aborts classification**. | Pending Hardware |
| **HW-08** | Invalid Sensor Output | Inject out-of-range test payload (`inductive=99`, `moisture=-5`, `rgb=[300]`). | `SensorValidationService` rejects payload (`422`), logs fault in `sensor_logs`, no false waste record inserted. | Verified in Unit Tests |
| **HW-09** | Conveyor Motor Failure | Disconnect motor power rail while logic board remains powered. | Belt stall/timeout alert logged; system halts feeding without servo collision. | Pending Hardware |
| **HW-10** | Servo Diverter Failure | Disconnect servo signal/power on Channel 2. | Jam/retry timeout triggers; sorting log records `failed` (e.g., `Jam Retry`) and notifies app. | Pending Hardware |
| **HW-11** | Network Disconnection | Turn off Wi-Fi router during sorting cycle. | Sorting continues locally on ESP32 + LCD; telemetry buffers locally without crashing. | Pending Hardware |
| **HW-12** | Supabase Ingestion Failure | Point `INGESTION_URL` to unreachable host or invalid key (`401/503`). | HTTP error logged; ESP32 applies bounded exponential backoff instead of tight retry loop. | Pending Hardware |
| **HW-13** | Duplicate Telemetry | Resend identical record payload (`idempotency_key` / `id`). | Backend returns `409 Conflict` / ignores duplicate; waste counts do not double-count. | Verified in Unit/Integration Tests |
| **HW-14** | Reconnection & Heartbeat | Restore Wi-Fi after >5 minute outage. | Mobile app marks `ECO-001` back to `Online` and notifies operator of reconnection. | Verified in Integration Tests |
| **HW-15** | Device Restart Recovery | Press `EN/RST` on ESP32 mid-operation. | Servos return to neutral `90°` home angle on boot; Wi-Fi & Supabase sync resume cleanly. | Pending Hardware |
