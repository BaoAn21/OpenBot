package org.openbot.pilot.session

import android.content.Context
import android.graphics.Bitmap
import android.os.SystemClock
import android.util.Log
import android.util.Size
import java.io.File
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import org.openbot.pilot.inference.Backend
import org.openbot.pilot.inference.Engine
import org.openbot.pilot.inference.LiteRtEngine
import org.openbot.pilot.model.Preprocess
import org.openbot.pilot.vehicle.Control
import org.openbot.pilot.vehicle.Indicator
import org.openbot.pilot.vehicle.Vehicle

/** Who sets the throttle while the model drives; the model always steers. As the old Session. */
enum class ThrottleMode {
    MODEL,
    FIXED,
    MANUAL,
}

/** One inferred frame, for the screen. */
data class FrameResult(
    /** "model", "human" (takeover), "off" (autopilot off, prediction only), "no bwd model". */
    val source: String,
    val prediction: Control,
    val sent: Control?,
    val inferenceMs: Float,
    val processingMs: Long,
    val frameSize: Size,
    /** A copy of the model's input crop. */
    val input: Bitmap,
)

/**
 * Runs the model on camera frames and, with autopilot on, drives with it. The model runs on every
 * frame it can keep up with whether autopilot is on or not, so its prediction shows on the bench.
 * One inference thread owns the engine: load, run and close all happen there.
 *
 * Driving rules of the old Autopilot Session: the throttle never changes direction (clamped to
 * >= 0 here, forward only for now), moving the stick takes over until it has been centred for
 * [TAKEOVER_RELEASE_MS], and a "steeronly" model gets throttle 0 under MODEL.
 */
