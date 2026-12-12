package org.openbot.pilot.inference

import android.content.Context
import com.google.ai.edge.litert.CompiledModel
import com.google.ai.edge.litert.TensorBuffer
import java.io.File
import org.openbot.pilot.adas.FloorMask

/**
 * The floor/tape U-Net of policy/pushpush (train_unet.py): the model input crop as NHWC floats,
 * [1, 96, 256, 3], in; per pixel the probabilities of other / floor / tape out, turned into one
 * class per pixel. Same accelerators and rules as [LiteRtEngine] (exactly one accelerator, buffers
 * made once, a warm-up run in the constructor). Created, run and closed on the inference thread.
 */
class FloorEngine(context: Context, file: File, backend: Backend, numThreads: Int = 4) : AutoCloseable {

    private val model: CompiledModel
    private var inputs: List<TensorBuffer> = emptyList()
    private var outputs: List<TensorBuffer> = emptyList()

    val label = LiteRtEngine.labelFor(backend, numThreads)

    @Volatile
    var lastInferenceMs = 0f
        private set

    init {
        model =
            CompiledModel.create(
                file.path, LiteRtEngine.optionsFor(backend, numThreads), LiteRtEngine.environmentFor(context, backend),
            )
        try {
            inputs = model.createInputBuffers(SIGNATURE)
            outputs = model.createOutputBuffers(SIGNATURE)
            // Told apart by size: the tensor names depend on how the model was saved.
            val inSizes = inputs.map { it.readFloat().size }
            val outSizes = outputs.map { it.readFloat().size }
            require(inSizes == listOf(FloorMask.PIXELS * 3) && outSizes == listOf(FloorMask.PIXELS * FloorMask.CLASSES)) {
                "Not a floor model: inputs $inSizes, outputs $outSizes; want one " +
                    "${FloorMask.WIDTH}x${FloorMask.HEIGHT}x3 input and x${FloorMask.CLASSES} output"
            }
            segment(FloatArray(FloorMask.PIXELS * 3), ByteArray(FloorMask.PIXELS))
        } catch (e: Exception) {
            close()
            throw e
        }
    }

    /** [image]: the crop as NHWC floats ([Preprocess.toFloats]); writes a [FloorMask] class per pixel into [mask]. */
    fun segment(image: FloatArray, mask: ByteArray) {
        inputs[0].writeFloat(image)
        val start = System.nanoTime()
        model.run(inputs, outputs, SIGNATURE)
        val probabilities = outputs[0].readFloat()
        lastInferenceMs = (System.nanoTime() - start) / 1e6f
        FloorMask.classes(probabilities, mask)
    }

    override fun close() {
        runCatching { inputs.forEach { it.close() } }
        runCatching { outputs.forEach { it.close() } }
        model.close()
    }

    private companion object {
        const val SIGNATURE = "serving_default"
    }
}
