# CyberShield System Architecture & Technical Specification

CyberShield is an enterprise-grade, zero-cloud mobile endpoint security posture auditor engineered specifically for Android devices. This document provides an architectural breakdown, data flow diagrams (DFD), risk engine mathematical formulations, and native platform integration specifications.

---

## 1. High-Level System Architecture

CyberShield enforces a strict **Zero-Cloud / 0 KB Egress** security policy. All telemetry collection, signal normalization, risk scoring, threat modeling, and report compilation execute 100% on-device inside the client process.

```mermaid
flowchart TD
    subgraph NativeOS ["Android Platform Core (Kotlin / AndroidX)"]
        PM["PackageManager (GET_PERMISSIONS)"]
        CM["ConnectivityManager & LinkProperties"]
        KM["KeyguardManager (Hardware Keystore)"]
        SG["Settings.Global (ADB / Dev Mode)"]
        FS["File System (Root Binary Tripwires)"]
        WM["AndroidX WorkManager (PostureWatchdogWorker)"]
    end

    subgraph IPC ["Hardware / Platform Boundary"]
        MC["MethodChannel ('com.cybershield/telemetry')"]
    end

    subgraph FlutterApp ["CyberShield Client Engine (Dart / Flutter)"]
        subgraph TelemetryPipeline ["Telemetry Ingestion"]
            TS["TelemetryService"]
            NS["NetworkSnifferService (/24 Subnet Probe)"]
            WS["WhitelistService (SharedPreferences)"]
        end

        subgraph CoreEngine ["Deterministic Risk Engine"]
            LRE["LocalRiskEngine"]
            ADS["Anti-Dilution Scorer"]
            SIM["Attack Chain Synthesizer"]
        end

        subgraph Presentation ["Material 3 Reactive UI"]
            DASH["Executive Dashboard (Live Posture Gauge)"]
            MODS["Diagnostic Hub (Device, Apps, Wi-Fi, Simulator)"]
            SIMS["Interactive 'What-If' Remediation Simulator"]
        end

        subgraph Persistence ["Local Data & Compliance"]
            DB["SQLite (DatabaseService - Historical Scans)"]
            PDF["Offline PDF / JSON Compliance Exporter"]
        end
    end

    %% Wiring
    PM --> MC
    CM --> MC
    KM --> MC
    SG --> MC
    FS --> MC
    WM -. Background State Tripwire .-> MC

    MC --> TS
    TS --> LRE
    NS --> LRE
    WS --> LRE

    LRE --> ADS
    ADS --> SIM
    SIM --> DASH
    SIM --> MODS
    SIM --> SIMS

    SIM --> DB
    SIM --> PDF
```

---

## 2. Data Flow Diagrams (DFD)

### DFD Level 0: Context Diagram

```mermaid
flowchart LR
    Device["Android Operating System & Hardware Sensors"] -- "Raw OS Telemetry (Permissions, Networks, Root Flags)" --> CS["CyberShield Application (Sandbox)"]
    CS -- "Heads-Up Notifications" --> User["End User / Security Auditor"]
    User -- "Audit Commands, Whitelist Actions & Simulation Toggles" --> CS
    CS -- "Zero-Cloud Encrypted Storage" --> LocalStorage[("Local Encrypted Storage (SQLite)")]
    CS -- "Signed Audit Certificate (PDF / JSON)" --> Auditor["Compliance / Forensic Export"]
```

---

### DFD Level 1: Telemetry Pipeline & Scoring Decomposition

```mermaid
flowchart TD
    subgraph Input ["1. Ingestion Phase"]
        RawTel["Raw Device Signals"] --> P1["1.1 MethodChannel Bridge"]
        P1 --> P2["1.2 Signal Sanitizer & Type Coercion"]
    end

    subgraph Filtering ["2. Filtering & Normalization Phase"]
        P2 --> P3["2.1 Whitelist Comparator (User-Trusted Apps)"]
        P3 --> CleanData["Normalized Telemetry Vector"]
    end

    subgraph Assessment ["3. Anti-Dilution Risk Evaluation"]
        CleanData --> V1["3.1 Device Integrity Vector (30%)"]
        CleanData --> V2["3.2 Permission Combinatorics Vector (30%)"]
        CleanData --> V3["3.3 Network Security Vector (25%)"]
        CleanData --> V4["3.4 Account & Hygiene Vector (15%)"]
        
        V1 & V2 & V3 & V4 --> P4["3.5 Compound Multiplier Matrix"]
        P4 --> FinalScore["Cumulative Posture Score (0 - 100)"]
    end

    subgraph Modeling ["4. Threat Chain Synthesis"]
        FinalScore --> P5["4.1 MITRE ATT&CK Mobile Synthesizer"]
        P5 --> Scenarios["Actionable Exploit Trees"]
    end

    subgraph StoragePhase ["5. Persistence & Presentation"]
        Scenarios --> UI["Reactive UI State"]
        Scenarios --> P6["5.1 SQLite Log Insertion"]
        Scenarios --> P7["5.2 Vector PDF Report Render"]
    end
```

