package org.openbot.pilot.model

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.RectF
import kotlin.math.abs
import kotlin.math.max

/**
 * The old app's model input, line by line: camera frame -> crop bitmap with
 * ImageUtils.getTransformationMatrix and a plain Canvas draw (no Paint, so no filtering), then
 * RGB / 255 as NHWC floats (Autopilot.addPixelValue with IMAGE_MEAN 0, IMAGE_STD 255). Any change
 * here changes what the models see; keep it identical to android/robot.
 */
object Preprocess {

    /** Autopilot.getCropRect(): drops the top 240 of 720 rows (left/right/bottom 0). */
    val AUTOPILOT_CROP = RectF(0f, 240f / 720f, 0f, 0f)

    /** Autopilot.getMaintainAspect(). */
    const val MAINTAIN_ASPECT = true

    /** Port of ImageUtils.getTransformationMatrix. */
    fun transformationMatrix(
        srcWidth: Int,
        srcHeight: Int,
        dstWidth: Int,
        dstHeight: Int,
        applyRotation: Int,
        cropRect: RectF,
        maintainAspectRatio: Boolean,
    ): Matrix {
        val matrix = Matrix()

        if (applyRotation != 0) {
            // Translate for crop.
            matrix.postTranslate(
                (cropRect.bottom - cropRect.top) * srcHeight,
                (cropRect.right - cropRect.left) * srcWidth,
            )
        } else {
            matrix.postTranslate(
                (cropRect.right - cropRect.left) * srcWidth,
                (cropRect.bottom - cropRect.top) * srcHeight,
            )
        }

        if (applyRotation != 0) {
            // Translate so the centre of the image is at the origin, then rotate around it.
            matrix.postTranslate(-srcWidth / 2.0f, -srcHeight / 2.0f)
            matrix.postRotate(applyRotation.toFloat())
        }

        // Account for the rotation, if any, then scale.
        val transpose = (abs(applyRotation) + 90) % 180 == 0
        val inWidth = if (transpose) srcHeight else srcWidth
        val inHeight = if (transpose) srcWidth else srcHeight

        if (inWidth != dstWidth || inHeight != dstHeight) {
            val scaleFactorX = dstWidth / inWidth.toFloat()
            val scaleFactorY = dstHeight / inHeight.toFloat()
            if (maintainAspectRatio) {
                // Fill dst completely, keeping the aspect ratio; some of the image falls off.
                val scaleFactor = max(scaleFactorX, scaleFactorY)
                matrix.postScale(scaleFactor, scaleFactor)
            } else {
                matrix.postScale(scaleFactorX, scaleFactorY)
            }
        }

        if (applyRotation != 0) {
            // Back from the origin-centred frame to the destination.
            matrix.postTranslate(dstWidth / 2.0f, dstHeight / 2.0f)
        }
        return matrix
    }

    /**
     * The old app's AutopilotSessionFragment.Crop: one reusable bitmap of the model's input size.
     * [sensorOrientation] is the old app's `90 - screen rotation` (0 in landscape).
     */
    class Crop(
        val frameWidth: Int,
        val frameHeight: Int,
        width: Int,
        height: Int,
        sensorOrientation: Int,
    ) {
        val bitmap: Bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        private val transform =
            transformationMatrix(
                frameWidth, frameHeight, width, height, sensorOrientation, AUTOPILOT_CROP, MAINTAIN_ASPECT,
            )
        private val canvas = Canvas(bitmap)

        fun from(frame: Bitmap): Bitmap {
            canvas.drawBitmap(frame, transform, null)
            return bitmap
        }
    }

    /**
     * AutopilotSeq.convertFramesToByteBuffer: a stack of crops (oldest first) as one NHWC tensor
     * with the frames concatenated on the channel axis, so per pixel the RGB of the oldest frame,
     * then the next, ending with the newest. Wrong order fails silently, the model still answers.
     */
    fun stackToFloats(frames: Array<IntArray>, out: FloatArray) {
        var k = 0
        for (p in frames[0].indices) {
            for (frame in frames) {
                val v = frame[p]
                out[k++] = ((v shr 16) and 0xFF) / 255.0f
                out[k++] = ((v shr 8) and 0xFF) / 255.0f
                out[k++] = (v and 0xFF) / 255.0f
            }
        }
    }

    /** Network.convertBitmapToByteBuffer + Autopilot.addPixelValue: RGB / 255, row by row. */
    fun toFloats(bitmap: Bitmap, pixels: IntArray, out: FloatArray) {
        bitmap.getPixels(pixels, 0, bitmap.width, 0, 0, bitmap.width, bitmap.height)
        var k = 0
        for (p in pixels) {
            out[k++] = ((p shr 16) and 0xFF) / 255.0f
            out[k++] = ((p shr 8) and 0xFF) / 255.0f
            out[k++] = (p and 0xFF) / 255.0f
        }
    }
}
