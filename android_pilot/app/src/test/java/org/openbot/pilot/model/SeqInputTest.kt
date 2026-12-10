package org.openbot.pilot.model

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class SeqInputTest {

    @Test
    fun offsetsFromFileName() {
        assertArrayEquals(intArrayOf(0, 3, 6), FrameHistory.seqOffsets("bwd_rnn_final_seq0-3-6.tflite", 3))
        assertArrayEquals(intArrayOf(0, 3, 6), FrameHistory.seqOffsets("bwd_s15-27_dk_rnn_seq0-3-6.tflite", 3))
        // No tag, or one that doesn't match the depth: stride 2, as in the old app.
        assertArrayEquals(intArrayOf(0, 2, 4), FrameHistory.seqOffsets("rnn.tflite", 3))
        assertArrayEquals(intArrayOf(0, 2, 4), FrameHistory.seqOffsets("rnn_seq0-3.tflite", 3))
    }

    /** Per pixel the oldest frame's RGB first, as tf.concat(frames, axis=-1) lays them out. */
    @Test
    fun stackIsInterleavedPerPixelOldestFirst() {
        fun argb(r: Int, g: Int, b: Int) = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
        val oldest = intArrayOf(argb(1, 2, 3), argb(4, 5, 6))
        val newest = intArrayOf(argb(7, 8, 9), argb(10, 11, 12))
        val out = FloatArray(12)
        Preprocess.stackToFloats(arrayOf(oldest, newest), out)
        val expected = floatArrayOf(1f, 2f, 3f, 7f, 8f, 9f, 4f, 5f, 6f, 10f, 11f, 12f).map { it / 255f }
        assertEquals(expected, out.toList())
    }
}
