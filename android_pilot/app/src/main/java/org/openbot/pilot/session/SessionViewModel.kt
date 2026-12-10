package org.openbot.pilot.session

import android.app.Application
import android.view.KeyEvent
import android.view.MotionEvent
import androidx.lifecycle.AndroidViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import org.openbot.pilot.input.Gamepad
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
    val speedMode: SpeedMode = SpeedMode.NORMAL,
    val lastLine: String = "",
)

/** Owns the serial link and the vehicle for the activity's lifetime, across rotations. */
class SessionViewModel(app: Application) : AndroidViewModel(app), SerialLink.Listener {

    private val link = SerialLink(app, this)
    private val vehicle = Vehicle(link)
    private val _state = MutableStateFlow(SessionState())
    val state: StateFlow<SessionState> = _state.asStateFlow()

    fun connect() = link.connect()

    /** Stops the car, then closes the port once the stop has been written. */
    fun disconnect() {
        vehicle.setControl(Control.STOP)
        vehicle.afterPendingWrites { link.close() }
    }

    fun onJoystick(event: MotionEvent) = drive(Gamepad.control(event))

    fun onGamepadKey(event: KeyEvent) {
        when (val action = Gamepad.action(event)) {
            is Gamepad.Action.ToggleIndicator -> toggleIndicator(action.indicator)
            Gamepad.Action.SpeedDown -> setSpeedMode(vehicle.speedMode.down())
            Gamepad.Action.SpeedUp -> setSpeedMode(vehicle.speedMode.up())
            Gamepad.Action.Cross, null -> {}
        }
    }

    /** Pressing the active indicator again turns it off, like a car's stalk. */
    fun toggleIndicator(indicator: Indicator) {
        val next = if (vehicle.indicator == indicator) Indicator.OFF else indicator
        vehicle.setIndicator(next)
        _state.update { it.copy(indicator = next) }
    }

    fun setSpeedMode(mode: SpeedMode) {
        vehicle.speedMode = mode
        // Re-send so the new scale applies without waiting for the next stick move.
        drive(vehicle.control)
        _state.update { it.copy(speedMode = mode) }
    }

    private fun drive(control: Control) {
        vehicle.setControl(control)
        _state.update { it.copy(steering = control.steering.toInt(), sentThrottle = vehicle.sentThrottle) }
    }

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

    override fun onCleared() {
        vehicle.release()
        link.release()
    }
}
