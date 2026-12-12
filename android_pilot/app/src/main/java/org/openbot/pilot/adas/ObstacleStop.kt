package org.openbot.pilot.adas

import kotlin.math.floor
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * The stop rule of policy/pushpush/stop_check.py, ported line for line (ObstacleStopTest checks it
 * against the Python on real labels). In the corridor, the middle [CORRIDOR] share of the columns,
 * each column counts the rows of drivable floor (floor or tape) in front of the car before
 * something blocks [MIN_ROWS] rows in a row; the corridor's value is the [PERCENTILE]th percentile
 * over its columns, so a few noisy columns can't decide. Below [STOP_ROWS] for [CONFIRM_MS] ->
 * stop; above it for [RELEASE_MS] -> drive on. stop_check.py counts frames (3 and 9); at the
 * recordings' 18 fps these times give the same frames.
 */
class ObstacleStop {

    var stopped = false
        private set

    private var belowSinceMs = -1L
    private var aboveSinceMs = -1L

    /** One frame's free rows at [nowMs]; returns whether the car must stop. */
    fun update(freeRows: Float, nowMs: Long): Boolean {
        if (freeRows < STOP_ROWS) {
            aboveSinceMs = -1
            if (belowSinceMs < 0) belowSinceMs = nowMs
            if (!stopped && nowMs - belowSinceMs >= CONFIRM_MS) stopped = true
        } else {
            belowSinceMs = -1
            if (aboveSinceMs < 0) aboveSinceMs = nowMs
            if (stopped && nowMs - aboveSinceMs >= RELEASE_MS) stopped = false
        }
        return stopped
    }

    fun reset() {
        stopped = false
        belowSinceMs = -1
        aboveSinceMs = -1
    }

    companion object {
        const val CORRIDOR = 0.4f
        const val PERCENTILE = 10f
        const val STOP_ROWS = 30f
        const val MIN_ROWS = 6
        const val CONFIRM_MS = 100L
        const val RELEASE_MS = 400L

        /** First column of the corridor; it ends [corridorStart] columns before the right edge. */
        fun corridorStart(width: Int = FloorMask.WIDTH) = (width * (1 - CORRIDOR.toDouble()) / 2).roundToInt()

        /** stop_check.free_rows for one [FloorMask]-sized mask. */
        fun freeRows(mask: ByteArray, width: Int = FloorMask.WIDTH, height: Int = FloorMask.HEIGHT): Float {
            val c0 = corridorStart(width)
            val free = FloatArray(width - 2 * c0)
            for (i in free.indices) {
                val x = c0 + i
                var run = 0
                var rows = height
                for (k in 0 until height) { // k rows above the bottom edge
                    if (mask[(height - 1 - k) * width + x] == FloorMask.OTHER) {
                        if (++run == MIN_ROWS) {
                            rows = k - MIN_ROWS + 1
                            break
                        }
                    } else {
                        run = 0
                    }
                }
                free[i] = rows.toFloat()
            }
            free.sort()
            return percentile(free, PERCENTILE)
        }

        /** numpy.percentile's default (linear) on sorted values. */
        internal fun percentile(sorted: FloatArray, p: Float): Float {
            val rank = p / 100f * (sorted.size - 1)
            val lo = floor(rank).toInt()
            val hi = min(lo + 1, sorted.size - 1)
            return sorted[lo] + (rank - lo) * (sorted[hi] - sorted[lo])
        }
    }
}
