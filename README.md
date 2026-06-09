<div align="center">
  <img src="assets/images/baby.jpg" alt="NeoGuard Logo" width="150" style="border-radius: 20px;"/>
  <h1>🛡️ NeoGuard Smart Incubator</h1>
  <p><strong>A Smart IoT-Powered Neonatal Incubator with Real-Time Monitoring & Automated Care</strong></p>

  <p>
    <img src="https://img.shields.io/badge/Arduino-00979D?style=for-the-badge&logo=Arduino&logoColor=white" alt="Arduino" />
    <img src="https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Bluetooth_Classic_&_BLE-0082FC?style=for-the-badge&logo=bluetooth&logoColor=white" alt="Bluetooth" />
    <img src="https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android" />
  </p>
</div>

---

## 📖 Overview

**NeoGuard** is a fully custom-built smart neonatal incubator designed to provide a safe, automated, and monitored environment for newborns — especially premature infants. The system combines hand-crafted hardware with an embedded Arduino brain and the **BabyShield** Flutter companion app to deliver real-time vitals monitoring, automated temperature control, jaundice treatment, and cry detection — all in one device.

---

## 🔧 Hardware Design & Build

The incubator enclosure was built from scratch using foam, acrylic panels, and 3D-formed materials — shaped to resemble a real clinical incubator with access port holes for medical staff interaction.

<p align="center">
  <!-- Replace with actual image paths after uploading to your repo -->
  <img width="800" height="1000" alt="1776642892632" src="https://github.com/user-attachments/assets/358ad7d2-c0f3-44a3-aa59-3da04fc4db28" />
</p>

**Internal electronics** include an Arduino microcontroller, relay modules, a heating lamp, a cooling fan, an LCD display, and a full sensor array — all wired and mounted inside the base compartment.


---

## ⚙️ Core Features

### 🌡️ Convection & Radiation — Automatic Temperature Regulation

The incubator uses both a **heating lamp (radiation)** and a **cooling fan (convection)** to maintain a precise internal temperature. The Arduino continuously reads the DHT sensor and automatically switches relays to keep the environment within safe bounds — no manual intervention needed.

<p align="center">
<img width="800" height="800" alt="1776642892999" src="https://github.com/user-attachments/assets/1101956d-ad99-479e-9750-c11d01b95ce9" />
</p>

> The BabyShield app shows live temperature (20.6°C) and humidity (27%), with door status and heart rate — all in real time over Bluetooth.

---

### ❤️ Real-Time ECG & BPM Monitoring

An ECG sensor attached to the incubator feeds live heart rate data to the Arduino, which streams it via Bluetooth to the app. The BabyShield dashboard renders a **live animated ECG waveform** and displays the heart rate in BPM.

<p align="center">
<img width="800" height="1000" alt="1776642892873" src="https://github.com/user-attachments/assets/ce568fed-46dc-43a4-b851-8e9dbf33de33" />
</p>

> Shown: 83 BPM with a live green ECG waveform — data flowing directly from the incubator hardware to the app.

---

### 🚪 Door Opening Detection

A sensor on the incubator door detects when it is opened and immediately alerts the BabyShield app. The door status card turns **red and shows "OPEN"** as a secure-open warning — ensuring medical staff are always aware of any access to the incubator.

<p align="center">
<img width="1280" height="1024" alt="1776642892533" src="https://github.com/user-attachments/assets/4d050b00-199e-4337-9f41-777d7b997a7c" />
</p>

---

### 🌙 Jaundice Detection & Blue Light Treatment

An **LDR (Light Dependent Resistor)** sensor is used to estimate bilirubin levels and detect jaundice. When jaundice is detected:

1. The app immediately alerts: **"Baby has Jaundice — Blue light treatment is ON"**
2. **Blue LED strips** inside the incubator automatically activate to begin phototherapy
3. The app tracks recovery — once bilirubin normalizes, the status returns to **"Baby is fine"**

<p align="center">
  <img width="800" height="1000" alt="1776642894274" src="https://github.com/user-attachments/assets/2319166f-b690-4092-bb5c-750dae105c08" />
</p>

> The sequence: LDR detects jaundice → blue lights fire → baby starts recovering → jaundice fades out → baby is boomin 💪

---

### 😢 Cry Detection & Automatic Soothing

A **sound detection sensor** inside the incubator listens for the baby's crying. When crying is detected:

1. The sensor triggers the Arduino
2. A **speaker plays calming sounds at below 45 dB** — safe for newborn hearing
3. Crying stops almost **immediately**

<p align="center">
 <img width="800" height="800" alt="1776642894330" src="https://github.com/user-attachments/assets/11b96d2e-448a-4e2f-9964-88528b37a33a" />
</p>

---

## 📱 BabyShield — Companion Mobile App

**BabyShield** is the Flutter-based Android app that connects to NeoGuard via Bluetooth (HC-05/06 or BLE) or Wi-Fi. It provides a real-time dashboard for all sensor readings and allows manual relay control.

### App Features
- Live Temperature, Humidity, Heart Rate, ECG Waveform
- Door status monitoring with visual alerts
- Bilirubin / Jaundice status display
- Automated & manual relay control (Lamp / Fan / Blue LEDs)
- Configurable alarm thresholds with vibration patterns
- SQLite local history for data review
- Demo Mode for testing without hardware

---

## 🛠️ Architecture & Data Flow

```mermaid
graph TD
    A[Arduino / Sensors] -- Serial/BLE/WiFi --> B((BabyShield App))
    B -- Parse Data --> C{Threshold Check}
    
    C -- Normal --> D[Update Dashboard UI]
    C -- Abnormal --> E[Trigger Alarms & Vibrations]
    
    D -.-> F[(SQLite History DB)]
    E --> G[Generate Auto Relay Command]
    
    G -- "RELAY:LAMP_ON / FAN_OFF / BLUE_ON" --> A
```

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (>=3.0.0)
- Android Studio / VS Code with Flutter plugins
- Android physical device (required for Bluetooth scanning)

### Installation

```bash
git clone https://github.com/nourahmedmohamed1/BabySheildAPP.git
cd BabySheildAPP
flutter pub get
flutter run
```

> For Bluetooth: run on a physical Android device, not an emulator.

### Generating a Release APK

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

---

## 📄 License

This project is licensed under the MIT License.
