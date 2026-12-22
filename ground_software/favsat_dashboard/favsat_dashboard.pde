/*
 * FavSat 1.0 - ground dashboard (Processing 4, Java mode)
 * Copyright (c) 2026 Abdullah Titu (DelX_Corp)
 * SPDX-License-Identifier: MIT
 *
 * Reads the ground station over USB serial, shows live telemetry and
 * writes every received packet to a CSV file in the sketch folder.
 *
 * Keys:  D = simulated data on/off (never written to the CSV)
 *
 * Accepts two packet formats:
 *   FavSat 1.0:  TEMP:27.4,HUM:61.0,PRESS:1008.2,ALT:6.7,LUX:310.5,GAS:84.2,GIDX:59
 *   Tagged:      <MPU,pitch,roll,yaw,mx,my,mz><BME,t,p,h><GPS,lat,lon,alt,spd,crs>
 *                <UV,i><INA,mA,V><VEML,lux><MQ7,ppm>
 */

import processing.serial.*;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

// ---------------- Settings ----------------
String PORT_NAME = "";              // e.g. "COM9". Empty = use the last port found
final int BAUD_RATE = 9600;         // must match the ground station
final int LINK_TIMEOUT_MS = 5000;
final float CO_LIMIT_PPM = 10;

// ---------------- Telemetry (NaN = no data) ----------------
float pitch, roll, yaw, magX, magY, magZ;
float temperature, pressure, humidity, baroAlt, gasKohm, gasIndex;
float co, uvIndex, lightLux, current_mA, voltage_V;
float latitude, longitude, gpsAlt, speed, course;
float rssi, snr;

Serial port;
String portStatus = "";
String feed = "";
String pendingLine = null;          // newest line from the serial thread
int lastPacketMs = -1;
int packetCount = 0;

boolean simulate = false;
int lastSimMs = 0;

PFont font;
PImage bgImage, worldMap;
PrintWriter logFile;

void setup() {
  size(1200, 700, P3D);
  font = createFont("Consolas", 20);
  textFont(font);

  File bg = new File(dataPath("background.jpg"));   // optional, your own image
  if (bg.exists()) bgImage = loadImage("background.jpg");
  worldMap = loadImage("world_map_2d.jpg");

  clearTelemetry();
  openPort();
}

void openPort() {
  String[] ports = Serial.list();
  println("Serial ports found:");
  printArray(ports);

  String name = PORT_NAME;
  if (name.length() == 0 && ports.length > 0) name = ports[ports.length - 1];
  if (name.length() == 0) {
    portStatus = "No serial port";
    return;
  }
  try {
    port = new Serial(this, name, BAUD_RATE);
    port.bufferUntil('\n');
    portStatus = name;
  } catch (Exception e) {
    portStatus = "Can't open " + name;
    println(portStatus + ": " + e.getMessage());
  }
}

void clearTelemetry() {
  pitch = roll = yaw = magX = magY = magZ = Float.NaN;
  temperature = pressure = humidity = baroAlt = gasKohm = gasIndex = Float.NaN;
  co = uvIndex = lightLux = current_mA = voltage_V = Float.NaN;
  latitude = longitude = gpsAlt = speed = course = Float.NaN;
  rssi = snr = Float.NaN;
  lastPacketMs = -1;
  packetCount = 0;
  feed = "";
}

// ---------------- Main loop ----------------

void draw() {
  receive();

  hint(DISABLE_DEPTH_TEST);
  camera();
  drawBackground();

  fill(0, 255, 255);
  textSize(28);
  textAlign(CENTER, BASELINE);
  text("FavSat 1.0 Telemetry", width / 2, 40);

  drawEnvironment();
  drawPower();
  drawGPS();
  drawWorldMap();
  drawAttitude();
  drawCompass();
  drawStatus();
  drawFeed();
}

void receive() {
  if (simulate) {
    if (millis() - lastSimMs >= 1000) {
      lastSimMs = millis();
      handleLine(simulatedLine());
    }
    return;
  }
  String line;
  synchronized (this) {
    line = pendingLine;
    pendingLine = null;
  }
  if (line != null && handleLine(line)) logPacket();
}

void serialEvent(Serial p) {
  String line = p.readStringUntil('\n');
  if (line == null) return;
  synchronized (this) {
    pendingLine = line.trim();
  }
}

