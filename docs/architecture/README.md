# CyberShield Architecture & Engineering Documents

This directory contains the formal architectural models, data flow diagrams (DFD), mathematical scoring definitions, and threat modeling documentation for CyberShield.

---

## Documents Index

| Document | Focus Area | Contents |
|---|---|---|
| [`system_architecture.md`](./system_architecture.md) | **System Architecture & Specification** | Clean architecture component map, DFD Level 0 & Level 1 diagrams, Anti-Dilution non-linear scoring math, native Kotlin telemetry collection pipelines, MITRE ATT&CK for Mobile mapping matrix, and AndroidX WorkManager background watchdog lifecycle. |

---

## Engineering Diagrams Quick Reference

- **Clean Architecture Model:** Flutter UI $\to$ `MethodChannel` $\to$ Native Android Subsystems (`PackageManager`, `ConnectivityManager`, `KeyguardManager`).
- **Telemetry Ingestion:** Asynchronous non-blocking background threads in Kotlin dispatched to the Flutter event loop.
- **Scoring Engine:** Deterministic on-device scoring algorithm with non-linear compound penalty multipliers.
- **Remediation Loop:** "What-If" simulator dynamically predicting posture score improvements prior to setting changes.
