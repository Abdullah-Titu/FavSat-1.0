# Pinout

These tables match the pin definitions in the code.

## Satellite (STM32)

### LoRa SX1278 (RA-02), SPI

| SX1278 | STM32 | Signal |
|---|---|---|
| SCK | PA5 | SPI clock |
| MISO | PA6 | Data to the STM32 |
| MOSI | PA7 | Data to the radio |
| NSS | PA4 | Chip select |
| RST | PB1 | Reset |
| DIO0 | PB0 | Interrupt |
| 3.3V | 3.3V | **Never 5 V** |
| GND | GND | |

### Sensors, shared I2C bus

| Sensor pin | STM32 |
|---|---|
| SCL (both sensors) | PB6 |
| SDA (both sensors) | PB7 |
| VCC | 3.3V |
| GND | GND |

| Sensor | I2C address | Note |
|---|---|---|
| BME680 | `0x76` | SDO to GND. If your board uses `0x77`, change `BME680_ADDR` |
| VEML7700 | `0x10` | Fixed |

The bus needs pull-up resistors on SDA and SCL. Most breakout boards include them; if yours don't, add 4.7 kOhm from each line to 3.3 V.

### ST-Link

| ST-Link | STM32 |
|---|---|
| SWDIO | SWDIO (PA13) |
| SWCLK | SWCLK (PA14) |
| 3.3V | 3.3V |
| GND | GND |

## Ground station (Arduino Uno / Nano)

| SX1278 | Arduino | Level shifter |
|---|---|---|
| SCK | D13 | Yes |
| MISO | D12 | No |
| MOSI | D11 | Yes |
| NSS | D10 | Yes |
| RST | D9 | Yes |
| DIO0 | D2 | No |
| 3.3V | 3.3V | **Never 5 V** |
| GND | GND | |

The Uno and Nano drive their pins at 5 V, but the SX1278 is a 3.3 V part, so the four lines going into the radio need level shifting. If the module resets while the radio is active, power it from a separate 3.3 V regulator with a shared ground, because the 3.3 V pin on some boards supplies little current.
