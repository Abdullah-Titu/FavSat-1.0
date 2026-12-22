//Developed By DelX_Corp
//All Copyright Reserved


import processing.serial.*;
import java.text.SimpleDateFormat;
import java.util.Date;

Serial port;
String input = "";

// Orientation and magnetometer
float pitch, roll, yaw;
float magX, magY, magZ;

// Environmental sensors
float temperature, pressure, humidity;
float co, uvIndex, lightLux, current_mA, voltage_V;

// GPS
float latitude, longitude, gpsAlt, speed, course;

PFont font;
PImage bgImage;
PImage worldMap;

// History arrays for graphs
int historyLength = 100;
float[] tempHistory = new float[historyLength];
float[] pressureHistory = new float[historyLength];
float[] humidityHistory = new float[historyLength];
float[] coHistory = new float[historyLength];
float[] uvHistory = new float[historyLength];
float[] currentHistory = new float[historyLength];
float[] lightHistory = new float[historyLength];
int historyIndex = 0;

boolean showWarning = true;
int blinkTimer = 0;

// CSV Logging
PrintWriter logFile;
int logInterval = 1000; // log every 1 second
int lastLogTime = 0;

void setup() {
  size(1200, 700, P3D);
  font = createFont("Consolas", 20);
  textFont(font);

 // port = new Serial(this, "COM9", 9600);
 // port.bufferUntil('\n');

  bgImage = loadImage("background2.jpg");
  worldMap = loadImage("world_map_2d.jpg");

  // Create timestamped CSV file
  String timestamp = new SimpleDateFormat("yyyyMMdd_HHmmss").format(new Date());
  logFile = createWriter("DelX_Data_Log_" + timestamp + ".csv");

  // Write CSV header
  logFile.println("Time,Pitch,Roll,Yaw,MagX,MagY,MagZ,Temp(°C),Pressure(hPa),Humidity(%),CO(ppm),UV,Light(lux),Current(mA),Voltage(V),Lat,Lon,Alt(m),Speed(m/s),Course(°)");
  logFile.flush();
}

void draw() {
  background(5);
  image(bgImage, 0, 0, width, height);

  fill(0, 255, 255);
  textSize(28);
  textAlign(CENTER);
  text("DeltaX Telemetry", width / 2, 40);
  textSize(20);
  textAlign(LEFT);

  hint(DISABLE_DEPTH_TEST);
  camera();

  drawUI2D();
  drawWorldMap(latitude, longitude);
  checkWarnings();
  hint(ENABLE_DEPTH_TEST);

  // 3D Cube for orientation
  pushMatrix();
  translate(width / 1.8f, height / 3 + 30, 0);
  scale(0.8f);
  rotateZ(radians(roll));
  rotateX(radians(pitch));
  rotateY(radians(yaw));
  draw3DCube();
  popMatrix();

  // Compass
  drawCompass(magX, magY);

  blinkTimer++;
  if (blinkTimer > 30) {
    blinkTimer = 0;
    showWarning = !showWarning;
  }

  // ===== CSV Logging Section =====
  if (millis() - lastLogTime > logInterval) {
    lastLogTime = millis();
    String timeStamp = new SimpleDateFormat("HH:mm:ss").format(new Date());
    logFile.println(
      timeStamp + "," +
      nf(pitch,1,2) + "," + nf(roll,1,2) + "," + nf(yaw,1,2) + "," +
      nf(magX,1,2) + "," + nf(magY,1,2) + "," + nf(magZ,1,2) + "," +
      nf(temperature,1,2) + "," + nf(pressure,1,2) + "," + nf(humidity,1,2) + "," +
      nf(co,1,2) + "," + nf(uvIndex,1,2) + "," + nf(lightLux,1,2) + "," +
      nf(current_mA,1,2) + "," + nf(voltage_V,1,2) + "," +
      nf(latitude,1,5) + "," + nf(longitude,1,5) + "," +
      nf(gpsAlt,1,1) + "," + nf(speed,1,1) + "," + nf(course,1,1)
    );
    logFile.flush();
  }
  // ===== End of Logging =====
}

void serialEvent(Serial port) {
  input = port.readStringUntil('\n');
  if (input != null) {
    input = input.trim();
    parseData(input);
  }
}

void parseData(String data) {
  try {
    String[] parts = splitTokens(data, "<>");
    for (String p : parts) {
      if (p.startsWith("MPU")) {
        String[] m = split(p, ',');
        pitch = float(m[1]);
        roll = float(m[2]);
        yaw = float(m[3]);
        magX = float(m[4]);
        magY = float(m[5]);
        magZ = float(m[6]);
      } else if (p.startsWith("BME")) {
        String[] b = split(p, ',');
        temperature = float(b[1]);
        pressure = float(b[2]);
        humidity = float(b[3]);
      } else if (p.startsWith("GPS")) {
        String[] g = split(p, ',');
        latitude = float(g[1]);
        longitude = float(g[2]);
        gpsAlt = float(g[3]);
        speed = float(g[4]);
        course = float(g[5]);
      } else if (p.startsWith("UV")) {
        String[] u = split(p, ',');
        uvIndex = float(u[1]);
      } else if (p.startsWith("INA")) {
        String[] i = split(p, ',');
        current_mA = float(i[1]);
        voltage_V = float(i[2]);
      } else if (p.startsWith("VEML")) {
        String[] v = split(p, ',');
        lightLux = float(v[1]);
      } else if (p.startsWith("MQ7")) {
        String[] q = split(p, ',');
        co = float(q[1]);
      }
    }
  } catch (Exception e) {
    println("Parse error: " + e.getMessage());
  }
}

