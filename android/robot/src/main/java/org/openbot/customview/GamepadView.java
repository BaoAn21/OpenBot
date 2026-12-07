package org.openbot.customview;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.RectF;
import android.util.AttributeSet;
import android.view.KeyEvent;
import android.view.MotionEvent;
import android.view.View;
import java.util.HashSet;
import java.util.Set;

/**
 * A small Xbox gamepad that lights up what is held on the real one, for screen recordings: the
 * stick dots follow the sticks, the triggers fill as far as they are pressed, and the bumpers,
 * A/B/X/Y, d-pad, stick clicks and View/Menu/Xbox light while held. It reads the raw axes and keys,
 * not the drive mode, so it shows every input whatever the mode. Fed by {@link #onKey} and {@link
 * #onMotion} on the UI thread.
 */
public class GamepadView extends View {
  // Laid out in design units, scaled to fit the view.
  private static final float W = 240;
  private static final float H = 130;
  /** A stick pushed less than this counts as centred for its highlight; the dot is drawn raw. */
  private static final float DEADZONE = 0.1f;
  /** How far a stick's dot moves at full deflection, design units. */
  private static final float STICK_TRAVEL = 9;

  private static final int LIT = Color.rgb(0xFF, 0xD9, 0x66);
  private static final int IDLE = Color.argb(200, 255, 255, 255);
  private static final int A_COLOR = Color.rgb(0x6B, 0xBE, 0x45);
  private static final int B_COLOR = Color.rgb(0xE5, 0x41, 0x3B);
  private static final int X_COLOR = Color.rgb(0x3A, 0x7F, 0xD5);
  private static final int Y_COLOR = Color.rgb(0xF5, 0xC0, 0x00);

  private final Set<Integer> pressed = new HashSet<>();
  private float leftX, leftY, rightX, rightY, leftTrigger, rightTrigger, hatX, hatY;

  private final Paint body = new Paint(Paint.ANTI_ALIAS_FLAG);
  private final Paint line = new Paint(Paint.ANTI_ALIAS_FLAG);
  private final Paint fill = new Paint(Paint.ANTI_ALIAS_FLAG);
  private final Paint text = new Paint(Paint.ANTI_ALIAS_FLAG);
  private final RectF rect = new RectF();

  public GamepadView(final Context context, final AttributeSet attrs) {
    super(context, attrs);
    body.setColor(Color.argb(150, 0, 0, 0));
    line.setStyle(Paint.Style.STROKE);
    fill.setStyle(Paint.Style.FILL);
    text.setTextAlign(Paint.Align.CENTER);
    text.setFakeBoldText(true);
  }

  /** A press adds the button, a release removes it. */
  public void onKey(KeyEvent event) {
    final boolean changed;
    if (event.getAction() == KeyEvent.ACTION_DOWN) changed = pressed.add(event.getKeyCode());
    else if (event.getAction() == KeyEvent.ACTION_UP) changed = pressed.remove(event.getKeyCode());
    else changed = false;
    if (changed) invalidate();
  }

  /** Sticks, triggers and the d-pad hat, as Android maps an Xbox pad. */
  public void onMotion(MotionEvent event) {
    leftX = event.getAxisValue(MotionEvent.AXIS_X);
    leftY = event.getAxisValue(MotionEvent.AXIS_Y);
    rightX = event.getAxisValue(MotionEvent.AXIS_Z);
    rightY = event.getAxisValue(MotionEvent.AXIS_RZ);
    leftTrigger =
        Math.max(
            event.getAxisValue(MotionEvent.AXIS_BRAKE),
            event.getAxisValue(MotionEvent.AXIS_LTRIGGER));
    rightTrigger =
        Math.max(
            event.getAxisValue(MotionEvent.AXIS_GAS),
            event.getAxisValue(MotionEvent.AXIS_RTRIGGER));
    hatX = event.getAxisValue(MotionEvent.AXIS_HAT_X);
    hatY = event.getAxisValue(MotionEvent.AXIS_HAT_Y);
    invalidate();
  }

  @Override
  protected void onDraw(Canvas canvas) {
    super.onDraw(canvas);
    final float scale = Math.min(getWidth() / W, getHeight() / H);
    canvas.save();
    canvas.translate((getWidth() - W * scale) / 2, (getHeight() - H * scale) / 2);
    canvas.scale(scale, scale);

    trigger(canvas, 20, "LT", leftTrigger);
    trigger(canvas, 165, "RT", rightTrigger);
    bumper(canvas, 20, "LB", KeyEvent.KEYCODE_BUTTON_L1);
    bumper(canvas, 165, "RB", KeyEvent.KEYCODE_BUTTON_R1);

    rect.set(8, 28, 232, 128);
    canvas.drawRoundRect(rect, 34, 34, body);
    outline(false);
    canvas.drawRoundRect(rect, 34, 34, line);

    stick(canvas, 62, 62, leftX, leftY, KeyEvent.KEYCODE_BUTTON_THUMBL);
    stick(canvas, 148, 100, rightX, rightY, KeyEvent.KEYCODE_BUTTON_THUMBR);
    dpad(canvas, 95, 100);
    face(canvas, 180, 47, "Y", KeyEvent.KEYCODE_BUTTON_Y, Y_COLOR);
    face(canvas, 195, 62, "B", KeyEvent.KEYCODE_BUTTON_B, B_COLOR);
    face(canvas, 180, 77, "A", KeyEvent.KEYCODE_BUTTON_A, A_COLOR);
    face(canvas, 165, 62, "X", KeyEvent.KEYCODE_BUTTON_X, X_COLOR);
    small(canvas, 105, 54, 4, KeyEvent.KEYCODE_BUTTON_SELECT); // View
    small(canvas, 135, 54, 4, KeyEvent.KEYCODE_BUTTON_START); // Menu
    small(canvas, 120, 40, 6, KeyEvent.KEYCODE_BUTTON_MODE); // Xbox

    canvas.restore();
  }

