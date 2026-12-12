package org.openbot.pilot.inference

import android.content.Context
import com.google.ai.edge.litert.Accelerator
import com.google.ai.edge.litert.BuiltinNpuAcceleratorProvider
import com.google.ai.edge.litert.CompiledModel
import com.google.ai.edge.litert.Environment
import com.google.ai.edge.litert.NpuCompatibilityChecker
import com.google.ai.edge.litert.TensorBuffer
import java.io.File

/** Where a model runs. */
enum class Backend {
    CPU,
    GPU,
    NPU,
}

/**
 * A CMDNAV or CMDNAV_SEQ model (`img_input` [1, h, w, 3 x frames], `cmd_input` [1, 1] -> [1, 2])
 * on LiteRT's
 * CompiledModel, on exactly one accelerator: GPU and NPU get no CPU fallback, so if the model
 * loads it runs there entirely, and if any operator can't, the constructor throws. Buffers are
 * made once and reused; the constructor ends with one warm-up run (GPU shaders, NPU compilation).
 */
class LiteRtEngine(context: Context, file: File, backend: Backend, numThreads: Int = 4) : Engine {

    private val model: CompiledModel
    private var inputs: List<TensorBuffer> = emptyList()
    private var outputs: List<TensorBuffer> = emptyList()
    private val imgIndex: Int
    private val cmdIndex: Int
    private val cmd = FloatArray(1)

    override val label = labelFor(backend, numThreads)
    override val inputWidth: Int
    override val inputHeight: Int
    override val inputChannels: Int

    @Volatile
    override var lastInferenceMs = 0f
        private set

    init {
        model = CompiledModel.create(file.path, optionsFor(backend, numThreads), environmentFor(context, backend))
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
                "Not a single-frame or frame-stack model (inputs $sizes); memory models aren't supported"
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

        internal fun labelFor(backend: Backend, numThreads: Int) =
            when (backend) {
                Backend.CPU -> "LiteRT CPU x$numThreads"
                Backend.GPU -> "LiteRT GPU"
                Backend.NPU -> "LiteRT NPU (MediaTek)"
            }

        /** Exactly one accelerator: GPU and NPU get no CPU fallback. */
        internal fun optionsFor(backend: Backend, numThreads: Int): CompiledModel.Options {
            val options =
                when (backend) {
                    Backend.CPU -> CompiledModel.Options(Accelerator.CPU)
                    Backend.GPU -> CompiledModel.Options(Accelerator.GPU).disableAutoFallbackToCpu()
                    Backend.NPU -> CompiledModel.Options(Accelerator.NPU).disableAutoFallbackToCpu()
                }
            options.cpuOptions = CompiledModel.CpuOptions(numThreads = numThreads)
            return options
        }

        /** One environment per process and kind, shared by every engine. */
        internal fun environmentFor(context: Context, backend: Backend) =
            if (backend == Backend.NPU) npuEnvironment(context) else environment

        /** CPU and GPU: one per process, kept open, so the GPU library loads once. */
        private val environment by lazy { Environment.create() }

        /** NPU: its own environment, made on first use, so an NPU problem never touches CPU/GPU. */
        @Volatile
        private var npu: Environment? = null

        @Synchronized
        private fun npuEnvironment(context: Context): Environment {
            npu?.let { return it }
            val provider = BuiltinNpuAcceleratorProvider(context.applicationContext, NpuCompatibilityChecker.Mediatek)
            require(provider.isDeviceSupported()) { "this phone's chip isn't on LiteRT's MediaTek NPU list" }
            return Environment.create(context.applicationContext, provider).also { npu = it }
        }
    }
}
