/*
 * FavSat 1.0 - satellite firmware
 * Copyright (c) 2026 Abdullah Titu (DelX_Corp)
 * SPDX-License-Identifier: MIT
 *
 * Reads a BME680 and a VEML7700 over I2C and transmits one text packet
 * per second over LoRa (SX1278, 433 MHz).
 *
 * Packet:  TEMP:27.4,HUM:61.0,PRESS:1008.2,ALT:6.7,LUX:310.5,GAS:84.2,GIDX:59
 * A value that could not be read is sent as NA, never as 0.
 *
 * Board: STM32 with the STM32duino core. Wiring: docs/PINOUT.md
 */

#include <Wire.h>
#include <SPI.h>
#include <LoRa.h>
#include <Adafruit_BME680.h>

// ---------------- Pins ----------------
#define I2C_SDA     PB7
#define I2C_SCL     PB6

#define LORA_MOSI   PA7
#define LORA_MISO   PA6
#define LORA_SCK    PA5
#define LORA_SS     PA4
#define LORA_RST    PB1
#define LORA_DIO0   PB0

// ---------------- Settings ----------------
#define LORA_BAND         433E6     // must match the ground station
#define SEND_INTERVAL_MS  1000UL
#define SEA_LEVEL_HPA     1009.0f   // Dhaka; set to the day's local value for a useful altitude

#define BME680_ADDR       0x76      // SDO to GND. Use 0x77 if SDO is high
#define VEML7700_ADDR     0x10

// VEML7700: gain x1, 100 ms. Reads up to about 4,400 lux, so it saturates in daylight.
// For outdoor use: VEML_CONFIG 0x1300 (gain x1/8, 25 ms) and VEML_LUX_PER_COUNT 2.1504f
#define VEML_CONFIG         0x0000
#define VEML_LUX_PER_COUNT  0.0672f

SPIClass loraSPI(LORA_MOSI, LORA_MISO, LORA_SCK);
Adafruit_BME680 bme;
bool bmeOk = false;

// ---------------- VEML7700 ----------------

bool initVEML()
{
  Wire.beginTransmission(VEML7700_ADDR);
  Wire.write(0x00);                       // ALS_CONF register
  Wire.write(VEML_CONFIG & 0xFF);         // low byte first
  Wire.write((VEML_CONFIG >> 8) & 0xFF);
  return Wire.endTransmission() == 0;
}

bool readLux(float &lux)
{
  Wire.beginTransmission(VEML7700_ADDR);
  Wire.write(0x04);                       // ALS data register
  if (Wire.endTransmission(false) != 0) return false;

  if (Wire.requestFrom((uint8_t)VEML7700_ADDR, (uint8_t)2) < 2) return false;

  uint16_t counts = Wire.read();
  counts |= (uint16_t)Wire.read() << 8;

  lux = counts * VEML_LUX_PER_COUNT;
  return true;
}

// ---------------- BME680 ----------------

bool initBME()
{
  if (!bme.begin(BME680_ADDR)) return false;

  bme.setTemperatureOversampling(BME680_OS_8X);
  bme.setHumidityOversampling(BME680_OS_2X);
  bme.setPressureOversampling(BME680_OS_4X);
  bme.setIIRFilterSize(BME680_FILTER_SIZE_3);
  bme.setGasHeater(320, 150);             // 320 C for 150 ms
  return true;
}

// Relative air-quality indicator, 0 to 500, higher = more gas detected.
// This is NOT an official AQI: the BME680 does not measure PM2.5, ozone etc.
int gasIndex(float gasKohm)
{
  if (gasKohm <= 0) return 500;
  float index = 5000.0f / gasKohm;
  return (index > 500.0f) ? 500 : (int)index;
}

// ---------------- Telemetry ----------------

void sendField(const char *key, float value, bool valid, int decimals)
{
  LoRa.print(key);
  if (valid) LoRa.print(value, decimals);
  else       LoRa.print("NA");
}

void sendTelemetry()
{
  float lux = 0;
  bool luxOk = readLux(lux);
  bool envOk = bmeOk && bme.performReading();

  float gas = envOk ? bme.gas_resistance / 1000.0f : 0;
  float altitude = envOk
    ? 44330.0f * (1.0f - pow((bme.pressure / 100.0f) / SEA_LEVEL_HPA, 0.1903f))
    : 0;

  LoRa.beginPacket();
  sendField("TEMP:",   bme.temperature,         envOk, 1);
  sendField(",HUM:",   bme.humidity,            envOk, 1);
  sendField(",PRESS:", bme.pressure / 100.0f,   envOk, 1);
  sendField(",ALT:",   altitude,                envOk, 1);
  sendField(",LUX:",   lux,                     luxOk, 1);
  sendField(",GAS:",   gas,                     envOk, 1);
  sendField(",GIDX:",  gasIndex(gas),           envOk, 0);
  LoRa.endPacket();
}

// ---------------- Main ----------------

void setup()
{
  pinMode(LED_BUILTIN, OUTPUT);

  Wire.setSDA(I2C_SDA);
  Wire.setSCL(I2C_SCL);
  Wire.begin();
  delay(300);

  initVEML();
  delay(200);                             // let the first light reading finish
  bmeOk = initBME();

  LoRa.setSPI(loraSPI);
  LoRa.setPins(LORA_SS, LORA_RST, LORA_DIO0);

  // Without a radio there is no mission: blink the LED and keep retrying.
  while (!LoRa.begin(LORA_BAND)) {
    digitalWrite(LED_BUILTIN, !digitalRead(LED_BUILTIN));
    delay(500);
  }
  LoRa.enableCrc();                       // the receiver drops corrupted packets
}

void loop()
{
  static unsigned long lastSend = 0;

  if (millis() - lastSend >= SEND_INTERVAL_MS) {
    lastSend = millis();
    sendTelemetry();
    digitalWrite(LED_BUILTIN, !digitalRead(LED_BUILTIN));   // heartbeat
  }
}
