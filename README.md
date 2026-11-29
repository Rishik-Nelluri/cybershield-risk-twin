# CyberShield — On-Device Mobile Endpoint Security & Risk Assessment Application

<p align="center">
  <img src="cybershield_app/assets/icon.jpg" alt="CyberShield Logo" width="120" style="border-radius: 24px; box-shadow: 0 4px 12px rgba(0,0,0,0.15);" />
</p>

<p align="center">
  <strong>Next-Generation Zero-Cloud Android Security Posture Auditor, Threat Twin & Compliance Engine</strong>
</p>

<p align="center">
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" /></a>
  <a href="https://kotlinlang.org"><img src="https://img.shields.io/badge/Kotlin-1.9+-7F52FF?style=for-the-badge&logo=kotlin&logoColor=white" alt="Kotlin" /></a>
  <a href="https://developer.android.com"><img src="https://img.shields.io/badge/Android-API_26+-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android API" /></a>
  <a href="https://attack.mitre.org/matrices/mobile/"><img src="https://img.shields.io/badge/MITRE-ATT%26CK%20Mobile-FF6F00?style=for-the-badge&logo=target&logoColor=white" alt="MITRE ATT&CK" /></a>
  <a href="#"><img src="https://img.shields.io/badge/Telemetry-0%20KB%20Cloud%20Egress-success?style=for-the-badge&logo=shield" alt="Zero-Cloud" /></a>
  <a href="#"><img src="https://img.shields.io/badge/Optimization-R8%20%2F%20ProGuard-blueviolet?style=for-the-badge" alt="R8 ProGuard" /></a>
</p>

---

## 📌 Executive Overview

**CyberShield** is a zero-trust, privacy-first mobile endpoint risk assessment application engineered to audit, score, and remediate security vulnerabilities directly on Android devices. Unlike traditional mobile security software that exfiltrates application lists and device identifiers to remote cloud servers, CyberShield operates under a strict **Zero-Cloud / 0 KB Egress** architecture: **100% of telemetry extraction, non-linear risk scoring, attack chain synthesis, and compliance reporting execute locally within the device sandbox**.

By combining low-level Android native kernel tripwires (`MainActivity.kt`), deterministic combinatoric threat modeling, and MITRE ATT&CK for Mobile mapping, CyberShield provides enterprise security visibility to end users, penetration testers, and corporate compliance officers without compromising confidentiality.

---

## 📸 User Interface Gallery

| 01. Posture Dashboard | 02. Diagnostic Hub | 03. App Privacy & Whitelist | 04. Network & Subnet Probe |
|:---:|:---:|:---:|:---:|
| <a href="docs/screenshots/01_dashboard.png"><img src="docs/screenshots/01_dashboard.png" width="220" alt="CyberShield Dashboard" /></a> | <a href="docs/screenshots/02_diagnostic_modules.png"><img src="docs/screenshots/02_diagnostic_modules.png" width="220" alt="Diagnostic Modules" /></a> | <a href="docs/screenshots/03_app_privacy_audit.png"><img src="docs/screenshots/03_app_privacy_audit.png" width="220" alt="App Privacy Audit" /></a> | <a href="docs/screenshots/04_wifi_safety_network.png"><img src="docs/screenshots/04_wifi_safety_network.png" width="220" alt="Wi-Fi Safety" /></a> |
| *Real-time Safety Gauge & Chips* | *Four-Domain Diagnostic Hub* | *Combinatoric Permission Audit* | *Gateway & /24 Host Discovery* |

| 05. Threat Simulator | 06. "What-If" Settings | 07. Kernel Health | 08. Compliance Reports |
|:---:|:---:|:---:|:---:|
| <a href="docs/screenshots/05_threat_simulator.png"><img src="docs/screenshots/05_threat_simulator.png" width="220" alt="Threat Simulator" /></a> | <a href="docs/screenshots/06_security_settings.png"><img src="docs/screenshots/06_security_settings.png" width="220" alt="Security Settings" /></a> | <a href="docs/screenshots/07_device_health.png"><img src="docs/screenshots/07_device_health.png" width="220" alt="Device Health" /></a> | <a href="docs/screenshots/08_compliance_reports.png"><img src="docs/screenshots/08_compliance_reports.png" width="220" alt="Compliance Reports" /></a> |
| *Actionable MITRE Attack Paths* | *Interactive Remediation Deltas* | *Linux Root & Keystore Verification* | *Offline PDF & JSON Audit Export* |

---

## 🛡️ Key Architectural Capabilities