class AutopilotRunner(
    private val context: Context,
    private val vehicle: Vehicle,
    private val listener: Listener,
) {

    interface Listener {
        /** [note] says why it runs on the CPU when another backend was asked for; else null. */
        fun onModelLoaded(name: String, label: String, inputSize: Size, note: String?)

        fun onModelError(name: String, message: String)

        fun onFrame(result: FrameResult)
    }

    private val executor = Executors.newSingleThreadExecutor { Thread(it, "inference") }
    private val busy = AtomicBoolean(false)

    // Inference thread only.
    private var engine: Engine? = null
    private var modelName = ""
    private var pixels = IntArray(0)
    private var floats = FloatArray(0)

    // Camera thread only.
    private var crop: Preprocess.Crop? = null

    /** The loaded model's input size; null while none is loaded. */
    @Volatile
    private var inputSize: Size? = null

    @Volatile
    var enabled = false
        private set

    @Volatile
    var throttleMode = ThrottleMode.FIXED

    @Volatile
    var fixedThrottle = FIXED_THROTTLE_DEFAULT

    /** The old app's `90 - screen rotation`; 0 in landscape. */
    @Volatile
    var sensorOrientation = 0

    @Volatile
    private var humanControl = Control.STOP

    @Volatile
    private var humanUntilMs = 0L

    /** Loads on [backend]; if GPU or NPU can't run the whole model, on the CPU, saying why. */
    fun load(file: File, backend: Backend) {
        if (executor.isShutdown) return
        executor.execute {
            engine?.close()
            engine = null
            inputSize = null
            try {
                var note: String? = null
                val e =
                    try {
                        LiteRtEngine(context, file, backend)
                    } catch (failed: Exception) {
                        if (backend == Backend.CPU) throw failed
                        Log.w(TAG, "${file.name} on $backend failed, using the CPU", failed)
                        note = "$backend can't run it: ${failed.message ?: failed}"
                        LiteRtEngine(context, file, Backend.CPU)
                    }
                if (e.inputChannels != 3) {
                    e.close()
                    throw IllegalArgumentException("Frame-stack model (${e.inputChannels} channels); comes later")
                }
                engine = e
                modelName = file.nameWithoutExtension
                pixels = IntArray(e.inputWidth * e.inputHeight)
                floats = FloatArray(e.inputWidth * e.inputHeight * 3)
                val size = Size(e.inputWidth, e.inputHeight)
                inputSize = size
                listener.onModelLoaded(modelName, e.label, size, note)
            } catch (e: Exception) {
                Log.w(TAG, "Cannot load ${file.name}", e)
                listener.onModelError(file.nameWithoutExtension, e.message ?: e.toString())
            }
        }
    }

    fun setEnabled(on: Boolean) {
        enabled = on
        humanUntilMs = 0
        // Queued behind a frame in flight, so that frame's command can't follow the stop.
        if (!on && !executor.isShutdown) executor.execute { vehicle.setControl(Control.STOP) }
    }

    /**
     * A gamepad command. Returns true if it should go to the car right away: always with autopilot
     * off, and with it on when it takes over (under MANUAL throttle only steering takes over).
     */
    fun onHuman(control: Control): Boolean {
        humanControl = control
        if (!enabled) return true
        val takesOver = control.steering != 0f || (throttleMode != ThrottleMode.MANUAL && control.throttle != 0f)
        if (takesOver) {
            humanUntilMs = Long.MAX_VALUE
            return true
        }
        if (humanUntilMs == Long.MAX_VALUE) humanUntilMs = SystemClock.elapsedRealtime() + TAKEOVER_RELEASE_MS
        return false
    }

    /** Camera thread. Skips the frame while the previous one is still being inferred. */
    fun onFrame(frame: Bitmap) {
        val size = inputSize ?: return
        if (executor.isShutdown || !busy.compareAndSet(false, true)) return
        val start = SystemClock.elapsedRealtime()
        var c = crop
        if (c == null || c.frameWidth != frame.width || c.frameHeight != frame.height ||
            c.bitmap.width != size.width || c.bitmap.height != size.height
        ) {
            c = Preprocess.Crop(frame.width, frame.height, size.width, size.height, sensorOrientation)
            crop = c
        }
        val input = c.from(frame)
        val frameSize = Size(frame.width, frame.height)
        executor.execute {
            try {
                drive(input, frameSize, start)
            } catch (e: Exception) {
                Log.w(TAG, "Inference failed", e)
            } finally {
                busy.set(false)
            }
        }
    }

    private fun drive(input: Bitmap, frameSize: Size, startMs: Long) {
        val e = engine ?: return
        if (input.width != e.inputWidth || input.height != e.inputHeight) return // model just changed
        Preprocess.toFloats(input, pixels, floats)
        val out = e.predict(floats, vehicle.indicator.value.toFloat())
        val prediction = Control.clamped(out[0] * Control.MAX, out[1] * Control.MAX)

        val source: String
        var sent: Control? = null
        when {
            !enabled -> source = "off"
            SystemClock.elapsedRealtime() < humanUntilMs -> {
                // You drive; re-sent every frame so nothing else overwrites it.
                source = "human"
                sent = humanControl
            }
            vehicle.indicator == Indicator.REVERSE -> {
                source = "no bwd model"
                sent = Control.STOP
            }
            else -> {
                source = "model"
                sent = Control(prediction.steering, throttleFor(prediction))
            }
        }
        if (sent != null) vehicle.setControl(sent)
        listener.onFrame(
            FrameResult(
                source,
                prediction,
                sent,
                e.lastInferenceMs,
                SystemClock.elapsedRealtime() - startMs,
                frameSize,
                input.copy(Bitmap.Config.ARGB_8888, false),
            )
        )
    }

    private fun throttleFor(prediction: Control): Float =
        when (throttleMode) {
            ThrottleMode.FIXED -> fixedThrottle.toFloat()
            ThrottleMode.MANUAL -> humanControl.throttle
            // A steering-only model's throttle output is untrained: stand still instead.
            ThrottleMode.MODEL -> if (modelName.contains("steeronly")) 0f else prediction.throttle
        }.coerceAtLeast(0f)

    fun release() {
        if (executor.isShutdown) return
        executor.execute {
            engine?.close()
            engine = null
        }
        executor.shutdown()
    }

    companion object {
        private const val TAG = "AutopilotRunner"
        const val TAKEOVER_RELEASE_MS = 300L

        /** The old Session's FIXED default: about the median forward throttle of the recordings. */
        const val FIXED_THROTTLE_DEFAULT = 130
        const val FIXED_THROTTLE_STEP = 10
    }
}
