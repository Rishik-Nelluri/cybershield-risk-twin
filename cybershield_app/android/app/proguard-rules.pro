# Flutter runtime and MethodChannel bindings
-keep class io.flutter.** { *; }

# Native Kotlin telemetry classes
-keep class com.cybershield.cybershield_app.MainActivity { *; }
-keep class com.cybershield.cybershield_app.PostureWatchdogWorker { *; }
-keep class com.cybershield.cybershield_app.WatchdogWorker { *; }
-keep class com.cybershield.cybershield_app.** { *; }

# AndroidX WorkManager components
-keep class androidx.work.** { *; }

# Printing/PDF serialization dependencies
-keep class net.nfet.flutter.printing.** { *; }

-dontwarn com.google.android.play.core.**
