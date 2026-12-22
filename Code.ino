//Developed by DelX_Corp
//All Right Reserved

#include <Wire.h>
#include <SPI.h>
#include <LoRa.h>
#include <Adafruit_BME680.h>

SPIClass SPI_1(PA7, PA6, PA5);

// LoRa
#define LORA_SS    PA4
#define LORA_RST   PB1
#define LORA_DIO0  PB0

// VEML7700
#define VEML_ADDR  0x10

Adafruit_BME680 bme;
bool bme_ok = false;

// ================= VEML7700 =================

void initVEML()
{
  Wire.beginTransmission(VEML_ADDR);
  Wire.write(0x00);     // ALS_CONF
  Wire.write(0x00);     // LSB
  Wire.write(0x00);     // MSB
  Wire.endTransmission();

  delay(200);
}

uint16_t readVEML()
{
  Wire.beginTransmission(VEML_ADDR);
  Wire.write(0x04);     // ALS register

  if (Wire.endTransmission(false) != 0)
    return 0;

  Wire.requestFrom(VEML_ADDR, (uint8_t)2);

  if (Wire.available() < 2)
    return 0;

  uint16_t value = Wire.read();
  value |= (Wire.read() << 8);

  return value;
}

// ================= AQI =================

int calcAQI(float gas_kohm)
{
  int aqi = (int)((100.0 / gas_kohm) * 50.0);

  if (aqi < 0) aqi = 0;
  if (aqi > 500) aqi = 500;

  return aqi;
}

// ================= SETUP =================

void setup()
{
  Wire.setSDA(PB7);
  Wire.setSCL(PB6);
  Wire.begin();

  delay(300);

  initVEML();

  bme_ok = bme.begin(0x76);

  if (bme_ok)
  {
    bme.setTemperatureOversampling(BME680_OS_8X);
    bme.setHumidityOversampling(BME680_OS_2X);
    bme.setPressureOversampling(BME680_OS_4X);
    bme.setIIRFilterSize(BME680_FILTER_SIZE_3);
    bme.setGasHeater(320, 150);
  }

  pinMode(LORA_SS, OUTPUT);
  digitalWrite(LORA_SS, HIGH);

  SPI_1.begin();

  LoRa.setSPI(SPI_1);
  LoRa.setPins(LORA_SS, LORA_RST, LORA_DIO0);

  if (!LoRa.begin(433E6))
  {
    while (1);
  }
}

// ================= LOOP =================

void loop()
{
  uint16_t als = readVEML();

  // Lux conversion
  float lux = als * 0.0576;

  float temp = 0;
  float hum  = 0;
  float pres = 0;
  float alt  = 0;
  float gas  = 0;
  int aqi    = 0;

  if (bme_ok && bme.performReading())
  {
    temp = bme.temperature;
    hum  = bme.humidity;
    pres = bme.pressure / 100.0;
    alt  = bme.readAltitude(1009.0); // Dhaka calibration
    gas  = bme.gas_resistance / 1000.0;

    aqi = calcAQI(gas);
  }

  LoRa.beginPacket();

  LoRa.print("TEMP:");
  LoRa.print(temp, 1);

  LoRa.print(",HUM:");
  LoRa.print(hum, 1);

  LoRa.print(",PRESS:");
  LoRa.print(pres, 1);

  LoRa.print(",ALT:");
  LoRa.print(alt, 1);

  LoRa.print(",LUX:");
  LoRa.print(lux, 1);

  LoRa.print(",G");
  LoRa.print(gas, 1);

  LoRa.print(",AQI:");
  LoRa.print(aqi);

  LoRa.endPacket();

  delay(1000);
}