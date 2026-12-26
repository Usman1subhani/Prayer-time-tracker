package com.usman1subhani.subhani

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

class PrayerAudioReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_STOP) {
            context.stopService(Intent(context, PrayerAudioService::class.java))
            return
        }

        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            PrayerAudioScheduler.restore(context)
            return
        }

        val scheduledTime = intent.getLongExtra(
            PrayerAudioScheduler.EXTRA_SCHEDULED_TIME,
            -1L,
        )
        val age = System.currentTimeMillis() - scheduledTime
        if (scheduledTime < 0L || age > MAX_LATE_ALARM_AGE_MS) {
            Log.i("PrayerAudioReceiver", "Ignoring an expired prayer audio alarm")
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                context.startForegroundService(Intent(context, PrayerAudioService::class.java))
            } catch (error: IllegalStateException) {
                Log.e("PrayerAudioReceiver", "Unable to start scheduled prayer audio", error)
            } catch (error: SecurityException) {
                Log.e("PrayerAudioReceiver", "System denied scheduled prayer audio", error)
            }
        } else {
            context.startService(Intent(context, PrayerAudioService::class.java))
        }
    }

    companion object {
        const val ACTION_STOP = "com.usman1subhani.subhani.STOP_PRAYER_AUDIO"
        private const val MAX_LATE_ALARM_AGE_MS = 15 * 60 * 1000L
    }
}
