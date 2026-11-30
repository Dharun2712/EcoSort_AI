/**
 * EcoSort AI — ESP32-S3 Sample Firmware Sketch
 *
 * Demonstrates sensor acquisition logic, waste categorization state machine,
 * and authenticated telemetry dispatch to Supabase REST / Edge Function.
 */

#include <WiFi.h>
#include <HTTPClient.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <ArduinoJson.h>

// -----------------------------------------------------------------------------
// Network & Supabase Ingestion Configuration
// -----------------------------------------------------------------------------
const char* WIFI_SSID     = "YOUR_WIFI_SSID";
const char* WIFI_PASSWORD = "YOUR_WIFI_PASSWORD";

// Replace with your Supabase Ingestion endpoint (Edge Function or REST endpoint)
const char* INGESTION_URL = "https://your-project.supabase.co/rest/v1/waste_records";
const char* SUPABASE_ANON_KEY = "YOUR_SUPABASE_ANON_OR_DEVICE_KEY";
const char* MACHINE_CODE = "ECO-001";
const char* MACHINE_ID   = "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11";

// -----------------------------------------------------------------------------
// Pin Definitions
// -----------------------------------------------------------------------------
#define PIN_INDUCTIVE    32
#define PIN_MOISTURE     34
#define PIN_TCS_S0       14
#define PIN_TCS_S1       27
#define PIN_TCS_S2       26
#define PIN_TCS_S3       25
#define PIN_TCS_OUT      33

LiquidCrystal_I2C lcd(0x27, 16, 2);

void setup() {
  Serial.begin(115200);
  delay(1000);

  pinMode(PIN_INDUCTIVE, INPUT_PULLUP);
  pinMode(PIN_MOISTURE, INPUT);
  pinMode(PIN_TCS_S0, OUTPUT);
  pinMode(PIN_TCS_S1, OUTPUT);
  pinMode(PIN_TCS_S2, OUTPUT);
  pinMode(PIN_TCS_S3, OUTPUT);
  pinMode(PIN_TCS_OUT, INPUT);

  // Set TCS frequency scaling to 20%
  digitalWrite(PIN_TCS_S0, HIGH);
  digitalWrite(PIN_TCS_S1, LOW);

  lcd.init();
  lcd.backlight();
  lcd.setCursor(0, 0);
  lcd.print("EcoSort AI Unit");
  lcd.setCursor(0, 1);
  lcd.print("Connecting WiFi...");

  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }

  Serial.println("\nWiFi Connected!");
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("EcoSort Online");
  lcd.setCursor(0, 1);
  lcd.print("Unit: ECO-001");
}

String classifyWaste() {
  // 1. Check Inductive Proximity Sensor (Active LOW when metal detected)
  bool isMetal = (digitalRead(PIN_INDUCTIVE) == LOW);
  if (isMetal) {
    return "metal";
  }

  // 2. Read Capacitive Moisture Sensor
  int moistureVal = analogRead(PIN_MOISTURE);
  // Wet organic threshold (calibrated based on dry vs wet dielectric constant)
  if (moistureVal > 2400) {
    return "organic";
  }

  // 3. Read Colour / Reflectance Sensor
  // Read Red filter
  digitalWrite(PIN_TCS_S2, LOW);
  digitalWrite(PIN_TCS_S3, LOW);
  unsigned long redFreq = pulseIn(PIN_TCS_OUT, LOW, 20000);

  // Read Clear / Blue filter
  digitalWrite(PIN_TCS_S2, LOW);
  digitalWrite(PIN_TCS_S3, HIGH);
  unsigned long blueFreq = pulseIn(PIN_TCS_OUT, LOW, 20000);

  // Plastic items show higher specular reflectance / specific blue/red ratio
  if (blueFreq < redFreq) {
    return "plastic";
  }

  return "paper";
}

void dispatchTelemetry(String category, String description) {
  if (WiFi.status() != WL_CONNECTED) return;

  HTTPClient http;
  http.begin(INGESTION_URL);
  http.addHeader("Content-Type", "application/json");
  http.addHeader("apikey", SUPABASE_ANON_KEY);
  http.addHeader("Authorization", String("Bearer ") + SUPABASE_ANON_KEY);
  http.addHeader("Prefer", "return=representation");

  StaticJsonDocument<256> doc;
  doc["machine_id"] = MACHINE_ID;
  doc["waste_category"] = category;
  doc["quantity"] = 1;
  doc["classification_status"] = "success";
  doc["item_description"] = description;

  String requestBody;
  serializeJson(doc, requestBody);

  int httpCode = http.POST(requestBody);
  Serial.printf("[HTTP] POST code: %d\n", httpCode);

  http.end();
}

void loop() {
  // Main detection and segregation loop...
  delay(1000);
}
