package com.yesplaymusic.yesplaymusic

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.Bundle
import android.os.IBinder
import io.flutter.plugin.common.MethodChannel

/**
 * Foreground service that keeps playback alive in the background and publishes a
 * MediaSession, so the system shows the current song (with play/pause, previous,
 * next and like) in the notification shade, on the lock screen and in the media
 * carousel. All commands are forwarded to Dart over `yesplaymusic/media`.
 */
class PlaybackService : Service() {
    companion object {
        const val ACTION_PLAY = "com.yesplaymusic.PLAY"
        const val ACTION_PAUSE = "com.yesplaymusic.PAUSE"
        const val ACTION_NEXT = "com.yesplaymusic.NEXT"
        const val ACTION_PREVIOUS = "com.yesplaymusic.PREVIOUS"
        const val ACTION_LIKE = "com.yesplaymusic.LIKE"

        private const val CHANNEL_ID = "yesplaymusic.playback"
        private const val NOTIFICATION_ID = 4711

        /// Set by MainActivity; commands from the notification go back through it.
        var channel: MethodChannel? = null

        private var instance: PlaybackService? = null

        /// State that arrived before the service was created.
        private var pending: Map<String, Any?>? = null
        private var pendingArt: ByteArray? = null

        fun update(state: Map<String, Any?>) {
            pending = state
            instance?.applyState(state)
        }

        fun artwork(bytes: ByteArray) {
            pendingArt = bytes
            instance?.applyArtwork(bytes)
        }

        fun clear() {
            pending = null
            pendingArt = null
            instance?.stopPlayback()
        }
    }

    private lateinit var session: MediaSession
    private var title = ""
    private var artist = ""
    private var album = ""
    private var playing = false
    private var liked = false
    private var durationMs = 0L
    private var positionMs = 0L
    private var art: Bitmap? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        createChannel()
        session = MediaSession(this, "YesPlayMusic")
        session.setCallback(object : MediaSession.Callback() {
            override fun onPlay() = send("play")
            override fun onPause() = send("pause")
            override fun onStop() = send("stop")
            override fun onSkipToNext() = send("next")
            override fun onSkipToPrevious() = send("previous")
            override fun onSeekTo(pos: Long) = send("seek", pos / 1000.0)

            // Custom action buttons (the like heart) arrive here, not as a
            // notification action alone
            override fun onCustomAction(action: String, extras: Bundle?) {
                if (action == ACTION_LIKE) send("like")
            }
        })
        session.setFlags(
            MediaSession.FLAG_HANDLES_MEDIA_BUTTONS or
                MediaSession.FLAG_HANDLES_TRANSPORT_CONTROLS
        )
        session.setSessionActivity(openAppIntent())
        session.isActive = true

