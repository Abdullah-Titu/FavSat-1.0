# Parts list

## Satellite

| Part | Qty | Purpose |
|---|---|---|
| STM32 Blue Pill (STM32F103C8T6) | 1 | Flight computer |
| SX1278 LoRa module (Ai-Thinker RA-02, 433 MHz) | 1 | Radio transmitter |
| BME680 breakout | 1 | Temperature, humidity, pressure, gas |
| VEML7700 breakout | 1 | Ambient light |
| 433 MHz antenna to fit the module | 1 | Radio |
| Regulated 3.3 V supply | 1 | Power for the radio and sensors |

The same code and pins also build for the STM32F411CEU6 Black Pill.

## Ground station

| Part | Qty | Purpose |
|---|---|---|
| Arduino Uno or Nano | 1 | Receiver controller |
| SX1278 LoRa module (Ai-Thinker RA-02, 433 MHz) | 1 | Radio receiver |
| 433 MHz antenna to fit the module | 1 | Radio |
| 5 V to 3.3 V logic level shifter | 1 | Protects the LoRa module's inputs |
| USB cable | 1 | Power and data to the PC |

## Tools

| Item | Purpose |
|---|---|
| ST-Link V2 | Uploading to the STM32 |
| Arduino IDE | Building both firmwares |
| Processing 4 | Running the dashboard |
| Breadboard or perfboard, jumper wires | Assembly |
