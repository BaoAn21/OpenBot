package org.openbot.pilot.ui

import androidx.camera.compose.CameraXViewfinder
import androidx.camera.core.SurfaceRequest
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.FilterChip
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.FilterQuality
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import java.util.Locale
import org.openbot.pilot.adas.AebMode
import org.openbot.pilot.adas.FloorMask
import org.openbot.pilot.adas.ReverseBrake
import org.openbot.pilot.inference.Backend
import org.openbot.pilot.input.GamepadState
import org.openbot.pilot.session.Direction
import org.openbot.pilot.session.ModelSlotState
import org.openbot.pilot.session.SessionState
import org.openbot.pilot.session.ThrottleMode
import org.openbot.pilot.vehicle.Control
import org.openbot.pilot.vehicle.Indicator
import org.openbot.pilot.vehicle.SpeedMode

private val Green = Color(0xFF4CAF50)
private val Red = Color(0xFFF44336)
private val Yellow = Color(0xFFFFC107)

@Composable
fun SessionScreen(
    state: SessionState,
    gamepad: GamepadState,
    surfaceRequest: SurfaceRequest?,
    onTogglePanel: () -> Unit,
    onConnect: () -> Unit,
    onDisconnect: () -> Unit,
    onIndicator: (Indicator) -> Unit,
    onSpeedMode: (SpeedMode) -> Unit,
    onSelectModel: (Direction, String?) -> Unit,
    onRefreshModels: () -> Unit,
    onImportModel: () -> Unit,
    onBackend: (Backend) -> Unit,
    onAutopilot: (Boolean) -> Unit,
    onThrottleMode: (ThrottleMode) -> Unit,
    onFixedThrottle: (Int) -> Unit,
    onSelectFloorModel: (String?) -> Unit,
    onAebMode: (AebMode) -> Unit,
    onBrakePulse: (Int) -> Unit,
    onLaneWarning: (Boolean) -> Unit,
    onLogging: (Boolean) -> Unit,
) {
    Surface(modifier = Modifier.fillMaxSize()) {
        Row(
            modifier = Modifier.fillMaxSize().safeDrawingPadding().padding(8.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            CameraPane(state, gamepad, surfaceRequest, onTogglePanel, Modifier.weight(1.5f).fillMaxHeight())
            // Slides out to the right for a full camera view (button on the camera, or LB).
            AnimatedVisibility(
                visible = state.panelOpen,
                modifier = Modifier.weight(1f).fillMaxHeight(),
                enter = slideInHorizontally { it },
                exit = slideOutHorizontally { it },
            ) {
                Column(
                    modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState()),
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    UsbRow(state, onConnect, onDisconnect)
                    HorizontalDivider()
                    ModelSection(state, onSelectModel, onRefreshModels, onImportModel, onBackend)
                    HorizontalDivider()
                    ObstacleSection(state, onRefreshModels, onSelectFloorModel, onAebMode, onBrakePulse, onLaneWarning)
                    HorizontalDivider()
                    AutopilotSection(state, onAutopilot, onThrottleMode, onFixedThrottle, onLogging)
                    HorizontalDivider()
                    ManualSection(state, onIndicator, onSpeedMode)
                }
            }
        }
    }
}

/**
 * Camera view with the HUD (who drives, prediction, what was sent, timing), the model input, the
 * gamepad overlay and the button that slides the options panel out and in.
 */