void keyPressed() {
  if (key == 'd' || key == 'D') {
    simulate = !simulate;
    clearTelemetry();
  }
}

// ---------------- Parsing ----------------

// Returns true when the line held telemetry.
boolean handleLine(String line) {
  feed = line;
  String payload = line;

  int start = line.indexOf("Data: ");
  if (start >= 0) {
    for (String part : split(line.substring(0, start), '|')) {
      part = part.trim();
      if (part.startsWith("RSSI:")) rssi = float(part.substring(5).trim());
      if (part.startsWith("SNR:"))  snr  = float(part.substring(4).trim());
    }
    payload = line.substring(start + 6);
  }

  boolean ok = payload.startsWith("<") ? parseTagged(payload) : parseKeyValue(payload);
  if (ok) {
    lastPacketMs = millis();
    packetCount++;
  }
  return ok;
}

boolean parseKeyValue(String data) {
  boolean found = false;
  for (String field : split(data, ',')) {
    int colon = field.indexOf(':');
    if (colon < 0) continue;
    String k = field.substring(0, colon).trim();
    float v = float(field.substring(colon + 1).trim());   // "NA" becomes NaN

    if      (k.equals("TEMP"))  temperature = v;
    else if (k.equals("HUM"))   humidity = v;
    else if (k.equals("PRESS")) pressure = v;
    else if (k.equals("ALT"))   baroAlt = v;
    else if (k.equals("LUX"))   lightLux = v;
    else if (k.equals("GAS"))   gasKohm = v;
    else if (k.equals("GIDX"))  gasIndex = v;
    else continue;
    found = true;
  }
  return found;
}

boolean parseTagged(String data) {
  boolean found = false;
  for (String block : splitTokens(data, "<>")) {
    String[] f = split(block, ',');
    String tag = f[0].trim();
    float[] v = new float[f.length];
    for (int i = 1; i < f.length; i++) v[i] = float(f[i].trim());

    if (tag.equals("MPU") && f.length >= 7) {
      pitch = v[1]; roll = v[2]; yaw = v[3];
      magX = v[4];  magY = v[5]; magZ = v[6];
    } else if (tag.equals("BME") && f.length >= 4) {
      temperature = v[1]; pressure = v[2]; humidity = v[3];
    } else if (tag.equals("GPS") && f.length >= 6) {
      latitude = v[1]; longitude = v[2]; gpsAlt = v[3]; speed = v[4]; course = v[5];
    } else if (tag.equals("INA") && f.length >= 3) {
      current_mA = v[1]; voltage_V = v[2];
    } else if (tag.equals("UV") && f.length >= 2) {
      uvIndex = v[1];
    } else if (tag.equals("VEML") && f.length >= 2) {
      lightLux = v[1];
    } else if (tag.equals("MQ7") && f.length >= 2) {
      co = v[1];
    } else {
      continue;
    }
    found = true;
  }
  return found;
}

// Same line the ground station prints for a FavSat 1.0 packet.
String simulatedLine() {
  float t = millis() / 1000.0;
  float gas = 85 + 10 * sin(t / 9);
  return String.format(Locale.US,
    "RSSI: %d | SNR: %.1f | Data: TEMP:%.1f,HUM:%.1f,PRESS:%.1f,ALT:%.1f,LUX:%.1f,GAS:%.1f,GIDX:%d",
    int(-55 + 4 * sin(t)), 9.0 + sin(t / 3), 27 + 1.5 * sin(t / 20), 61 + 4 * sin(t / 15),
    1008.2 + 0.3 * sin(t / 12), 6.7 - 2.5 * sin(t / 12), 320 + 40 * sin(t / 5), gas, int(5000 / gas));
}

// ---------------- CSV log ----------------