### 1. Four-Domain Holistic Auditing
CyberShield interrogates the mobile attack surface across four core security vectors:
* **Device Integrity & Kernel Sandbox:**
  * Probes for Linux root binaries across 9 privileged paths (`/sbin/su`, `/system/xbin/su`, `/data/local/su`, etc.).
  * Verifies OS build tags for development `test-keys`.
  * Audits Android Debug Bridge (ADB) daemon and Developer Options status via `Settings.Global`.
  * Validates hardware-backed Keyguard lock enforcement protecting File-Based Encryption (FBE) master keys.
* **Apps & Permission Combinatorics:**
  * Scans third-party applications for high-risk permission pairings rather than naive individual checks.
  * **Banking Trojan Vector:** Detects un-whitelisted apps holding simultaneous SMS Read (`READ_SMS` / `RECEIVE_SMS`) and network socket (`INTERNET`) capabilities.
  * **Stalkerware Surveillance Vector:** Detects background audio/video sensors (`RECORD_AUDIO` / `CAMERA`) paired with `ACCESS_FINE_LOCATION` and persistent boot receiver (`RECEIVE_BOOT_COMPLETED`).
  * **Local Persistent Whitelist:** Integrated `WhitelistService` allows users to vouch for trusted apps (e.g. WhatsApp, Banking apps), mathematically excising heuristic penalties while preserving telemetry audit logs.
* **Network Surface & Gateway Diagnostics:**
  * Checks for DNS leaks by querying configured resolvers and flagging unencrypted gateway routing (`192.168.x.x`, `10.x.x.x`).
  * Validates Captive Portal state and active VPN tunnel interfaces (`TRANSPORT_VPN`).
  * Built-in multi-threaded `/24` local subnet ARP/socket host scanner (`NetworkSnifferService`) identifying unauthorized network neighbors.
* **Physical Access & Account Hygiene:**
  * In-app Master PIN lock protection with secure salt/hash storage.
  * Audits device lock posture, biometric availability, simulated credential reuse, and multi-factor authentication (MFA) enforcement.

---

### 2. Deterministic Anti-Dilution Risk Engine
Traditional endpoint scanners calculate simple arithmetic averages across security checks. This introduces a catastrophic **dilution flaw**: an endpoint with 9 secure settings and 1 active root breach or spyware infection receives an average of `90% (Secure)`.

CyberShield solves this using an **Anti-Dilution Non-Linear Formula with Compound Multipliers**:

$$\text{Risk}_i = L_i \times I_i$$

$$R_{\text{composite}} = \left(0.30 \cdot S_{\text{dev}}\right) + \left(0.30 \cdot S_{\text{perm}}\right) + \left(0.25 \cdot S_{\text{net}}\right) + \left(0.15 \cdot S_{\text{hyg}}\right) + \Omega_{\text{compound}}$$

$$\text{Final Safety Score} = 100.0 - \min\left(100.0, R_{\text{composite}}\right)$$

* **Tri-State Evaluator:** Every rule evaluates deterministically to `Pass` ($0$), `Fail` ($L_i \times I_i$), or `Unknown` (safe conservative fallback).
* **Compound Multiplier ($\Omega_{\text{compound}}$):** Evaluates threat synergies. For example, an unencrypted open Wi-Fi network combined with missing 2FA triggers an immediate compounding penalty ($\delta = +10$ to $+15$), reflecting the elevated likelihood of session hijacking and credential spraying.

---

### 3. MITRE ATT&CK for Mobile Attack Path Mapping
CyberShield synthesizes granular telemetry flags into human-readable, multi-stage attack scenarios aligned with the **MITRE ATT&CK for Mobile Matrix**:

| MITRE Technique | Attack Vector | CyberShield Detection Heuristic | Remediation Guidance |
|---|---|---|---|
| **T1404** (Exploitation for Privilege Escalation) | Kernel sandbox escape / Rootkit | Binary existence in `/sbin/su`, `/system/xbin/su`, or `test-keys` build flags | Unroot device; re-flash signed OEM firmware image. |
| **T1582** (SMS Interception) | Financial credential theft | Non-default messaging app holding `READ_SMS` + `INTERNET` | Revoke SMS permissions from non-essential third-party apps. |
| **T1430** / **T1429** (Location & Audio Tracking) | Covert acoustic & spatial surveillance | Background sensor access (`RECORD_AUDIO`/`CAMERA`) + `BOOT_COMPLETED` | Revoke background sensor grants via App Details intent. |
| **T1557** (Man-in-the-Middle) | Wi-Fi traffic sniffing / Rogue AP | Open unencrypted Wi-Fi or unencrypted internal DNS gateway | Enable Private DNS (DoT/DoH) or turn on an encrypted VPN tunnel. |
| **T1046** (Network Service Scanning) | Internal subnet reconnaissance | Live host socket probing across `/24` subnet | Isolate endpoint or disconnect from untrusted LAN. |

