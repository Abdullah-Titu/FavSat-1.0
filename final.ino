#include <SPI.h>
#include <LoRa.h>


#define LORA_SS    10
#define LORA_RST   9
#define LORA_DIO0  2
#define LORA_BAND  433E6

void setup() {
  Serial.begin(9600);

  LoRa.setPins(LORA_SS, LORA_RST, LORA_DIO0);

  Serial.println("LoRa Receiver Starting...");

  if (!LoRa.begin(LORA_BAND)) {
    Serial.println("LoRa Init Failed!");
    while (1);
  }

  Serial.println("LoRa Receiver Ready");
}

void loop() {
  int packetSize = LoRa.parsePacket();

  if (packetSize) {
    String incoming = "";

    while (LoRa.available()) {
      incoming += (char)LoRa.read();
    }

    Serial.print("RSSI: ");
    Serial.print(LoRa.packetRssi());

    Serial.print(" | Data: ");
    Serial.println(incoming);
  }
}