void logPacket() {
  if (logFile == null) {            // created on the first real packet
    String stamp = new SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(new Date());
    logFile = createWriter("logs/FavSat_Log_" + stamp + ".csv");
    logFile.println("Time,RSSI(dBm),SNR(dB),Temp(C),Pressure(hPa),Humidity(%),BaroAlt(m),Gas(kOhm),GasIndex,Light(lux),"
      + "Pitch,Roll,Yaw,MagX,MagY,MagZ,CO(ppm),UV,Current(mA),Voltage(V),Lat,Lon,GPSAlt(m),Speed(m/s),Course(deg)");
  }
  float[] row = {
    rssi, snr, temperature, pressure, humidity, baroAlt, gasKohm, gasIndex, lightLux,
    pitch, roll, yaw, magX, magY, magZ, co, uvIndex, current_mA, voltage_V,
    latitude, longitude, gpsAlt, speed, course
  };
  StringBuilder s = new StringBuilder(new SimpleDateFormat("HH:mm:ss", Locale.US).format(new Date()));
  for (float v : row) {
    s.append(',');
    if (!Float.isNaN(v)) s.append(String.format(Locale.US, "%.5f", v));   // empty cell = no data
  }
  logFile.println(s);
  logFile.flush();
}

void exit() {
  if (logFile != null) logFile.close();
  super.exit();
}

// ---------------- Drawing ----------------

String show(float v, int decimals, String unit) {
  if (Float.isNaN(v)) return "--";
  return String.format(Locale.US, "%." + decimals + "f", v) + unit;
}

void drawBackground() {
  background(4, 12, 20);
  if (bgImage != null) {
    image(bgImage, 0, 0, width, height);
    return;
  }
  stroke(0, 90, 110, 70);
  strokeWeight(1);
  for (int x = 0; x <= width; x += 40)  line(x, 0, x, height);
  for (int y = 0; y <= height; y += 40) line(0, y, width, y);
}

void panel(String title, int x, int y, int w, int h) {
  fill(15, 25, 35, 215);
  stroke(0, 120, 140);
  strokeWeight(1);
  rect(x, y, w, h, 12);
  fill(0, 220, 255);
  textSize(18);
  textAlign(LEFT, BASELINE);
  text(title, x + 18, y + 27);
}

void reading(String label, String value, int x, int y) {
  textAlign(LEFT, BASELINE);
  textSize(16);
  fill(150, 175, 185);
  text(label, x, y);
  fill(value.equals("--") ? color(110) : color(255));
  text(value, x + 110, y);
}

void drawEnvironment() {
  panel("ENVIRONMENT", 20, 70, 500, 210);
  reading("Temp",      show(temperature, 1, " \u00B0C"), 40, 132);
  reading("Pressure",  show(pressure, 1, " hPa"),       280, 132);
  reading("Humidity",  show(humidity, 1, " %"),          40, 165);
  reading("Baro alt",  show(baroAlt, 1, " m"),          280, 165);
  reading("Light",     show(lightLux, 1, " lux"),        40, 198);
  reading("Gas",       show(gasKohm, 1, " kOhm"),       280, 198);
  reading("Gas index", show(gasIndex, 0, " / 500"),      40, 231);
  reading("CO",        show(co, 1, " ppm"),             280, 231);
  reading("UV index",  show(uvIndex, 2, ""),             40, 264);
}

void drawPower() {
  panel("POWER", 20, 295, 500, 80);
  reading("Voltage", show(voltage_V, 2, " V"),   40, 357);
  reading("Current", show(current_mA, 1, " mA"), 280, 357);
}

void drawGPS() {
  panel("GPS", 20, 390, 500, 145);
  reading("Latitude",  show(latitude, 5, ""),        40, 452);
  reading("Longitude", show(longitude, 5, ""),      280, 452);
  reading("Altitude",  show(gpsAlt, 1, " m"),        40, 485);
  reading("Speed",     show(speed, 1, " m/s"),      280, 485);
  reading("Course",    show(course, 1, "\u00B0"),    40, 518);
}

void drawFeed() {
  panel("TELEMETRY FEED", 20, 550, 800, 125);
  textSize(14);
  fill(0, 255, 120);
  textAlign(LEFT, TOP);
  text(feed.length() == 0 ? "Waiting for data..." : feed, 38, 590, 764, 75);
}

