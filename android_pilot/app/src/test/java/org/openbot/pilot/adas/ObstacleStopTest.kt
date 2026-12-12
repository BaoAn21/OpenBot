package org.openbot.pilot.adas

import java.io.InputStream
import javax.imageio.ImageIO
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ObstacleStopTest {

    private val w = FloorMask.WIDTH
    private val h = FloorMask.HEIGHT

    private fun mask(fill: Byte = FloorMask.FLOOR) = ByteArray(FloorMask.PIXELS) { fill }

    /** Marks [rows] rows starting [fromBottom] rows above the bottom edge, columns [x0, x1), as obstacle. */
    private fun ByteArray.block(x0: Int, x1: Int, fromBottom: Int, rows: Int) = apply {
        for (k in fromBottom until fromBottom + rows) for (x in x0 until x1) this[(h - 1 - k) * w + x] = FloorMask.OTHER
    }

    private fun free(m: ByteArray) = ObstacleStop.freeRows(m)

    // --- free rows, synthetic -------------------------------------------------------------

    @Test fun openFloorIsAllFree() = assertEquals(96f, free(mask()), 0f)

    @Test fun tapeIsDrivable() = assertEquals(96f, free(mask(FloorMask.TAPE)), 0f)

    @Test fun obstacleAcrossTheCorridor() = assertEquals(20f, free(mask().block(0, w, 20, 40)), 0f)

    @Test fun obstacleAtTheBottomEdge() = assertEquals(0f, free(mask().block(0, w, 0, 30)), 0f)

    /** A flat speck lower than MIN_ROWS doesn't stand up, so it isn't an obstacle. */
    @Test fun flatSpeckIsIgnored() = assertEquals(96f, free(mask().block(0, w, 10, ObstacleStop.MIN_ROWS - 1)), 0f)

    @Test fun exactlyMinRowsCounts() = assertEquals(10f, free(mask().block(0, w, 10, ObstacleStop.MIN_ROWS)), 0f)

    @Test fun outsideTheCorridorIsIgnored() = assertEquals(96f, free(mask().block(0, 77, 0, h).block(179, w, 0, h)), 0f)

    /** Corridor = columns 77..178 (102); the 10th percentile is rank 10.1, as numpy. */
    @Test fun fewBlockedColumnsAreOutvoted() {
        assertEquals(96f, free(mask().block(77, 87, 0, h)), 0f) // 10 columns: rank 10 and 11 still free
        assertEquals(9.6f, free(mask().block(77, 88, 0, h)), 1e-4f) // 11: 0 + 0.1 * (96 - 0)
        assertEquals(0f, free(mask().block(77, 89, 0, h)), 0f) // 12
    }

    @Test fun argmaxTakesTheLowerClassOnATie() {
        val out = ByteArray(3)
        FloorMask.classes(floatArrayOf(0.2f, 0.7f, 0.1f, 0.5f, 0.5f, 0f, 0.1f, 0.2f, 0.7f), out)
        assertEquals(listOf<Byte>(1, 0, 2), out.toList())
    }

    // --- decisions over time ------------------------------------------------------------

    @Test fun stopsOnlyAfterConfirm() {
        val s = ObstacleStop()
        assertFalse(s.update(10f, 0))
        assertFalse(s.update(10f, 99))
        assertTrue(s.update(10f, 100))
    }

    @Test fun aOneFrameDipDoesNotStop() {
        val s = ObstacleStop()
        assertFalse(s.update(10f, 0))
        assertFalse(s.update(50f, 50)) // back above: the confirm starts over
        assertFalse(s.update(10f, 100))
        assertFalse(s.update(10f, 150))
        assertTrue(s.update(10f, 200))
    }

    @Test fun drivesOnOnlyAfterRelease() {
        val s = ObstacleStop()
        s.update(10f, 0)
        s.update(10f, 100)
        assertTrue(s.update(50f, 200))
        assertTrue(s.update(10f, 500)) // dips again: the release starts over
        assertTrue(s.update(50f, 600))
        assertTrue(s.update(50f, 999))
        assertFalse(s.update(50f, 1000))
    }

    @Test fun resetDrivesOn() {
        val s = ObstacleStop()
        s.update(10f, 0)
        s.update(10f, 100)
        s.reset()
        assertFalse(s.stopped)
    }

    // --- parity with stop_check.py on real labels (policy/pushpush/make_stop_fixtures.py) ---

    private fun resource(path: String): InputStream =
        requireNotNull(javaClass.getResourceAsStream("/obstacle_stop/$path")) {
            "missing fixture $path: run policy/pushpush/make_stop_fixtures.py"
        }

    private fun csv(path: String) = resource(path).bufferedReader().readLines().drop(1).map { it.split(",") }

    private val params by lazy {
        resource("params.txt").bufferedReader().readLines().associate { it.substringBefore("=") to it.substringAfter("=") }
    }

    @Test fun constantsMatchPython() {
        assertEquals(params.getValue("CORRIDOR").toFloat(), ObstacleStop.CORRIDOR, 0f)
        assertEquals(params.getValue("PERCENTILE").toFloat(), ObstacleStop.PERCENTILE, 0f)
        assertEquals(params.getValue("STOP_ROWS").toFloat(), ObstacleStop.STOP_ROWS, 0f)
        assertEquals(params.getValue("MIN_ROWS").toInt(), ObstacleStop.MIN_ROWS)
        // stop_check stops on the CONFIRM-th frame below and drives on with the RELEASE-th above.
        val periodMs = 1000.0 / params.getValue("FPS").toDouble()
        for ((frames, ms) in listOf(
            params.getValue("CONFIRM").toInt() to ObstacleStop.CONFIRM_MS,
            params.getValue("RELEASE").toInt() to ObstacleStop.RELEASE_MS,
        )) {
            assertTrue("$ms ms is not frame $frames", (frames - 2) * periodMs < ms && ms <= (frames - 1) * periodMs)
        }
    }

    @Test fun freeRowsMatchPythonOnRealMasks() {
        for ((name, expected) in csv("free_rows.csv")) {
            val image = ImageIO.read(resource("masks/$name"))
            val m = ByteArray(FloorMask.PIXELS) { p -> image.raster.getSample(p % w, p / w, 0).toByte() }
            assertEquals(name, expected.toFloat(), free(m), 1e-3f)
        }
    }

    @Test fun decisionsMatchPythonOnRecordings() {
        for (rec in params.getValue("SEQUENCES").split(",")) {
            val s = ObstacleStop()
            csv("decide_$rec.csv").forEachIndexed { i, (t, freeRows, stop) ->
                assertEquals("$rec frame $i", stop == "1", s.update(freeRows.toFloat(), t.toLong()))
            }
        }
    }
}
