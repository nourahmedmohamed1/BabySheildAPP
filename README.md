<div align="center">
  <img src="assets/images/baby.jpg" alt="BabyShield Logo" width="150" style="border-radius: 20px;"/>
  <h1>🛡️ BabyShield App <br/> (NeoGuard Smart Incubator)</h1>
  <p><strong>A Real-Time Flutter Monitoring & Control App for Smart Baby Incubators</strong></p>

  <!-- Badges -->
  <p>
    <img src="https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Dart-%230175C2.svg?style=for-the-badge&logo=dart&logoColor=white" alt="Dart" />
    <img src="https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android" />
    <img src="https://img.shields.io/badge/Bluetooth_Classic_&_BLE-0082FC?style=for-the-badge&logo=bluetooth&logoColor=white" alt="Bluetooth" />
    <img src="https://img.shields.io/badge/Arduino-00979D?style=for-the-badge&logo=Arduino&logoColor=white" alt="Arduino" />
  </p>
</div>

---

## 📖 Overview

**BabyShield** is the companion mobile application for the **NeoGuard Smart Incubator** hardware. Built with Flutter, it provides a seamless, real-time dashboard for medical staff and parents to monitor an infant's vital signs and incubator conditions, ensuring a safe and controlled environment.

## 🌟 Key Features

- 📊 **Real-Time Vitals Dashboard**
  - Live monitoring of **Temperature** (°C) and **Humidity** (%)
  - **Heart Rate** monitoring (BPM)
  - Live animated **ECG Waveform** 
  - **Bilirubin** level detection for Jaundice monitoring

- 🔗 **Dual Connectivity Modes**
  - **Classic Bluetooth (HC-05/06)** & **Bluetooth Low Energy (BLE)**
  - **Wi-Fi** (Local HTTP Polling)
  - **Demo Mode** (for testing without hardware)
![WhatsApp Image 2026-03-31 at 16 36 11](https://github.com/user-attachments/assets/463d4537-50a9-4c52-9f2b-a836a342577b) 

- 🚨 **Smart Alarm System**
  - Configurable Warning & Critical visual alerts
  - Silent notifications with custom vibration patterns prioritizing critical alerts
  - Mute/Snooze functionality directly inside the app

- ⚡ **Automated & Manual Relay Control**
  - Automatic temperature regulation (Heating Lamp / Cooling Fan)
  - Manual override switches directly from the dashboard

- 💾 **Local Data Storage & History**
  - SQLite integration to record historical sensor data for later review.

---

## 📱 Screenshots

<div align="center">
  <img src="https://via.placeholder.com/250x500.png?text=Dashboard+Screen" alt="Dashboard Screen" width="30%" />
  <img src="https://via.placeholder.com/250x500.png?text=Connection+Screen" alt="Connection Screen" width="30%" />
  <img src="https://via.placeholder.com/250x500.png?text=Settings+Screen" alt="Settings Screen" width="30%" />
</div>

*(Replace the placeholder links above with actual screenshots of your app by adding them to the `assets/images` folder!)*

---

## 🛠️ Architecture & Data Flow

```mermaid
graph TD
    A[Arduino / Sensors] -- Serial/BLE/WiFi --> B((NeoGuard App))
    B -- Parse Data --> C{Threshold Check}
    
    C -- Normal --> D[Update Dashboard UI]
    C -- Abnormal --> E[Trigger Dashboard Visual Alarms & Vibrations]
    
    D -.-> F[(SQLite History Database)]
    E --> G[Generate Auto Relay Command]
    
    G -- "RELAY:LAMP_ON, FAN_OFF" --> A
```

## ⚙️ Hardware Integration

The app is designed to communicate with an Arduino microcontroller. It reads sensor data formatted in **CSV or Line-by-Line Prefixed strings** and sends back relay commands.

Detailed API specifications, including HTTP endpoints, Bluetooth UUIDs, and CSV data structures can be found in our [API_DOCUMENTATION.md](API_DOCUMENTATION.md).

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (>=3.0.0)
- Android Studio / VS Code with Flutter plugins
- An Android device (required for actual Bluetooth scanning)

### Installation

1. **Clone the repository:**
   ```bash
   git clone https://github.com/nourahmedmohamed1/BabySheildAPP.git
   cd BabySheildAPP
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Run the app:**
   ```bash
   flutter run
   ```
   *(Note: To test Bluetooth functionality, run on a physical Android device rather than an emulator.)*

### Generating a Release APK

To build a production-ready APK:
```bash
flutter build apk --release
```
The APK will be generated at `build/app/outputs/flutter-apk/app-release.apk`.

---

## 📄 License

This project is licensed under the MIT License.

<div align="center">
  <p>Made with ❤️ for better infant care.</p>
</div>
