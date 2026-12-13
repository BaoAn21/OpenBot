package org.openbot.pilot.session

import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.PowerManager
import android.os.SystemClock
import android.provider.MediaStore
import android.util.Log
import java.io.BufferedWriter
import java.io.File
import java.io.FileOutputStream
import java.io.OutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors

/**
 * The Logging switch: a CSV per run in Documents/OpenBot (next to the old app's autopilot zips),
 * `#` lines saying what ran, then a row per inferred frame, autopilot on or off, for comparing
 * models and backends (policy/pilot_log.py). Rows are written on their own thread, so inference
 * never waits for the disk, and flushed every second, so a crash loses at most that.
 */
class RunLog(private val context: Context, private val onError: (String) -> Unit) {

    private val executor = Executors.newSingleThreadExecutor { Thread(it, "log") }

    /** Set by [start] and [stop] on the caller's thread, so [write] needs no hop to check it. */
    @Volatile
    private var open = false

    @Volatile
    var rows = 0
        private set

    // Log thread only.
    private var writer: BufferedWriter? = null
    private var startNs = 0L
    private var lastFlushNs = 0L
    private var lastSensorsNs = 0L
    private var thermal = -1
    private var batteryC = Float.NaN

    /** Opens a new file with [header] as `#` lines; returns where it goes, for the screen. */
    fun start(header: List<String>): String {
        stop()
        val name = "pilot_${SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(Date())}.csv"
        val where = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) "Documents/OpenBot/$name" else "files/logs/$name"
        open = true
        rows = 0
        val startedNs = SystemClock.elapsedRealtimeNanos()
        executor.execute {
            try {
                val w = openStream(name).bufferedWriter()
                header.forEach { w.write("# $it\n") }
                w.write(COLUMNS + "\n")
                writer = w
                startNs = startedNs
                lastFlushNs = startedNs
                lastSensorsNs = 0
            } catch (e: Exception) {
                Log.w(TAG, "Cannot open $name", e)
                open = false
                onError(e.message ?: e.toString())
            }
        }
        return where
    }

    /** One row; nothing while closed. Any thread. */
    fun write(r: FrameResult) {
        if (!open) return
        executor.execute {
            val w = writer ?: return@execute
            // A frame that arrived before the log started.
            if (r.frameNs < startNs) return@execute
            try {
                if (r.frameNs - lastSensorsNs >= SENSOR_PERIOD_NS) {
                    lastSensorsNs = r.frameNs
                    readSensors()
                }
                w.write(row(r))
                rows++
                if (r.frameNs - lastFlushNs >= FLUSH_PERIOD_NS) {
                    lastFlushNs = r.frameNs
                    w.flush()
                }
            } catch (e: Exception) {
                Log.w(TAG, "Cannot write the log", e)
                open = false
                closeWriter()
                onError(e.message ?: e.toString())
            }
        }
    }

    /** Closes the file behind the rows already queued. */
    fun stop() {
        open = false
        if (!executor.isShutdown) executor.execute { closeWriter() }
    }

    fun release() {
        stop()
        executor.shutdown()
    }

    private fun closeWriter() {
        runCatching { writer?.close() }.onFailure { Log.w(TAG, "Cannot close the log", it) }
        writer = null
    }

    /** Documents/OpenBot through MediaStore, which needs no storage permission from Android 10 on. */
    private fun openStream(name: String): OutputStream {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values =
                ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, name)
                    put(MediaStore.MediaColumns.MIME_TYPE, "text/csv")
                    put(MediaStore.MediaColumns.RELATIVE_PATH, "${Environment.DIRECTORY_DOCUMENTS}/OpenBot")
                }
            val resolver = context.contentResolver
            val uri =
                resolver.insert(MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY), values)
                    ?: error("MediaStore refused $name")
            return resolver.openOutputStream(uri) ?: error("Cannot open $uri")
        }
        // Before Android 10 a public folder needs the storage permission; the app's own one doesn't.
        val dir = File(context.getExternalFilesDir(null) ?: context.filesDir, "logs").apply { mkdirs() }
        return FileOutputStream(File(dir, name))
    }

    /** Thermal status (0 none .. 6 shutdown, -1 unknown) and battery temperature, once a second. */
    private fun readSensors() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            thermal = (context.getSystemService(Context.POWER_SERVICE) as PowerManager).currentThermalStatus
        }
        val battery = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val tenths = battery?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, Int.MIN_VALUE) ?: Int.MIN_VALUE
        batteryC = if (tenths == Int.MIN_VALUE) Float.NaN else tenths / 10f
    }

    private fun row(r: FrameResult): String {
        val f = { v: Float -> String.format(Locale.US, "%.2f", v) }
        val c = { v: Float? -> v?.let { String.format(Locale.US, "%.1f", it) } ?: "" }
        return listOf(
            String.format(Locale.US, "%.1f", (r.frameNs - startNs) / 1e6),
            r.cameraFrames.toString(),
            if (r.autopilot) "1" else "0",
            r.source,
            r.direction.name.lowercase(),
            r.cmd.toString(),
            clean(r.model),
            clean(r.backend),
            f(r.cropMs),
            f(r.prepMs),
            if (r.prediction != null) f(r.predictMs) else "",
            if (r.prediction != null) f(r.inferenceMs) else "",
            if (r.freeRows != null) f(r.floorMs) else "",
            f(r.totalMs),
            c(r.prediction?.steering),
            c(r.prediction?.throttle),
            c(r.sent?.steering),
            c(r.sent?.throttle),
            c(r.freeRows),
            if (r.obstacle) "1" else "0",
            if (r.braking) "1" else "0",
            r.laneSide.toString(),
            thermal.toString(),
            if (batteryC.isNaN()) "" else c(batteryC),
            clean(r.floorModel),
            clean(r.floorBackend),
        ).joinToString(",", postfix = "\n")
    }

    /** Keeps a name in its column. */
    private fun clean(s: String?) = s?.replace(',', '_') ?: ""

    companion object {
        private const val TAG = "RunLog"
        private const val FLUSH_PERIOD_NS = 1_000_000_000L
        private const val SENSOR_PERIOD_NS = 1_000_000_000L

        const val COLUMNS =
            "t_ms,cam_frames,autopilot,source,direction,cmd,model,backend,crop_ms,prep_ms,predict_ms,run_ms," +
                "floor_ms,total_ms,pred_steering,pred_throttle,steering,throttle,free_rows,obstacle,braking,lane," +
                "thermal,battery_c,floor_model,floor_backend"
    }
}
