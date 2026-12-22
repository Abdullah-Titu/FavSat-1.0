# FavSat 1.0

The first version of FavSat, a DIY CubeSat-inspired telemetry platform by DelX_Corp. An STM32 "satellite" reads its environment and sends the data over a 433 MHz LoRa link to an Arduino ground station, which feeds a live dashboard on a PC.

FavSat 1.0 is an educational ground prototype. It has not been flown in space and is not flight-qualified.

| Satellite | Ground station |
|---|---|
| ![FavSat 1.0 satellite: a black cube frame with four metal tubes, on a blue stand](docs/satellite.jpg) | ![Ground station: Arduino Uno with a LoRa board on top, two battery cells, a switch and an antenna](docs/ground-station.jpg) |

The satellite in the photo also carries a GPS antenna. The code in this repository does not read GPS.

![FavSat 1.0 dashboard running on simulated data](docs/dashboard-simulated.png)

*The dashboard running in its built-in simulation mode.*

## How it works

```mermaid
flowchart LR
  A[BME680<br>temp, humidity, pressure, gas] -- I2C --> C[STM32<br>satellite]
  B[VEML7700<br>light] -- I2C --> C
  C -- SPI --> D[SX1278]
  D -. LoRa 433 MHz .-> E[SX1278]
  E -- SPI --> F[Arduino Uno / Nano<br>ground station]
  F -- USB serial 9600 --> G[Processing dashboard<br>+ CSV log]
```

## Repository

| Path | What it is |
|---|---|
| `firmware/favsat_satellite/` | Satellite code (STM32) |
| `firmware/favsat_ground_station/` | Ground station code (Arduino Uno / Nano) |
| `ground_software/favsat_dashboard/` | PC dashboard (Processing 4) |
| [`docs/PARTS.md`](docs/PARTS.md) | Parts list |
| [`docs/PINOUT.md`](docs/PINOUT.md) | Wiring for both boards |
| [`CHANGELOG.md`](CHANGELOG.md) | What changed from the original code |

## Setup

### 1. Wire it

Follow [docs/PINOUT.md](docs/PINOUT.md). **Fit an antenna to both LoRa modules before powering them**, because transmitting without one can damage the module.

### 2. Satellite

1. In the Arduino IDE, add this Boards Manager URL and install **STM32 MCU based boards**:
   `https://github.com/stm32duino/BoardManagerFiles/raw/main/package_stmicroelectronics_index.json`
2. From the Library Manager, install **LoRa** (Sandeep Mistry) and **Adafruit BME680 Library** with its dependencies.
3. Open `firmware/favsat_satellite/favsat_satellite.ino`, select your board, and upload with an ST-Link.

The onboard LED changes state with every packet. A steady half-second blink that never stops means the LoRa module was not found.

### 3. Ground station

Open `firmware/favsat_ground_station/favsat_ground_station.ino`, select Arduino Uno or Nano, and upload. The Serial Monitor at 9600 baud should show:

```
RSSI: -52 | SNR: 9.5 | Data: TEMP:27.4,HUM:61.0,PRESS:1008.2,ALT:6.7,LUX:310.5,GAS:84.2,GIDX:59
```

### 4. Dashboard

1. Close the Serial Monitor, since only one program can use the port.
2. Open `ground_software/favsat_dashboard/favsat_dashboard.pde` in [Processing 4](https://processing.org/download) and press Run.
3. If it picks the wrong port, set `PORT_NAME` at the top of the sketch, for example `"COM9"`.

Press **D** for simulated data if you have no hardware. Received packets are saved to `logs/` as CSV; simulated ones are not.

## Packet format

One text packet per second. A failed reading is sent as `NA`.

| Key | Meaning | Unit |
|---|---|---|
| `TEMP` | Temperature | °C |
| `HUM` | Relative humidity | % |
| `PRESS` | Air pressure | hPa |
| `ALT` | Altitude estimated from pressure | m |
| `LUX` | Ambient light | lux |
| `GAS` | BME680 gas resistance | kOhm |
| `GIDX` | Relative gas index, 0 to 500, higher = more gas | none |

The dashboard also has panels for attitude, compass, GPS, power, UV and CO. FavSat 1.0 does not send those, so they show `--` or `NO DATA`. They fill in if a satellite sends the tagged format described at the top of the sketch.

## Known limits

- **`GIDX` is not an official AQI.** It is a simple ratio based on gas resistance and is only useful for spotting changes.
- **Altitude drifts with the weather.** It assumes a sea-level pressure of 1009 hPa (Dhaka). Update `SEA_LEVEL_HPA` for your place and day.
- **Light readings top out near 4,400 lux**, which is below full daylight. The satellite sketch lists the settings for outdoor use.
- **The radio link has no encryption or sender ID.**
- Check your country's rules for 433 MHz transmitters before going on air.

## Credits

World map: "Equirectangular projection SW" by Strebe, [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Equirectangular_projection_SW.jpg), CC BY-SA 3.0.

## License

[MIT](LICENSE). You may use, change and share this project as long as you keep the copyright notice. The world map image is not covered by MIT and keeps its own license, listed above.