        pendingArt?.let { applyArtwork(it) }
        pending?.let { applyState(it) }
        // startForegroundService demands a foreground state within seconds, even
        // if the first state update hasn't arrived yet
        if (pending == null) startForegroundCompat(buildNotification())
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_PLAY -> send("play")
            ACTION_PAUSE -> send("pause")
            ACTION_NEXT -> send("next")
            ACTION_PREVIOUS -> send("previous")
            ACTION_LIKE -> send("like")
        }
        return START_STICKY
    }

    override fun onDestroy() {
        session.isActive = false
        session.release()
        instance = null
        super.onDestroy()
    }

    private fun send(method: String, arg: Any? = null) {
        channel?.invokeMethod(method, arg)
    }

    private fun applyArtwork(bytes: ByteArray) {
        art = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
        pending?.let { applyState(it) }
    }

    private fun applyState(state: Map<String, Any?>) {
        title = state["title"] as? String ?: ""
        artist = state["artist"] as? String ?: ""
        album = state["album"] as? String ?: ""
        playing = state["playing"] as? Boolean ?: false
        liked = state["liked"] as? Boolean ?: false
        durationMs = ((state["duration"] as? Number)?.toDouble() ?: 0.0).toLong() * 1000
        positionMs = ((state["position"] as? Number)?.toDouble() ?: 0.0).toLong() * 1000

        if (title.isEmpty()) {
            stopPlayback()
            return
        }
        val metadata = MediaMetadata.Builder()
            .putString(MediaMetadata.METADATA_KEY_TITLE, title)
            .putString(MediaMetadata.METADATA_KEY_ARTIST, artist)
            .putString(MediaMetadata.METADATA_KEY_ALBUM, album)
            .putLong(MediaMetadata.METADATA_KEY_DURATION, durationMs)
            .apply { art?.let { putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, it) } }
            .build()
        session.setMetadata(metadata)
        val likeAction = PlaybackState.CustomAction.Builder(
            ACTION_LIKE,
            if (liked) "Unlike" else "Like",
            if (liked) R.drawable.ic_liked else R.drawable.ic_like
        ).build()
        session.setPlaybackState(
            PlaybackState.Builder()
                .setActions(
                    PlaybackState.ACTION_PLAY or
                        PlaybackState.ACTION_PAUSE or
                        PlaybackState.ACTION_PLAY_PAUSE or
                        PlaybackState.ACTION_SKIP_TO_NEXT or
                        PlaybackState.ACTION_SKIP_TO_PREVIOUS or
                        PlaybackState.ACTION_SEEK_TO or
                        PlaybackState.ACTION_STOP
                )
                .addCustomAction(likeAction)
                .setState(
                    if (playing) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED,
                    positionMs,
                    if (playing) 1f else 0f
                )
                .build()
        )
        startForegroundCompat(buildNotification())
    }

    private fun stopPlayback() {
        session.setPlaybackState(
            PlaybackState.Builder().setState(PlaybackState.STATE_STOPPED, 0, 0f).build()
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    private fun startForegroundCompat(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Playback",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            setShowBadge(false)
            description = "Now playing controls"
        }
        manager.createNotificationChannel(channel)
    }

    private fun actionIntent(action: String): PendingIntent {
        val intent = Intent(this, PlaybackService::class.java).setAction(action)
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            flags = flags or PendingIntent.FLAG_IMMUTABLE
        }
        return PendingIntent.getService(this, action.hashCode(), intent, flags)
    }

    private fun openAppIntent(): PendingIntent {
        val intent = Intent(this, MainActivity::class.java)
            .setFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            flags = flags or PendingIntent.FLAG_IMMUTABLE
        }
        return PendingIntent.getActivity(this, 0, intent, flags)
    }

    private fun action(
        icon: Int,
        title: String,
        action: String
    ): Notification.Action =
        Notification.Action.Builder(icon, title, actionIntent(action)).build()

    private fun buildNotification(): Notification {
        val playPause = if (playing) {
            action(android.R.drawable.ic_media_pause, "Pause", ACTION_PAUSE)
        } else {
            action(android.R.drawable.ic_media_play, "Play", ACTION_PLAY)
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(R.drawable.ic_stat_music)
            .setContentTitle(title)
            .setContentText(if (artist.isEmpty()) album else artist)
            .setLargeIcon(art)
            .setContentIntent(openAppIntent())
            .setOngoing(playing)
            .setOnlyAlertOnce(true)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setShowWhen(false)
            .addAction(action(android.R.drawable.ic_media_previous, "Previous", ACTION_PREVIOUS))
            .addAction(playPause)
            .addAction(action(android.R.drawable.ic_media_next, "Next", ACTION_NEXT))
            .addAction(
                action(
                    if (liked) R.drawable.ic_liked else R.drawable.ic_like,
                    if (liked) "Unlike" else "Like",
                    ACTION_LIKE
                )
            )
            .setStyle(
                Notification.MediaStyle()
                    .setMediaSession(session.sessionToken)
                    .setShowActionsInCompactView(0, 1, 2)
            )
            .build()
    }
}
