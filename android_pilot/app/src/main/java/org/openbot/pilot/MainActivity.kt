package org.openbot.pilot

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.usb.UsbManager
import android.os.Bundle
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.Surface
import android.view.WindowManager
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.activity.viewModels
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.core.content.ContextCompat
import org.openbot.pilot.camera.CameraSource
import org.openbot.pilot.input.Gamepad
import org.openbot.pilot.session.SessionViewModel
import org.openbot.pilot.ui.SessionScreen
import org.openbot.pilot.ui.theme.PilotTheme

class MainActivity : ComponentActivity() {

    private val session: SessionViewModel by viewModels()
    private lateinit var camera: CameraSource

    private val cameraPermission =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
            if (granted) camera.start()
            else Toast.makeText(this, "The autopilot needs the camera", Toast.LENGTH_LONG).show()
        }

    private val pickModel =
        registerForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
            uri?.let { session.importModel(it) }
        }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        camera = CameraSource(this, this, session::onFrame)
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
            camera.start()
        } else {
            cameraPermission.launch(Manifest.permission.CAMERA)
        }
        setContent {
            PilotTheme {
                val state by session.state.collectAsState()
                val surfaceRequest by camera.surfaceRequest.collectAsState()
                val gamepad by session.gamepad.collectAsState()
                SessionScreen(
                    state = state,
                    gamepad = gamepad,
                    surfaceRequest = surfaceRequest,
                    onTogglePanel = session::togglePanel,
                    onConnect = session::connect,
                    onDisconnect = session::disconnect,
                    onIndicator = session::toggleIndicator,
                    onSpeedMode = session::setSpeedMode,
                    onSelectModel = session::selectModel,
                    onRefreshModels = session::refreshModels,
                    onImportModel = { pickModel.launch(arrayOf("*/*")) },
                    onBackend = session::setBackend,
                    onAutopilot = session::setAutopilot,
                    onThrottleMode = session::setThrottleMode,
                    onFixedThrottle = session::setFixedThrottle,
                    onSelectFloorModel = session::selectFloorModel,
                    onAebMode = session::setAebMode,
                    onBrakePulse = session::setBrakePulse,
                    onLaneWarning = session::setLaneWarning,
                    onLogging = session::setLogging,
                )
            }
        }
    }

    override fun onResume() {
        super.onResume()
        session.setSensorOrientation(90 - screenRotation())
        session.connect()
    }

    override fun onDestroy() {
        super.onDestroy()
        camera.shutdown()
    }

    /** The old app's ImageUtils.getScreenOrientation. */
    private fun screenRotation(): Int =
        when (ContextCompat.getDisplayOrDefault(this).rotation) {
            Surface.ROTATION_90 -> 90
            Surface.ROTATION_180 -> 180
            Surface.ROTATION_270 -> 270
            else -> 0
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
