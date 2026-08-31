package com.cybershield.cybershield_app

import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.cybershield/telemetry"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDeviceTelemetry" -> {
                    try {
                        val telemetry = collectDeviceTelemetry()
                        result.success(telemetry)
                    } catch (e: Exception) {
                        result.error("TELEMETRY_ERROR", e.localizedMessage, null)
                    }
                }
                "openSystemSetting" -> {
                    val settingType = call.argument<String>("type") ?: "SECURITY"
                    val targetPackage = call.argument<String>("packageName")
                    try {
                        openAndroidSetting(settingType, targetPackage)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("INTENT_ERROR", e.localizedMessage, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun openAndroidSetting(type: String, targetPackage: String?) {
        val intent = when (type) {
            "SECURITY" -> Intent(Settings.ACTION_SECURITY_SETTINGS)
            "DEVELOPER" -> Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS)
            "APP_PERMISSIONS" -> {
                val pkgName = targetPackage ?: context.packageName
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.fromParts("package", pkgName, null)
                }
            }
            else -> Intent(Settings.ACTION_SETTINGS)
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(intent)
    }

    private fun collectDeviceTelemetry(): Map<String, Any> {
        val telemetry = mutableMapOf<String, Any>()

        val keyguardManager = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        telemetry["screen_lock_enabled"] = keyguardManager.isKeyguardSecure
        telemetry["developer_options_enabled"] = isDeveloperModeEnabled()
        telemetry["is_rooted"] = checkRootMethod()

        val networkInfo = inspectActiveNetwork()
        telemetry.putAll(networkInfo)

        val permAudit = auditApplicationThreatVectors()
        telemetry.putAll(permAudit)

        return telemetry
    }

    private fun isDeveloperModeEnabled(): Boolean {
        try {
            if (Settings.Global.getInt(contentResolver, Settings.Global.DEVELOPMENT_SETTINGS_ENABLED, 0) != 0) return true
        } catch (_: Exception) {}
        try {
            if (Settings.Global.getInt(contentResolver, Settings.Global.ADB_ENABLED, 0) != 0) return true
        } catch (_: Exception) {}
        try {
            if (Settings.Secure.getInt(contentResolver, "development_settings_enabled", 0) != 0) return true
        } catch (_: Exception) {}
        return false
    }

    private fun inspectActiveNetwork(): Map<String, Any> {
        val data = mutableMapOf<String, Any>()
        val connManager = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val activeNet = connManager.activeNetwork

        if (activeNet == null) {
            data["wifi_security_type"] = "NONE"
            data["dns_servers"] = emptyList<String>()
            data["is_captive_portal"] = false
            return data
        }

        val caps = connManager.getNetworkCapabilities(activeNet)
        val linkProps = connManager.getLinkProperties(activeNet)

        if (caps != null) {
            if (caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) {
                data["wifi_security_type"] = "WPA2"
            } else if (caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) {
                data["wifi_security_type"] = "CELLULAR"
            } else {
                data["wifi_security_type"] = "OTHER"
            }
            data["is_captive_portal"] = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_CAPTIVE_PORTAL)
        } else {
            data["wifi_security_type"] = "UNKNOWN"
            data["is_captive_portal"] = false
        }

        val dnsList = mutableListOf<String>()
        if (linkProps != null) {
            for (dns in linkProps.dnsServers) {
                dns.hostAddress?.let { dnsList.add(it) }
            }
        }
        data["dns_servers"] = dnsList

        return data
    }

    private fun auditApplicationThreatVectors(): Map<String, Any> {
        val data = mutableMapOf<String, Any>()
        val pm = packageManager
        val packages = pm.getInstalledPackages(PackageManager.GET_PERMISSIONS)

        var totalDangerousGrants = 0
        var trojanRiskCount = 0
        var stalkerwareRiskCount = 0
        val flaggedTrojanApps = mutableListOf<Map<String, String>>()
        val flaggedStalkerApps = mutableListOf<Map<String, String>>()

        for (pkg in packages) {
            val isSystemApp = (pkg.applicationInfo?.flags ?: 0) and ApplicationInfo.FLAG_SYSTEM != 0
            if (isSystemApp) continue

            val requested = pkg.requestedPermissions ?: continue
            val flags = pkg.requestedPermissionsFlags ?: IntArray(0)
            val grantedPerms = mutableSetOf<String>()

            for (i in requested.indices) {
                if (i < flags.size && (flags[i] and 2) != 0) {
                    grantedPerms.add(requested[i])
                }
            }

            val appName = pkg.applicationInfo?.loadLabel(pm)?.toString() ?: pkg.packageName
            val packageName = pkg.packageName

            // 1. Runtime Banking Trojan Profile
            val hasSms = grantedPerms.contains("android.permission.READ_SMS") || grantedPerms.contains("android.permission.RECEIVE_SMS")
            val hasNet = requested.contains("android.permission.INTERNET")
            if (hasSms && hasNet) {
                trojanRiskCount++
                flaggedTrojanApps.add(mapOf("appName" to appName, "packageName" to packageName))
            }

            // 2. Runtime Stalkerware Profile
            val hasSensors = grantedPerms.contains("android.permission.RECORD_AUDIO") || grantedPerms.contains("android.permission.CAMERA")
            val hasLocation = grantedPerms.contains("android.permission.ACCESS_FINE_LOCATION")
            val hasBoot = requested.contains("android.permission.RECEIVE_BOOT_COMPLETED")
            if (hasSensors && hasLocation && hasBoot) {
                stalkerwareRiskCount++
                flaggedStalkerApps.add(mapOf("appName" to appName, "packageName" to packageName))
            }

            for (p in grantedPerms) {
                if (p.startsWith("android.permission.READ_") || p.startsWith("android.permission.ACCESS_FINE") || p.startsWith("android.permission.RECORD_")) {
                    totalDangerousGrants++
                }
            }
        }

        data["dangerous_permissions_count"] = totalDangerousGrants
        data["trojan_risk_count"] = trojanRiskCount
        data["stalkerware_risk_count"] = stalkerwareRiskCount
        data["flagged_trojan_apps"] = flaggedTrojanApps
        data["flagged_stalker_apps"] = flaggedStalkerApps

        return data
    }

    private fun checkRootMethod(): Boolean {
        val buildTags = Build.TAGS
        if (buildTags != null && buildTags.contains("test-keys")) return true

        val paths = arrayOf(
            "/system/app/Superuser.apk",
            "/sbin/su",
            "/system/bin/su",
            "/system/xbin/su",
            "/data/local/xbin/su",
            "/data/local/bin/su",
            "/system/sd/xbin/su",
            "/system/bin/failsafe/su",
            "/data/local/su"
        )
        for (path in paths) {
            if (File(path).exists()) return true
        }
        return false
    }
}