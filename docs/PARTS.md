# Parts list

## Satellite

| Part | Qty | Purpose |
|---|---|---|
| STM32 Black Pill (STM32F411CEU6) | 1 | Flight computer |
| SX1278 LoRa module (Ai-Thinker RA-02, 433 MHz) | 1 | Radio transmitter |
| BME680 breakout | 1 | Temperature, humidity, pressure, gas |
| VEML7700 breakout | 1 | Ambient light |
| 433 MHz antenna to fit the module | 1 | Radio |
| Regulated 3.3 V supply | 1 | Power for the radio and sensors |

The same code and pins also build for the STM32F103C8T6 Blue Pill.

## Ground station

| Part | Qty | Purpose |
|---|---|---|
| Arduino Uno (a Nano also works) | 1 | Receiver controller |
| SX1278 LoRa module (Ai-Thinker RA-02, 433 MHz) | 1 | Radio receiver |
| 433 MHz SMA antenna with a U.FL to SMA cable | 1 | Radio |
| 5 V to 3.3 V logic level shifter | 1 | Recommended: protects the LoRa module's inputs |
| Perfboard | 1 | Holds the LoRa module above the Uno |
| 18650 Li-ion cell and 2-cell holder | 2 cells, 1 holder | Portable power |
| Rocker switch | 1 | Power switch |
| Electrolytic capacitor | 1 | Smooths the supply |
| LED and resistor | 1 each | Indicator |
| USB cable | 1 | Data to the PC |

## Tools

| Item | Purpose |
|---|---|
| ST-Link V2 | Uploading to the STM32 |
| Arduino IDE | Building both firmwares |
| Processing 4 | Running the dashboard |
| Breadboard or perfboard, jumper wires | Assembly |