---

## 3. Mathematical Risk Engine: The Anti-Dilution Model

Traditional vulnerability scanners often compute an unweighted or simple arithmetic mean across indicators. This creates a dangerous **dilution vulnerability**: an endpoint with 9 secure settings and 1 critical root breach or banking trojan will produce an average score of `90% (Secure)`, falsely calming the user.

CyberShield implements an **Anti-Dilution Non-Linear Risk Formulation**:

### 3.1 Individual Vector Risk
For each security check $i \in \{1, 2, \dots, n\}$ within a domain:
$$\text{Risk}_i = L_i \times I_i$$
Where:
- $L_i \in [0.0, 1.0]$: Likelihood of adversary exploitation given current device state.
- $I_i \in [1, 100]$: Impact on device confidentiality, integrity, and availability.

### 3.2 Domain-Weighted Posture Score
The composite device risk score $R_{\text{composite}}$ is evaluated across four weighted security dimensions:
$$R_{\text{composite}} = \left( w_{\text{dev}} \cdot S_{\text{dev}} \right) + \left( w_{\text{perm}} \cdot S_{\text{perm}} \right) + \left( w_{\text{net}} \cdot S_{\text{net}} \right) + \left( w_{\text{hyg}} \cdot S_{\text{hyg}} \right) + \Omega_{\text{compound}}$$

Where weights are calibrated according to threat exploitability:
- $w_{\text{dev}} = 0.30$ (Device Integrity: Root binaries, ADB, hardware keystore lock)
- $w_{\text{perm}} = 0.30$ (Permission Combinatorics: SMS OTP + Internet, Stalkerware sensors)
- $w_{\text{net}} = 0.25$ (Network Surface: Open Wi-Fi, rogue DNS, captive portals, VPN)
- $w_{\text{hyg}} = 0.15$ (Physical & Hygiene: Master PIN, simulated 2FA, password reuse)

### 3.3 Compound Penalty Multiplier ($\Omega_{\text{compound}}$)
Vulnerabilities rarely exist in isolation. When synergistic attack vectors coexist, the engine triggers an exponential compound penalty:
$$\Omega_{\text{compound}} = \sum_{k} \delta_k$$
- **Open Wi-Fi + Missing 2FA:** $\delta_1 = +10$ (Adversary can harvest plaintext credentials and immediately authenticate without challenge).
- **Banking Trojan Candidate + Missing 2FA:** $\delta_2 = +15$ (Adversary intercepts SMS OTPs while having credentials, leading to total takeover).

### 3.4 Safety Score Output
$$\text{Safety Score} = 100.0 - \min(100.0, R_{\text{composite}})$$

| Safety Score Range | Risk Level | Status | Enforcement Action |
|---|---|---|---|
| **70.0 – 100.0** | `LOW` | **PASSED** | Baseline continuous watchdog monitoring. |
| **35.0 – 69.9** | `MODERATE` | **WARNING** | Review flagged applications and enable DNS encryption. |
| **15.0 – 34.9** | `HIGH` | **ELEVATED** | Revoke dangerous permissions; disconnect from untrusted APs. |
| **0.0 – 14.9** | `CRITICAL` | **BREACHED** | Immediate isolation; root removal or factory reset required. |

---

## 4. Native Android Telemetry Extraction (`MainActivity.kt`)

Telemetry is harvested natively via asynchronous Kotlin worker routines:

