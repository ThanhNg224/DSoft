package info.dsoft.app

import android.content.ContentValues
import android.content.Context
import android.graphics.BitmapFactory
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.annotation.RequiresApi
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.UUID

internal class QrGalleryChannel(private val context: Context) : MethodChannel.MethodCallHandler {
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "requiresLegacyPermission" -> result.success(Build.VERSION.SDK_INT < Build.VERSION_CODES.Q)
            "saveToGallery" -> save(call.arguments as? ByteArray, result)
            else -> result.notImplemented()
        }
    }

    private fun save(bytes: ByteArray?, result: MethodChannel.Result) {
        try {
            val image = bytes?.let { detectImage(it) }
            if (bytes == null || image == null) {
                result.error("INVALID_IMAGE", "Expected a supported image", null)
                return
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                saveWithMediaStore(bytes, image)
                result.success(true)
            } else {
                saveLegacy(bytes, image, result)
            }
        } catch (_: Exception) {
            result.error("SAVE_FAILED", "Could not publish image", null)
        }
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun saveWithMediaStore(bytes: ByteArray, image: ImageFormat) {
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, "DSoft-QR-${UUID.randomUUID()}.${image.extension}")
            put(MediaStore.Images.Media.MIME_TYPE, image.mime)
            put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/DSoft")
            put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val resolver = context.contentResolver
        val collection = MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val uri = resolver.insert(collection, values) ?: throw IOException("No media item created")
        try {
            val output = resolver.openOutputStream(uri) ?: throw IOException("No media output")
            output.use { it.write(bytes) }
            val published = ContentValues().apply { put(MediaStore.Images.Media.IS_PENDING, 0) }
            if (resolver.update(uri, published, null, null) != 1) {
                throw IOException("Media item was not published")
            }
        } catch (error: Exception) {
            runCatching { resolver.delete(uri, null, null) }
            throw error
        }
    }

    @Suppress("DEPRECATION") // Used only on API 24–28, with the SDK-capped write permission.
    private fun saveLegacy(bytes: ByteArray, image: ImageFormat, result: MethodChannel.Result) {
        val folder = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), "DSoft")
        if (!folder.isDirectory && !folder.mkdirs()) throw IOException("Could not create album")
        val output = File.createTempFile("DSoft-QR-", ".${image.extension}", folder)
        try {
            output.writeBytes(bytes)
            MediaScannerConnection.scanFile(
                context, arrayOf(output.path), arrayOf(image.mime)
            ) { _: String, uri: Uri? ->
                if (uri != null) {
                    result.success(true)
                } else {
                    runCatching { output.delete() }
                    result.error("SAVE_FAILED", "Could not publish image", null)
                }
            }
        } catch (error: Exception) {
            runCatching { output.delete() }
            throw error
        }
    }

    private fun detectImage(bytes: ByteArray): ImageFormat? {
        if (bytes.isEmpty() || bytes.size > 8 * 1024 * 1024) return null
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
        if (bounds.outWidth !in 1..4096 || bounds.outHeight !in 1..4096 ||
            bounds.outWidth.toLong() * bounds.outHeight > 8_000_000L
        ) return null
        val format = when (bounds.outMimeType) {
            "image/png" -> ImageFormat("image/png", "png")
            "image/jpeg" -> ImageFormat("image/jpeg", "jpg")
            "image/webp" -> ImageFormat("image/webp", "webp")
            else -> return null
        }
        val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return null
        bitmap.recycle()
        return format
    }

    private data class ImageFormat(val mime: String, val extension: String)

    companion object {
        const val NAME = "com.dsoft/save_image"
    }
}
