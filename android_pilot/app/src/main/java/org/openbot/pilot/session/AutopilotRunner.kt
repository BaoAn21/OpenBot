package org.openbot.pilot.session

import android.content.Context
import android.graphics.Bitmap
import android.os.SystemClock
import android.util.Log
import android.util.Size
import java.io.File
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import org.openbot.pilot.adas.AebMode
import org.openbot.pilot.adas.FloorMask
import org.openbot.pilot.adas.LaneDeparture
import org.openbot.pilot.adas.ObstacleBrake
import org.openbot.pilot.adas.ObstacleStop
import org.openbot.pilot.adas.ReverseBrake
import org.openbot.pilot.inference.Backend
import org.openbot.pilot.inference.Engine
import org.openbot.pilot.inference.FloorEngine
import org.openbot.pilot.inference.LiteRtEngine
import org.openbot.pilot.model.FrameHistory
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

/** The two models of the Autopilot Session; the indicator picks: REVERSE backward, else forward. */
enum class Direction {
    FORWARD,
    BACKWARD,
}

/** One inferred frame, for the screen. */
data class FrameResult(
    /** "model", "human" (takeover), "pause" (direction switch), "off", "no fwd/bwd model". */
    val source: String,
    val direction: Direction,
    /** Null without a model for this direction, or before a stack has frames. */
    val prediction: Control?,
    val sent: Control?,
    val inferenceMs: Float,
    val frameSize: Size,
    /** A copy of the model's input crop (the newest frame of a stack), else the floor model's. */
    val input: Bitmap?,
    /** For a stack: its offsets and the time it spans. */
    val detail: String,
    /** The floor model's classes as ARGB, to draw over [input]; null without a floor model. */
    val floorOverlay: Bitmap? = null,
    /** [ObstacleStop.freeRows] of this frame; null without a floor model. */
    val freeRows: Float? = null,
    /** The obstacle stop holds; what that does depends on the [AebMode]. */
    val obstacle: Boolean = false,
    /** In the reverse-thrust pulse ([ReverseBrake]). */
    val braking: Boolean = false,
    /** Lane departure warning: -1 left, 1 right, 0 none (always 0 with it switched off). */
    val laneSide: Int = 0,
    val floorMs: Float = 0f,
    /** The floor model and the engine it runs on; null without one. */
    val floorModel: String? = null,
    val floorBackend: String? = null,
    // For the run log ([RunLog]).
    /** When the camera frame arrived, [SystemClock.elapsedRealtimeNanos]. */
    val frameNs: Long = 0,
    /** Camera frames since the previous inferred one: 1 = none skipped while inference was busy. */
    val cameraFrames: Int = 1,
    val autopilot: Boolean = false,
    /** The indicator value fed to the model. */
    val cmd: Int = 0,
    /** The active model and the engine it runs on; null without one. */
    val model: String? = null,
    val backend: String? = null,
    /** Camera thread: this frame's crops (into the histories, the model's and the floor model's input). */
    val cropMs: Float = 0f,
    /** The driving model's floats or stack packing. */
    val prepMs: Float = 0f,
    /** Around [Engine.predict]: input write, run, output read ([inferenceMs] leaves out the write). */
    val predictMs: Float = 0f,
    /** Frame arrival to the command handed to the vehicle. */
    val totalMs: Float = 0f,
)

/**
 * Runs the Autopilot Session's forward and backward models on camera frames and, with autopilot on,
 * drives with the one the indicator picks. The active model runs on every frame it keeps up with,
 * autopilot on or off, so its prediction shows on the bench. One inference thread owns the engines.
 *
 * Driving rules of the old AutopilotSessionFragment: on every direction switch the car stands still
 * for [SWITCH_PAUSE_MS] before the other model drives; the throttle is clamped to >= 0 forward and
 * <= 0 backward (the switch decides the direction, the model only how much); moving the stick takes
 * over until it has been centred for [TAKEOVER_RELEASE_MS]; a "steeronly" model gets throttle 0
 * under MODEL. A frame-stack model (CMDNAV_SEQ) gets its own [FrameHistory], fed every camera
 * frame on the camera thread, so its stack holds frames of the ages it was trained with.
 *
 * Obstacle stop: an optional floor model (policy/pushpush's U-Net) runs on every inferred frame,
 * before the driving model, and [ObstacleStop] decides from its mask. In [AebMode.BRAKE] every
 * command that goes out passes [limit] ([ObstacleBrake]): when it starts holding while the car
 * drives forward, a short full-reverse pulse ([ReverseBrake], the ESC in F/R mode has no brake),
 * then a forward throttle becomes 0, under the model, a takeover and manual driving alike. The same
 * mask feeds the lane departure warning ([LaneDeparture]), which only warns.
 */