void drawStatus() {
  int age = lastPacketMs < 0 ? -1 : millis() - lastPacketMs;
  boolean linkUp = age >= 0 && age < LINK_TIMEOUT_MS;

  String message;
  int c;
  if (!linkUp)                { message = age < 0 ? "WAITING FOR SIGNAL" : "SIGNAL LOST"; c = color(200, 120, 0); }
  else if (co > CO_LIMIT_PPM) { message = "WARNING: HIGH CO"; c = color(210, 0, 0); }
  else                        { message = "RECEIVING"; c = color(0, 140, 60); }

  boolean blinkOff = linkUp && co > CO_LIMIT_PPM && (millis() / 500) % 2 == 0;
  panel("LINK", 840, 370, 340, 305);
  fill(c, blinkOff ? 90 : 255);
  noStroke();
  rect(858, 415, 304, 50, 8);
  fill(255);
  textSize(20);
  textAlign(CENTER, CENTER);
  text(message, 1010, 438);

  reading("Port",    simulate ? "Simulated" : portStatus, 860, 505);
  reading("RSSI",    show(rssi, 0, " dBm"), 860, 538);
  reading("SNR",     show(snr, 1, " dB"),   860, 571);
  reading("Packets", str(packetCount),      860, 604);
  reading("Last",    age < 0 ? "--" : show(age / 1000.0, 1, " s ago"), 860, 637);

  if (simulate) {
    fill(255, 190, 0);
    textSize(18);
    textAlign(RIGHT, BASELINE);
    text("SIMULATED DATA", width - 24, 40);
  }
}

void drawAttitude() {
  panel("ATTITUDE", 535, 70, 285, 240);
  if (Float.isNaN(pitch) || Float.isNaN(roll) || Float.isNaN(yaw)) {
    noData(677, 195);
    return;
  }
  hint(ENABLE_DEPTH_TEST);
  pushMatrix();
  translate(677, 200, 0);
  rotateZ(radians(roll));
  rotateX(radians(pitch));
  rotateY(radians(yaw));

  fill(10, 10, 100);
  stroke(255);
  strokeWeight(1);
  box(80);
  strokeWeight(3);
  textSize(16);
  axis(75, 0, 0, color(0, 255, 0), "X");
  axis(0, -75, 0, color(255, 0, 0), "Y");
  axis(0, 0, 75, color(0, 150, 255), "Z");
  popMatrix();
  hint(DISABLE_DEPTH_TEST);
}

void axis(float x, float y, float z, int c, String name) {
  stroke(c);
  line(0, 0, 0, x, y, z);
  fill(c);
  text(name, x * 1.1, y * 1.1, z * 1.1);
}

void drawCompass() {
  panel("COMPASS", 535, 325, 285, 210);
  if (Float.isNaN(magX) || Float.isNaN(magY)) {
    noData(677, 435);
    return;
  }
  float r = 62;
  float heading = (degrees(atan2(magY, magX)) + 360) % 360;

  pushMatrix();
  translate(677, 432);
  fill(30);
  stroke(200);
  strokeWeight(3);
  ellipse(0, 0, r * 2, r * 2);

  strokeWeight(2);
  for (int a = 0; a < 360; a += 15) {
    float len = (a % 90 == 0) ? 10 : 5;
    line(cos(radians(a)) * (r - len), sin(radians(a)) * (r - len),
         cos(radians(a)) * r,         sin(radians(a)) * r);
  }
  fill(255);
  textSize(14);
  textAlign(CENTER, CENTER);
  text("N", 0, -r + 18);
  text("E", r - 18, 0);
  text("S", 0, r - 18);
  text("W", -r + 18, 0);

  pushMatrix();
  rotate(radians(heading));
  stroke(255, 0, 0);
  strokeWeight(4);
  line(0, 0, 0, -r + 12);
  popMatrix();

  text("Heading " + show(heading, 1, "\u00B0"), 0, r + 18);
  popMatrix();
}

void noData(int x, int y) {
  fill(110);
  textSize(18);
  textAlign(CENTER, CENTER);
  text("NO DATA", x, y);
}

void drawWorldMap() {
  int x = 840, y = 70, w = 340, h = 285;
  panel("GROUND POSITION", x, y, w, h);
  int mx = x + 10, my = y + 60, mw = w - 20, mh = mw / 2;
  if (worldMap != null) image(worldMap, mx, my, mw, mh);

  if (Float.isNaN(latitude) || Float.isNaN(longitude)) {
    noData(x + w / 2, my + mh + 30);
    return;
  }
  fill(255, 0, 0);
  stroke(255);
  strokeWeight(2);
  ellipse(map(longitude, -180, 180, mx, mx + mw), map(latitude, 90, -90, my, my + mh), 10, 10);
}
