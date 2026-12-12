package org.openbot.pilot.adas

import java.io.InputStream
import javax.imageio.ImageIO
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class LaneDepartureTest {

    private val w = FloorMask.WIDTH
    private val h = FloorMask.HEIGHT

    private fun floor() = ByteArray(FloorMask.PIXELS) { FloorMask.FLOOR }

    /** Tape in rows [y0, y1) and columns [x0, x1). */
    private fun ByteArray.tape(x0: Int, x1: Int, y0: Int, y1: Int) = apply {
        for (y in y0 until y1) for (x in x0 until x1) this[y * w + x] = FloorMask.TAPE
    }

    // Zone: rows 80..95, columns 96..159; halves 96..127 and 128..159.

    @Test fun zoneIsTheBottomMiddle() {
        assertEquals(96, LaneDeparture.zoneStart())
        assertArrayEquals(intArrayOf(32 * 16, 32 * 16), LaneDeparture.tapeInZone(floor().tape(0, w, 0, h)))
    }

    @Test fun tapeOutsideTheZoneDoesNotCount() {
        val m = floor().tape(0, 96, 0, h).tape(160, w, 0, h).tape(96, 160, 0, 80)
        assertArrayEquals(intArrayOf(0, 0), LaneDeparture.tapeInZone(m))
        assertEquals(0, LaneDeparture.hit(m, indicator = 0))
    }

    @Test fun thresholdIsMinTapePx() {
        // Two 1-px columns of tape: 29 pixels doesn't warn, 30 does.
        val below = floor().tape(100, 101, 80, 96).tape(101, 102, 83, 96) // 16 + 13 = 29
        val at = floor().tape(100, 101, 80, 96).tape(101, 102, 82, 96) // 16 + 14 = 30
        assertEquals(29, LaneDeparture.tapeInZone(below).sum())
        assertEquals(0, LaneDeparture.hit(below, 0))
        assertEquals(-1, LaneDeparture.hit(at, 0))
    }

    @Test fun sideWithMoreTapeWins() {
        assertEquals(1, LaneDeparture.hit(floor().tape(120, 124, 80, 96).tape(140, 150, 80, 96), 0))
        assertEquals(-1, LaneDeparture.hit(floor().tape(100, 110, 80, 96).tape(130, 134, 80, 96), 0))
        // A tie goes left, as lane_check's left >= right.
        assertEquals(-1, LaneDeparture.hit(floor().tape(124, 132, 80, 96), 0))
    }

    @Test fun anyIndicatorSilencesIt() {
        val m = floor().tape(96, 160, 80, 96)
        for (indicator in listOf(-1, 1, 2)) assertEquals("indicator $indicator", 0, LaneDeparture.hit(m, indicator))
    }

    @Test fun warningHoldsThenEnds() {
        val tape = floor().tape(96, 128, 80, 96)
        val clear = floor()
        val ld = LaneDeparture()
        assertEquals(0, ld.update(clear, 0, 0))
        assertEquals(-1, ld.update(tape, 0, 100))
        assertEquals(-1, ld.update(clear, 0, 599)) // held
        assertEquals(0, ld.update(clear, 0, 600))
    }

    @Test fun resetEndsTheWarning() {
        val ld = LaneDeparture()
        ld.update(floor().tape(96, 128, 80, 96), 0, 0)
        ld.reset()
        assertEquals(0, ld.side)
    }

    @Test fun overlayOutlinesTheZone() {
        val out = IntArray(FloorMask.PIXELS)
        FloorMask.overlay(floor(), out)
        assertEquals(FloorMask.LANE_ZONE, out[80 * w + 120]) // top edge
        assertEquals(FloorMask.LANE_ZONE, out[90 * w + 96]) // left edge
        assertEquals(FloorMask.LANE_ZONE, out[90 * w + 159]) // right edge
        assertEquals(FloorMask.FLOOR_TINT, out[90 * w + 120]) // inside
        assertEquals(FloorMask.FLOOR_TINT, out[79 * w + 120]) // above
    }

    // --- parity with lane_check.py on real labels (policy/pushpush/make_stop_fixtures.py) ---

    private fun resource(path: String): InputStream =
        requireNotNull(javaClass.getResourceAsStream("/obstacle_stop/$path")) {
            "missing fixture $path: run policy/pushpush/make_stop_fixtures.py"
        }

    private val params by lazy {
        resource("params.txt").bufferedReader().readLines().associate { it.substringBefore("=") to it.substringAfter("=") }
    }

    @Test fun constantsMatchPython() {
        assertEquals(params.getValue("ZONE_ROWS").toInt(), LaneDeparture.ZONE_ROWS)
        assertEquals(params.getValue("ZONE_WIDTH").toFloat(), LaneDeparture.ZONE_WIDTH, 0f)
        assertEquals(params.getValue("MIN_TAPE_PX").toInt(), LaneDeparture.MIN_TAPE_PX)
        assertEquals((params.getValue("HOLD_S").toDouble() * 1000).toLong(), LaneDeparture.HOLD_MS)
    }

    @Test fun tapeInZoneMatchesPythonOnRealMasks() {
        val rows = resource("lane.csv").bufferedReader().readLines().drop(1).map { it.split(",") }
        assertEquals(true, rows.any { (_, l, r) -> l.toInt() + r.toInt() >= LaneDeparture.MIN_TAPE_PX })
        for ((name, left, right) in rows) {
            val image = ImageIO.read(resource("masks/$name"))
            val m = ByteArray(FloorMask.PIXELS) { p -> image.raster.getSample(p % w, p / w, 0).toByte() }
            assertArrayEquals(name, intArrayOf(left.toInt(), right.toInt()), LaneDeparture.tapeInZone(m))
        }
    }
}