@Composable
private fun CameraPane(
    state: SessionState,
    gamepad: GamepadState,
    surfaceRequest: SurfaceRequest?,
    onTogglePanel: () -> Unit,
    modifier: Modifier,
) {
    Box(modifier = modifier.background(Color.Black), contentAlignment = Alignment.Center) {
        Box(modifier = Modifier.aspectRatio(16f / 9f)) {
            surfaceRequest?.let { CameraXViewfinder(surfaceRequest = it, modifier = Modifier.fillMaxSize()) }
            Column(
                modifier = Modifier.align(Alignment.TopStart).background(Color(0x99000000)).padding(8.dp)
            ) {
                val (who, color) = whoDrives(state)
                Text(who, color = color, fontFamily = FontFamily.Monospace)
                if (state.logging) Text("● REC ${state.logRows}", color = Red, fontFamily = FontFamily.Monospace)
                Text("pred  ${controlText(state.prediction)}", fontFamily = FontFamily.Monospace)
                Text("sent  ${controlText(state.sent)}", fontFamily = FontFamily.Monospace)
                if (state.detail.isNotEmpty()) Text(state.detail, fontFamily = FontFamily.Monospace)
                Text(
                    String.format(
                        Locale.US,
                        "%.1f ms  %d fps  frame %s",
                        state.inferenceMs,
                        state.fps,
                        state.frameSize?.let { "${it.width}x${it.height}" } ?: "-",
                    ),
                    fontFamily = FontFamily.Monospace,
                )
                state.freeRows?.let { free ->
                    Text(
                        String.format(
                            Locale.US,
                            "floor %.1f ms  free %2.0f/%d  aeb %s",
                            state.floorMs,
                            free,
                            FloorMask.HEIGHT,
                            state.aebMode.name.lowercase(),
                        ),
                        fontFamily = FontFamily.Monospace,
                    )
                }
            }
            val inputModifier = Modifier.align(Alignment.BottomStart).padding(8.dp).width(256.dp).height(96.dp)
            state.input?.let { input ->
                Image(
                    bitmap = input.asImageBitmap(),
                    contentDescription = "Model input",
                    contentScale = ContentScale.FillBounds,
                    filterQuality = FilterQuality.None,
                    modifier = inputModifier,
                )
            }
            // The floor model's view of the same crop: tinted classes, corridor and stop line.
            state.floorOverlay?.let { overlay ->
                Image(
                    bitmap = overlay.asImageBitmap(),
                    contentDescription = "Floor model",
                    contentScale = ContentScale.FillBounds,
                    filterQuality = FilterQuality.None,
                    modifier = inputModifier,
                )
            }
            Column(
                modifier = Modifier.align(Alignment.Center),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                if (state.obstacle && state.aebMode != AebMode.OFF) {
                    Text(
                        when {
                            state.aebMode != AebMode.BRAKE -> "OBSTACLE AHEAD"
                            state.braking -> "OBSTACLE STOP · BRAKING"
                            else -> "OBSTACLE STOP"
                        },
                        color = Color.White,
                        style = MaterialTheme.typography.headlineMedium,
                        modifier =
                            Modifier.background(if (state.aebMode == AebMode.BRAKE) Red else Yellow)
                                .padding(horizontal = 16.dp, vertical = 4.dp),
                    )
                }
                if (state.laneSide != 0) {
                    Text(
                        if (state.laneSide < 0) "◀ LANE" else "LANE ▶",
                        color = Color.Black,
                        style = MaterialTheme.typography.headlineMedium,
                        modifier = Modifier.background(Yellow).padding(horizontal = 16.dp, vertical = 4.dp),
                    )
                }
            }
            GamepadOverlay(
                gamepad,
                Modifier.align(Alignment.BottomCenter).padding(bottom = 8.dp).width(200.dp).height(108.dp),
            )
        }
        // On the pane, not the 16:9 image, so it stays at the screen edge with the panel out.
        TextButton(
            onClick = onTogglePanel,
            modifier = Modifier.align(Alignment.TopEnd).background(Color(0x99000000)),
        ) {
            Text(if (state.panelOpen) "Hide ›" else "‹ Options", color = Color.White)
        }
    }
}

private fun whoDrives(state: SessionState): Pair<String, Color> =
    when {
        !state.autopilot -> "AUTOPILOT OFF" to Color.White
        state.source == "model" -> {
            val slot = if (state.direction == Direction.FORWARD) state.forward else state.backward
            val arrow = if (state.direction == Direction.FORWARD) "fwd" else "bwd"
            "MODEL $arrow ${slot.name.orEmpty().removeSuffix(".tflite")}" to Green
        }
        state.source == "human" -> "HUMAN (takeover)" to Red
        else -> state.source.uppercase(Locale.US) to Yellow
    }

/** "steer  -77 L  thr   92": negative steering is left, as in the labels. */
private fun controlText(control: Control?): String {
    if (control == null) return "-"
    val steering = Math.round(control.steering)
    val side = if (steering < 0) "L" else if (steering > 0) "R" else " "
    return String.format(Locale.US, "steer %4d %s  thr %4d", steering, side, Math.round(control.throttle))
}

