package org.openbot.pilot.adas

import org.openbot.pilot.vehicle.Control

/** What the obstacle stop does: nothing, a warning on the screen, or also braking. */
enum class AebMode {
    OFF,
    WARN,
    BRAKE,
}

/** The obstacle stop's only effect on driving, kept apart so its rules are tested on their own. */
object ObstacleBrake {

    /** Full reverse: with the ESC in F/R mode, reverse thrust is what stops the car. */
    const val BRAKE_THROTTLE = -Control.MAX

    /**
     * [control] as it may go to the car: in BRAKE, while [stopped], a forward throttle becomes 0,
     * and during the reverse pulse ([braking], see [ReverseBrake]) the throttle is full reverse.
     * Steering is never touched, and backing away stays allowed: the camera only sees ahead.
     */
    fun limit(control: Control, mode: AebMode, stopped: Boolean, braking: Boolean = false): Control =
        when {
            mode != AebMode.BRAKE || !stopped -> control
            braking -> control.copy(throttle = BRAKE_THROTTLE)
            control.throttle > 0f -> control.copy(throttle = 0f)
            else -> control
        }

    /**
     * Manual driving (autopilot off), once per frame: what to send now, or null. Stick moves go
     * through [limit] as they come; this covers the stick standing still. While the stop holds,
     * the command is cut (reversed during the pulse); when it lets go, the motor stays off until
     * the stick moves again, as the last command out may have been the pulse's reverse.
     * [wasHolding]: the stop held (in BRAKE) on the previous frame.
     */
    fun manual(
        human: Control,
        current: Control,
        mode: AebMode,
        stopped: Boolean,
        braking: Boolean,
        wasHolding: Boolean,
    ): Control? {
        val next =
            when {
                mode == AebMode.BRAKE && stopped -> limit(human, mode, stopped, braking)
                wasHolding -> human.copy(throttle = minOf(human.throttle, 0f))
                else -> return null
            }
        return next.takeIf { it != current }
    }
}
