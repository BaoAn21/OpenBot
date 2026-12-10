package org.openbot.pilot.inference

import com.google.ai.edge.litert.Accelerator
import com.google.ai.edge.litert.CompiledModel
import com.google.ai.edge.litert.Environment
import com.google.ai.edge.litert.TensorBuffer
import java.io.File

/**
 * A CMDNAV model (`img_input` [1, h, w, c], `cmd_input` [1, 1] -> [1, 2]) on LiteRT's
 * CompiledModel. GPU runs with the CPU as fallback for operators the GPU lacks. Buffers are made
 * once and reused; the constructor ends with one warm-up run (GPU shader compilation).
 */
class LiteRtEngine(file: File, useGpu: Boolean, numThreads: Int = 4) : Engine {

    private val model: CompiledModel
    private var inputs: List<TensorBuffer> = emptyList()
    private var outputs: List<TensorBuffer> = emptyList()
    private val imgIndex: Int
    private val cmdIndex: Int
    private val cmd = FloatArray(1)

    override val label = if (useGpu) "LiteRT GPU" else "LiteRT CPU x$numThreads"
    override val inputWidth: Int
    override val inputHeight: Int
    override val inputChannels: Int

    @Volatile
    override var lastInferenceMs = 0f
        private set

    init {
        val options =
            if (useGpu) CompiledModel.Options(Accelerator.GPU, Accelerator.CPU)
            else CompiledModel.Options(Accelerator.CPU)
        options.cpuOptions = CompiledModel.CpuOptions(numThreads = numThreads)
        model = CompiledModel.create(file.path, options, environment)
        try {
            val dims =
                model.getInputTensorType(IMG_INPUT, SIGNATURE).layout?.dimensions
                    ?: throw IllegalArgumentException("$IMG_INPUT has no shape")
            if (dims.size != 4) throw IllegalArgumentException("$IMG_INPUT is not [1, h, w, c]: $dims")
            inputHeight = dims[1]
            inputWidth = dims[2]
            inputChannels = dims[3]
            inputs = model.createInputBuffers(SIGNATURE)
            outputs = model.createOutputBuffers(SIGNATURE)
            // The signature's input order isn't fixed; tell them apart by size.
            val sizes = inputs.map { it.readFloat().size }
            imgIndex = sizes.indexOf(inputHeight * inputWidth * inputChannels)
            cmdIndex = sizes.indexOf(1)
            require(inputs.size == 2 && imgIndex >= 0 && cmdIndex >= 0) {
                "Not a CMDNAV model (inputs $sizes); memory models come later"
            }
            predict(FloatArray(inputHeight * inputWidth * inputChannels), 0f)
        } catch (e: Exception) {
            close()
            throw e
        }
    }

    override fun predict(image: FloatArray, cmd: Float): FloatArray {
        inputs[imgIndex].writeFloat(image)
        this.cmd[0] = cmd
        inputs[cmdIndex].writeFloat(this.cmd)
        val start = System.nanoTime()
        model.run(inputs, outputs, SIGNATURE)
        val out = outputs[0].readFloat()
        lastInferenceMs = (System.nanoTime() - start) / 1e6f
        return out
    }

    override fun close() {
        runCatching { inputs.forEach { it.close() } }
        runCatching { outputs.forEach { it.close() } }
        model.close()
    }

    companion object {
        private const val SIGNATURE = "serving_default"
        private const val IMG_INPUT = "img_input"

        /** One per process, kept open, so the GPU accelerator library loads once. */
        private val environment by lazy { Environment.create() }
    }
}
