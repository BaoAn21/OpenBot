package org.openbot.pilot.session

import android.app.Application
import android.content.Context
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.util.Size
import android.view.KeyEvent
import android.view.MotionEvent
import androidx.core.content.edit
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import org.openbot.pilot.adas.AebMode
import org.openbot.pilot.adas.ReverseBrake
import org.openbot.pilot.inference.Backend
import org.openbot.pilot.input.Gamepad
import org.openbot.pilot.input.GamepadState
import org.openbot.pilot.model.ModelStore
import org.openbot.pilot.vehicle.Control
import org.openbot.pilot.vehicle.Indicator
import org.openbot.pilot.vehicle.SerialLink
import org.openbot.pilot.vehicle.SpeedMode
import org.openbot.pilot.vehicle.Vehicle

/** One direction's model, for the screen. */
data class ModelSlotState(
    val name: String? = null,
    val status: String = "No model",
    val loaded: Boolean = false,
    /** Loaded on the CPU because the chosen backend couldn't run it. */
    val fallback: Boolean = false,
)

/** What the screen shows. */
data class SessionState(
    val usbStatus: String = "Not connected",
    val usbConnected: Boolean = false,
    val steering: Int = 0,
    val sentThrottle: Int = 0,
    val indicator: Indicator = Indicator.OFF,
    val speedMode: SpeedMode = SpeedMode.FAST,
    val lastLine: String = "",
    // Model
    val models: List<String> = emptyList(),
    val forward: ModelSlotState = ModelSlotState(),
    val backward: ModelSlotState = ModelSlotState(),
    val backend: Backend = Backend.CPU,
    val importStatus: String = "",
    // Autopilot
    val autopilot: Boolean = false,
    val throttleMode: ThrottleMode = ThrottleMode.FIXED,
    val fixedThrottle: Int = AutopilotRunner.FIXED_THROTTLE_DEFAULT,
    val source: String = "",
    val direction: Direction = Direction.FORWARD,
    val detail: String = "",
    val prediction: Control? = null,
    val sent: Control? = null,
    val inferenceMs: Float = 0f,
    val fps: Int = 0,
    val frameSize: Size? = null,
    val input: Bitmap? = null,
    // Obstacle stop
    val floor: ModelSlotState = ModelSlotState(),
    val aebMode: AebMode = AebMode.WARN,
    val floorOverlay: Bitmap? = null,
    val freeRows: Float? = null,
    val obstacle: Boolean = false,
    val braking: Boolean = false,
    val laneWarning: Boolean = true,
    val laneSide: Int = 0,
    val brakePulseMs: Int = ReverseBrake.DEFAULT_PULSE_MS_AT_FULL,
    val floorMs: Float = 0f,
    // Run log
    val logging: Boolean = false,
    /** Where the log goes, or went, or why it failed. */
    val logStatus: String = "",
    val logRows: Int = 0,
    // Screen
    val panelOpen: Boolean = true,
)

