package org.openbot.pilot

import android.content.Intent
import android.hardware.usb.UsbManager
import android.os.Bundle
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import org.openbot.pilot.input.Gamepad
import org.openbot.pilot.session.SessionViewModel
import org.openbot.pilot.ui.SessionScreen
import org.openbot.pilot.ui.theme.PilotTheme

class MainActivity : ComponentActivity() {

    private val session: SessionViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        setContent {
            PilotTheme {
                val state by session.state.collectAsState()
                SessionScreen(
                    state = state,
                    onConnect = session::connect,
                    onDisconnect = session::disconnect,
                    onIndicator = session::toggleIndicator,
                    onSpeedMode = session::setSpeedMode,
                )
            }
        }
    }

    override fun onResume() {
        super.onResume()
        session.connect()
    }

    /** Plugging the board in while the app is open (singleTask) lands here. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.action == UsbManager.ACTION_USB_DEVICE_ATTACHED) session.connect()
    }

    override fun dispatchGenericMotionEvent(event: MotionEvent): Boolean {
        if (Gamepad.isJoystickMove(event)) {
            session.onJoystick(event)
            return true
        }
        return super.dispatchGenericMotionEvent(event)
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (Gamepad.isGamepadKey(event)) {
            session.onGamepadKey(event)
            return true
        }
        return super.dispatchKeyEvent(event)
    }
}