void drawUI2D() {
  fill(30, 180);
  stroke(80);
  rect(20, 70, 500, 280, 15);
  rect(20, 410, 500, 170, 15);
  rect(850, 530, 330, 120, 15);

  fill(0, 255, 25);
  text("🚀 Environment Data", 140, 95);
  fill(255);
  text("Temp: " + nf(temperature, 1, 1) + " °C", 40, 130);
  text("Pressure: " + nf(pressure, 1, 1) + " hPa", 250, 130);
  text("Humidity: " + nf(humidity, 1, 1) + " %", 40, 180);
  text("Radiation Level: " + nf(co, 1, 2) + " mSV", 250, 180);
  text("UV Index: " + nf(uvIndex, 1, 2), 40, 230);
  text("Light Intensity: " + nf(lightLux, 1, 1) + " lux", 250, 230);
  
  fill(0, 200, 255);
  text("⚡ Power Data", 180, 280);
  fill(255);
  text("Voltage: " + nf(voltage_V, 1, 2) + " V", 40, 330);
  text("Current: " + nf(current_mA, 1, 1) + " mA", 250, 330);

  fill(0, 255, 255);
  text("📡 GPS Data", 140, 440);
  fill(255);
  text("Lat: " + nf(latitude, 1, 5), 40, 470);
  text("Lon: " + nf(longitude, 1, 5), 250, 470);
  text("Alt: " + nf(gpsAlt, 1, 1) + " m", 40, 510);
  text("Speed: " + nf(speed, 1, 1) + " m/s", 250, 510);
  text("Course: " + nf(course, 1, 1) + "°", 40, 545);

  fill(0, 255, 0);
  text("📡 Telemetry Feed: " + input, 40, 680);
}

void draw3DCube() {
  fill(10, 10, 100);
  stroke(255);
  box(160);

  strokeWeight(3);
  stroke(0, 255, 0);
  line(0, 0, 0, 50, 0, 0);
  fill(0, 255, 0);
  text("X", 55, 0, 0);

  stroke(255, 0, 0);
  line(0, 0, 0, 0, -50, 0);
  fill(255, 0, 0);
  text("Y", 0, -55, 0);

  stroke(0, 150, 255);
  line(0, 0, 0, 0, 0, 50);
  fill(0, 150, 255);
  text("Z", 0, 0, 55);
}

void drawCompass(float magX, float magY) {
  float cx = width / 1.8f;
  float cy = height / 3 + 220;
  float radius = 80;

  pushMatrix();
  translate(cx, cy);

  noStroke();
  for (int r = int(radius); r > 0; r--) {
    float inter = map(r, 0, radius, 0, 1);
    fill(lerpColor(color(30, 30, 30), color(60, 60, 60), inter));
    ellipse(0, 0, r * 2, r * 2);
  }

  stroke(200);
  strokeWeight(5);
  noFill();
  ellipse(0, 0, radius * 2, radius * 2);

  stroke(180);
  strokeWeight(2);
  for (int angle = 0; angle < 360; angle += 15) {
    float len = (angle % 90 == 0) ? 15 : 8;
    float a = radians(angle);
    float x1 = cos(a) * (radius - len);
    float y1 = sin(a) * (radius - len);
    float x2 = cos(a) * radius;
    float y2 = sin(a) * radius;
    line(x1, y1, x2, y2);
  }

  fill(255);
  textSize(18);
  textAlign(CENTER, CENTER);
  text("N", 0, -radius + 25);
  text("E", radius - 25, 0);
  text("S", 0, radius - 25);
  text("W", -radius + 25, 0);

  float heading = degrees(atan2(magY, magX));
  heading = (heading + 360) % 360;

  pushMatrix();
  rotate(radians(heading));

  stroke(255, 0, 0);
  strokeWeight(4);
  line(0, 0, 0, -radius + 20);

  stroke(255);
  strokeWeight(2);
  line(0, 0, 0, radius / 4);
  popMatrix();

  fill(255);
  noStroke();
  textSize(20);
  text("Heading: " + nf(heading, 1, 1) + "°", 0, radius + 20);

  popMatrix();
}

void checkWarnings() {
  if (co > 10) {
    if (showWarning) {
      fill(255, 0, 0);
      rect(850, 530, 330, 120, 15);
      fill(255);
      textSize(24);
      textAlign(CENTER, CENTER);
      text("⚠️ WARNING:High Humidity!", 1015, 580);
    }
  } else {
    fill(0, 200, 0, 100);
    rect(850, 530, 330, 120, 15);
    fill(255);
    textSize(22);
    textAlign(CENTER, CENTER);
    text("All systems is ok", 1015, 580);
  }
}

void drawWorldMap(float lat, float lon) {
  int mapWidth = 360;
  int mapHeight = 250;
  int mapX = width - mapWidth - 20;
  int mapY = 70;

  fill(0, 0, 0, 100);
  noStroke();
  rect(mapX - 5, mapY - 5, mapWidth + 10, mapHeight + 10, 10);

  image(worldMap, mapX, mapY, mapWidth, mapHeight);

  float x = map(lon, -180, 180, mapX, mapX + mapWidth);
  float y = map(lat, 90, -90, mapY, mapY + mapHeight);

  fill(255, 0, 0);
  stroke(255);
  strokeWeight(2);
  ellipse(x, y, 12, 12);
}

void exit() {
  if (logFile != null) {
    logFile.flush();
    logFile.close();
  }
  super.exit();
}
