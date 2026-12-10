package org.openbot.pilot.vehicle

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.usb.UsbDeviceConnection
import android.hardware.usb.UsbManager
import android.os.Build
import android.util.Log
import androidx.core.content.ContextCompat
import com.hoho.android.usbserial.driver.CdcAcmSerialDriver
import com.hoho.android.usbserial.driver.UsbSerialDriver
import com.hoho.android.usbserial.driver.UsbSerialPort
import com.hoho.android.usbserial.driver.UsbSerialProber
import com.hoho.android.usbserial.util.SerialInputOutputManager
import java.io.IOException

/**
 * USB serial link to the ESP32 (115200 8N1), the counterpart of the old app's UsbConnection.
 * Takes the first serial device it finds, as the old app does. Lines from the board arrive on
 * [Listener.onLine] (on the reader thread).
 */
class SerialLink(private val context: Context, private val listener: Listener) {

    interface Listener {
        fun onStatus(status: String, connected: Boolean)

        fun onLine(line: String)
    }

    private val usbManager = context.getSystemService(Context.USB_SERVICE) as UsbManager
    private var connection: UsbDeviceConnection? = null
    private var port: UsbSerialPort? = null
    private var ioManager: SerialInputOutputManager? = null
    private val lineBuffer = StringBuilder()

    @Volatile
    var isOpen = false
        private set

    private val receiver =
        object : BroadcastReceiver() {
            override fun onReceive(c: Context, intent: Intent) {
                when (intent.action) {
                    ACTION_USB_PERMISSION ->
                        if (intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false)) {
                            connect()
                        } else {
                            listener.onStatus("USB permission denied", false)
                        }
                    UsbManager.ACTION_USB_DEVICE_DETACHED -> close("USB detached")
                }
            }
        }

    private val ioListener =
        object : SerialInputOutputManager.Listener {
            override fun onNewData(data: ByteArray) {
                lineBuffer.append(String(data, Charsets.UTF_8))
                var index = lineBuffer.indexOf("\n")
                while (index != -1) {
                    val line = lineBuffer.substring(0, index).trim()
                    lineBuffer.delete(0, index + 1)
                    if (line.isNotEmpty()) listener.onLine(line)
                    index = lineBuffer.indexOf("\n")
                }
            }

            override fun onRunError(e: Exception) {
                Log.w(TAG, "Serial read stopped", e)
                close("Serial error: ${e.message}")
            }
        }

    init {
        val filter =
            IntentFilter().apply {
                addAction(ACTION_USB_PERMISSION)
                addAction(UsbManager.ACTION_USB_DEVICE_DETACHED)
            }
        ContextCompat.registerReceiver(context, receiver, filter, ContextCompat.RECEIVER_NOT_EXPORTED)
    }

    /** Opens the first serial device, asking for USB permission first if needed. Main thread. */
    fun connect() {
        if (isOpen) return
        val driver = findDriver()
        if (driver == null) {
            listener.onStatus("No USB device", false)
            return
        }
        val device = driver.device
        if (!usbManager.hasPermission(device)) {
            // Must be mutable on Android 12+, or the reply can't carry EXTRA_PERMISSION_GRANTED.
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
            val intent = Intent(ACTION_USB_PERMISSION).setPackage(context.packageName)
            usbManager.requestPermission(device, PendingIntent.getBroadcast(context, 0, intent, flags))
            listener.onStatus("Waiting for USB permission", false)
            return
        }
        val conn = usbManager.openDevice(device)
        if (conn == null) {
            listener.onStatus("Cannot open USB device", false)
            return
        }
        val p = driver.ports[0]
        try {
            p.open(conn)
            p.setParameters(BAUD_RATE, 8, UsbSerialPort.STOPBITS_1, UsbSerialPort.PARITY_NONE)
            // The old app's driver raises DTR and RTS together. DTR first: on the ESP32-S3's
            // USB-Serial-JTAG, RTS high while DTR is low resets the chip.
            p.setDTR(true)
            p.setRTS(true)
        } catch (e: IOException) {
            Log.w(TAG, "Cannot open serial port", e)
            runCatching { p.close() }
            conn.close()
            listener.onStatus("Open failed: ${e.message}", false)
            return
        }
        connection = conn
        port = p
        lineBuffer.setLength(0)
        ioManager = SerialInputOutputManager(p, ioListener).also { it.start() }
        isOpen = true
        val name = device.productName ?: device.deviceName
        listener.onStatus("%s (%04x:%04x)".format(name, device.vendorId, device.productId), true)
    }

    /** Writes one message. Called from the vehicle's writer thread only. */
    fun write(message: String) {
        val p = port ?: return
        try {
            p.write(message.toByteArray(Charsets.UTF_8), WRITE_TIMEOUT_MS)
        } catch (e: IOException) {
            Log.w(TAG, "Write failed: ${message.trim()}", e)
        }
    }

    fun close(reason: String = "Disconnected") {
        val wasOpen = isOpen
        isOpen = false
        ioManager?.let { runCatching { it.stop() } }
        ioManager = null
        port?.let { runCatching { it.close() } }
        port = null
        connection?.close()
        connection = null
        if (wasOpen || reason != "Disconnected") listener.onStatus(reason, false)
    }

    /** Closes the port and stops listening for USB broadcasts. */
    fun release() {
        close()
        runCatching { context.unregisterReceiver(receiver) }
    }

    private fun findDriver(): UsbSerialDriver? {
        val table =
            UsbSerialProber.getDefaultProbeTable()
                .addProduct(ESP_VID, ESP_PID_USB_SERIAL_JTAG, CdcAcmSerialDriver::class.java)
        UsbSerialProber(table).findAllDrivers(usbManager).firstOrNull()?.let { return it }
        // Any other device: try it as a plain CDC-ACM port, as the old app tried every device.
        return usbManager.deviceList.values.firstOrNull()?.let { CdcAcmSerialDriver(it) }
    }

    companion object {
        private const val TAG = "SerialLink"
        const val BAUD_RATE = 115200
        private const val WRITE_TIMEOUT_MS = 200
        private const val ACTION_USB_PERMISSION = "org.openbot.pilot.USB_PERMISSION"
        private const val ESP_VID = 0x303A
        private const val ESP_PID_USB_SERIAL_JTAG = 0x1001
    }
}
