package org.openbot.pilot.model

import android.content.Context
import android.net.Uri
import android.provider.OpenableColumns
import java.io.File

/**
 * The phone's .tflite models, in the app's external files dir, so they can also be copied in with
 * `adb push <model>.tflite /sdcard/Android/data/org.openbot.pilot/files/models/`.
 */
class ModelStore(private val context: Context) {

    val dir: File = File(context.getExternalFilesDir(null) ?: context.filesDir, "models").apply { mkdirs() }

    fun list(): List<File> =
        dir.listFiles { f -> f.isFile && f.extension == "tflite" }?.sortedBy { it.name }.orEmpty()

    fun find(name: String): File? = File(dir, name).takeIf { it.isFile }

    /** Copies a picked file in, keeping its name; a file of that name is replaced. IO thread. */
    fun import(uri: Uri): File {
        val name = displayName(uri) ?: "model_${System.currentTimeMillis()}.tflite"
        require(name.endsWith(".tflite")) { "Not a .tflite file: $name" }
        val target = File(dir, name)
        val tmp = File(dir, "$name.tmp")
        context.contentResolver.openInputStream(uri).use { input ->
            requireNotNull(input) { "Cannot read $uri" }
            tmp.outputStream().use { input.copyTo(it) }
        }
        check(tmp.renameTo(target)) { "Cannot write $target" }
        return target
    }

    private fun displayName(uri: Uri): String? =
        context.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst()) it.getString(0) else null
        }
}
