package org.openbot.pilot.model

import android.graphics.Bitmap
import kotlin.math.abs
import kotlin.math.min

/**
 * The old app's FrameHistory: a short time-stamped ring of the latest model-input crops, so a
 * frame-stack model gets frames spaced as in training however long inference takes. Every camera
 * frame goes in; the stack is the frame nearest each requested age. Written on the camera thread,
 * read on the inference thread; reads copy out.
 */
class FrameHistory(private val capacity: Int, numPixels: Int) {
    private val timestamps = LongArray(capacity)
    private val pixels = Array(capacity) { IntArray(numPixels) }

    /** Next slot to write; the ring holds the newest [size] frames ending just before it. */
    private var next = 0
    private var size = 0

    /** Records one frame. The bitmap is read out right away and not kept. */
    @Synchronized
    fun add(timestampMs: Long, frame: Bitmap) {
        frame.getPixels(pixels[next], 0, frame.width, 0, 0, frame.width, frame.height)
        timestamps[next] = timestampMs
        next = (next + 1) % capacity
        if (size < capacity) ++size
    }

    /**
     * Fills [out] with the frames closest to [agesMs] (newest first, 0 = the newest frame), oldest
     * first into out[0]. A stack reaching back further than the ring repeats the oldest frame, as
     * the training window builder does at the start of a recording. Returns the span in ms between
     * the oldest and newest frame used, or -1 with nothing recorded yet.
     */
    @Synchronized
    fun fill(agesMs: FloatArray, out: Array<IntArray>): Long {
        if (size == 0) return -1
        val now = timestamps[(next - 1 + capacity) % capacity]
        var oldest = now
        for (i in agesMs.indices) {
            val slot = nearest(now - agesMs[i].toLong())
            // agesMs is newest first, the stack oldest first.
            System.arraycopy(pixels[slot], 0, out[agesMs.size - 1 - i], 0, pixels[slot].size)
            oldest = min(oldest, timestamps[slot])
        }
        return now - oldest
    }

    /** Slot whose timestamp is closest to the target. */
    private fun nearest(targetMs: Long): Int {
        var best = (next - 1 + capacity) % capacity
        var bestDistance = Long.MAX_VALUE
        for (i in 0 until size) {
            val slot = (next - 1 - i + capacity) % capacity
            val distance = abs(timestamps[slot] - targetMs)
            if (distance < bestDistance) {
                bestDistance = distance
                best = slot
            } else {
                // Timestamps fall as we walk back, so once moving away we are past it.
                break
            }
        }
        return best
    }

    companion object {
        /** Frame period of the recordings the offsets count in (30 fps). */
        const val DATASET_FRAME_PERIOD_MS = 1000f / 30f

        /** Offsets to fall back on when the file name doesn't carry the trained ones. */
        private const val DEFAULT_SEQ_STRIDE = 2

        /**
         * The frame offsets the model was trained with, newest first, from the `_seq0-3-6` tag in
         * its file name (the .tflite itself can't say). A missing tag, or one that doesn't match the
         * model's depth, gives a stride of 2, as in the old app.
         */
        fun seqOffsets(fileName: String, seqLen: Int): IntArray {
            Regex("_seq(\\d+(?:-\\d+)*)").find(fileName)?.let { match ->
                val parts = match.groupValues[1].split("-")
                if (parts.size == seqLen) return IntArray(seqLen) { parts[it].toInt() }
            }
            return IntArray(seqLen) { it * DEFAULT_SEQ_STRIDE }
        }
    }
}
