package com.yesplaymusic.yesplaymusic

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.media.audiofx.Visualizer
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import android.provider.Settings
import android.window.OnBackInvokedDispatcher
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Bridges two things to Dart: the permissions and media index local music scanning needs,
 * and the playback MediaSession (foreground service, notification, lock screen).
 */
class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var pendingNotification: MethodChannel.Result? = null
    private var backChannel: MethodChannel? = null
    private var handlingBack = false
    private var pendingAllFiles: MethodChannel.Result? = null
    private var pendingRecord: MethodChannel.Result? = null
    private var visualizer: Visualizer? = null
    private var spectrumChannel: MethodChannel? = null

    private val audioPermission: String
        get() = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Manifest.permission.READ_MEDIA_AUDIO
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }

    private fun granted(): Boolean =
        checkSelfPermission(audioPermission) == PackageManager.PERMISSION_GRANTED

    /**
     * Apps targeting SDK 35 and up get predictive back by default, and from
     * Android 15 on the system never calls onBackPressed() for those apps: the
     * gesture is delivered to the back-invoked dispatcher instead. Without a
     * callback here the swipe fell through to the system default, which sent the
     * whole task to the background with Now Playing still open.
     */
    @Suppress("DEPRECATION")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            onBackInvokedDispatcher.registerOnBackInvokedCallback(
                OnBackInvokedDispatcher.PRIORITY_DEFAULT,
            ) { onBackPressed() }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "yesplaymusic/storage")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestAudioPermission" -> {
                        if (granted()) {
                            result.success(true)
                        } else {
                            pending?.success(false)
                            pending = result
                            requestPermissions(permissionsToRequest(), 7301)
                        }
                    }
                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                            PackageManager.PERMISSION_GRANTED
                        ) {
                            result.success(true)
                        } else {
                            pendingNotification = result
                            requestPermissions(
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                7302,
                            )
                        }
                    }
                    "hasAllFiles" -> result.success(allFilesGranted())
                    "requestAllFiles" -> requestAllFiles(result)
                    else -> result.notImplemented()
                }
            }

        // Android's media index: sees audio files even where folder listings are restricted
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "yesplaymusic/library")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "queryAudio" -> {
                        val folders = ((call.arguments as? Map<*, *>)?.get("folders") as? List<*>)
                            ?.mapNotNull { it as? String }
                            ?: emptyList()
                        // Querying the media index touches disk, so never block the UI thread
                        Thread {
                            val rows = try {
                                queryAudio(folders)
                            } catch (_: Exception) {
                                null // No permission or a broken provider: Dart walks the folders instead
                            }
                            runOnUiThread { result.success(rows) }
                        }.start()
                    }
                    else -> result.notImplemented()
                }
            }

        // Beat bars on the phone player: the spectrum of what the app itself is
        // playing. Android only exposes it through the system Visualizer, which
        // needs the microphone permission; Dart falls back to a simulated groove
        // when it is refused or the device returns silence.
        val spectrum = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "yesplaymusic/spectrum",
        )
        spectrumChannel = spectrum
        spectrum.setMethodCallHandler { call, result ->
            when (call.method) {
                "requestPermission" -> {
                    if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
                        PackageManager.PERMISSION_GRANTED
                    ) {
                        result.success(true)
                    } else {
                        pendingRecord?.success(false)
                        pendingRecord = result
                        requestPermissions(
                            arrayOf(Manifest.permission.RECORD_AUDIO),
                            7303,
                        )
                    }
                }
                "start" -> result.success(startVisualizer())
                "stop" -> {
                    stopVisualizer()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // Back at the root of the stack: keep the process alive in the background
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "yesplaymusic/window")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "moveToBack" -> {
                        moveTaskToBack(true)
                        result.success(null)
                    }
                    // Project links (GitHub, the website) go to the system browser
                    "openUrl" -> {
                        val url = call.arguments as? String
                        if (url == null) {
                            result.success(false)
                        } else {
                            try {
                                startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                                result.success(true)
                            } catch (e: Exception) {
                                result.success(false)
                            }
                        }
                    }
                    // The downloaded update APK goes to the system package installer
                    "installApk" -> result.success(installApk(call.arguments as? String))
                    else -> result.notImplemented()
                }
            }

        // The app keeps its own page stack instead of Flutter routes, so the back
        // gesture is decided in Dart; see handleBack() in lib/main.dart.
        backChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "yesplaymusic/back")

        val media = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "yesplaymusic/media")
        PlaybackService.channel = media
        media.setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    val state = call.arguments as? Map<*, *>
                    if (state != null) {
                        ensureService()
                        @Suppress("UNCHECKED_CAST")
                        PlaybackService.update(state as Map<String, Any?>)
                    }
                    result.success(null)
                }
                "artwork" -> {
                    (call.arguments as? ByteArray)?.let { PlaybackService.artwork(it) }
                    result.success(null)
                }
                "clear" -> {
                    PlaybackService.clear()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /**
     * Opens the system installer for a downloaded APK. From Android 8 on this
     * needs the "install unknown apps" grant, which lives on a settings screen
     * the user has to visit once; without it we send them there.
     */
    private fun installApk(path: String?): Boolean {
        if (path.isNullOrEmpty()) return false
        val file = java.io.File(path)
        if (!file.exists()) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !packageManager.canRequestPackageInstalls()
        ) {
            try {
                startActivity(
                    Intent(
                        Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                        Uri.parse("package:$packageName"),
                    )
                )
            } catch (_: Exception) {
                // Some OEM builds don't have the per-app page
            }
            return false
        }
        return try {
            val uri = androidx.core.content.FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                file,
            )
            startActivity(
                Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, "application/vnd.android.package-archive")
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
            )
            true
        } catch (_: Exception) {
            false
        }
    }

    /** The media notification needs its own permission on Android 13+. */
    private fun permissionsToRequest(): Array<String> {        val out = mutableListOf(audioPermission)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            out.add(Manifest.permission.POST_NOTIFICATIONS)
        }
        return out.toTypedArray()
    }

    /**
     * Never finish the activity on the back gesture: ask Dart to close Now Playing or
     * walk its page stack, and background the task when the stack is already at the root.
     */
    @Suppress("DEPRECATION")
    override fun onBackPressed() {
        val channel = backChannel
        if (channel == null) {
            moveTaskToBack(true)
            return
        }
        if (handlingBack) return
        handlingBack = true
        channel.invokeMethod("back", null, object : MethodChannel.Result {
            override fun success(result: Any?) {
                handlingBack = false
                if (result != true) moveTaskToBack(true)
            }

            override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                handlingBack = false
                moveTaskToBack(true)
            }

            override fun notImplemented() {
                handlingBack = false
                moveTaskToBack(true)
            }
        })
    }

    // ───── Spectrum for the beat bars ─────

    /** Bars the visualizer reports; the low end sits in the middle of the row. */
    private val bandCount = 17

    /** Band edges (Hz), log spaced, shared with the bars' centre-out layout. */
    private val bandEdges = DoubleArray(bandCount + 1) { i ->
        40.0 * Math.pow(12000.0 / 40.0, i.toDouble() / bandCount)
    }

    /** Microphone permission is only needed to read the sound; without it the
     *  bars fall back to their simulated groove. */
    private fun startVisualizer(): Boolean {
        if (visualizer != null) return true
        return try {
            @Suppress("DEPRECATION")
            val v = Visualizer(0) // 0 = the global output mix
            v.captureSize = Visualizer.getCaptureSizeRange()[1].coerceAtMost(1024)
            v.setDataCaptureListener(
                object : Visualizer.OnDataCaptureListener {
                    override fun onWaveFormDataCapture(
                        visualizer: Visualizer?,
                        waveform: ByteArray?,
                        samplingRate: Int,
                    ) {
                    }

                    override fun onFftDataCapture(
                        visualizer: Visualizer?,
                        fft: ByteArray?,
                        samplingRate: Int,
                    ) {
                        if (fft == null) return
                        spectrumChannel?.invokeMethod("bands", bands(fft))
                    }
                },
                Visualizer.getMaxCaptureRate(),
                false,
                true,
            )
            v.enabled = true
            visualizer = v
            true
        } catch (_: Exception) {
            stopVisualizer()
            false
        }
    }

    private fun stopVisualizer() {
        val v = visualizer ?: return
        visualizer = null
        try {
            v.enabled = false
            v.release()
        } catch (_: Exception) {
            // Already gone
        }
    }

    /**
     * Peak magnitude per band, 0–1. The FFT is a DC byte followed by real/imag
     * pairs of signed bytes, so a byte magnitude tops out at 128·√2; the square
     * root lifts quiet passages into the visible part of the bars.
     */
    private fun bands(fft: ByteArray): List<Double> {
        val bins = fft.size / 2
        // Visualizer doesn't report the rate; 44.1 kHz is close enough for the
        // log bands (48 kHz would only shift them slightly)
        val hzPerBin = 44100.0 / fft.size
        val out = ArrayList<Double>(bandCount)
        for (b in 0 until bandCount) {
            val lo = (bandEdges[b] / hzPerBin).toInt().coerceIn(1, bins - 1)
            val hi = (bandEdges[b + 1] / hzPerBin).toInt().coerceIn(lo + 1, bins)
            var peak = 0.0
            for (k in lo until hi) {
                val re = fft[k * 2].toDouble()
                val im = fft[k * 2 + 1].toDouble()
                val m = Math.hypot(re, im)
                if (m > peak) peak = m
            }
            out.add(Math.sqrt((peak / 128.0).coerceAtMost(1.0)))
        }
        return out
    }

    private fun ensureService() {
        val intent = Intent(this, PlaybackService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    /** "All files access" exists from Android 11; before that the read permission is enough. */
    private fun allFilesGranted(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.R || Environment.isExternalStorageManager()

    private fun requestAllFiles(result: MethodChannel.Result) {
        if (allFilesGranted()) {
            result.success(true)
            return
        }
        pendingAllFiles = result
        try {
            startActivity(
                Intent(
                    Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                    Uri.fromParts("package", packageName, null),
                )
            )
        } catch (_: Exception) {
            // Some OEM builds only have the global page
            startActivity(Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION))
        }
    }

    override fun onDestroy() {
        stopVisualizer()
        super.onDestroy()
    }

    /** Answers a pending [requestAllFiles] once the user comes back from the system screen. */
    override fun onResume() {
        super.onResume()
        val pendingResult = pendingAllFiles ?: return
        pendingAllFiles = null
        pendingResult.success(allFilesGranted())
    }

    /**
     * Audio files the system media index knows about, limited to [folders]. Metadata comes
     * from the index, so unreadable folder listings don't matter here.
     */
    private fun queryAudio(folders: List<String>): List<Map<String, Any?>> {
        val uri = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        } else {
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        }
        val columns = mutableListOf(
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.TRACK,
            MediaStore.Audio.Media.YEAR,
            MediaStore.Audio.Media.DATE_MODIFIED,
            MediaStore.Audio.Media.SIZE,
        )
        // Per-track album artist (and a real disc number) only exist from Android 11
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            columns.add(MediaStore.Audio.AudioColumns.ALBUM_ARTIST)
        }
        val selection = StringBuilder()
        val args = mutableListOf<String>()
        val roots = folders.map { it.trimEnd('/') }.filter { it.isNotEmpty() }
        // Only the folders the user picked: an empty list must not mean "the whole device"
        if (roots.isEmpty()) return emptyList()
        roots.forEachIndexed { i, root ->
            if (i > 0) selection.append(" OR ")
            selection.append("${MediaStore.Audio.Media.DATA} LIKE ? ESCAPE '\\'")
            args.add(escapeLike(root) + "/%")
        }

        val out = mutableListOf<Map<String, Any?>>()
        val cursor = contentResolver.query(
            uri,
            columns.toTypedArray(),
            selection.toString(),
            args.toTypedArray(),
            "${MediaStore.Audio.Media.DATA} ASC",
        ) ?: return out
        cursor.use { c ->
            val data = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
            val title = c.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artist = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val album = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val duration = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            val track = c.getColumnIndexOrThrow(MediaStore.Audio.Media.TRACK)
            val year = c.getColumnIndexOrThrow(MediaStore.Audio.Media.YEAR)
            val modified = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_MODIFIED)
            val size = c.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
            val albumArtist = c.getColumnIndex(MediaStore.Audio.AudioColumns.ALBUM_ARTIST)
            while (c.moveToNext()) {
                val path = c.getString(data)
                if (path.isNullOrEmpty()) continue
                // Multi-disc albums encode the disc number as track / 1000
                val trackNo = c.getInt(track)
                out.add(
                    mapOf(
                        "path" to path,
                        "title" to (c.getString(title) ?: ""),
                        "artist" to (c.getString(artist) ?: ""),
                        "album" to (c.getString(album) ?: ""),
                        "albumArtist" to
                            (if (albumArtist >= 0) c.getString(albumArtist) else null).orEmpty(),
                        "duration" to c.getLong(duration),
                        "disc" to trackNo / 1000,
                        "number" to trackNo % 1000,
                        "year" to c.getInt(year),
                        // DATE_MODIFIED is in seconds
                        "modified" to c.getLong(modified) * 1000L,
                        "size" to c.getLong(size),
                    )
                )
            }
        }
        return out
    }

    /** Escapes LIKE wildcards so a folder name with %, _ or \ still matches literally. */
    private fun escapeLike(s: String): String =
        s.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 7303) {
            pendingRecord?.success(
                grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED
            )
            pendingRecord = null
            return
        }
        if (requestCode == 7302) {
            pendingNotification?.success(
                grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED
            )
            pendingNotification = null
            return
        }
        if (requestCode != 7301) return
        // Only the audio permission decides whether scanning may proceed
        pending?.success(grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED)
        pending = null
    }
}
