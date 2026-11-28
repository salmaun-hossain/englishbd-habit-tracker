package com.englishbd.habittracker

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "englishbd.habit.preview").setMethodCallHandler { call, result ->
            if (call.method == "timezoneId") result.success(java.util.TimeZone.getDefault().id)
            else if (call.method == "preview") result.success(mapOf(
                "screen" to (intent.getStringExtra("screen") ?: "home"),
                "concept" to (intent.getStringExtra("concept") ?: "a"),
                "dark" to intent.getBooleanExtra("dark", false)
            )) else result.notImplemented()
        }
    }
}
