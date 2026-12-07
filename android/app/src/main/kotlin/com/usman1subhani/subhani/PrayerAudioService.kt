package com.usman1subhani.subhani

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.util.Log
import java.io.IOException

class PrayerAudioService : Service() {
    private data class AudioTrack(val assetPath: String, val isDua: Boolean = false)

    private val audioModeReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            refreshAudioMode()
        }
    }
    private var player: MediaPlayer? = null
    private var queue: List<AudioTrack> = emptyList()
    private var queueIndex = 0
    private var adhanVolume = 1f
    private var audioSilenced = false
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        val filter = IntentFilter(AudioManager.RINGER_MODE_CHANGED_ACTION).apply {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                addAction(NotificationManager.ACTION_INTERRUPTION_FILTER_CHANGED)
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(audioModeReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(audioModeReceiver, filter)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val preferences = getSharedPreferences("prayer_audio", Context.MODE_PRIVATE)
        val adhanEnabled = preferences.getBoolean("adhanEnabled", true)
        val duaEnabled = preferences.getBoolean("duaEnabled", true)
        audioSilenced = isSilentOrDoNotDisturb()
        if (!adhanEnabled && !duaEnabled) {
            stopSelf(startId)
            return START_NOT_STICKY
        }

        startForeground(
            NOTIFICATION_ID,
            buildNotification("Prayer audio", "Preparing playback"),
        )
        if (wakeLock?.isHeld != true) {
            wakeLock = (getSystemService(Context.POWER_SERVICE) as PowerManager)
                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "$packageName:PrayerAudio")
                .apply { acquire(60 * 60 * 1000L) }
        }

        player?.release()
        player = null
        val audio = mutableListOf<AudioTrack>()
        if (adhanEnabled) {
            val resourceName = preferences.getString("adhanAudio", null)
            val track = if (resourceName == null) {
                if (preferences.getString("adhanMode", "complete") == "short") {
                    adhanTrack("azan_madina_two_lines")
                } else {
                    adhanTrack("azan_madina_complete")
                }
            } else {
                adhanTrack(resourceName)
            }
            if (track != null) {
                audio.add(track)
            } else {
                Log.e("PrayerAudioService", "Unknown Adhan audio resource: $resourceName")
            }
            adhanVolume = preferences.getFloat("adhanVolume", 1f).coerceIn(0f, 1f)
        }
        if (duaEnabled) {
            audio.add(
                AudioTrack(
                    "flutter_assets/lib/assets/Audios/Dua%20After%20Azan.mp3",
                    isDua = true,
                ),
            )
        }
        queue = audio
        queueIndex = 0
        playNext()
        return START_NOT_STICKY
    }

    private fun playNext() {
        if (queueIndex >= queue.size) {
            stopSelf()
            return
        }

        val track = queue[queueIndex++]
        updatePlaybackNotification(track)
        val nextPlayer = createPlayer(track)
        if (nextPlayer == null) {
            playNext()
            return
        }

        player = nextPlayer
        val volume = when {
            audioSilenced -> 0f
            track.isDua -> 1f
            else -> adhanVolume
        }
        nextPlayer.setVolume(volume, volume)
        nextPlayer.setOnCompletionListener {
            it.release()
            if (player === it) player = null
            playNext()
        }
        nextPlayer.setOnErrorListener { mediaPlayer, what, extra ->
            Log.e("PrayerAudioService", "Audio playback failed ($what, $extra)")
            mediaPlayer.release()
            if (player === mediaPlayer) player = null
            playNext()
            true
        }
        nextPlayer.start()
    }

    private fun createPlayer(track: AudioTrack): MediaPlayer? {
        val nextPlayer = MediaPlayer()
        try {
            assets.openFd(track.assetPath).use { descriptor ->
                nextPlayer.setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build(),
                )
                nextPlayer.setDataSource(
                    descriptor.fileDescriptor,
                    descriptor.startOffset,
                    descriptor.length,
                )
                nextPlayer.prepare()
            }
            return nextPlayer
        } catch (error: IOException) {
            nextPlayer.release()
            Log.e("PrayerAudioService", "Could not load audio asset ${track.assetPath}", error)
            return null
        } catch (error: IllegalArgumentException) {
            nextPlayer.release()
            Log.e("PrayerAudioService", "Could not load audio asset ${track.assetPath}", error)
            return null
        } catch (error: IllegalStateException) {
            nextPlayer.release()
            Log.e("PrayerAudioService", "Could not prepare audio asset ${track.assetPath}", error)
            return null
        }
    }

    private fun adhanTrack(resourceName: String): AudioTrack? {
        val assetPath = when (resourceName) {
            "al_aqsa_azan_complete" ->
                "flutter_assets/lib/assets/Audios/al-aqsa-azan_complete.mp3"
            "faisal_masjid_azan_complete" ->
                "flutter_assets/lib/assets/Audios/faisal-masjid-azan_complete.mp3"
            "makkah_azaan_complete" ->
                "flutter_assets/lib/assets/Audios/makkah-azaan_complete.mp3"
            "makkah_azaan2_complete" ->
                "flutter_assets/lib/assets/Audios/makkah-azaan2_complete.mp3"
            "azan_madina_complete" ->
                "flutter_assets/lib/assets/Audios/Azan%20Madina%20Complte.mp3"
            "al_aqsa_azan_two_lines" ->
                "flutter_assets/lib/assets/Audios/al-aqsa-azan_2%20lines.mp3"
            "makkah_azaan_two_lines" ->
                "flutter_assets/lib/assets/Audios/makkah-azaan_2%20lines.mp3"
            "azan_madina_two_lines" ->
                "flutter_assets/lib/assets/Audios/azan-madina-2%20lines.mp3"
            else -> return null
        }
        return AudioTrack(assetPath)
    }

    private fun updatePlaybackNotification(track: AudioTrack) {
        val name = if (track.isDua) {
            "Dua after Adhan"
        } else {
            "Adhan"
        }
        val (title, text) = if (audioSilenced) {
            "$name muted" to "Silent or Do Not Disturb mode is on."
        } else {
            "$name playing" to "Tap Stop playback to cancel."
        }
        getSystemService(NotificationManager::class.java)
            .notify(NOTIFICATION_ID, buildNotification(title, text))
    }

    private fun isSilentOrDoNotDisturb(): Boolean {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (audioManager.ringerMode != AudioManager.RINGER_MODE_NORMAL) return true
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false

        val interruptionFilter =
            getSystemService(NotificationManager::class.java).currentInterruptionFilter
        return interruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL &&
            interruptionFilter != NotificationManager.INTERRUPTION_FILTER_UNKNOWN
    }

    private fun refreshAudioMode() {
        audioSilenced = isSilentOrDoNotDisturb()
        val track = queue.getOrNull(queueIndex - 1) ?: return
        val volume = when {
            audioSilenced -> 0f
            track.isDua -> 1f
            else -> adhanVolume
        }
        player?.setVolume(volume, volume)
        updatePlaybackNotification(track)
    }

    private fun buildNotification(title: String, text: String): Notification {
        val stopIntent = android.app.PendingIntent.getBroadcast(
            this,
            STOP_REQUEST_CODE,
            Intent(this, PrayerAudioReceiver::class.java).setAction(
                PrayerAudioReceiver.ACTION_STOP,
            ),
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or
                android.app.PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(text)
            .setCategory(Notification.CATEGORY_SERVICE)
            .setOnlyAlertOnce(true)
            .setDeleteIntent(stopIntent)
            .addAction(android.R.drawable.ic_media_pause, "Stop playback", stopIntent)
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Prayer audio playback",
                NotificationManager.IMPORTANCE_LOW,
            )
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }

    override fun onDestroy() {
        unregisterReceiver(audioModeReceiver)
        player?.release()
        player = null
        wakeLock?.let {
            if (it.isHeld) it.release()
        }
        wakeLock = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private companion object {
        const val CHANNEL_ID = "prayer_audio_playback"
        const val NOTIFICATION_ID = 4101
        const val STOP_REQUEST_CODE = 4102
    }
}
