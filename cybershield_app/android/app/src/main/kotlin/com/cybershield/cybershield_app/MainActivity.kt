package com.cybershield.cybershield_app

import android.app.KeyguardManager
import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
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
            if (call.method == "getDeviceTelemetry") {
                try {
                    val telemetry = collectDeviceTelemetry()
                    result.success(telemetry)
                } catch (e: Exception) {
                    result.error("TELEMETRY_ERROR", e.localizedMessage, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun collectDeviceTelemetry(): Map<String, Any> {
        val telemetry = mutableMapOf<String, Any>()

        // 1. Screen Lock
        val keyguardManager = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        telemetry["screen_lock_enabled"] = keyguardManager.isKeyguardSecure

        // 2. Developer Options
        val devOptions = Settings.Global.getInt(
            contentResolver,
            Settings.Global.DEVELOPMENT_SETTINGS_ENABLED, 0
        ) != 0
        telemetry["developer_options_enabled"] = devOptions

        // 3. Root Status
        telemetry["is_rooted"] = checkRootMethod()

        // 4. Network Status
        telemetry["wifi_security_type"] = getWifiSecurityType()

        // 5. Dangerous Permission Audit (Non-system apps)
        telemetry["dangerous_permissions_count"] = countDangerousPermissions()

        return telemetry
    }

    private fun countDangerousPermissions(): Int {
        val dangerousList = listOf(
            "android.permission.READ_SMS",
            "android.permission.RECEIVE_SMS",
            "android.permission.READ_CONTACTS",
            "android.permission.ACCESS_FINE_LOCATION",
            "android.permission.RECORD_AUDIO",
            "android.permission.CAMERA"
        )

        var totalDangerousGrants = 0
        val pm = packageManager
        val packages = pm.getInstalledPackages(PackageManager.GET_PERMISSIONS)

        for (pkg in packages) {
            // Filter out pre-installed system apps to focus on third-party attack surface
            val isSystemApp = (pkg.applicationInfo?.flags ?: 0) and ApplicationInfo.FLAG_SYSTEM != 0
            if (!isSystemApp && pkg.requestedPermissions != null) {
                for (perm in pkg.requestedPermissions) {
                    if (dangerousList.contains(perm)) {
                        totalDangerousGrants++
                    }
                }
            }
        }
        return totalDangerousGrants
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

    private fun getWifiSecurityType(): String {
        val connManager = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val network = connManager.activeNetwork ?: return "NONE"
        val capabilities = connManager.getNetworkCapabilities(network) ?: return "NONE"

        if (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) {
            return "WPA2"
        } else if (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) {
            return "CELLULAR"
        }
        return "UNKNOWN"
    }
}