class AutopilotRunner(
    private val context: Context,
    private val vehicle: Vehicle,
    private val listener: Listener,
) {

    interface Listener {
        /** [note] says why it runs on the CPU when another backend was asked for; else null. */
        fun onModelLoaded(direction: Direction, name: String, label: String, detail: String, note: String?)

        fun onModelError(direction: Direction, name: String, message: String)

        fun onFloorLoaded(name: String, label: String, note: String?)

        fun onFloorError(name: String, message: String)

        fun onFrame(result: FrameResult)
    }

    /** A loaded model. Immutable apart from [crop], which only the camera thread touches. */
    private class Slot(
        val engine: Engine,
        val name: String,
        val width: Int,
        val height: Int,
        /** Frame-stack models only. */
        val history: FrameHistory?,
        val agesMs: FloatArray,
        val offsets: IntArray,
    ) {
        val steerOnly = name.contains("steeronly")
        val numPixels = width * height
        val pixels = IntArray(numPixels)
        val stack = Array(agesMs.size) { IntArray(numPixels) }
        val floats = FloatArray(numPixels * 3 * agesMs.size)

        /** Camera thread only. */
        var crop: Preprocess.Crop? = null
    }

    /** The loaded floor model, with its buffers. */
    private class FloorSlot(val engine: FloorEngine, val name: String) {
        val pixels = IntArray(FloorMask.PIXELS)
        val floats = FloatArray(FloorMask.PIXELS * 3)
        val mask = ByteArray(FloorMask.PIXELS)
        val argb = IntArray(FloorMask.PIXELS)

        /** Camera thread only. */
        var crop: Preprocess.Crop? = null
    }

    private val executor = Executors.newSingleThreadExecutor { Thread(it, "inference") }
    private val busy = AtomicBoolean(false)

    // Camera thread only: frames seen, and that count at the last inferred one.
    private var cameraFrames = 0
    private var cameraFramesInferred = 0

    @Volatile
    private var forward: Slot? = null

    @Volatile
    private var backward: Slot? = null

    @Volatile
    private var floor: FloorSlot? = null

    // Inference thread only.
    private var lastReverse = false
    private var switchUntilMs = 0L
    private val obstacleStop = ObstacleStop()
    private val reverseBrake = ReverseBrake()
    private val laneDeparture = LaneDeparture()

    @Volatile
    var laneWarningOn = true

    /** Manual driving: the stop held in BRAKE on the previous frame ([ObstacleBrake.manual]). */
    private var manualHeld = false

    @Volatile
    var aebMode = AebMode.WARN

    /** Whether the obstacle stop holds; false without a floor model. */
    @Volatile
    var obstacleStopped = false
        private set

    /** Reverse pulse length at full throttle, ms; 0 = coast. */
    var brakePulseMsAtFull: Int
        get() = reverseBrake.pulseMsAtFull
        set(value) {
            reverseBrake.pulseMsAtFull = value
        }

    /** [control] as it may go to the car now, under the obstacle stop. Any thread. */
    fun limit(control: Control) =
        ObstacleBrake.limit(control, aebMode, obstacleStopped, reverseBrake.braking(SystemClock.elapsedRealtime()))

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
    fun load(direction: Direction, file: File, backend: Backend) {
        if (executor.isShutdown) return
        executor.execute {
            setSlot(direction, null)?.engine?.close()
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
                if (e.inputChannels % 3 != 0) {
                    e.close()
                    throw IllegalArgumentException("Input depth ${e.inputChannels} is not a multiple of 3")
                }
                val seqLen = e.inputChannels / 3
                val offsets = if (seqLen > 1) FrameHistory.seqOffsets(file.name, seqLen) else intArrayOf(0)
                val slot =
                    Slot(
                        engine = e,
                        name = file.nameWithoutExtension,
                        width = e.inputWidth,
                        height = e.inputHeight,
                        // Room for the deepest offset several times over, as in the old app.
                        history = if (seqLen > 1) FrameHistory(offsets.last() * 3 + 5, e.inputWidth * e.inputHeight) else null,
                        agesMs = FloatArray(seqLen) { offsets[it] * FrameHistory.DATASET_FRAME_PERIOD_MS },
                        offsets = offsets,
                    )
                setSlot(direction, slot)
                val detail =
                    "input ${e.inputWidth}x${e.inputHeight}" +
                        if (seqLen > 1) ", stack of $seqLen, offsets ${offsets.joinToString("-")}" else ""
                listener.onModelLoaded(direction, slot.name, e.label, detail, note)
            } catch (e: Exception) {
                Log.w(TAG, "Cannot load ${file.name}", e)
                listener.onModelError(direction, file.nameWithoutExtension, e.message ?: e.toString())
            }
        }
    }

    fun unload(direction: Direction) {
        if (executor.isShutdown) return
        executor.execute { setSlot(direction, null)?.engine?.close() }
    }

    /** Loads the obstacle stop's floor model on [backend]; on the CPU if that can't run it, as [load]. */
    fun loadFloor(file: File, backend: Backend) {
        if (executor.isShutdown) return
        executor.execute {
            closeFloor()
            try {
                var note: String? = null
                val e =
                    try {
                        FloorEngine(context, file, backend)
                    } catch (failed: Exception) {
                        if (backend == Backend.CPU) throw failed
                        Log.w(TAG, "${file.name} on $backend failed, using the CPU", failed)
                        note = "$backend can't run it: ${failed.message ?: failed}"
                        FloorEngine(context, file, Backend.CPU)
                    }
                floor = FloorSlot(e, file.nameWithoutExtension)
                listener.onFloorLoaded(file.nameWithoutExtension, e.label, note)
            } catch (e: Exception) {
                Log.w(TAG, "Cannot load ${file.name} as a floor model", e)
                listener.onFloorError(file.nameWithoutExtension, e.message ?: e.toString())
            }
        }
    }

    fun unloadFloor() {
        if (executor.isShutdown) return
        executor.execute { closeFloor() }
    }

    /** Inference thread. Without a floor model nothing holds the car. */
    private fun closeFloor() {
        floor?.engine?.close()
        floor = null
        obstacleStop.reset()
        reverseBrake.reset()
        laneDeparture.reset()
        obstacleStopped = false
    }

    /** Swaps the slot, returning the old one. Inference thread. */
    private fun setSlot(direction: Direction, slot: Slot?): Slot? {
        val old = if (direction == Direction.FORWARD) forward else backward
        if (direction == Direction.FORWARD) forward = slot else backward = slot
        return old
    }

    fun setEnabled(on: Boolean) {
        enabled = on
        humanUntilMs = 0
        if (executor.isShutdown) return
        executor.execute {
            if (on) {
                // The run starts in whichever direction the indicator says, without a pause: the
                // car is standing still anyway.
                lastReverse = isReversing()
                switchUntilMs = 0
            } else {
                // Behind a frame in flight, so that frame's command can't follow the stop.
                vehicle.setControl(Control.STOP)
            }
        }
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

    /**
     * Camera thread. Every frame goes into the frame-stack models' histories (both directions, so a
     * switch finds a full stack); inference runs unless the previous frame is still in flight.
     */
    fun onFrame(frame: Bitmap) {
        if (executor.isShutdown) return
        val frameNs = SystemClock.elapsedRealtimeNanos()
        cameraFrames++
        val fwd = forward
        val bwd = backward
        val nowMs = SystemClock.elapsedRealtime()
        fwd?.history?.add(nowMs, crop(fwd, frame))
        bwd?.history?.add(nowMs, crop(bwd, frame))
        if (!busy.compareAndSet(false, true)) return
        val reverse = isReversing()
        val slot = if (reverse) bwd else fwd
        // A single-frame model's input is cropped here, from this frame, before the next arrives.
        val input = if (slot != null && slot.history == null) crop(slot, frame) else null
        val flr = floor
        val floorInput = flr?.let { cropFloor(it, frame) }
        val frameSize = Size(frame.width, frame.height)
        val frames = cameraFrames - cameraFramesInferred
        cameraFramesInferred = cameraFrames
        val cropMs = (SystemClock.elapsedRealtimeNanos() - frameNs) / 1e6f
        executor.execute {
            try {
                drive(slot, input, flr, floorInput, reverse, frameSize, frameNs, frames, cropMs)
            } catch (e: Exception) {
                Log.w(TAG, "Inference failed", e)
            } finally {
                busy.set(false)
            }
        }
    }

    private fun crop(slot: Slot, frame: Bitmap): Bitmap {
        var c = slot.crop
        if (c == null || c.frameWidth != frame.width || c.frameHeight != frame.height) {
            c = Preprocess.Crop(frame.width, frame.height, slot.width, slot.height, sensorOrientation)
            slot.crop = c
        }
        return c.from(frame)
    }

    /** The floor model's input: the same crop as a driving model's. Camera thread. */
    private fun cropFloor(slot: FloorSlot, frame: Bitmap): Bitmap {
        var c = slot.crop
        if (c == null || c.frameWidth != frame.width || c.frameHeight != frame.height) {
            c = Preprocess.Crop(frame.width, frame.height, FloorMask.WIDTH, FloorMask.HEIGHT, sensorOrientation)
            slot.crop = c
        }
        return c.from(frame)
    }

    private fun isReversing() = vehicle.indicator == Indicator.REVERSE

    private fun drive(
        slot: Slot?,
        input: Bitmap?,
        flr: FloorSlot?,
        floorInput: Bitmap?,
        reverse: Boolean,
        frameSize: Size,
        frameNs: Long,
        cameraFrames: Int,
        cropMs: Float,
    ) {
        val nowMs = SystemClock.elapsedRealtime()
        val cmd = vehicle.indicator.value
        if (reverse != lastReverse) {
            lastReverse = reverse
            switchUntilMs = nowMs + SWITCH_PAUSE_MS
            Log.i(TAG, "Switched to the ${if (reverse) "backward" else "forward"} model")
        }
        val direction = if (reverse) Direction.BACKWARD else Direction.FORWARD

        // The obstacle stop first, so this frame's command already obeys it.
        var floorOverlay: Bitmap? = null
        var freeRows: Float? = null
        var laneSide = 0
        if (flr != null && floorInput != null && flr.engine === floor?.engine) {
            Preprocess.toFloats(floorInput, flr.pixels, flr.floats)
            flr.engine.segment(flr.floats, flr.mask)
            val free = ObstacleStop.freeRows(flr.mask)
            // The throttle out before this frame: how fast the car went when the stop started.
            val forwardThrottle = vehicle.control.throttle
            obstacleStopped = obstacleStop.update(free, nowMs)
            reverseBrake.update(obstacleStopped, forwardThrottle, aebMode, nowMs)
            val lane = laneDeparture.update(flr.mask, vehicle.indicator.value, nowMs)
            if (laneWarningOn) laneSide = lane
            freeRows = free
            FloorMask.overlay(flr.mask, flr.argb)
            floorOverlay = Bitmap.createBitmap(flr.argb, FloorMask.WIDTH, FloorMask.HEIGHT, Bitmap.Config.ARGB_8888)
        }

        // The active model's prediction, if it has one for this frame.
        var prediction: Control? = null
        var shown: Bitmap? = null
        var detail = ""
        var prepMs = 0f
        var predictMs = 0f
        if (slot != null && slot.engine === (if (reverse) backward else forward)?.engine) {
            val history = slot.history
            val prepStart = System.nanoTime()
            val spanMs = history?.fill(slot.agesMs, slot.stack) ?: 0L
            // Nothing recorded yet only right after loading: no prediction, stand still.
            val ready = if (history != null) spanMs >= 0 else input != null
            if (ready) {
                if (history != null) Preprocess.stackToFloats(slot.stack, slot.floats)
                else Preprocess.toFloats(input!!, slot.pixels, slot.floats)
                prepMs = (System.nanoTime() - prepStart) / 1e6f
                val predictStart = System.nanoTime()
                val out = slot.engine.predict(slot.floats, cmd.toFloat())
                predictMs = (System.nanoTime() - predictStart) / 1e6f
                prediction = Control.clamped(out[0] * Control.MAX, out[1] * Control.MAX)
                if (history != null) {
                    detail = "stack ${slot.offsets.joinToString("-")}, span $spanMs ms"
                    shown = Bitmap.createBitmap(slot.stack.last(), slot.width, slot.height, Bitmap.Config.ARGB_8888)
                } else {
                    shown = input!!.copy(Bitmap.Config.ARGB_8888, false)
                }
            }
        }

        val source: String
        var sent: Control? = null
        when {
            !enabled -> {
                source = "off"
                // Manual driving: the stick may stand still, so the stop acts here too; stick moves
                // go through [limit] as they come.
                val braking = reverseBrake.braking(nowMs)
                sent = ObstacleBrake.manual(humanControl, vehicle.control, aebMode, obstacleStopped, braking, manualHeld)
                manualHeld = aebMode == AebMode.BRAKE && obstacleStopped
            }
            nowMs < humanUntilMs -> {
                // You drive; re-sent every frame so nothing else overwrites it.
                source = "human"
                sent = limit(humanControl)
            }
            nowMs < switchUntilMs -> {
                // Let the car stop before the other model drives.
                source = "pause"
                sent = Control.STOP
            }
            slot == null || prediction == null -> {
                source = if (slot == null) (if (reverse) "no bwd model" else "no fwd model") else "filling stack"
                sent = Control.STOP
            }
            else -> {
                source = "model"
                sent = limit(Control(prediction.steering, throttleFor(prediction, reverse, slot)))
            }
        }
        if (sent != null) vehicle.setControl(sent)
        val totalMs = (SystemClock.elapsedRealtimeNanos() - frameNs) / 1e6f
        if (shown == null && floorOverlay != null) shown = floorInput?.copy(Bitmap.Config.ARGB_8888, false)
        listener.onFrame(
            FrameResult(
                source = source,
                direction = direction,
                prediction = prediction,
                sent = sent,
                inferenceMs = if (prediction != null) slot!!.engine.lastInferenceMs else 0f,
                frameSize = frameSize,
                input = shown,
                detail = detail,
                floorOverlay = floorOverlay,
                freeRows = freeRows,
                obstacle = freeRows != null && obstacleStopped,
                braking = freeRows != null && aebMode == AebMode.BRAKE && reverseBrake.braking(nowMs),
                laneSide = laneSide,
                floorMs = if (freeRows != null) flr!!.engine.lastInferenceMs else 0f,
                floorModel = if (freeRows != null) flr!!.name else null,
                floorBackend = if (freeRows != null) flr!!.engine.label else null,
                frameNs = frameNs,
                cameraFrames = cameraFrames,
                autopilot = enabled,
                cmd = cmd,
                model = slot?.name,
                backend = slot?.engine?.label,
                cropMs = cropMs,
                prepMs = prepMs,
                predictMs = predictMs,
                totalMs = totalMs,
            )
        )
    }

    /**
     * The throttle sent while a model drives. Clamped to the direction: the cil models' output is
     * linear, and with the ESC in F/R mode a small throttle of the wrong sign would change direction
     * in the middle of a run.
     */
    private fun throttleFor(prediction: Control, reverse: Boolean, slot: Slot): Float {
        val throttle =
            when (throttleMode) {
                ThrottleMode.FIXED -> if (reverse) -fixedThrottle.toFloat() else fixedThrottle.toFloat()
                ThrottleMode.MANUAL -> humanControl.throttle
                // A steering-only model's throttle output is untrained: stand still instead.
                ThrottleMode.MODEL -> if (slot.steerOnly) 0f else prediction.throttle
            }
        return if (reverse) throttle.coerceAtMost(0f) else throttle.coerceAtLeast(0f)
    }

    fun release() {
        if (executor.isShutdown) return
        executor.execute {
            setSlot(Direction.FORWARD, null)?.engine?.close()
            setSlot(Direction.BACKWARD, null)?.engine?.close()
            closeFloor()
        }
        executor.shutdown()
    }

    companion object {
        private const val TAG = "AutopilotRunner"
        const val TAKEOVER_RELEASE_MS = 300L

        /** How long the car stands still on a switch before the other model drives. */
        const val SWITCH_PAUSE_MS = 500L

        /** The old Session's FIXED default: about the median forward throttle of the recordings. */
        const val FIXED_THROTTLE_DEFAULT = 130
        const val FIXED_THROTTLE_STEP = 10
    }
}
