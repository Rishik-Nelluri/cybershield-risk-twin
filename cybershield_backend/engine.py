# engine.py

def generate_attack_simulation(telemetry: dict, breakdown: dict) -> dict:
    """
    Generates a contextual attack scenario showing how active vulnerabilities
    can be chained into an exploit path.
    """
    scenarios = []

    # Scenario 1: MitM & Credential Sniffing
    if str(telemetry.get("wifi_security_type", "")).upper() == "OPEN":
        scenarios.append({
            "title": "Public Wi-Fi Interception (Man-in-the-Middle)",
            "severity": "HIGH",
            "chain": [
                "Unencrypted Open Wi-Fi Connection",
                "ARP Spoofing / Rogue Access Point deployed by attacker",
                "Traffic interception & Session Cookie harvesting",
                "Unauthorized Account Hijacking"
            ],
            "mitigation": "Enable a trusted VPN or avoid accessing authenticated services on open networks."
        })

    # Scenario 2: Account Takeover via Credential Stuffing
    if not telemetry.get("two_factor_enabled", True) and telemetry.get("uses_reused_passwords", False):
        scenarios.append({
            "title": "Credential Stuffing & Account Takeover",
            "severity": "CRITICAL",
            "chain": [
                "Third-party breach exposes reused password hash",
                "Automated credential spraying across banking & email portals",
                "Successful login (No 2FA challenge triggered)",
                "Full Identity & Account Takeover"
            ],
            "mitigation": "Enable Multi-Factor Authentication (MFA) and adopt a dedicated password manager."
        })

    # Scenario 3: Permission Misuse & Exfiltration
    if telemetry.get("dangerous_permissions_count", 0) > 5:
        scenarios.append({
            "title": "Malicious App Telemetry & OTP Interception",
            "severity": "MEDIUM",
            "chain": [
                "Third-party application requests SMS / Audio / Location permissions",
                "Background service reads incoming SMS OTPs and sensor data",
                "Data exfiltrated to command-and-control server"
            ],
            "mitigation": "Audit installed applications and revoke unnecessary SMS and runtime permissions."
        })

    return {
        "scenario_count": len(scenarios),
        "scenarios": scenarios
    }


def calculate_risk_score(telemetry: dict) -> dict:
    # 1. Device Security Sub-score (Weight: 30%)
    device_score = 0
    if telemetry.get("is_rooted", False):
        device_score += 60
    if not telemetry.get("screen_lock_enabled", True):
        device_score += 25
    if telemetry.get("developer_options_enabled", False):
        device_score += 15
    device_score = min(100, device_score)

    # 2. Permissions Sub-score (Weight: 30%)
    high_risk_perms = telemetry.get("dangerous_permissions_count", 0)
    perm_score = min(100, high_risk_perms * 10)

    # 3. Network Sub-score (Weight: 25%)
    network_score = 0
    wifi_type = str(telemetry.get("wifi_security_type", "WPA2")).upper()
    if wifi_type == "OPEN":
        network_score += 70
    elif wifi_type == "WEP":
        network_score += 40
    
    if telemetry.get("is_vpn_active", False):
        network_score = max(0, network_score - 30)
    network_score = min(100, network_score)

    # 4. Account Hygiene Sub-score (Weight: 15%)
    hygiene_score = 0
    if not telemetry.get("two_factor_enabled", True):
        hygiene_score += 60
    if telemetry.get("uses_reused_passwords", False):
        hygiene_score += 40
    hygiene_score = min(100, hygiene_score)

    # Compound Vulnerability Penalty
    compound_multiplier = 0
    if wifi_type == "OPEN" and not telemetry.get("two_factor_enabled", True):
        compound_multiplier += 15

    # Final Score Calculation
    final_score = (
        (0.30 * device_score) +
        (0.30 * perm_score) +
        (0.25 * network_score) +
        (0.15 * hygiene_score) +
        compound_multiplier
    )
    final_score = round(min(100.0, max(0.0, final_score)), 2)

    if final_score < 30:
        level = "LOW"
    elif final_score < 65:
        level = "MODERATE"
    elif final_score < 85:
        level = "HIGH"
    else:
        level = "CRITICAL"

    breakdown = {
        "device": device_score,
        "permissions": perm_score,
        "network": network_score,
        "hygiene": hygiene_score
    }

    attack_simulation = generate_attack_simulation(telemetry, breakdown)

    return {
        "risk_score": final_score,
        "risk_level": level,
        "breakdown": breakdown,
        "compound_penalty": compound_multiplier,
        "simulation": attack_simulation
    }