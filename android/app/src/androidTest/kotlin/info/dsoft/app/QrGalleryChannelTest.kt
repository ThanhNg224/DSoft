package info.dsoft.app

import android.content.ContentUris
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Color
import android.os.Build
import android.provider.MediaStore
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.filters.SdkSuppress
import androidx.test.platform.app.InstrumentationRegistry
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import java.io.ByteArrayOutputStream

@RunWith(AndroidJUnit4::class)
@SdkSuppress(minSdkVersion = Build.VERSION_CODES.Q)
class QrGalleryChannelTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext
    private val resolver = context.contentResolver
    private val collection = MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
    private val channel = QrGalleryChannel(context)

    @Test
    fun savesSyntheticQrThroughChannelWithoutSharedStoragePermission() {
        val permissions = context.packageManager
            .getPackageInfo(context.packageName, PackageManager.GET_PERMISSIONS)
            .requestedPermissions.orEmpty().toSet()
        listOf("READ_EXTERNAL_STORAGE", "WRITE_EXTERNAL_STORAGE", "READ_MEDIA_IMAGES", "READ_MEDIA_VIDEO").forEach {
            assertFalse("Unexpected modern storage permission: $it", "android.permission.$it" in permissions)
        }
        val prior = images()
        val required = Result()
        channel.onMethodCall(MethodCall("requiresLegacyPermission", null), required)
        assertEquals(false, required.value)
        val bytes = fakeQrPng()
        val result = Result()
        try {
            channel.onMethodCall(MethodCall("saveToGallery", bytes), result)
            assertNull(result.errorCode)
            assertEquals(true, result.value)

            val inserted = images() - prior
            assertEquals(1, inserted.size)
            val uri = ContentUris.withAppendedId(collection, inserted.single())
            resolver.query(
                uri, arrayOf(MediaStore.Images.Media.DISPLAY_NAME, MediaStore.Images.Media.MIME_TYPE,
                    MediaStore.Images.Media.RELATIVE_PATH, MediaStore.Images.Media.IS_PENDING),
                null, null, null
            )!!.use {
                assertTrue(it.moveToFirst())
                assertTrue(it.getString(0).endsWith(".png"))
                assertEquals("image/png", it.getString(1))
                assertEquals("Pictures/DSoft/", it.getString(2))
                assertEquals(0, it.getInt(3))
            }
            assertArrayEquals(bytes, resolver.openInputStream(uri)!!.use { it.readBytes() })
        } finally {
            (images() - prior).forEach { resolver.delete(ContentUris.withAppendedId(collection, it), null, null) }
        }
    }

    @Test
    fun rejectsInvalidBytesWithoutAddingMedia() {
        val prior = images()
        val result = Result()
        channel.onMethodCall(MethodCall("saveToGallery", byteArrayOf(1, 2, 3, 4)), result)
        assertEquals("INVALID_IMAGE", result.errorCode)
        assertNull(result.value)
        assertEquals(prior, images())
    }

    private fun images(): Set<Long> = buildSet {
        resolver.query(collection, arrayOf(MediaStore.Images.Media._ID),
            "${MediaStore.Images.Media.RELATIVE_PATH} = ?", arrayOf("Pictures/DSoft/"), null)!!.use {
            while (it.moveToNext()) add(it.getLong(0))
        }
    }

    private fun fakeQrPng(): ByteArray {
        val bitmap = Bitmap.createBitmap(29, 29, Bitmap.Config.ARGB_8888)
        bitmap.eraseColor(Color.WHITE)
        for (y in 4..24) for (x in 4..24) {
            if ((x * x + 3 * y + x * y) % 11 < 5) bitmap.setPixel(x, y, Color.BLACK)
        }
        return ByteArrayOutputStream().use {
            assertTrue(bitmap.compress(Bitmap.CompressFormat.PNG, 100, it))
            bitmap.recycle()
            it.toByteArray()
        }
    }

    private class Result : MethodChannel.Result {
        var value: Any? = null
        var errorCode: String? = null
        override fun success(result: Any?) { value = result }
        override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
            this.errorCode = errorCode
        }
        override fun notImplemented() { throw AssertionError("Expected a implemented method") }
    }
}
