package org.openbot.pilot.vehicle

/**
 * Ackermann command in raw device units [-255, 255]: positive steering turns right, positive
 * throttle drives forward. Same as the old app's Control.
 */
data class Control(val steering: Float, val throttle: Float) {
    companion object {
        const val MAX = 255f
        val STOP = Control(0f, 0f)

        fun clamped(steering: Float, throttle: Float) =
            Control(steering.coerceIn(-MAX, MAX), throttle.coerceIn(-MAX, MAX))
    }
}

/** Indicator values: also the models' cmd input. Messages as the old app's Vehicle.setIndicator. */
enum class Indicator(val value: Int, val message: String) {
    LEFT(-1, "i1,0\n"),
    OFF(0, "i0,0\n"),
    RIGHT(1, "i0,1\n"),
    REVERSE(2, "i0,0,1\n"),
}

/** Throttle scale of the old app's speed modes; steering is never scaled. */
enum class SpeedMode(val value: Int) {
    SLOW(128),
    NORMAL(192),
    FAST(255);

    fun up() = entries[minOf(ordinal + 1, entries.size - 1)]

    fun down() = entries[maxOf(ordinal - 1, 0)]
}
