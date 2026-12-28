package com.errorxboss.anti_root_monitor

import android.app.AppOpsManager
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Process
import android.provider.Settings
import java.io.File
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  private val channelName = "com.errorxboss/anti_root_monitor/security"
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
      when (call.method) {
        "scanDevice" -> result.success(scanDevice())
        "openUsageAccess" -> { startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)); result.success(true) }
        else -> result.notImplemented()
      }
    }
  }
  private fun scanDevice(): Map<String, Any> {
    val indicators = mutableListOf<String>()
    listOf("/system/bin/su", "/system/xbin/su", "/sbin/su", "/system/app/Superuser.apk",
      "/data/adb/magisk", "/sbin/.magisk", "/data/adb/ksu").forEach {
      if (File(it).exists()) indicators.add("Root-related path exists: $it")
    }
    if ((Build.TAGS ?: "").contains("test-keys")) indicators.add("Build uses test-keys")
    return mapOf("rootDetected" to indicators.isNotEmpty(), "indicators" to indicators, "usageEvents" to recentUsageEvents())
  }
  private fun hasUsageAccess(): Boolean {
    val ops = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
    val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q)
      ops.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
    else @Suppress("DEPRECATION") ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
    return mode == AppOpsManager.MODE_ALLOWED
  }
  private fun recentUsageEvents(): List<String> {
    if (!hasUsageAccess()) return emptyList()
    val manager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
    val now = System.currentTimeMillis()
    val stream = manager.queryEvents(now - 24L*60L*60L*1000L, now)
    val event = android.app.usage.UsageEvents.Event()
    val out = mutableListOf<String>()
    while (stream.hasNextEvent()) {
      stream.getNextEvent(event)
      if (event.eventType == android.app.usage.UsageEvents.Event.MOVE_TO_FOREGROUND)
        out.add("${event.packageName} — ${java.text.DateFormat.getDateTimeInstance().format(java.util.Date(event.timeStamp))}")
    }
    return out.takeLast(100).reversed()
  }
}
