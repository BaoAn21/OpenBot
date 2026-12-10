package org.openbot.pilot.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.width
import androidx.compose.material3.Button
import androidx.compose.material3.FilterChip
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import org.openbot.pilot.session.SessionState
import org.openbot.pilot.vehicle.Control
import org.openbot.pilot.vehicle.Indicator
import org.openbot.pilot.vehicle.SpeedMode

/** Manual driving for now: USB status, the command being sent, indicators and speed mode. */
@Composable
fun SessionScreen(
    state: SessionState,
    onConnect: () -> Unit,
    onDisconnect: () -> Unit,
    onIndicator: (Indicator) -> Unit,
    onSpeedMode: (SpeedMode) -> Unit,
) {
    Surface(modifier = Modifier.fillMaxSize()) {
        Row(
            modifier = Modifier.fillMaxSize().safeDrawingPadding().padding(16.dp),
            horizontalArrangement = Arrangement.spacedBy(24.dp),
        ) {
            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text("OpenBot Pilot", style = MaterialTheme.typography.headlineSmall)
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(
                        if (state.usbConnected) "●" else "○",
                        color = if (state.usbConnected) Color(0xFF4CAF50) else Color(0xFFF44336),
                    )
                    Spacer(Modifier.width(8.dp))
                    Text(state.usbStatus, modifier = Modifier.weight(1f))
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

            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                CommandBar("Steering", state.steering)
                CommandBar("Throttle", state.sentThrottle)
                Text("Indicator", style = MaterialTheme.typography.labelLarge)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Indicator.entries.forEach { indicator ->
                        FilterChip(
                            selected = state.indicator == indicator,
                            onClick = { onIndicator(indicator) },
                            label = { Text(indicator.name.lowercase()) },
                        )
                    }
                }
                Text("Speed mode", style = MaterialTheme.typography.labelLarge)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    SpeedMode.entries.forEach { mode ->
                        FilterChip(
                            selected = state.speedMode == mode,
                            onClick = { onSpeedMode(mode) },
                            label = { Text("${mode.name.lowercase()} ${mode.value}") },
                        )
                    }
                }
            }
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
