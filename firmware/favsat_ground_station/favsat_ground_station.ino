/*
 * FavSat 1.0 - ground station (base) firmware
 * Copyright (c) 2026 Abdullah Titu (DelX_Corp)
 * SPDX-License-Identifier: MIT
 *
 * Receives LoRa packets (SX1278, 433 MHz) and prints one line per packet:
 *   RSSI: -52 | SNR: 9.5 | Data: TEMP:27.4,HUM:61.0,...
 *
 * Board: Arduino Uno or Nano. Wiring: docs/PINOUT.md
 */

#include <SPI.h>
#include <LoRa.h>

#define LORA_SS      10
#define LORA_RST     9
#define LORA_DIO0    2
#define LORA_BAND    433E6    // must match the satellite
#define SERIAL_BAUD  9600     // must match the dashboard

void setup()
{
  Serial.begin(SERIAL_BAUD);
  Serial.println(F("FavSat 1.0 ground station starting..."));

  LoRa.setPins(LORA_SS, LORA_RST, LORA_DIO0);

  while (!LoRa.begin(LORA_BAND)) {
    Serial.println(F("LoRa init failed, check wiring. Retrying..."));
    delay(2000);
  }
  LoRa.enableCrc();

  Serial.println(F("LoRa receiver ready"));
}

void loop()
{
  static char packet[256];    // a LoRa packet is at most 255 bytes

  if (LoRa.parsePacket() == 0) return;

  int length = 0;
  while (LoRa.available()) {
    char c = (char)LoRa.read();
    // Keep printable text only, so noise from other senders can't break a line.
    if (c >= 32 && c < 127 && length < 255) packet[length++] = c;
  }
  packet[length] = '\0';

  Serial.print(F("RSSI: "));
  Serial.print(LoRa.packetRssi());
  Serial.print(F(" | SNR: "));
  Serial.print(LoRa.packetSnr(), 1);
  Serial.print(F(" | Data: "));
  Serial.println(packet);
}
