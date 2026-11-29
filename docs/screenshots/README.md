# CyberShield UI Screenshots & Visual Artifacts

This directory contains high-fidelity, on-device production captures of the CyberShield Flutter user interface running on physical Android hardware (Android 14 / One UI / ColorOS / AOSP).

---

## Screenshot Gallery & Mapping

| File | Module / View | Key Visible Elements |
|---|---|---|
| [`01_dashboard.png`](./01_dashboard.png) | **Executive Posture Dashboard** | Circular animated safety gauge (`81% Protected`), Low risk badge, Live telemetry status chips (`Screen Lock`, `Developer Mode`, `Wi-Fi: CELLULAR`, `Watchdog`), Quick action audit recommendation cards. |
| [`02_diagnostic_modules.png`](./02_diagnostic_modules.png) | **Diagnostic Modules Hub** | Dedicated audit categories: `App Privacy` (SMS Interception & Surveillance profiles), `Device Health` (Root & Keystore), `Wi-Fi Safety` (Gateway & Subnet probing), and `Threat Simulator` (Exploit chains). |
| [`03_app_privacy_audit.png`](./03_app_privacy_audit.png) | **App Privacy & Permission Heuristics** | Metrics summary (`216 Total Apps`, `1 SMS Bundles`, `0 Background Access`), Granular app audit listing with one-tap `TRUSTED` whitelist toggle and native App Settings direct intents. |
| [`04_wifi_safety_network.png`](./04_wifi_safety_network.png) | **Wi-Fi Safety & Subnet Probe** | Connection diagnostics (`Local IP / Subnet: 127.0.0.1 /24`, `Router IP`, `Public IP`, `Router Ping`), Secure private DNS status, and real-time `/24` subnet live host scanner. |
| [`05_threat_simulator.png`](./05_threat_simulator.png) | **Threat Simulator & Exploit Chains** | Contextual attack scenario breakdown (*Automated Banking OTP Interception & Transfer*), 4-stage sequential exploit chain with actionable remediation guidance. |
| [`06_security_settings.png`](./06_security_settings.png) | **Settings & "What-If" Simulator** | Dark Mode toggle, Master PIN lock, AndroidX WorkManager Posture Watchdog background tripwire switch, Interactive "What-If" toggles (2FA, Password Reuse, VPN Tunnel). |
| [`07_device_health.png`](./07_device_health.png) | **Device Health & Kernel Integrity** | Low-level OS posture (Root binaries `/system/xbin/su`, Test-Keys, System Lock status, Developer Tools), Active DNS resolvers, and Captive Portal validation. |
| [`08_compliance_reports.png`](./08_compliance_reports.png) | **Audit History & Compliance Export** | Historical SQLite scan log with risk-stamped entries, instant offline PDF Audit Certificate generation, and machine-readable JSON compliance export. |
