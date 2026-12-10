package org.openbot.pilot.input

import android.view.KeyEvent
import android.view.MotionEvent
import kotlin.math.max

/** What is held on the gamepad right now, raw axes and keys (not the drive mapping), for display. */
data class GamepadState(
    val pressed: Set<Int> = emptySet(),
    val leftX: Float = 0f,
    val leftY: Float = 0f,
    val rightX: Float = 0f,
    val rightY: Float = 0f,
    val leftTrigger: Float = 0f,
    val rightTrigger: Float = 0f,
    val hatX: Float = 0f,
    val hatY: Float = 0f,
) {
    /** A press adds the button, a release removes it. */
    fun withKey(event: KeyEvent): GamepadState =
        when (event.action) {
            KeyEvent.ACTION_DOWN -> if (event.keyCode in pressed) this else copy(pressed = pressed + event.keyCode)
            KeyEvent.ACTION_UP -> if (event.keyCode in pressed) copy(pressed = pressed - event.keyCode) else this
            else -> this
        }

    /** Sticks, triggers and the d-pad hat, as Android maps an Xbox pad. */
    fun withMotion(event: MotionEvent): GamepadState =
        copy(
            leftX = event.getAxisValue(MotionEvent.AXIS_X),
            leftY = event.getAxisValue(MotionEvent.AXIS_Y),
            rightX = event.getAxisValue(MotionEvent.AXIS_Z),
            rightY = event.getAxisValue(MotionEvent.AXIS_RZ),
            leftTrigger = max(event.getAxisValue(MotionEvent.AXIS_BRAKE), event.getAxisValue(MotionEvent.AXIS_LTRIGGER)),
            rightTrigger = max(event.getAxisValue(MotionEvent.AXIS_GAS), event.getAxisValue(MotionEvent.AXIS_RTRIGGER)),
            hatX = event.getAxisValue(MotionEvent.AXIS_HAT_X),
            hatY = event.getAxisValue(MotionEvent.AXIS_HAT_Y),
        )
}
