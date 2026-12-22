# Changelog

Released under the MIT license, with photos of the original hardware.

The first commit holds the original sketches. This lists what changed after that.

## File names

| Original | Now |
|---|---|
| `Code.ino` | `firmware/favsat_satellite/favsat_satellite.ino` |
| `final.ino` | `firmware/favsat_ground_station/favsat_ground_station.ino` |
| `Del_Sim.pde` | `ground_software/favsat_dashboard/favsat_dashboard.pde` |

## Satellite

- Failed sensor readings are sent as `NA`. They used to go out as `0`, which looks like real data.
- Fixed the gas field, which was missing its colon (`G84.2`, now `GAS:84.2`).
- Renamed `AQI` to `GIDX`, because the value is a relative index and not a real AQI. The formula is unchanged.
- Lux factor changed from 0.0576 to 0.0672, following Vishay's corrected VEML7700 datasheet. Readings are about 17% higher than before.
- If the LoRa module is not found, the board blinks its LED and retries. It used to stop until reset.
- Packets carry a CRC, so corrupted ones are dropped. They go out every second, without sensor time added on top.

## Ground station

- Prints SNR as well as RSSI.
- Uses a fixed buffer instead of a growing `String`, which is safer on the Uno's 2 KB of RAM.
- Removes unprintable characters and retries if the radio is not found.

## Dashboard

- Reads the packets this satellite sends. The original expected a different format (`<BME,...>`), so it could not show them. That format still works.
- The serial connection is switched on; it was commented out.
- The carbon monoxide value was labelled "Radiation Level (mSV)" and its alarm said "High Humidity". Both now say CO.
- Sensors that send nothing show `--` instead of `0`.
- Added a link panel with RSSI, SNR, packet count and a lost-signal warning.
- The CSV log gets one row per received packet, with empty cells for missing data.
- Added a simulation mode (press **D**).
- The background is drawn in code. To use your own image, save it as `data/background.jpg`.