---

### 4. Interactive "What-If" Remediation Simulator
Users can experiment with remediation decisions before altering operating system settings. By toggling simulated variables (e.g., *Enforcing 2FA*, *Disabling Password Reuse*, or *Activating VPN*), the reactive Flutter state dynamically recalculates the mathematical posture delta, instantly showing the projected score recovery.

---

### 5. AndroidX WorkManager Posture Watchdog
CyberShield includes an autonomous background watchdog daemon (`PostureWatchdogWorker`) built on AndroidX `WorkManager`:
* **Cadence:** Executes every 15 minutes with battery-conscious constraints (`PeriodicWorkRequest`).
* **Tripwire Detection:** Detects out-of-band security posture regressions (e.g., ADB enabled via USB, root binaries installed, or lock screen disabled).
* **Heads-Up Alerts:** Dispatches high-priority Android notifications (`NotificationCompat.PRIORITY_HIGH`) across the `cybershield_alerts` notification channel.

---

### 6. Offline Compliance Reports (PDF & JSON)
* **Digital PDF Certificate:** Automatically renders professional, multi-page vector PDF compliance reports on-device using the `pdf` and `printing` engines—ready for corporate or academic audit submission.
* **JSON Forensic Dump:** Exports complete unadulterated telemetry payloads for SIEM or external analysis.
* **Audit History:** Backed by local SQLite storage (`sqflite`), tracking posture score trajectories over time.

---

## 🏛️ System Architecture & Technology Stack

```
┌─────────────────────────────────────────────────────────────┐
│                   Flutter Reactive UI Layer                 │
│   Material 3 • Animated Posture Gauge • Custom ThemeEngine │
└──────────────────────────────┬──────────────────────────────┘
                               │ MethodChannel ("com.cybershield/telemetry")
┌──────────────────────────────▼──────────────────────────────┐
│                Native Android Telemetry Layer (Kotlin)      │
│  PackageManager • ConnectivityManager • KeyguardManager     │
│  Settings.Global • WorkManager (PostureWatchdogWorker)      │
└──────────────────────────────┬──────────────────────────────┘
                               │ On-Device Storage & Output
┌──────────────────────────────▼──────────────────────────────┐
│                  Local Persistence Sandbox                  │
│    SQLite (sqflite) • SharedPreferences • PDF Vector Engine │
└─────────────────────────────────────────────────────────────┘
```

* **Frontend:** Flutter SDK (Dart 3.x), Material 3 Design, Custom Dark/Light Modes (`ThemeService`).
* **Native Subsystem:** Kotlin 1.9+, Android SDK 34 (Android 14), AndroidX WorkManager.
* **Database & Storage:** SQLite (`sqflite`), Android `SharedPreferences`.
* **Build & Obfuscation:** Android Gradle Plugin with R8/ProGuard code shrinking and resource optimization.
* **Backend Twin (Reference):** Python 3 Flask microservice (`cybershield_backend`) demonstrating cross-platform parity.

---

## 📁 Repository Structure

