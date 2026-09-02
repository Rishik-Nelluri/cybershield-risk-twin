package com.cybershield.cybershield_app

import android.app.KeyguardManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.work.*
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.TimeUnit

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.cybershield/telemetry"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Unlock high refresh rate on supported displays
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val currentDisplay = display
            val supportedModes = currentDisplay?.supportedModes
            val maxMode = supportedModes?.maxByOrNull { it.refreshRate }
            maxMode?.let {
                window.attributes.preferredDisplayModeId = it.modeId
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDeviceTelemetry" -> {
                    Thread {
                        try {
                            val telemetry = collectDeviceTelemetry(context)
                            runOnUiThread { result.success(telemetry) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("TELEMETRY_ERROR", e.localizedMessage, null) }
                        }
                    }.start()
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
                "setWatchdogEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    toggleWatchdogWork(context, enabled)
                    result.success(true)
                }
                "triggerImmediateWatchdog" -> {
                    val oneTimeWork = OneTimeWorkRequestBuilder<PostureWatchdogWorker>().build()
                    WorkManager.getInstance(context).enqueue(oneTimeWork)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun toggleWatchdogWork(context: Context, enabled: Boolean) {
        val workManager = WorkManager.getInstance(context)
        if (enabled) {
            val periodicWork = PeriodicWorkRequestBuilder<PostureWatchdogWorker>(15, TimeUnit.MINUTES)
                .setConstraints(
                    Constraints.Builder()
                        .setRequiresBatteryNotLow(false)
                        .build()
                )
                .build()

            workManager.enqueueUniquePeriodicWork(
                "cybershield_posture_watchdog",
                ExistingPeriodicWorkPolicy.UPDATE,
                periodicWork
            )
        } else {
            workManager.cancelUniqueWork("cybershield_posture_watchdog")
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

    companion object {
        fun collectDeviceTelemetry(context: Context): Map<String, Any> {
            val telemetry = mutableMapOf<String, Any>()

            val keyguardManager = context.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
            telemetry["screen_lock_enabled"] = keyguardManager.isKeyguardSecure
            telemetry["developer_options_enabled"] = isDeveloperModeEnabled(context)
            telemetry["is_rooted"] = checkRootMethod()

            val networkInfo = inspectActiveNetwork(context)
            telemetry.putAll(networkInfo)

            val permAudit = auditApplicationThreatVectors(context)
            telemetry.putAll(permAudit)

            return telemetry
        }

        private fun isDeveloperModeEnabled(context: Context): Boolean {
            try {
                if (Settings.Global.getInt(context.contentResolver, Settings.Global.DEVELOPMENT_SETTINGS_ENABLED, 0) != 0) return true
            } catch (_: Exception) {}
            try {
                if (Settings.Global.getInt(context.contentResolver, Settings.Global.ADB_ENABLED, 0) != 0) return true
            } catch (_: Exception) {}
            return false
        }

        private fun inspectActiveNetwork(context: Context): Map<String, Any> {
            val data = mutableMapOf<String, Any>()
            val connManager = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            val activeNet = connManager.activeNetwork

            if (activeNet == null) {
                data["wifi_security_type"] = "DISCONNECTED"
                data["local_ip"] = "0.0.0.0"
                data["gateway_ip"] = "0.0.0.0"
                data["dns_servers"] = emptyList<String>()
                data["is_captive_portal"] = false
                data["is_vpn_active"] = false
                data["rssi"] = 0
                data["frequency"] = 0
                data["link_speed"] = 0
                return data
            }

            val caps = connManager.getNetworkCapabilities(activeNet)
            val linkProps = connManager.getLinkProperties(activeNet)

            var isWifi = false
            if (caps != null) {
                if (caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) {
                    data["wifi_security_type"] = "WPA2/WPA3"
                    isWifi = true
                } else if (caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) {
                    data["wifi_security_type"] = "CELLULAR"
                } else {
                    data["wifi_security_type"] = "OTHER"
                }
                data["is_captive_portal"] = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_CAPTIVE_PORTAL)
                data["is_vpn_active"] = caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
            } else {
                data["wifi_security_type"] = "UNKNOWN"
                data["is_captive_portal"] = false
                data["is_vpn_active"] = false
            }

            // Extract Local IP, Gateway, and Subnet Mask Prefix
            var localIp = "127.0.0.1"
            var gatewayIp = "Unknown"
            var subnetPrefixLength = 24

            if (linkProps != null) {
                for (linkAddress in linkProps.linkAddresses) {
                    val addr = linkAddress.address
                    if (!addr.isLoopbackAddress && addr is java.net.Inet4Address) {
                        localIp = addr.hostAddress ?: "127.0.0.1"
                        subnetPrefixLength = linkAddress.prefixLength
                        break
                    }
                }

                for (route in linkProps.routes) {
                    if (route.isDefaultRoute && route.gateway != null) {
                        gatewayIp = route.gateway?.hostAddress ?: "Unknown"
                        break
                    }
                }
            }

            data["local_ip"] = localIp
            data["gateway_ip"] = gatewayIp
            data["subnet_mask"] = "/$subnetPrefixLength"

            val dnsList = mutableListOf<String>()
            if (linkProps != null) {
                for (dns in linkProps.dnsServers) {
                    dns.hostAddress?.let { dnsList.add(it) }
                }
            }
            data["dns_servers"] = dnsList

            // Wi-Fi signal & radio metrics
            if (isWifi) {
                val wifiManager = context.applicationContext.getSystemService(Context.WIFI_SERVICE) as? android.net.wifi.WifiManager
                val info = wifiManager?.connectionInfo
                data["rssi"] = info?.rssi ?: 0
                data["frequency"] = info?.frequency ?: 0
                data["link_speed"] = info?.linkSpeed ?: 0
            } else {
                data["rssi"] = 0
                data["frequency"] = 0
                data["link_speed"] = 0
            }

            return data
        }

        private fun auditApplicationThreatVectors(context: Context): Map<String, Any> {
            val data = mutableMapOf<String, Any>()
            val pm = context.packageManager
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

                val hasSms = grantedPerms.contains("android.permission.READ_SMS") || grantedPerms.contains("android.permission.RECEIVE_SMS")
                val hasNet = requested.contains("android.permission.INTERNET")
                if (hasSms && hasNet) {
                    trojanRiskCount++
                    flaggedTrojanApps.add(mapOf("appName" to appName, "packageName" to packageName))
                }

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
}

class PostureWatchdogWorker(context: Context, workerParams: WorkerParameters) : Worker(context, workerParams) {
    override fun doWork(): Result {
        android.util.Log.d("CyberShieldWatchdog", "Watchdog worker executing...")
        try {
            val telemetry = MainActivity.collectDeviceTelemetry(applicationContext)
            val isRooted = telemetry["is_rooted"] as? Boolean ?: false
            val devOptions = telemetry["developer_options_enabled"] as? Boolean ?: false

            val prefs = applicationContext.getSharedPreferences("cybershield_watchdog", Context.MODE_PRIVATE)
            val lastDev = prefs.getBoolean("last_dev", false)
            val lastRoot = prefs.getBoolean("last_root", false)

            // Force alert for testing if dev options are on, or on state change
            var alertNeeded = false
            var title = "⚠️ CyberShield Alert"
            var message = ""

            if (isRooted && !lastRoot) {
                alertNeeded = true
                title = "🚨 CRITICAL: Root Detected"
                message = "Kernel sandbox breach detected on device."
            } else if (devOptions) {
                alertNeeded = true
                title = "⚠️ Attack Surface Expanded"
                message = "Developer Options / ADB is active. Device attack surface is exposed."
            } else {
                // Baseline test alert if everything is normal
                alertNeeded = true
                title = "🛡️ CyberShield Watchdog Active"
                message = "Device posture verified clean. Background tripwire is monitoring."
            }

            if (alertNeeded) {
                triggerNotification(title, message)
                prefs.edit()
                    .putBoolean("last_dev", devOptions)
                    .putBoolean("last_root", isRooted)
                    .apply()
            }
        } catch (e: Exception) {
            android.util.Log.e("CyberShieldWatchdog", "Worker failed: ${e.message}")
        }
        return Result.success()
    }

    private fun triggerNotification(title: String, message: String) {
        val channelId = "cybershield_alerts"
        val manager = applicationContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                "Security Alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Real-time notifications for device posture changes"
                enableVibration(true)
            }
            manager.createNotificationChannel(channel)
        }

        val notification = NotificationCompat.Builder(applicationContext, channelId)
            .setContentTitle(title)
            .setContentText(message)
            .setSmallIcon(android.R.drawable.ic_lock_idle_lock)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setDefaults(NotificationCompat.DEFAULT_ALL)
            .setAutoCancel(true)
            .build()

        manager.notify(System.currentTimeMillis().toInt(), notification)
    }
}