/** Owns the serial link, the vehicle and the autopilot for the activity's lifetime. */
class SessionViewModel(app: Application) :
    AndroidViewModel(app), SerialLink.Listener, AutopilotRunner.Listener {

    private val prefs = app.getSharedPreferences("pilot", Context.MODE_PRIVATE)
    private val link = SerialLink(app, this)
    private val vehicle = Vehicle(link)
    private val runner = AutopilotRunner(app, vehicle, this)
    private val store = ModelStore(app)
    private val runLog =
        RunLog(app) { message -> _state.update { it.copy(logging = false, logStatus = "Logging failed: $message") } }
    private var manualSpeedMode = SpeedMode.FAST
    private val _state = MutableStateFlow(SessionState())
    val state: StateFlow<SessionState> = _state.asStateFlow()

    // Apart from the screen state: it changes with every stick move.
    private val _gamepad = MutableStateFlow(GamepadState())
    val gamepad: StateFlow<GamepadState> = _gamepad.asStateFlow()

    init {
        runner.throttleMode = ThrottleMode.valueOf(prefs.getString(KEY_THROTTLE, ThrottleMode.FIXED.name)!!)
        runner.fixedThrottle = prefs.getInt(KEY_FIXED, AutopilotRunner.FIXED_THROTTLE_DEFAULT)
        runner.aebMode = AebMode.valueOf(prefs.getString(KEY_AEB, AebMode.WARN.name)!!)
        runner.brakePulseMsAtFull = prefs.getInt(KEY_BRAKE_PULSE, ReverseBrake.DEFAULT_PULSE_MS_AT_FULL)
        runner.laneWarningOn = prefs.getBoolean(KEY_LANE_WARNING, true)
        manualSpeedMode = SpeedMode.valueOf(prefs.getString(KEY_SPEED, SpeedMode.FAST.name)!!)
        vehicle.speedMode = manualSpeedMode
        _state.update {
            it.copy(
                backend = Backend.valueOf(prefs.getString(KEY_BACKEND, Backend.CPU.name)!!),
                speedMode = manualSpeedMode,
                throttleMode = runner.throttleMode,
                fixedThrottle = runner.fixedThrottle,
                aebMode = runner.aebMode,
                brakePulseMs = runner.brakePulseMsAtFull,
                laneWarning = runner.laneWarningOn,
            )
        }
        refreshModels()
        // "model" is where the single-model build kept the forward one.
        (prefs.getString(KEY_MODEL_FWD, null) ?: prefs.getString(KEY_MODEL_OLD, null))
            ?.let { selectModel(Direction.FORWARD, it) }
        prefs.getString(KEY_MODEL_BWD, null)?.let { selectModel(Direction.BACKWARD, it) }
        prefs.getString(KEY_MODEL_FLOOR, null)?.let { selectFloorModel(it) }
    }

    private fun slot(state: SessionState, direction: Direction) =
        if (direction == Direction.FORWARD) state.forward else state.backward

    private fun updateSlot(direction: Direction, change: (ModelSlotState) -> ModelSlotState) {
        _state.update {
            if (direction == Direction.FORWARD) it.copy(forward = change(it.forward))
            else it.copy(backward = change(it.backward))
        }
    }

    // --- USB --------------------------------------------------------------------------------

    fun connect() = link.connect()

    /** Stops the car, then closes the port once the stop has been written. */
    fun disconnect() {
        setAutopilot(false)
        vehicle.setControl(Control.STOP)
        vehicle.afterPendingWrites { link.close() }
    }

    // --- Camera -------------------------------------------------------------------------------

    fun onFrame(frame: Bitmap) = runner.onFrame(frame)

    fun setSensorOrientation(degrees: Int) {
        runner.sensorOrientation = degrees
    }

    // --- Gamepad ------------------------------------------------------------------------------

    fun onJoystick(event: MotionEvent) {
        _gamepad.update { it.withMotion(event) }
        val control = Gamepad.control(event)
        if (runner.onHuman(control)) drive(control)
    }

    fun onGamepadKey(event: KeyEvent) {
        _gamepad.update { it.withKey(event) }
        when (val action = Gamepad.action(event)) {
            is Gamepad.Action.ToggleIndicator -> toggleIndicator(action.indicator)
            Gamepad.Action.SpeedDown -> speedButton(up = false)
            Gamepad.Action.SpeedUp -> speedButton(up = true)
            Gamepad.Action.ToggleAutopilot -> setAutopilot(!runner.enabled)
            Gamepad.Action.TogglePanel -> togglePanel()
            Gamepad.Action.Cross -> setLogging(!_state.value.logging)
            null -> {}
        }
    }

    /** L3/R3: the speed mode, or with autopilot on the fixed throttle, as the old Session. */
    private fun speedButton(up: Boolean) {
        if (!runner.enabled) {
            setSpeedMode(if (up) vehicle.speedMode.up() else vehicle.speedMode.down())
        } else if (runner.throttleMode == ThrottleMode.FIXED) {
            val step = if (up) AutopilotRunner.FIXED_THROTTLE_STEP else -AutopilotRunner.FIXED_THROTTLE_STEP
            setFixedThrottle(runner.fixedThrottle + step)
        }
    }

    // --- Screen -------------------------------------------------------------------------------

    /** Slides the options panel out (full camera view for recordings) or back in. */
    fun togglePanel() {
        _state.update { it.copy(panelOpen = !it.panelOpen) }
    }

    // --- Manual controls ----------------------------------------------------------------------

    /** Pressing the active indicator again turns it off, like a car's stalk. */
    fun toggleIndicator(indicator: Indicator) {
        val next = if (vehicle.indicator == indicator) Indicator.OFF else indicator
        vehicle.setIndicator(next)
        _state.update { it.copy(indicator = next) }
    }

    fun setSpeedMode(mode: SpeedMode) {
        if (runner.enabled) return // autopilot drives at FAST, the throttle mode decides
        manualSpeedMode = mode
        prefs.edit { putString(KEY_SPEED, mode.name) }
        vehicle.speedMode = mode
        // Re-send so the new scale applies without waiting for the next stick move.
        drive(vehicle.control)
        _state.update { it.copy(speedMode = mode) }
    }

    /** Every manual command passes the obstacle stop. */
    private fun drive(control: Control) {
        val limited = runner.limit(control)
        vehicle.setControl(limited)
        _state.update { it.copy(steering = limited.steering.toInt(), sentThrottle = vehicle.sentThrottle) }
    }

    // --- Models -------------------------------------------------------------------------------

    fun refreshModels() {
        _state.update { it.copy(models = store.list().map { f -> f.name }) }
    }

    /** Loads [name] as the [direction] model; null unloads it. */
    fun selectModel(direction: Direction, name: String?) {
        // While loading that direction infers nothing, so the car would keep its last command.
        setAutopilot(false)
        val key = if (direction == Direction.FORWARD) KEY_MODEL_FWD else KEY_MODEL_BWD
        if (name == null) {
            prefs.edit { remove(key) }
            updateSlot(direction) { ModelSlotState() }
            runner.unload(direction)
            return
        }
        val file = store.find(name)
        if (file == null) {
            updateSlot(direction) { ModelSlotState(status = "Not found: $name") }
            return
        }
        prefs.edit { putString(key, name) }
        updateSlot(direction) { ModelSlotState(name = name, status = "Loading…") }
        runner.load(direction, file, _state.value.backend)
    }

    /** Reloads all models on the new backend. */
    fun setBackend(backend: Backend) {
        prefs.edit { putString(KEY_BACKEND, backend.name) }
        _state.update { it.copy(backend = backend) }
        Direction.entries.forEach { d -> slot(_state.value, d).name?.let { selectModel(d, it) } }
        _state.value.floor.name?.let { selectFloorModel(it) }
    }

    // --- Obstacle stop ------------------------------------------------------------------------

    /** Loads [name] as the obstacle stop's floor model; null unloads it. */
    fun selectFloorModel(name: String?) {
        // While it loads nothing watches for obstacles.
        setAutopilot(false)
        if (name == null) {
            prefs.edit { remove(KEY_MODEL_FLOOR) }
            _state.update { it.copy(floor = ModelSlotState(), floorOverlay = null, freeRows = null, obstacle = false) }
            runner.unloadFloor()
            return
        }
        val file = store.find(name)
        if (file == null) {
            _state.update { it.copy(floor = ModelSlotState(status = "Not found: $name")) }
            return
        }
        prefs.edit { putString(KEY_MODEL_FLOOR, name) }
        _state.update { it.copy(floor = ModelSlotState(name = name, status = "Loading…")) }
        runner.loadFloor(file, _state.value.backend)
    }

    fun setLaneWarning(on: Boolean) {
        runner.laneWarningOn = on
        prefs.edit { putBoolean(KEY_LANE_WARNING, on) }
        _state.update { it.copy(laneWarning = on, laneSide = 0) }
    }

    fun setBrakePulse(msAtFull: Int) {
        runner.brakePulseMsAtFull = msAtFull
        prefs.edit { putInt(KEY_BRAKE_PULSE, msAtFull) }
        _state.update { it.copy(brakePulseMs = msAtFull) }
    }

    fun setAebMode(mode: AebMode) {
        runner.aebMode = mode
        prefs.edit { putString(KEY_AEB, mode.name) }
        _state.update { it.copy(aebMode = mode) }
    }

    fun importModel(uri: Uri) {
        viewModelScope.launch {
            try {
                val file = withContext(Dispatchers.IO) { store.import(uri) }
                refreshModels()
                _state.update { it.copy(importStatus = "Imported ${file.name}") }
            } catch (e: Exception) {
                _state.update { it.copy(importStatus = "Import failed: ${e.message}") }
            }
        }
    }

    // --- Autopilot ----------------------------------------------------------------------------

    /** On: the model's throttle goes out unscaled (FAST), as in the old app. Off: stop. */
    fun setAutopilot(on: Boolean) {
        if (on == runner.enabled) return
        if (on && !_state.value.forward.loaded && !_state.value.backward.loaded) return
        vehicle.speedMode = if (on) SpeedMode.FAST else manualSpeedMode
        runner.setEnabled(on)
        _state.update {
            it.copy(
                autopilot = on,
                speedMode = vehicle.speedMode,
                source = "",
                sent = null,
                steering = 0,
                sentThrottle = 0,
            )
        }
    }

    fun setThrottleMode(mode: ThrottleMode) {
        runner.throttleMode = mode
        prefs.edit { putString(KEY_THROTTLE, mode.name) }
        _state.update { it.copy(throttleMode = mode) }
    }

    fun setFixedThrottle(value: Int) {
        val v = value.coerceIn(AutopilotRunner.FIXED_THROTTLE_STEP, Control.MAX.toInt())
        runner.fixedThrottle = v
        prefs.edit { putInt(KEY_FIXED, v) }
        _state.update { it.copy(fixedThrottle = v) }
    }

    // --- Run log ------------------------------------------------------------------------------

    /** On: a new CSV in Documents/OpenBot, a row per inferred frame until it is switched off. */
    fun setLogging(on: Boolean) {
        if (on == _state.value.logging) return
        if (on) {
            val where = runLog.start(logHeader())
            _state.update { it.copy(logging = true, logStatus = where, logRows = 0) }
        } else {
            runLog.stop()
            _state.update { it.copy(logging = false, logStatus = "Saved ${it.logStatus}") }
        }
    }

    /** What ran: the phone, and each model with the engine it really loaded on (a CPU fallback says so). */
    private fun logHeader(): List<String> {
        val s = _state.value
        val app = getApplication<Application>()
        val version = runCatching { app.packageManager.getPackageInfo(app.packageName, 0).versionName }.getOrNull()
        val soc =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) "${Build.SOC_MANUFACTURER} ${Build.SOC_MODEL}" else "unknown"
        val model = { m: ModelSlotState -> m.name?.let { "$it: ${m.status.replace('\n', ' ')}" } ?: "none" }
        return listOf(
            "OpenBot Pilot $version run log",
            "started ${SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(Date())}",
            "phone ${Build.MANUFACTURER} ${Build.MODEL}, soc $soc, Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})",
            "backend ${s.backend}",
            "forward ${model(s.forward)}",
            "backward ${model(s.backward)}",
            "floor ${model(s.floor)}",
            "throttle ${s.throttleMode.name.lowercase()}" +
                (if (s.throttleMode == ThrottleMode.FIXED) " ${s.fixedThrottle}" else "") +
                ", aeb ${s.aebMode.name.lowercase()}",
        )
    }

    // --- Listeners (other threads) ------------------------------------------------------------

    override fun onStatus(status: String, connected: Boolean) {
        if (connected) vehicle.onConnected() else vehicle.onDisconnected()
        _state.update {
            it.copy(
                usbStatus = status,
                usbConnected = connected,
                steering = if (connected) it.steering else 0,
                sentThrottle = if (connected) it.sentThrottle else 0,
            )
        }
    }

    override fun onLine(line: String) {
        _state.update { it.copy(lastLine = line) }
    }

    override fun onModelLoaded(direction: Direction, name: String, label: String, detail: String, note: String?) {
        val status = "$label, $detail" + (note?.let { "\n$it" } ?: "")
        updateSlot(direction) { it.copy(loaded = true, status = status, fallback = note != null) }
    }

    override fun onModelError(direction: Direction, name: String, message: String) {
        if (runner.enabled) setAutopilot(false)
        updateSlot(direction) { it.copy(loaded = false, status = "Error: $message") }
    }

    override fun onFloorLoaded(name: String, label: String, note: String?) {
        val status = label + (note?.let { "\n$it" } ?: "")
        _state.update { it.copy(floor = it.floor.copy(loaded = true, status = status, fallback = note != null)) }
    }

    override fun onFloorError(name: String, message: String) {
        if (runner.enabled) setAutopilot(false)
        _state.update {
            it.copy(
                floor = it.floor.copy(loaded = false, status = "Error: $message"),
                floorOverlay = null,
                freeRows = null,
                obstacle = false,
            )
        }
    }

    private var lastFrameMs = 0L

    override fun onFrame(result: FrameResult) {
        val now = SystemClock.elapsedRealtime()
        val fps = if (lastFrameMs == 0L) 0 else (1000 / (now - lastFrameMs).coerceAtLeast(1)).toInt()
        lastFrameMs = now
        runLog.write(result)
        val sent = result.sent
        _state.update {
            it.copy(
                source = result.source,
                direction = result.direction,
                detail = result.detail,
                prediction = result.prediction,
                sent = sent,
                inferenceMs = result.inferenceMs,
                fps = fps,
                frameSize = result.frameSize,
                input = result.input,
                floorOverlay = result.floorOverlay,
                freeRows = result.freeRows,
                obstacle = result.obstacle,
                braking = result.braking,
                laneSide = result.laneSide,
                floorMs = result.floorMs,
                steering = if (sent != null) sent.steering.toInt() else it.steering,
                sentThrottle = if (sent != null) vehicle.sentThrottle else it.sentThrottle,
                logRows = if (it.logging) runLog.rows else it.logRows,
            )
        }
    }

    override fun onCleared() {
        runner.release()
        runLog.release()
        vehicle.release()
        link.release()
    }

    companion object {
        private const val KEY_MODEL_OLD = "model"
        private const val KEY_MODEL_FWD = "model_fwd"
        private const val KEY_MODEL_BWD = "model_bwd"
        private const val KEY_MODEL_FLOOR = "model_floor"
        private const val KEY_AEB = "aeb_mode"
        private const val KEY_BRAKE_PULSE = "brake_pulse_ms"
        private const val KEY_LANE_WARNING = "lane_warning"
        private const val KEY_BACKEND = "backend"
        private const val KEY_SPEED = "speed_mode"
        private const val KEY_THROTTLE = "throttle_mode"
        private const val KEY_FIXED = "fixed_throttle"
    }
}