@Composable
private fun UsbRow(state: SessionState, onConnect: () -> Unit, onDisconnect: () -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(if (state.usbConnected) "●" else "○", color = if (state.usbConnected) Green else Red)
        Spacer(Modifier.width(8.dp))
        Text(state.usbStatus, modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyMedium)
        if (state.usbConnected) {
            OutlinedButton(onClick = onDisconnect) { Text("Disconnect") }
        } else {
            Button(onClick = onConnect) { Text("Connect") }
        }
    }
    Text(
        "Board: ${state.lastLine.ifEmpty { "-" }}",
        fontFamily = FontFamily.Monospace,
        style = MaterialTheme.typography.bodySmall,
    )
}

@Composable
private fun ModelSection(
    state: SessionState,
    onSelectModel: (Direction, String?) -> Unit,
    onRefreshModels: () -> Unit,
    onImportModel: () -> Unit,
    onBackend: (Backend) -> Unit,
) {
    ModelPicker("Forward", state.forward, state.models, onRefreshModels) { onSelectModel(Direction.FORWARD, it) }
    ModelPicker("Backward (triangle)", state.backward, state.models, onRefreshModels) {
        onSelectModel(Direction.BACKWARD, it)
    }
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(
            state.importStatus,
            modifier = Modifier.weight(1f),
            style = MaterialTheme.typography.bodySmall,
        )
        TextButton(onClick = onImportModel) { Text("Import .tflite") }
    }
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        Backend.entries.forEach { backend ->
            FilterChip(
                selected = state.backend == backend,
                onClick = { onBackend(backend) },
                label = { Text(backend.name) },
            )
        }
    }
}

/** One direction's model: a dropdown (with "none") and its status line. */
@Composable
private fun ModelPicker(
    label: String,
    slot: ModelSlotState,
    models: List<String>,
    onRefreshModels: () -> Unit,
    onSelect: (String?) -> Unit,
) {
    var open by remember { mutableStateOf(false) }
    Text(label, style = MaterialTheme.typography.labelLarge)
    Box {
        OutlinedButton(
            onClick = {
                onRefreshModels()
                open = true
            },
            modifier = Modifier.fillMaxWidth(),
        ) {
            Text(slot.name ?: "None", maxLines = 1)
        }
        DropdownMenu(expanded = open, onDismissRequest = { open = false }) {
            DropdownMenuItem(
                text = { Text("None") },
                onClick = {
                    open = false
                    onSelect(null)
                },
            )
            if (models.isEmpty()) {
                DropdownMenuItem(text = { Text("No .tflite yet, use Import") }, onClick = { open = false })
            }
            models.forEach { name ->
                DropdownMenuItem(
                    text = { Text(name) },
                    onClick = {
                        open = false
                        onSelect(name)
                    },
                )
            }
        }
    }
    // The status names where it really runs; yellow when that's the CPU instead of the choice.
    Text(
        slot.status,
        style = MaterialTheme.typography.bodySmall,
        color =
            when {
                slot.status.startsWith("Error") -> Red
                slot.fallback -> Yellow
                else -> Color.Unspecified
            },
    )
}

/** The floor model and what its stop does. */
@Composable
private fun ObstacleSection(
    state: SessionState,
    onRefreshModels: () -> Unit,
    onSelectFloorModel: (String?) -> Unit,
    onAebMode: (AebMode) -> Unit,
    onBrakePulse: (Int) -> Unit,
    onLaneWarning: (Boolean) -> Unit,
) {
    Text("Obstacle stop", style = MaterialTheme.typography.titleMedium)
    ModelPicker("Floor model", state.floor, state.models, onRefreshModels, onSelectFloorModel)
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        AebMode.entries.forEach { mode ->
            FilterChip(
                selected = state.aebMode == mode,
                onClick = { onAebMode(mode) },
                label = { Text(mode.name.lowercase()) },
            )
        }
    }
    Text(
        "warn shows it; brake also sets the forward throttle to 0 while it holds (steering untouched)",
        style = MaterialTheme.typography.bodySmall,
    )
    Text("Reverse brake (ms at full throttle)", style = MaterialTheme.typography.labelLarge)
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        ReverseBrake.PULSE_CHOICES.forEach { ms ->
            FilterChip(
                selected = state.brakePulseMs == ms,
                onClick = { onBrakePulse(ms) },
                label = { Text(if (ms == 0) "off" else "$ms") },
            )
        }
    }
    Text(
        "in brake: full reverse when the stop starts, for this x throttle / 255, then 0; off = coast",
        style = MaterialTheme.typography.bodySmall,
    )
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text("Lane departure warning", modifier = Modifier.weight(1f), style = MaterialTheme.typography.labelLarge)
        Switch(checked = state.laneWarning, onCheckedChange = onLaneWarning)
    }
    Text(
        "warns when tape is right in front of the car (cyan box), quiet with the indicator on; never steers",
        style = MaterialTheme.typography.bodySmall,
    )
}

