package org.openbot.pilot.adas

import kotlin.math.roundToInt

/**
 * Lane departure warning, the simple way (a port of policy/pushpush/lane_check.py, checked by
 * LaneDepartureTest): tape right in front of the car (the bottom [ZONE_ROWS] rows of the floor
 * model's mask, the middle [ZONE_WIDTH] of its columns) means a lane line is under it. At least
 * [MIN_TAPE_PX] tape pixels there -> warn, on the side with more of them, unless the indicator is
 * on (a branch, or reversing); a warning holds [HOLD_MS]. It only warns, it never steers.
 */
class LaneDeparture {

    /** -1 left, 1 right, 0 no warning. */
    var side = 0
        private set

    private var lastHitMs = Long.MIN_VALUE / 2
    private var lastSide = 0

    /** One frame's mask at [nowMs], with the indicator value then; returns the warned side. */
    fun update(mask: ByteArray, indicator: Int, nowMs: Long): Int {
        val hit = hit(mask, indicator)
        if (hit != 0) {
            lastHitMs = nowMs
            lastSide = hit
        }
        side = if (nowMs - lastHitMs < HOLD_MS) lastSide else 0
        return side
    }

    fun reset() {
        side = 0
        lastHitMs = Long.MIN_VALUE / 2
        lastSide = 0
    }

    companion object {
        const val ZONE_ROWS = 16
        const val ZONE_WIDTH = 0.25f
        const val MIN_TAPE_PX = 30
        const val HOLD_MS = 500L

        /** First column of the zone; it ends [zoneStart] columns before the right edge. */
        fun zoneStart(width: Int = FloorMask.WIDTH) = (width * (1 - ZONE_WIDTH.toDouble()) / 2).roundToInt()

        /** Tape pixels in the zone's left and right half. */
        fun tapeInZone(mask: ByteArray, width: Int = FloorMask.WIDTH, height: Int = FloorMask.HEIGHT): IntArray {
            val c0 = zoneStart(width)
            val mid = width / 2
            val counts = IntArray(2)
            for (y in height - ZONE_ROWS until height) {
                for (x in c0 until width - c0) {
                    if (mask[y * width + x] == FloorMask.TAPE) counts[if (x < mid) 0 else 1]++
                }
            }
            return counts
        }

        /** -1 / 1: tape under the car on that side; 0: not enough of it, or the indicator is on. */
        fun hit(mask: ByteArray, indicator: Int): Int {
            if (indicator != 0) return 0
            val (left, right) = tapeInZone(mask)
            return if (left + right < MIN_TAPE_PX) 0 else if (left >= right) -1 else 1
        }
    }
}
