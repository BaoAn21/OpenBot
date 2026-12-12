package org.openbot.pilot.adas

import org.junit.Assert.assertEquals
import org.junit.Test
import org.openbot.pilot.vehicle.Control

class ObstacleBrakeTest {

    private val forward = Control(-80f, 130f)

    private fun limit(control: Control, mode: AebMode, stopped: Boolean) = ObstacleBrake.limit(control, mode, stopped)

    @Test fun offAndWarnNeverChangeTheCommand() {
        for (mode in listOf(AebMode.OFF, AebMode.WARN)) assertEquals(mode.name, forward, limit(forward, mode, stopped = true))
    }

    @Test fun brakeCutsTheForwardThrottleAndKeepsTheSteering() =
        assertEquals(Control(-80f, 0f), limit(forward, AebMode.BRAKE, stopped = true))

    @Test fun brakeLetsTheCarBackAway() {
        val back = Control(40f, -100f)
        assertEquals(back, limit(back, AebMode.BRAKE, stopped = true))
    }

    @Test fun nothingChangesWhileNotStopped() = assertEquals(forward, limit(forward, AebMode.BRAKE, stopped = false))

    @Test fun standingStillStaysStill() = assertEquals(Control.STOP, limit(Control.STOP, AebMode.BRAKE, stopped = true))

    @Test fun overlayTintsTheClassesAndDrawsTheCorridor() {
        val w = FloorMask.WIDTH
        val mask = ByteArray(FloorMask.PIXELS) { FloorMask.FLOOR }
        mask[0] = FloorMask.OTHER
        mask[1] = FloorMask.TAPE
        val out = IntArray(FloorMask.PIXELS)
        FloorMask.overlay(mask, out)
        assertEquals(FloorMask.OTHER_TINT, out[0])
        assertEquals(FloorMask.TAPE_TINT, out[1])
        assertEquals(FloorMask.FLOOR_TINT, out[2])
        // Corridor columns 77..178, as ObstacleStop.freeRows counts them.
        for (y in listOf(0, 50, FloorMask.HEIGHT - 1)) {
            assertEquals(FloorMask.FLOOR_TINT, out[y * w + 76])
            assertEquals(FloorMask.CORRIDOR_EDGE, out[y * w + 77])
            assertEquals(FloorMask.CORRIDOR_EDGE, out[y * w + 178])
            assertEquals(FloorMask.FLOOR_TINT, out[y * w + 179])
        }
        // Stop line at row 96 - 30 = 66: an obstacle starting there is 29 rows up, which stops.
        assertEquals(FloorMask.STOP_LINE, out[66 * w + 100])
        assertEquals(FloorMask.FLOOR_TINT, out[65 * w + 100])
        assertEquals(FloorMask.FLOOR_TINT, out[66 * w + 50])
    }
}