```text
cybershield-risk-twin/
├── .gitignore                          # Clean root gitignore (Flutter, Android, Python, Keys)
├── README.md                           # Master portfolio & academic documentation
├── docs/                               # Formal project documentation
│   ├── architecture/                   # Technical specs, DFDs, and scoring formulations
│   │   ├── README.md
│   │   └── system_architecture.md
│   ├── reports/                        # Academic deliverables & final presentation deck
│   │   ├── README.md
│   │   └── CyberShield_Project_Defense.pdf
│   └── screenshots/                    # High-resolution on-device app screenshots
│       ├── README.md
│       ├── 01_dashboard.png
│       ├── 02_diagnostic_modules.png
│       ├── 03_app_privacy_audit.png
│       ├── 04_wifi_safety_network.png
│       ├── 05_threat_simulator.png
│       ├── 06_security_settings.png
│       ├── 07_device_health.png
│       └── 08_compliance_reports.png
├── cybershield_app/                    # Core Flutter Client Application
│   ├── .gitignore
│   ├── analysis_options.yaml           # Lint and static analysis configuration
│   ├── pubspec.yaml                    # Dart package dependencies & assets
│   ├── android/                        # Android Native Gradle & Kotlin project
│   │   ├── build.gradle.kts
│   │   ├── settings.gradle.kts
│   │   └── app/
│   │       ├── build.gradle.kts        # R8 / ProGuard minification & signing config
│   │       ├── proguard-rules.pro      # Rules preserving MethodChannel & WorkManager
│   │       └── src/main/
│   │           ├── AndroidManifest.xml # Runtime permissions & activities
│   │           └── kotlin/com/cybershield/cybershield_app/
│   │               └── MainActivity.kt # Native telemetry collectors & Watchdog Worker
│   ├── lib/                            # Flutter Dart application code
│   │   ├── main.dart                   # Application entrypoint & Dashboard
│   │   ├── models/
│   │   │   └── risk_assessment.dart    # Immutable data models & attack scenarios
│   │   ├── screens/                    # View controllers & diagnostic modules
│   │   │   ├── app_audit_screen.dart
│   │   │   ├── history_screen.dart
│   │   │   ├── kernel_integrity_screen.dart
│   │   │   ├── lock_screen.dart
│   │   │   ├── network_surface_screen.dart
│   │   │   ├── simulation_screen.dart
│   │   │   └── threat_surface_screen.dart
│   │   └── services/                   # Business logic, engines & data providers
│   │       ├── api_service.dart
│   │       ├── database_service.dart
│   │       ├── local_risk_engine.dart
│   │       ├── network_sniffer_service.dart
│   │       ├── report_service.dart
│   │       ├── telemetry_service.dart
│   │       ├── theme_service.dart
│   │       ├── watchdog_service.dart
│   │       └── whitelist_service.dart
│   └── test/
│       └── widget_test.dart            # Flutter test suite
└── cybershield_backend/                # Python Analytical Twin & Simulation Engine
    ├── app.py                          # Flask REST API endpoints
    └── engine.py                       # Python reference implementation of risk logic
```

---

## 🚀 Build & Installation Guide

### Prerequisites
* **Flutter SDK:** Version 3.19.0 or higher ([Installation Guide](https://docs.flutter.dev/get-started/install))
* **Java Development Kit (JDK):** Version 17
* **Android Studio & SDK:** API Level 34 (compileSdk: 34, minSdk: 26)
* **Physical Android Device:** Recommended for testing real hardware keystores and root tripwires (Enable Developer Options & USB Debugging).

---

### Step 1: Clone Repository
```bash
git clone https://github.com/Rishik-Nelluri/cybershield-risk-twin.git
cd cybershield-risk-twin/cybershield_app
```

### Step 2: Install Dependencies
```bash
flutter pub get
```

### Step 3: Run Static Analysis & Verification
```bash
flutter analyze
flutter test
```

### Step 4: Run in Debug Mode on Physical Device
```bash
flutter run
```

### Step 5: Build R8 / ProGuard Minified Release APK
CyberShield's release build configuration uses Android's R8 optimizer, resource shrinking, and custom ProGuard rules (`proguard-rules.pro`):
```bash
flutter build apk --release --split-per-abi
```
The optimized, architecture-specific release APKs will be output to:
```text
build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk
build/app/outputs/flutter-apk/app-x86_64-release.apk
```

---

## 👥 Academic Credits & Project Team

This project was developed as a Mini Project Capstone under the **Department of Computer Science and Engineering** at **Methodist College of Engineering and Technology** (Autonomous), affiliated with Osmania University, Hyderabad.

* **Batch Identification:** `MP24CSEC07`
* **Student Project Team:**
  * **N. Rishik** — *Lead Developer (Flutter Architecture, Local Risk Engine & Native Telemetry)*
  * **CH. Prashant Kumar** — *Co-Developer (Network Threat Diagnostics, Subnet Sniffing & MITRE Mapping)*
  * **D. Krish** — *Co-Developer (UI/UX Engineering, SQLite Audit Pipeline & PDF Compliance)*
* **Project Supervisor / Guide:**
  * **Mrs. Pechetti Nandini**, Assistant Professor, Department of Computer Science and Engineering.
* **Project Abstract & Publication:**
  * [Official Project Abstract & Defense Overview](https://bytebreached.blogspot.com/2026/09/abstract_01884613254.html)

---

## 📄 License
This repository is released under the [MIT License](LICENSE) for academic, research, and non-commercial portfolio evaluation. All trademarks belong to their respective owners.
