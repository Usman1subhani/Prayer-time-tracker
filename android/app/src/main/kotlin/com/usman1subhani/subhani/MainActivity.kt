package com.usman1subhani.subhani

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.usman1subhani.subhani/prayer_audio",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "configure" -> {
                    val arguments = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
                    PrayerAudioScheduler.configure(this, arguments)
                    result.success(null)
                }
                "schedule" -> {
                    val arguments = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
                    val events = arguments["events"] as? List<*> ?: emptyList<Any>()
                    PrayerAudioScheduler.schedule(this, events, arguments)
                    result.success(null)
                }
                "cancel" -> {
                    PrayerAudioScheduler.cancel(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
