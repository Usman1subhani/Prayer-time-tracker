package com.usman1subhani.subhani

import android.hardware.GeomagneticField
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
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.usman1subhani.subhani/qibla_compass",
        ).setMethodCallHandler { call, result ->
            if (call.method != "magneticDeclination") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val arguments = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
            val latitude = (arguments["latitude"] as? Number)?.toFloat()
            val longitude = (arguments["longitude"] as? Number)?.toFloat()
            if (latitude == null || longitude == null) {
                result.error(
                    "invalid_coordinates",
                    "Latitude and longitude are required to calculate magnetic declination.",
                    null,
                )
                return@setMethodCallHandler
            }

            val field = GeomagneticField(
                latitude,
                longitude,
                0f,
                System.currentTimeMillis(),
            )
            result.success(field.declination.toDouble())
        }
    }
}
