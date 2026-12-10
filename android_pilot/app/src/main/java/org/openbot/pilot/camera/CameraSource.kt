package org.openbot.pilot.camera

import android.content.Context
import android.graphics.Bitmap
import android.util.Log
import android.util.Size
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.core.SurfaceRequest
import androidx.camera.core.resolutionselector.AspectRatioStrategy
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import java.util.concurrent.Executors
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/**
 * Back camera: a 16:9 preview for the screen and 1280x720 analysis frames as one reused ARGB
 * bitmap, the old app's CameraFragment at its HD setting. Frames arrive on the camera thread in
 * sensor orientation, not rotated, as in the old app.
 */
class CameraSource(
    private val context: Context,
    private val lifecycleOwner: LifecycleOwner,
    private val onFrame: (Bitmap) -> Unit,
) {
    private val executor = Executors.newSingleThreadExecutor { Thread(it, "camera") }
    private var frame: Bitmap? = null
    private val _surfaceRequest = MutableStateFlow<SurfaceRequest?>(null)

    /** For the Compose viewfinder. */
    val surfaceRequest: StateFlow<SurfaceRequest?> = _surfaceRequest.asStateFlow()

    fun start() {
        val future = ProcessCameraProvider.getInstance(context)
        future.addListener({ bind(future.get()) }, ContextCompat.getMainExecutor(context))
    }

    private fun bind(provider: ProcessCameraProvider) {
        val preview =
            Preview.Builder()
                .setResolutionSelector(
                    ResolutionSelector.Builder()
                        .setAspectRatioStrategy(AspectRatioStrategy.RATIO_16_9_FALLBACK_AUTO_STRATEGY)
                        .build()
                )
                .build()
        preview.setSurfaceProvider { _surfaceRequest.value = it }

        val analysis =
            ImageAnalysis.Builder()
                .setResolutionSelector(
                    ResolutionSelector.Builder()
                        .setAspectRatioStrategy(AspectRatioStrategy.RATIO_16_9_FALLBACK_AUTO_STRATEGY)
                        .setResolutionStrategy(
                            ResolutionStrategy(
                                ANALYSIS_SIZE,
                                ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER,
                            )
                        )
                        .build()
                )
                .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_RGBA_8888)
                .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                .build()
        analysis.setAnalyzer(executor) { image -> image.use { onFrame(toBitmap(it)) } }

        try {
            provider.unbindAll()
            provider.bindToLifecycle(lifecycleOwner, CameraSelector.DEFAULT_BACK_CAMERA, preview, analysis)
        } catch (e: Exception) {
            Log.e(TAG, "Use case binding failed", e)
        }
    }

    /** Into the reused bitmap; CameraX's RGBA buffer is a Bitmap's ARGB_8888 memory layout. */
    private fun toBitmap(image: ImageProxy): Bitmap {
        val bitmap =
            frame?.takeIf { it.width == image.width && it.height == image.height }
                ?: Bitmap.createBitmap(image.width, image.height, Bitmap.Config.ARGB_8888).also { frame = it }
        val plane = image.planes[0]
        if (plane.rowStride == image.width * 4) {
            plane.buffer.rewind()
            bitmap.copyPixelsFromBuffer(plane.buffer)
        } else {
            // Padded rows: let CameraX unpack them.
            val unpacked = image.toBitmap()
            android.graphics.Canvas(bitmap).drawBitmap(unpacked, 0f, 0f, null)
            unpacked.recycle()
        }
        return bitmap
    }

    fun shutdown() = executor.shutdown()

    companion object {
        private const val TAG = "CameraSource"

        /** The old app's Enums.Preview.HD in landscape. */
        val ANALYSIS_SIZE = Size(1280, 720)
    }
}
