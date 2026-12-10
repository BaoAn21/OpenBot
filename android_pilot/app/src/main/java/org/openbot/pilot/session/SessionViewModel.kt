package org.openbot.pilot.session

import android.app.Application
import android.content.Context
import android.graphics.Bitmap
import android.net.Uri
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
import org.openbot.pilot.inference.Backend
import org.openbot.pilot.input.Gamepad
import org.openbot.pilot.input.GamepadState
import org.openbot.pilot.model.ModelStore
import org.openbot.pilot.vehicle.Control
import org.openbot.pilot.vehicle.Indicator
import org.openbot.pilot.vehicle.SerialLink
import org.openbot.pilot.vehicle.SpeedMode
import org.openbot.pilot.vehicle.Vehicle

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
    val modelName: String? = null,
    val backend: Backend = Backend.CPU,
    val modelStatus: String = "No model",
    val modelLoaded: Boolean = false,
    /** Loaded on the CPU because the chosen backend couldn't run it. */
    val modelFallback: Boolean = false,
    // Autopilot
    val autopilot: Boolean = false,
    val throttleMode: ThrottleMode = ThrottleMode.FIXED,
    val fixedThrottle: Int = AutopilotRunner.FIXED_THROTTLE_DEFAULT,
    val source: String = "",
    val prediction: Control? = null,
    val sent: Control? = null,
    val inferenceMs: Float = 0f,
    val fps: Int = 0,
    val frameSize: Size? = null,
    val input: Bitmap? = null,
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
    private var manualSpeedMode = SpeedMode.FAST
    private val _state = MutableStateFlow(SessionState())
    val state: StateFlow<SessionState> = _state.asStateFlow()

    // Apart from the screen state: it changes with every stick move.
    private val _gamepad = MutableStateFlow(GamepadState())
    val gamepad: StateFlow<GamepadState> = _gamepad.asStateFlow()

    init {
        runner.throttleMode = ThrottleMode.valueOf(prefs.getString(KEY_THROTTLE, ThrottleMode.FIXED.name)!!)
        runner.fixedThrottle = prefs.getInt(KEY_FIXED, AutopilotRunner.FIXED_THROTTLE_DEFAULT)
        manualSpeedMode = SpeedMode.valueOf(prefs.getString(KEY_SPEED, SpeedMode.FAST.name)!!)
        vehicle.speedMode = manualSpeedMode
        _state.update {
            it.copy(
                backend = Backend.valueOf(prefs.getString(KEY_BACKEND, Backend.CPU.name)!!),
                speedMode = manualSpeedMode,
                throttleMode = runner.throttleMode,
                fixedThrottle = runner.fixedThrottle,
            )
        }
        refreshModels()
        prefs.getString(KEY_MODEL, null)?.let { selectModel(it) }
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
            Gamepad.Action.Cross, null -> {}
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

    private fun drive(control: Control) {
        vehicle.setControl(control)
        _state.update { it.copy(steering = control.steering.toInt(), sentThrottle = vehicle.sentThrottle) }
    }

    // --- Models -------------------------------------------------------------------------------

    fun refreshModels() {
        _state.update { it.copy(models = store.list().map { f -> f.name }) }
    }

    fun selectModel(name: String) {
        // No frames are inferred while loading, so the car would keep its last command.
        setAutopilot(false)
        val file = store.find(name)
        if (file == null) {
            _state.update { it.copy(modelName = null, modelLoaded = false, modelStatus = "Not found: $name") }
            return
        }
        prefs.edit { putString(KEY_MODEL, name) }
        _state.update { it.copy(modelName = name, modelLoaded = false, modelFallback = false, modelStatus = "Loading…") }
        runner.load(file, _state.value.backend)
    }

    fun setBackend(backend: Backend) {
        prefs.edit { putString(KEY_BACKEND, backend.name) }
        _state.update { it.copy(backend = backend) }
        _state.value.modelName?.let { selectModel(it) }
    }

    fun importModel(uri: Uri) {
        viewModelScope.launch {
            try {
                val file = withContext(Dispatchers.IO) { store.import(uri) }
                refreshModels()
                selectModel(file.name)
            } catch (e: Exception) {
                _state.update { it.copy(modelStatus = "Import failed: ${e.message}") }
            }
        }
    }

    // --- Autopilot ----------------------------------------------------------------------------

    /** On: the model's throttle goes out unscaled (FAST), as in the old app. Off: stop. */
    fun setAutopilot(on: Boolean) {
        if (on == runner.enabled) return
        if (on && !_state.value.modelLoaded) return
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

    override fun onModelLoaded(name: String, label: String, inputSize: Size, note: String?) {
        val status = "$label, input ${inputSize.width}x${inputSize.height}" + (note?.let { "\n$it" } ?: "")
        _state.update { it.copy(modelLoaded = true, modelStatus = status, modelFallback = note != null) }
    }

    override fun onModelError(name: String, message: String) {
        if (runner.enabled) setAutopilot(false)
        _state.update { it.copy(modelLoaded = false, modelStatus = "Error: $message") }
    }

    private var lastFrameMs = 0L

    override fun onFrame(result: FrameResult) {
        val now = SystemClock.elapsedRealtime()
        val fps = if (lastFrameMs == 0L) 0 else (1000 / (now - lastFrameMs).coerceAtLeast(1)).toInt()
        lastFrameMs = now
        val sent = result.sent
        _state.update {
            it.copy(
                source = result.source,
                prediction = result.prediction,
                sent = sent,
                inferenceMs = result.inferenceMs,
                fps = fps,
                frameSize = result.frameSize,
                input = result.input,
                steering = if (sent != null) sent.steering.toInt() else it.steering,
                sentThrottle = if (sent != null) vehicle.sentThrottle else it.sentThrottle,
            )
        }
    }

    override fun onCleared() {
        runner.release()
        vehicle.release()
        link.release()
    }

    companion object {
        private const val KEY_MODEL = "model"
        private const val KEY_BACKEND = "backend"
        private const val KEY_SPEED = "speed_mode"
        private const val KEY_THROTTLE = "throttle_mode"
        private const val KEY_FIXED = "fixed_throttle"
    }
}
