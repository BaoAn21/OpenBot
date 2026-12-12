package org.openbot.pilot.adas

/** The floor model's class per pixel, row by row over the 256x96 model input (top row first). */
object FloorMask {
    const val WIDTH = 256
    const val HEIGHT = 96
    const val PIXELS = WIDTH * HEIGHT
    const val CLASSES = 3
    const val OTHER: Byte = 0
    const val FLOOR: Byte = 1
    const val TAPE: Byte = 2

    // Screen colours, ARGB: the classes see-through (as policy/pushpush's previews), the lines solid.
    const val OTHER_TINT = 0x66FF0000
    const val FLOOR_TINT = 0x6600A000
    const val TAPE_TINT = 0x660000FF
    const val CORRIDOR_EDGE = 0xFFFFFFFF.toInt()
    const val STOP_LINE = 0xFFFFC107.toInt()
    const val LANE_ZONE = 0xFF00E5FF.toInt()

    /**
     * [mask] as ARGB for the screen, drawn over the model input: the classes tinted, the stop
     * corridor's edges in white and, across the corridor, the stop line: something blocking the
     * floor at or below it is closer than [ObstacleStop.STOP_ROWS]. The lane departure zone
     * ([LaneDeparture]) is outlined in cyan.
     */
    fun overlay(mask: ByteArray, out: IntArray) {
        for (p in mask.indices) {
            out[p] =
                when (mask[p]) {
                    FLOOR -> FLOOR_TINT
                    TAPE -> TAPE_TINT
                    else -> OTHER_TINT
                }
        }
        val c0 = ObstacleStop.corridorStart()
        val c1 = WIDTH - 1 - c0
        for (y in 0 until HEIGHT) {
            out[y * WIDTH + c0] = CORRIDOR_EDGE
            out[y * WIDTH + c1] = CORRIDOR_EDGE
        }
        val line = (HEIGHT - ObstacleStop.STOP_ROWS).toInt() * WIDTH
        for (x in c0 + 1 until c1) out[line + x] = STOP_LINE
        val z0 = LaneDeparture.zoneStart()
        val z1 = WIDTH - 1 - z0
        val top = HEIGHT - LaneDeparture.ZONE_ROWS
        for (x in z0..z1) out[top * WIDTH + x] = LANE_ZONE
        for (y in top until HEIGHT) {
            out[y * WIDTH + z0] = LANE_ZONE
            out[y * WIDTH + z1] = LANE_ZONE
        }
    }

    /** Per pixel the most probable class; on a tie the lower one, as numpy's argmax. */
    fun classes(probabilities: FloatArray, mask: ByteArray) {
        for (p in mask.indices) {
            val i = p * CLASSES
            var best = 0
            for (c in 1 until CLASSES) if (probabilities[i + c] > probabilities[i + best]) best = c
            mask[p] = best.toByte()
        }
    }
}
