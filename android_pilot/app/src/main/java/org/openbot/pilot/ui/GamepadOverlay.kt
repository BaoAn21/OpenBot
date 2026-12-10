package org.openbot.pilot.ui

import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.view.KeyEvent
import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas
import kotlin.math.hypot
import kotlin.math.min
import org.openbot.pilot.input.GamepadState

/**
 * The old app's GamepadView: a small Xbox pad that lights up what is held on the real one, for
 * screen recordings. Stick dots follow the sticks, triggers fill as far as they are pressed,
 * bumpers, A/B/X/Y, d-pad, stick clicks and View/Menu/Xbox light while held. Same drawing code,
 * on the native canvas.
 */
@Composable
fun GamepadOverlay(state: GamepadState, modifier: Modifier = Modifier) {
    val painter = remember { GamepadPainter() }
    Canvas(modifier) { drawIntoCanvas { painter.draw(it.nativeCanvas, size.width, size.height, state) } }
}

private class GamepadPainter {
    private val body = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.argb(150, 0, 0, 0) }
    private val line = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE }
    private val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }
    private val text =
        Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textAlign = Paint.Align.CENTER
            isFakeBoldText = true
        }
    private val rect = RectF()
    private var pressed: Set<Int> = emptySet()

    fun draw(canvas: Canvas, width: Float, height: Float, s: GamepadState) {
        pressed = s.pressed
        val scale = min(width / W, height / H)
        canvas.save()
        canvas.translate((width - W * scale) / 2, (height - H * scale) / 2)
        canvas.scale(scale, scale)
        trigger(canvas, 20f, "LT", s.leftTrigger)
        trigger(canvas, 165f, "RT", s.rightTrigger)
        bumper(canvas, 20f, "LB", KeyEvent.KEYCODE_BUTTON_L1)
        bumper(canvas, 165f, "RB", KeyEvent.KEYCODE_BUTTON_R1)
        rect.set(8f, 28f, 232f, 128f)
        canvas.drawRoundRect(rect, 34f, 34f, body)
        outline(false)
        canvas.drawRoundRect(rect, 34f, 34f, line)
        stick(canvas, 62f, 62f, s.leftX, s.leftY, KeyEvent.KEYCODE_BUTTON_THUMBL)
        stick(canvas, 148f, 100f, s.rightX, s.rightY, KeyEvent.KEYCODE_BUTTON_THUMBR)
        dpad(canvas, 95f, 100f, s.hatX, s.hatY)
        face(canvas, 180f, 47f, "Y", KeyEvent.KEYCODE_BUTTON_Y, Y_COLOR)
        face(canvas, 195f, 62f, "B", KeyEvent.KEYCODE_BUTTON_B, B_COLOR)
        face(canvas, 180f, 77f, "A", KeyEvent.KEYCODE_BUTTON_A, A_COLOR)
        face(canvas, 165f, 62f, "X", KeyEvent.KEYCODE_BUTTON_X, X_COLOR)
        small(canvas, 105f, 54f, 4f, KeyEvent.KEYCODE_BUTTON_SELECT) // View
        small(canvas, 135f, 54f, 4f, KeyEvent.KEYCODE_BUTTON_START) // Menu
        small(canvas, 120f, 40f, 6f, KeyEvent.KEYCODE_BUTTON_MODE) // Xbox
        canvas.restore()
    }

    private fun outline(lit: Boolean) {
        line.color = if (lit) LIT else IDLE
        line.strokeWidth = if (lit) 2.5f else 1.5f
    }

    private fun label(canvas: Canvas, s: String, x: Float, y: Float, size: Float, color: Int) {
        text.textSize = size
        text.color = color
        // y is the label's centre, not its baseline.
        canvas.drawText(s, x, y - (text.ascent() + text.descent()) / 2, text)
    }

    /** A bar filled as far as the trigger is pressed. */
    private fun trigger(canvas: Canvas, left: Float, name: String, raw: Float) {
        val width = 55f
        val value = raw.coerceIn(0f, 1f)
        if (value > 0.02f) {
            fill.color = LIT
            rect.set(left, 2f, left + width * value, 11f)
            canvas.drawRoundRect(rect, 3f, 3f, fill)
        }
        rect.set(left, 2f, left + width, 11f)
        outline(value > 0.02f)
        canvas.drawRoundRect(rect, 3f, 3f, line)
        label(canvas, name, left + width / 2, 6.5f, 7f, if (value > 0.5f) Color.BLACK else Color.WHITE)
    }

    private fun bumper(canvas: Canvas, left: Float, name: String, keyCode: Int) {
        val lit = keyCode in pressed
        rect.set(left, 15f, left + 55f, 24f)
        if (lit) {
            fill.color = LIT
            canvas.drawRoundRect(rect, 4f, 4f, fill)
        }
        outline(lit)
        canvas.drawRoundRect(rect, 4f, 4f, line)
        label(canvas, name, left + 27.5f, 19.5f, 7f, if (lit) Color.BLACK else Color.WHITE)
    }

    /** The ring lights when the stick is pushed, the dot fills when it is clicked. */
    private fun stick(canvas: Canvas, cx: Float, cy: Float, x: Float, y: Float, clickKeyCode: Int) {
        outline(hypot(x, y) > DEADZONE)
        canvas.drawCircle(cx, cy, 16f, line)
        fill.color = if (clickKeyCode in pressed) LIT else IDLE
        canvas.drawCircle(cx + x * STICK_TRAVEL, cy + y * STICK_TRAVEL, 8f, fill)
    }

    /** Lit from the hat axes or the d-pad keys, whichever the pad sends. */
    private fun dpad(canvas: Canvas, cx: Float, cy: Float, hatX: Float, hatY: Float) {
        val up = hatY < -0.5f || KeyEvent.KEYCODE_DPAD_UP in pressed
        val down = hatY > 0.5f || KeyEvent.KEYCODE_DPAD_DOWN in pressed
        val left = hatX < -0.5f || KeyEvent.KEYCODE_DPAD_LEFT in pressed
        val right = hatX > 0.5f || KeyEvent.KEYCODE_DPAD_RIGHT in pressed
        arm(canvas, cx - 4, cy - 13, cx + 4, cy - 4, up)
        arm(canvas, cx - 4, cy + 4, cx + 4, cy + 13, down)
        arm(canvas, cx - 13, cy - 4, cx - 4, cy + 4, left)
        arm(canvas, cx + 4, cy - 4, cx + 13, cy + 4, right)
    }

    private fun arm(canvas: Canvas, l: Float, t: Float, r: Float, b: Float, lit: Boolean) {
        rect.set(l, t, r, b)
        if (lit) {
            fill.color = LIT
            canvas.drawRect(rect, fill)
        }
        outline(lit)
        canvas.drawRect(rect, line)
    }

    /** Held: filled in the button's own colour. Idle: an outline with the letter in that colour. */
    private fun face(canvas: Canvas, cx: Float, cy: Float, name: String, keyCode: Int, color: Int) {
        val lit = keyCode in pressed
        if (lit) {
            fill.color = color
            canvas.drawCircle(cx, cy, 7f, fill)
        }
        outline(lit)
        canvas.drawCircle(cx, cy, 7f, line)
        label(canvas, name, cx, cy, 8f, if (lit) Color.WHITE else color)
    }

    private fun small(canvas: Canvas, cx: Float, cy: Float, radius: Float, keyCode: Int) {
        val lit = keyCode in pressed
        if (lit) {
            fill.color = LIT
            canvas.drawCircle(cx, cy, radius, fill)
        }
        outline(lit)
        canvas.drawCircle(cx, cy, radius, line)
    }

    companion object {
        // Laid out in design units, scaled to fit.
        private const val W = 240f
        private const val H = 130f

        /** A stick pushed less than this counts as centred for its highlight; the dot is drawn raw. */
        private const val DEADZONE = 0.1f

        /** How far a stick's dot moves at full deflection, design units. */
        private const val STICK_TRAVEL = 9f
        private val LIT = Color.rgb(0xFF, 0xD9, 0x66)
        private val IDLE = Color.argb(200, 255, 255, 255)
        private val A_COLOR = Color.rgb(0x6B, 0xBE, 0x45)
        private val B_COLOR = Color.rgb(0xE5, 0x41, 0x3B)
        private val X_COLOR = Color.rgb(0x3A, 0x7F, 0xD5)
        private val Y_COLOR = Color.rgb(0xF5, 0xC0, 0x00)
    }
}
