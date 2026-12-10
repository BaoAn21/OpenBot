package org.openbot.pilot.inference

/**
 * One loaded driving model on one runtime. Created, run and closed on the same thread.
 * LiteRT now; ExecuTorch will be a second implementation.
 */
interface Engine : AutoCloseable {
    /** Runtime and accelerator, for the screen, e.g. "LiteRT GPU". */
    val label: String

    val inputWidth: Int
    val inputHeight: Int

    /** Image channels: 3 for a single frame, 3 x frames for a frame stack. */
    val inputChannels: Int

    /** Milliseconds of the last [predict]: run plus reading the output back. */
    val lastInferenceMs: Float

    /**
     * One frame: [image] is NHWC floats of [inputHeight] x [inputWidth] x [inputChannels], [cmd]
     * the indicator value. Returns the model output, (steering, throttle) in [-1, 1].
     */
    fun predict(image: FloatArray, cmd: Float): FloatArray
}
