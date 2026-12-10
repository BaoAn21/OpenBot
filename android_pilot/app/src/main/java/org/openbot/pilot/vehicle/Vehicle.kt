package org.openbot.pilot.vehicle

import java.util.Locale
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit

/**
 * The robot body over [SerialLink], speaking the protocol of firmware/openbot_esp32s3:
 * `c<steering>,<throttle>`, `i<left>,<right>[,<reverse>]` and the `h750` heartbeat every 250 ms
 * (the firmware stops the car when it misses it). All writes go through one thread, in order.
 */
class Vehicle(private val link: SerialLink) {

    private val writer = Executors.newSingleThreadScheduledExecutor { Thread(it, "vehicle-writer") }
    private var heartbeat: ScheduledFuture<*>? = null

    @Volatile
    var control: Control = Control.STOP
        private set

    @Volatile
    var indicator: Indicator = Indicator.OFF
        private set

    @Volatile
    var speedMode: SpeedMode = SpeedMode.NORMAL

    /** Throttle as sent: the command scaled by the speed mode, as the old app's getThrottle(). */
    val sentThrottle: Int
        get() = (control.throttle * speedMode.value / Control.MAX).toInt()

    fun setControl(control: Control) {
        this.control = control
        send(String.format(Locale.US, "c%d,%d\n", control.steering.toInt(), sentThrottle))
    }

    fun setIndicator(indicator: Indicator) {
        this.indicator = indicator
        send(indicator.message)
    }

    /** Starts the heartbeat and re-sends the current indicator. Call when the link opens. */
    @Synchronized
    fun onConnected() {
        if (heartbeat == null) {
            heartbeat =
                writer.scheduleWithFixedDelay(
                    { link.write("h$HEARTBEAT_TIMEOUT_MS\n") },
                    HEARTBEAT_PERIOD_MS,
                    HEARTBEAT_PERIOD_MS,
                    TimeUnit.MILLISECONDS,
                )
        }
        send(indicator.message)
    }

    /** Stops the heartbeat. Call when the link closes; the firmware then stops on its own. */
    @Synchronized
    fun onDisconnected() {
        heartbeat?.cancel(false)
        heartbeat = null
        control = Control.STOP
    }

    /** Runs [block] on the writer thread once every message queued before it has been written. */
    fun afterPendingWrites(block: () -> Unit) {
        if (!writer.isShutdown) writer.execute(block)
    }

    /** Sends stop, waits for the writer to drain, then shuts it down. */
    fun release() {
        setControl(Control.STOP)
        onDisconnected()
        writer.shutdown()
        writer.awaitTermination(500, TimeUnit.MILLISECONDS)
    }

    private fun send(message: String) {
        if (!writer.isShutdown) writer.execute { link.write(message) }
    }

    companion object {
        private const val HEARTBEAT_PERIOD_MS = 250L
        private const val HEARTBEAT_TIMEOUT_MS = 750
    }
}
