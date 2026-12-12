package org.openbot.pilot.adas

import org.openbot.pilot.vehicle.Control

/**
 * Reverse-thrust braking for an ESC in F/R mode, which has no brake of its own: when the stop
 * starts while the car drives forward, full reverse for [pulseMsAtFull] x throttle / 255 ms (its
 * momentum grows with speed, and the throttle is the only speed we know), then 0. The pulse ends
 * early if the stop lets go, so a false stop never backs the car up for long.
 */
class ReverseBrake {

    /** Pulse length at full forward throttle; 0 = no pulse, the car coasts. */
    @Volatile
    var pulseMsAtFull = DEFAULT_PULSE_MS_AT_FULL

    @Volatile
    private var untilMs = 0L

    private var wasStopped = false

    /** Once per frame, after [ObstacleStop.update]; [forwardThrottle] is the throttle out before this frame. */
    fun update(stopped: Boolean, forwardThrottle: Float, mode: AebMode, nowMs: Long) {
        if (stopped && !wasStopped && mode == AebMode.BRAKE && forwardThrottle > 0f) {
            untilMs = nowMs + (pulseMsAtFull * forwardThrottle / Control.MAX).toLong()
        }
        if (!stopped) untilMs = 0
        wasStopped = stopped
    }

    /** In the reverse pulse. Any thread. */
    fun braking(nowMs: Long) = nowMs < untilMs

    fun reset() {
        untilMs = 0
        wasStopped = false
    }

    companion object {
        const val DEFAULT_PULSE_MS_AT_FULL = 400
        val PULSE_CHOICES = listOf(0, 200, 400, 600, 800)
    }
}
