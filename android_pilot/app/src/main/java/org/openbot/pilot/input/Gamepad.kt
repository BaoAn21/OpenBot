package org.openbot.pilot.input

import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import kotlin.math.abs
import org.openbot.pilot.vehicle.Control
import org.openbot.pilot.vehicle.Indicator

/**
 * The old app's gamepad mapping in its GAME drive mode: left stick x steers, right trigger minus
 * left trigger is the throttle. Buttons, on release: square/circle/triangle toggle the left/right/
 * reverse indicator like a car's stalk, the stick clicks change the speed mode (the fixed throttle
 * while autopilot is on), R1 toggles autopilot, L1 slides the options panel out/in, cross is
 * logging.
 */
object Gamepad {

    sealed interface Action {
        data class ToggleIndicator(val indicator: Indicator) : Action

        data object SpeedDown : Action

        data object SpeedUp : Action

        data object ToggleAutopilot : Action

        data object TogglePanel : Action

        data object Cross : Action
    }

    fun isGamepadKey(event: KeyEvent) =
        event.source and InputDevice.SOURCE_GAMEPAD == InputDevice.SOURCE_GAMEPAD

    fun isJoystickMove(event: MotionEvent) =
        event.source and InputDevice.SOURCE_JOYSTICK == InputDevice.SOURCE_JOYSTICK &&
            event.action == MotionEvent.ACTION_MOVE

    fun control(event: MotionEvent): Control {
        val gas = centeredAxis(event, MotionEvent.AXIS_GAS).takeIf { it != 0f }
            ?: centeredAxis(event, MotionEvent.AXIS_RTRIGGER)
        val brake = centeredAxis(event, MotionEvent.AXIS_BRAKE).takeIf { it != 0f }
            ?: centeredAxis(event, MotionEvent.AXIS_LTRIGGER)
        // Steering from the left stick only, so no other axis can steer while it is centred.
        val steering = centeredAxis(event, MotionEvent.AXIS_X)
        return Control.clamped(steering * Control.MAX, (gas - brake) * Control.MAX)
    }

    /** The action of a button, on its release only; null for anything else. */
    fun action(event: KeyEvent): Action? {
        if (event.action != KeyEvent.ACTION_UP) return null
        return when (event.keyCode) {
            KeyEvent.KEYCODE_BUTTON_X -> Action.ToggleIndicator(Indicator.LEFT) // square
            KeyEvent.KEYCODE_BUTTON_B -> Action.ToggleIndicator(Indicator.RIGHT) // circle
            KeyEvent.KEYCODE_BUTTON_Y -> Action.ToggleIndicator(Indicator.REVERSE) // triangle
            KeyEvent.KEYCODE_BUTTON_THUMBL -> Action.SpeedDown
            KeyEvent.KEYCODE_BUTTON_THUMBR -> Action.SpeedUp
            KeyEvent.KEYCODE_BUTTON_R1 -> Action.ToggleAutopilot
            KeyEvent.KEYCODE_BUTTON_L1 -> Action.TogglePanel
            KeyEvent.KEYCODE_BUTTON_A -> Action.Cross
            else -> null
        }
    }

    /** Axis value, or 0 inside the stick's flat (rest) region. */
    private fun centeredAxis(event: MotionEvent, axis: Int): Float {
        val range = event.device?.getMotionRange(axis, event.source) ?: return 0f
        val value = event.getAxisValue(axis)
        return if (abs(value) > range.flat) value else 0f
    }
}
