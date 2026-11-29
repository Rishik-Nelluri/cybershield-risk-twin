# CyberShield — Flutter Client Application

This directory contains the production Flutter mobile client application for **CyberShield**.

For the comprehensive project documentation, system architecture specifications, DFD diagrams, and academic deliverables, please see the [Master Repository README](../README.md).

---

## Quick Start (Mobile Client)

```bash
# 1. Fetch Flutter dependencies
flutter pub get

# 2. Run static analysis
flutter analyze

# 3. Launch on connected Android device
flutter run

# 4. Compile ProGuard-minified release APK
flutter build apk --release --split-per-abi
```

---

## Directory Organization

* [`lib/main.dart`](./lib/main.dart) — Application entrypoint, Master PIN verification, and Executive Dashboard.
* [`lib/models/`](./lib/models/) — Immutable data classes (`RiskAssessment`, `ScoreBreakdown`, `AttackScenario`).
* [`lib/screens/`](./lib/screens/) — Diagnostic screen controllers for Device Health, App Privacy, Wi-Fi Safety, Threat Simulation, and History.
* [`lib/services/`](./lib/services/) — On-device `LocalRiskEngine`, `NetworkSnifferService`, `WhitelistService`, `DatabaseService`, and `ReportService`.
* [`android/`](./android/) — Native Android Kotlin subsystem, `MethodChannel` handler, and AndroidX `PostureWatchdogWorker`.

---

## Project Abstract & Publication
* [Official Project Abstract & Defense Overview](https://bytebreached.blogspot.com/2026/09/abstract_01884613254.html)
