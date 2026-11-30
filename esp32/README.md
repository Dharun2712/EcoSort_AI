# EcoSort AI — ESP32 Hardware Integration & Ingestion Guide

## 1. Hardware Architecture Overview

EcoSort AI uses an **ESP32-S3** microcontroller to coordinate:
- **Conveyor Belt Mechanism**: DC motor driven via an L298N / TB6612FNG motor driver.
- **Inductive Proximity Sensor (LJ12A3-4-Z/BX)**: Detects ferrous / non-ferrous metals (digital input via optocoupler / voltage divider).
- **Capacitive Soil Moisture Sensor v1.2**: Distinguishes wet organic waste from dry materials (analog input).
- **TCS3200 / TCS34725 RGB Colour Sensor**: Analyzes surface color and reflectance to distinguish plastic and paper.
- **Waste Segregation Diverter**: 4-channel servo diverter directing items to bins:
  - Bin 1: Metal
  - Bin 2: Plastic
  - Bin 3: Paper
  - Bin 4: Organic
- **16x2 I2C LCD Display**: Real-time on-device status for local users.

> [!IMPORTANT]
> **Bin Fill Level Clarification**: The current prototype hardware does not include ultrasonic / optical bin fill-level sensors. Fill levels displayed in the app are clearly labeled as sample demonstration data until hardware distance sensors are installed.

---

## 2. Recommended Pinout (ESP32-S3)

| Component | ESP32 Pin | Interface / Note |
|---|---|---|
| Inductive Proximity Sensor | GPIO 32 | Digital Input (Optocoupled / Voltage Divider) |
| Capacitive Moisture Sensor | GPIO 34 (ADC1_CH6) | Analog Input |
| TCS3200 S0, S1, S2, S3 | GPIO 14, 27, 26, 25 | Frequency Scaling & Color Filters |
| TCS3200 OUT | GPIO 33 | Pulse frequency input |
| Conveyor Belt Motor PWM | GPIO 18, 19 | Motor Driver IN1, IN2 |
| Servo Diverters (Channels 1-4) | GPIO 4, 16, 17, 23 | PWM Servo Signals |
| I2C LCD Display (SDA, SCL) | GPIO 21, 22 | I2C Bus (0x27 or 0x3F) |

---

## 3. Data Ingestion Architecture

```
ESP32 (Sensors & Classification)
       │
       ▼ (HTTPS POST with Bearer Token / API Secret)
Supabase Edge Function or REST Endpoint (`/rest/v1/sorting_logs` / `waste_records`)
       │
       ▼ (PostgreSQL Insert Trigger)
Supabase Database (PostgreSQL)
       │
       ▼ (Supabase Realtime WebSocket)
EcoSort AI Flutter Mobile Application
```

### Ingestion Payload Schema (JSON)

When an item is classified and segregated by the ESP32:

```json
{
  "machine_code": "ECO-001",
  "waste_category": "plastic",
  "quantity": 1,
  "classification_status": "success",
  "item_description": "PET Water Bottle",
  "sensor_telemetry": {
    "inductive_proximity": false,
    "moisture_adc": 820,
    "rgb_values": { "r": 42, "g": 110, "b": 198 }
  },
  "detected_at": "2026-11-30T10:42:15Z"
}
```

---

## 4. Security Requirements

1. **No Hardcoded Service Role Key**: Never flash the Supabase service-role key to the ESP32 firmware.
2. **Device Authentication**: Use a machine-specific secret token passed in the `Authorization: Bearer <MACHINE_API_KEY>` header.
3. **Ingestion Validation**: Route ESP32 requests through a Supabase Edge Function (`/functions/v1/ingest-waste-record`) that validates the machine key and payload schema before inserting into PostgreSQL.