@Composable
private fun AutopilotSection(
    state: SessionState,
    onAutopilot: (Boolean) -> Unit,
    onThrottleMode: (ThrottleMode) -> Unit,
    onFixedThrottle: (Int) -> Unit,
    onLogging: (Boolean) -> Unit,
) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text("Autopilot (R1)", modifier = Modifier.weight(1f), style = MaterialTheme.typography.titleMedium)
        Switch(checked = state.autopilot, onCheckedChange = onAutopilot, enabled = state.forward.loaded || state.backward.loaded)
    }
    // A row per inferred frame, autopilot on or off, so backends can be timed on the bench too.
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text("Logging (✕)", modifier = Modifier.weight(1f), style = MaterialTheme.typography.titleMedium)
        Switch(checked = state.logging, onCheckedChange = onLogging)
    }
    if (state.logStatus.isNotEmpty()) {
        Text(
            state.logStatus + if (state.logging || state.logRows > 0) ", ${state.logRows} rows" else "",
            style = MaterialTheme.typography.bodySmall,
        )
    }
    Text("Throttle", style = MaterialTheme.typography.labelLarge)
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        ThrottleMode.entries.forEach { mode ->
            FilterChip(
                selected = state.throttleMode == mode,
                onClick = { onThrottleMode(mode) },
                label = { Text(mode.name.lowercase()) },
            )
        }
    }
    if (state.throttleMode == ThrottleMode.FIXED) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text("Fixed throttle (L3/R3)", modifier = Modifier.weight(1f))
            TextButton(onClick = { onFixedThrottle(state.fixedThrottle - 10) }) { Text("−") }
            Text("${state.fixedThrottle}", fontFamily = FontFamily.Monospace)
            TextButton(onClick = { onFixedThrottle(state.fixedThrottle + 10) }) { Text("+") }
        }
    }
}

@Composable
private fun ManualSection(state: SessionState, onIndicator: (Indicator) -> Unit, onSpeedMode: (SpeedMode) -> Unit) {
    CommandBar("Steering", state.steering)
    CommandBar("Throttle", state.sentThrottle)
    Text("Indicator (cmd)", style = MaterialTheme.typography.labelLarge)
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        Indicator.entries.forEach { indicator ->
            FilterChip(
                selected = state.indicator == indicator,
                onClick = { onIndicator(indicator) },
                label = { Text("${indicator.name.lowercase()} ${indicator.value}") },
            )
        }
    }
    Text("Speed mode", style = MaterialTheme.typography.labelLarge)
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        SpeedMode.entries.forEach { mode ->
            FilterChip(
                selected = state.speedMode == mode,
                onClick = { onSpeedMode(mode) },
                enabled = !state.autopilot,
                label = { Text("${mode.name.lowercase()} ${mode.value}") },
            )
        }
    }
}

/** A value in [-255, 255] as text and as a bar centred on 0. */
@Composable
private fun CommandBar(label: String, value: Int) {
    Column(modifier = Modifier.fillMaxWidth()) {
        Text("$label  %+4d".format(value), fontFamily = FontFamily.Monospace)
        Row(modifier = Modifier.fillMaxWidth().height(8.dp)) {
            val fraction = (value / Control.MAX).coerceIn(-1f, 1f)
            LinearProgressIndicator(
                progress = { (-fraction).coerceAtLeast(0f) },
                // Mirrored so the left half fills from the centre outwards.
                modifier = Modifier.weight(1f).height(8.dp).graphicsLayer(scaleX = -1f),
            )
            Spacer(Modifier.width(2.dp))
            LinearProgressIndicator(
                progress = { fraction.coerceAtLeast(0f) },
                modifier = Modifier.weight(1f).height(8.dp),
            )
        }
    }
}
