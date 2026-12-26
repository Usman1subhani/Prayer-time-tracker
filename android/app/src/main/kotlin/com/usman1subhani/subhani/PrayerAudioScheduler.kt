package com.usman1subhani.subhani

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

internal object PrayerAudioScheduler {
    private const val PREFERENCES = "prayer_audio"
    private const val EVENTS = "events"
    private const val ACTION_PLAY = "com.usman1subhani.subhani.PLAY_PRAYER_AUDIO"
    private const val FIRST_REQUEST_CODE = 6000
    const val EXTRA_SCHEDULED_TIME = "scheduled_time"

    fun configure(context: Context, arguments: Map<*, *>) {
        val preferences = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        val adhanEnabled = arguments["adhanEnabled"] as? Boolean
            ?: throw IllegalArgumentException("Missing Adhan playback preference")
        val duaEnabled = arguments["duaEnabled"] as? Boolean
            ?: throw IllegalArgumentException("Missing Dua playback preference")
        val adhanMode = arguments["adhanMode"] as? String
            ?: throw IllegalArgumentException("Missing Adhan mode")
        val adhanAudio = arguments["adhanAudio"] as? String
            ?: throw IllegalArgumentException("Missing Adhan audio selection")
        val adhanVolume = (arguments["adhanVolume"] as? Number)?.toFloat()
            ?: throw IllegalArgumentException("Missing Adhan volume")
        preferences.edit()
            .putBoolean("adhanEnabled", adhanEnabled)
            .putBoolean("duaEnabled", duaEnabled)
            .putString("adhanMode", adhanMode)
            .putString("adhanAudio", adhanAudio)
            .putFloat("adhanVolume", adhanVolume.coerceIn(0f, 1f))
            .apply()
    }

    fun schedule(context: Context, events: List<*>, arguments: Map<*, *>) {
        cancel(context)
        configure(context, arguments)

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val savedEvents = JSONArray()
        var index = 0
        for (event in events) {
            val eventMap = event as? Map<*, *>
                ?: throw IllegalArgumentException("Invalid prayer audio schedule entry")
            val timestamp = (eventMap["time"] as? Number)?.toLong()
                ?: throw IllegalArgumentException("Prayer audio entry is missing its time")
            if (timestamp <= System.currentTimeMillis()) continue
            val requestCode = FIRST_REQUEST_CODE + index++
            savedEvents.put(JSONObject().put("time", timestamp).put("id", requestCode))
            if (arguments["adhanEnabled"] == true || arguments["duaEnabled"] == true) {
                scheduleOne(context, alarmManager, timestamp, requestCode)
            }
        }
        context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            .edit()
            .putString(EVENTS, savedEvents.toString())
            .apply()
    }

    fun cancel(context: Context) {
        val preferences = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        val savedEvents = readEvents(preferences.getString(EVENTS, "[]"))
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (index in 0 until savedEvents.length()) {
            val requestCode = savedEvents.optJSONObject(index)?.optInt("id") ?: continue
            val pendingIntent = pendingIntent(context, requestCode)
            alarmManager.cancel(pendingIntent)
            pendingIntent.cancel()
        }
        preferences.edit().remove(EVENTS).apply()
    }

    fun restore(context: Context) {
        val preferences = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        val savedEvents = readEvents(preferences.getString(EVENTS, "[]"))
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (index in 0 until savedEvents.length()) {
            val event = savedEvents.optJSONObject(index) ?: continue
            val timestamp = event.optLong("time")
            val requestCode = event.optInt("id")
            if (timestamp > System.currentTimeMillis()) {
                try {
                    scheduleOne(context, alarmManager, timestamp, requestCode)
                } catch (error: SecurityException) {
                    Log.e(
                        "PrayerAudioScheduler",
                        "Exact alarm permission is unavailable after reboot",
                        error,
                    )
                    return
                }
            }
        }
    }

    private fun scheduleOne(
        context: Context,
        alarmManager: AlarmManager,
        timestamp: Long,
        requestCode: Int,
    ) {
        val pendingIntent = pendingIntent(context, requestCode, timestamp)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                timestamp,
                pendingIntent,
            )
        } else {
            alarmManager.setExact(AlarmManager.RTC_WAKEUP, timestamp, pendingIntent)
        }
    }

    private fun pendingIntent(
        context: Context,
        requestCode: Int,
        timestamp: Long? = null,
    ): PendingIntent {
        val intent = Intent(context, PrayerAudioReceiver::class.java)
            .setAction(ACTION_PLAY)
        if (timestamp != null) {
            intent.putExtra(EXTRA_SCHEDULED_TIME, timestamp)
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun readEvents(value: String?): JSONArray {
        return try {
            JSONArray(value ?: "[]")
        } catch (error: JSONException) {
            Log.e("PrayerAudioScheduler", "Could not read scheduled prayer audio", error)
            JSONArray()
        }
    }
}