  private void outline(boolean lit) {
    line.setColor(lit ? LIT : IDLE);
    line.setStrokeWidth(lit ? 2.5f : 1.5f);
  }

  private void label(Canvas canvas, String s, float x, float y, float size, int color) {
    text.setTextSize(size);
    text.setColor(color);
    // y is the label's centre, not its baseline.
    canvas.drawText(s, x, y - (text.ascent() + text.descent()) / 2, text);
  }

  /** A bar filled as far as the trigger is pressed. */
  private void trigger(Canvas canvas, float left, String name, float value) {
    final float width = 55;
    value = Math.max(0, Math.min(1, value));
    if (value > 0.02f) {
      fill.setColor(LIT);
      rect.set(left, 2, left + width * value, 11);
      canvas.drawRoundRect(rect, 3, 3, fill);
    }
    rect.set(left, 2, left + width, 11);
    outline(value > 0.02f);
    canvas.drawRoundRect(rect, 3, 3, line);
    label(canvas, name, left + width / 2, 6.5f, 7, value > 0.5f ? Color.BLACK : Color.WHITE);
  }

  private void bumper(Canvas canvas, float left, String name, int keyCode) {
    final boolean lit = pressed.contains(keyCode);
    rect.set(left, 15, left + 55, 24);
    if (lit) {
      fill.setColor(LIT);
      canvas.drawRoundRect(rect, 4, 4, fill);
    }
    outline(lit);
    canvas.drawRoundRect(rect, 4, 4, line);
    label(canvas, name, left + 27.5f, 19.5f, 7, lit ? Color.BLACK : Color.WHITE);
  }

  /** The ring lights when the stick is pushed, the dot fills when it is clicked. */
  private void stick(Canvas canvas, float cx, float cy, float x, float y, int clickKeyCode) {
    outline(Math.hypot(x, y) > DEADZONE);
    canvas.drawCircle(cx, cy, 16, line);
    fill.setColor(pressed.contains(clickKeyCode) ? LIT : IDLE);
    canvas.drawCircle(cx + x * STICK_TRAVEL, cy + y * STICK_TRAVEL, 8, fill);
  }

  /** Lit from the hat axes or the d-pad keys, whichever the pad sends. */
  private void dpad(Canvas canvas, float cx, float cy) {
    final boolean up = hatY < -0.5f || pressed.contains(KeyEvent.KEYCODE_DPAD_UP);
    final boolean down = hatY > 0.5f || pressed.contains(KeyEvent.KEYCODE_DPAD_DOWN);
    final boolean left = hatX < -0.5f || pressed.contains(KeyEvent.KEYCODE_DPAD_LEFT);
    final boolean right = hatX > 0.5f || pressed.contains(KeyEvent.KEYCODE_DPAD_RIGHT);
    arm(canvas, cx - 4, cy - 13, cx + 4, cy - 4, up);
    arm(canvas, cx - 4, cy + 4, cx + 4, cy + 13, down);
    arm(canvas, cx - 13, cy - 4, cx - 4, cy + 4, left);
    arm(canvas, cx + 4, cy - 4, cx + 13, cy + 4, right);
  }

  private void arm(Canvas canvas, float l, float t, float r, float b, boolean lit) {
    rect.set(l, t, r, b);
    if (lit) {
      fill.setColor(LIT);
      canvas.drawRect(rect, fill);
    }
    outline(lit);
    canvas.drawRect(rect, line);
  }

  /** Held: filled in the button's own colour. Idle: an outline with the letter in that colour. */
  private void face(Canvas canvas, float cx, float cy, String name, int keyCode, int color) {
    final boolean lit = pressed.contains(keyCode);
    if (lit) {
      fill.setColor(color);
      canvas.drawCircle(cx, cy, 7, fill);
    }
    outline(lit);
    canvas.drawCircle(cx, cy, 7, line);
    label(canvas, name, cx, cy, 8, lit ? Color.WHITE : color);
  }

  private void small(Canvas canvas, float cx, float cy, float radius, int keyCode) {
    final boolean lit = pressed.contains(keyCode);
    if (lit) {
      fill.setColor(LIT);
      canvas.drawCircle(cx, cy, radius, fill);
    }
    outline(lit);
    canvas.drawCircle(cx, cy, radius, line);
  }
}