| Telemetry Target | Native Android API | Detection Mechanism |
|---|---|---|
| **Linux Root Status** | `java.io.File` / `Build.TAGS` | Checks `Build.TAGS.contains("test-keys")` and inspects 9 known root binary paths (`/system/app/Superuser.apk`, `/sbin/su`, `/system/bin/su`, `/system/xbin/su`, `/data/local/su`, etc.). |
| **Hardware Keystore Lock** | `KeyguardManager` | `keyguardManager.isKeyguardSecure` verifies hardware-backed PIN, pattern, or biometric authentication protecting File-Based Encryption (FBE) keys. |
| **ADB / Developer Options** | `Settings.Global` | Verifies `DEVELOPMENT_SETTINGS_ENABLED` and `ADB_ENABLED` to identify exposed USB debugging bridges. |
| **Wi-Fi Transport & Radio** | `ConnectivityManager`, `WifiManager` | Determines active transport (`TRANSPORT_WIFI`, `TRANSPORT_CELLULAR`, `TRANSPORT_VPN`), validates captive portal flags, and extracts RSSI, frequency, and link speed. |
| **DNS Resolvers & Gateway** | `LinkProperties` | Enumerates configured IPv4/IPv6 DNS servers and detects default gateway routing table entries. Identifies unencrypted internal router resolvers (`192.168.x.x`, `10.x.x.x`). |
| **Permission Audit** | `PackageManager` | Scans non-system applications (`FLAG_SYSTEM == 0`), decodes runtime permission bitmasks (`requestedPermissionsFlags & 2 != 0`), and cross-references dangerous permission clusters. |

---

## 5. Threat Vector Heuristics & Permission Combinatorics

Single permissions rarely constitute malware; malicious intent manifests in **unholy permission pairings**:

### Vector A: Automated Banking OTP Interception
$$\text{Condition} = \left( \text{READ\_SMS} \lor \text{RECEIVE\_SMS} \right) \land \text{INTERNET}$$
- **Threat Vector:** Non-default SMS handler can read incoming transactional OTPs from banks and financial institutions, while background internet sockets exfiltrate data to a Command-and-Control (C2) server.
- **MITRE ATT&CK Mapping:** `T1582` (SMS Interception), `T1020` (Automated Exfiltration).
- **Heuristic Score Contribution:** $+45.0 \text{ pts}$ per unwhitelisted application.

### Vector B: Persistent Acoustic & Spatial Surveillance (Stalkerware)
$$\text{Condition} = \left( \text{RECORD\_AUDIO} \lor \text{CAMERA} \right) \land \text{ACCESS\_FINE\_LOCATION} \land \text{RECEIVE\_BOOT\_COMPLETED}$$
- **Threat Vector:** Application automatically registers a persistent boot receiver, starts silent background foreground services, and streams audio, visual, and fine GPS coordinates.
- **MITRE ATT&CK Mapping:** `T1430` (Location Tracking), `T1429` (Audio Capture), `T1624` (Event-Triggered Execution).
- **Heuristic Score Contribution:** $+35.0 \text{ pts}$ per unwhitelisted application.

### Whitelist Architecture (`WhitelistService`)
To prevent false-positive alert fatigue for legitimate communication tools (e.g., WhatsApp, Truecaller, Bank of Baroda app), CyberShield integrates a local persistent whitelist backed by `SharedPreferences`. Once an app is validated as user-trusted, its heuristic penalty is mathematically excised from the risk calculation while keeping its telemetry transparently visible.

---

## 6. AndroidX WorkManager Posture Watchdog

CyberShield incorporates an autonomous background watchdog (`PostureWatchdogWorker`) executing via Android's battery-optimized `WorkManager`:

- **Execution Cadence:** Scheduled periodically every 15 minutes (`PeriodicWorkRequestBuilder<PostureWatchdogWorker>(15, TimeUnit.MINUTES)`).
- **Differential Posture Evaluation:** Compares live snapshot against persistent `cybershield_watchdog` preferences:
  - If ADB is toggled ON while away from the app $\to$ Triggers immediate `⚠️ Attack Surface Expanded` alert.
  - If a root binary is planted $\to$ Triggers `🚨 CRITICAL: Root Detected` alert.
- **Notification Channel:** Channels through a high-importance `NotificationChannel` (`cybershield_alerts`) with active vibration and heads-up presentation.

---

## 7. Interactive "What-If" Remediation Simulator

Located in the app settings, the simulator allows users and security administrators to model the posture impact of countermeasure implementations before applying them:

```mermaid
sequenceDiagram
    autonumber
    actor User as Security Officer / User
    participant UI as Simulation Screen
    participant Engine as LocalRiskEngine
    participant DB as SQLite History

    User->>UI: Toggle 'Enable 2FA' or 'Disconnect Open Wi-Fi'
    UI->>Engine: assessRisk(modifiedTelemetry, whitelistedPackages)
    Engine->>Engine: Re-evaluate Anti-Dilution Score & Multipliers
    Engine->>Engine: Filter/Reconstruct Attack Scenarios
    Engine-->>UI: Return Simulated RiskAssessment
    UI->>UI: Animate Delta Gauge (e.g. 45% -> 85% Safety)
    User->>UI: Tap 'Export Remediation Plan'
    UI->>DB: Record Scenario Log
```
