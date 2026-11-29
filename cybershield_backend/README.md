# CyberShield Analytical Twin (Python Backend)

This module provides an optional Python reference implementation and simulation twin for the **CyberShield** risk assessment engine.

While the primary CyberShield Flutter application operates 100% on-device (Zero-Cloud / 0 KB Egress), this backend service is maintained for cross-platform risk engine benchmarking, unit testing against synthetic telemetry datasets, and headless simulation pipelines.

---

## Architecture & Files

* [`app.py`](./app.py) — Lightweight Flask microservice exposing the `/assess` REST endpoint.
* [`engine.py`](./engine.py) — Python implementation of the anti-dilution risk scoring algorithm and attack scenario generator.

---

## Running the Backend

```bash
# 1. Create and activate a virtual environment
python -m venv venv
source venv/bin/activate  # On Windows: .\venv\Scripts\Activate.ps1

# 2. Install dependencies
pip install flask

# 3. Run the development server
python app.py
```

The server listens on `http://127.0.0.1:5000/`.

---

## API Specification

### `POST /assess`
Accepts a JSON telemetry payload and returns the calculated risk score, sub-vector breakdown, compound penalty, and simulated MITRE attack chains.

#### Request Example:
```json
{
  "is_rooted": false,
  "screen_lock_enabled": true,
  "developer_options_enabled": false,
  "wifi_security_type": "WPA2",
  "is_vpn_active": true,
  "dangerous_permissions_count": 2,
  "two_factor_enabled": true,
  "uses_reused_passwords": false
}
```

#### Response Example:
```json
{
  "risk_score": 0.0,
  "risk_level": "LOW",
  "breakdown": {
    "device": 0.0,
    "permissions": 20.0,
    "network": 0.0,
    "hygiene": 0.0
  },
  "compound_penalty": 0,
  "simulation": {
    "scenario_count": 0,
    "scenarios": []
  }
}
```
