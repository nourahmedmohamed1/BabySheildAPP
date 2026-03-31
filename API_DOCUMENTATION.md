# NeoGuard Smart Incubator — API Documentation

## Overview

The NeoGuard Smart Incubator app communicates with an Arduino-based incubator controller via two protocols:
1. **Wi-Fi** — HTTP REST API (polling)
2. **Bluetooth Low Energy (BLE)** — Nordic UART Service (streaming)

Both protocols use the same CSV data format and relay command format.

---

## Wi-Fi HTTP API

### Base URL
```
http://{ARDUINO_IP}:{PORT}
```
Default port: `80`

### Endpoints

#### `GET /data` — Read Sensor Data
Returns the latest sensor readings as a CSV string.

**Response** (200 OK):
```
TEMP:36.5,HUM:55.2,HR:142,ECG:512,BIL:8.5,LAMP:0,FAN:0
```

**Polling Interval:** 500ms

---

#### `POST /command` — Send Relay Command
Sends a control command to the incubator hardware.

**Request Body** (plain text):
```
RELAY:LAMP_ON,FAN_ON
```

**Available Commands:**

| Command | Description |
|---------|-------------|
| `RELAY:LAMP_ON` | Turn heating lamp ON |
| `RELAY:LAMP_OFF` | Turn heating lamp OFF |
| `RELAY:FAN_ON` | Turn cooling fan ON |
| `RELAY:FAN_OFF` | Turn cooling fan OFF |
| `RELAY:LAMP_ON,FAN_ON` | Turn both lamp and fan ON |
| `RELAY:LAMP_OFF,FAN_OFF` | Turn both lamp and fan OFF |

**Response:** 200 OK (no body)

---

## Bluetooth Low Energy (BLE) UART Protocol

### Service UUID (Nordic UART Service)
```
6e400001-b5a3-f393-e0a9-e50e24dcca9e
```

### Characteristics

| Name | UUID | Direction | Properties |
|------|------|-----------|------------|
| TX | `6e400003-b5a3-f393-e0a9-e50e24dcca9e` | Arduino → App | Notify |
| RX | `6e400002-b5a3-f393-e0a9-e50e24dcca9e` | App → Arduino | Write |

### Data Flow
- **TX (Notify):** Arduino sends CSV sensor data lines (newline-terminated)
- **RX (Write):** App sends relay command strings (newline-terminated)

---

## Data Format

### Sensor Data (CSV)
```
TEMP:36.5,HUM:55.2,HR:142,ECG:512,BIL:8.5,LAMP:0,FAN:0
```

| Field | Key | Type | Unit | Description |
|-------|-----|------|------|-------------|
| Temperature | `TEMP` | float | °C | Incubator air temperature |
| Humidity | `HUM` | float | % | Relative humidity |
| Heart Rate | `HR` | float | BPM | Baby heart rate |
| ECG Value | `ECG` | float | raw ADC | ECG waveform sample (0–1023) |
| Bilirubin | `BIL` | float | mg/dL | Bilirubin level (jaundice) |
| Lamp Status | `LAMP` | int | 0/1 | Heating lamp state |
| Fan Status | `FAN` | int | 0/1 | Cooling fan state |

---

## Alarm Thresholds

| Parameter | Warning Min | Warning Max | Critical Min | Critical Max |
|-----------|-------------|-------------|--------------|--------------|
| Temperature | 36.0°C | 37.5°C | 35.0°C | 38.5°C |
| Heart Rate | 100 BPM | 180 BPM | 80 BPM | 200 BPM |
| Humidity | 40% | 70% | — | — |
| Bilirubin | — | 12.0 mg/dL | — | 15.0 mg/dL |

### Auto-Relay Behavior
- Temperature < 36.0°C → `RELAY:LAMP_ON,FAN_ON`
- Temperature > 37.5°C → `RELAY:LAMP_OFF,FAN_OFF`

---

## Example Arduino Sketch (HTTP Server)

```cpp
#include <WiFi.h>
#include <WebServer.h>

WebServer server(80);

void handleData() {
  String csv = "TEMP:" + String(temp, 1)
             + ",HUM:" + String(hum, 1)
             + ",HR:" + String(hr, 0)
             + ",ECG:" + String(ecg, 0)
             + ",BIL:" + String(bil, 1)
             + ",LAMP:" + String(lampOn)
             + ",FAN:" + String(fanOn);
  server.send(200, "text/plain", csv);
}

void handleCommand() {
  String cmd = server.arg("plain");
  // Parse and execute relay command...
  server.send(200);
}

void setup() {
  // WiFi setup...
  server.on("/data", HTTP_GET, handleData);
  server.on("/command", HTTP_POST, handleCommand);
  server.begin();
}
```
