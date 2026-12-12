package org.openbot.pilot.adas

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.openbot.pilot.vehicle.Control

class ReverseBrakeTest {

    private fun brake(pulseMsAtFull: Int = 400) = ReverseBrake().apply { this.pulseMsAtFull = pulseMsAtFull }

    // --- the pulse ----------------------------------------------------------------------------

    /** 400 ms at full throttle, driving at 130: 400 * 130 / 255 = 203 ms. */
    @Test fun pulseLengthScalesWithTheThrottle() {
        val b = brake()
        b.update(stopped = true, forwardThrottle = 130f, mode = AebMode.BRAKE, nowMs = 1000)
        assertTrue(b.braking(1000))
        assertTrue(b.braking(1202))
        assertFalse(b.braking(1203))
    }

    @Test fun pulseOnlyWhenTheStopStarts() {
        val b = brake()
        b.update(true, 255f, AebMode.BRAKE, 0)
        b.update(true, 255f, AebMode.BRAKE, 500) // still holding: no new pulse
        assertFalse(b.braking(500))
    }

    @Test fun eachNewStopGetsItsOwnPulse() {
        val b = brake()
        b.update(true, 255f, AebMode.BRAKE, 0)
        b.update(false, 0f, AebMode.BRAKE, 1000)
        b.update(true, 255f, AebMode.BRAKE, 2000)
        assertTrue(b.braking(2000))
    }

    @Test fun noPulseUnlessBrakeMode() {
        for (mode in listOf(AebMode.OFF, AebMode.WARN)) {
            val b = brake()
            b.update(true, 255f, mode, 0)
            assertFalse(mode.name, b.braking(0))
        }
    }

    @Test fun noPulseWhenNotDrivingForward() {
        for (throttle in listOf(0f, -100f)) {
            val b = brake()
            b.update(true, throttle, AebMode.BRAKE, 0)
            assertFalse("throttle $throttle", b.braking(0))
        }
    }

    @Test fun offMeansNoPulse() {
        val b = brake(pulseMsAtFull = 0)
        b.update(true, 255f, AebMode.BRAKE, 0)
        assertFalse(b.braking(0))
    }

    /** A false stop that lets go never backs the car up for the rest of the pulse. */
    @Test fun pulseEndsWhenTheStopLetsGo() {
        val b = brake()
        b.update(true, 255f, AebMode.BRAKE, 0)
        assertTrue(b.braking(100))
        b.update(false, 0f, AebMode.BRAKE, 100)
        assertFalse(b.braking(100))
    }

    @Test fun resetEndsThePulse() {
        val b = brake()
        b.update(true, 255f, AebMode.BRAKE, 0)
        b.reset()
        assertFalse(b.braking(0))
    }

    // --- limit with the pulse -----------------------------------------------------------------

    private val forward = Control(-80f, 130f)

    @Test fun duringThePulseFullReverseAndTheSteeringKept() =
        assertEquals(Control(-80f, -255f), ObstacleBrake.limit(forward, AebMode.BRAKE, stopped = true, braking = true))

    @Test fun thePulseNeedsBrakeModeAndAStop() {
        assertEquals(forward, ObstacleBrake.limit(forward, AebMode.WARN, stopped = true, braking = true))
        assertEquals(forward, ObstacleBrake.limit(forward, AebMode.BRAKE, stopped = false, braking = true))
    }

    // --- manual driving -----------------------------------------------------------------------

    private fun manual(current: Control, stopped: Boolean, braking: Boolean, wasHolding: Boolean, mode: AebMode = AebMode.BRAKE) =
        ObstacleBrake.manual(forward, current, mode, stopped, braking, wasHolding)

    @Test fun manualPulseThenZeroWhileHolding() {
        assertEquals(Control(-80f, -255f), manual(current = forward, stopped = true, braking = true, wasHolding = false))
        assertEquals(Control(-80f, 0f), manual(current = Control(-80f, -255f), stopped = true, braking = false, wasHolding = true))
        // Already sent: nothing new.
        assertNull(manual(current = Control(-80f, 0f), stopped = true, braking = false, wasHolding = true))
    }

    /** After the stop the last command out may be the reverse pulse: the motor goes off, not back to the stick. */
    @Test fun manualMotorOffWhenTheStopLetsGo() {
        assertEquals(Control(-80f, 0f), manual(current = Control(-80f, -255f), stopped = false, braking = false, wasHolding = true))
        assertNull(manual(current = Control(-80f, 0f), stopped = false, braking = false, wasHolding = false))
    }

    @Test fun manualBackingAwayIsKept() {
        val back = Control(20f, -90f)
        assertNull(ObstacleBrake.manual(back, back, AebMode.BRAKE, stopped = true, braking = false, wasHolding = true))
        assertNull(ObstacleBrake.manual(back, back, AebMode.BRAKE, stopped = false, braking = false, wasHolding = true))
    }

    @Test fun manualNothingWithoutAStop() {
        assertNull(manual(current = forward, stopped = false, braking = false, wasHolding = false))
        assertNull(manual(current = forward, stopped = true, braking = false, wasHolding = false, mode = AebMode.WARN))
    }
}
