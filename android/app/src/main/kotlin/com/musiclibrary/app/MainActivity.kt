package com.musiclibrary.app

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.MediaStore
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : AudioServiceActivity() {
    companion object {
        private const val AUDIO_ROUTE_CHANNEL = "com.musiclibrary.app/audio_route"
        private const val MEDIA_SCANNER_CHANNEL = "com.musiclibrary.app/media_scanner"
        private const val REQ_PICK_TREE = 49102

        private val SUPPORTED_EXTENSIONS = setOf(
            "flac", "alac", "wav", "aiff", "aif",
            "ape", "wv", "dsf", "dff",
            "mp3", "m4a", "ogg", "opus"
        )
    }

    private var pendingFolderPickResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            AUDIO_ROUTE_CHANNEL
        ).setMethodCallHandler { call, result ->
            if (call.method == "getActiveOutputDevice") {
                result.success(getActiveOutputDeviceLabel())
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            MEDIA_SCANNER_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "queryAudioFolders" -> {
                    Thread {
                        val folders = queryMediaStoreAudioFolders()
                        runOnUiThread { result.success(folders) }
                    }.start()
                }
                "queryAudioFiles" -> {
                    val allowedFolders = call.argument<List<String>>("folders") ?: emptyList()
                    Thread {
                        val files = queryMediaStoreAudioFiles(allowedFolders)
                        runOnUiThread { result.success(files) }
                    }.start()
                }
                "pickDirectoryTree" -> {
                    if (pendingFolderPickResult != null) {
                        result.error("BUSY", "Folder picker already open", null)
                        return@setMethodCallHandler
                    }
                    pendingFolderPickResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                        addFlags(
                            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
                        )
                    }
                    @Suppress("DEPRECATION")
                    startActivityForResult(intent, REQ_PICK_TREE)
                }
                "scanMediaFile" -> {
                    val filePath = call.argument<String>("path")
                    if (!filePath.isNullOrBlank()) {
                        MediaScannerConnection.scanFile(
                            applicationContext,
                            arrayOf(filePath),
                            null,
                            null
                        )
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("Overrides FlutterActivity result callback for SAF folder picking")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_PICK_TREE) {
            val callback = pendingFolderPickResult
            pendingFolderPickResult = null
            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                val treeUri = data.data!!
                try {
                    contentResolver.takePersistableUriPermission(
                        treeUri,
                        Intent.FLAG_GRANT_READ_URI_PERMISSION
                    )
                } catch (_: Exception) {
                    // Best-effort persistable grant
                }
                val resolvedPath = resolveTreeUriToFilePath(treeUri)
                callback?.success(resolvedPath)
            } else {
                callback?.success(null)
            }
        }
    }

    /**
     * Converts Android SAF tree URIs such as
     * `content://com.android.externalstorage.documents/tree/primary%3AMusic%2FFLAC`
     * into real filesystem paths (`/storage/emulated/0/Music/FLAC` or `/storage/<UUID>/...`)
     * usable with MediaStore filtering and Android 11+ FUSE audio playback.
     */
    private fun resolveTreeUriToFilePath(treeUri: Uri): String? {
        return try {
            val docId = DocumentsContract.getTreeDocumentId(treeUri)
            val split = docId.split(":")
            val volume = split[0]
            val relative = if (split.size > 1) split[1] else ""

            if (volume.equals("primary", ignoreCase = true)) {
                val root = Environment.getExternalStorageDirectory().absolutePath
                if (relative.isEmpty()) root else "$root/$relative"
            } else if (volume.equals("home", ignoreCase = true)) {
                val root = Environment.getExternalStorageDirectory().absolutePath
                if (relative.isEmpty()) "$root/Documents" else "$root/Documents/$relative"
            } else {
                // External SD card or USB OTG volume UUID
                if (relative.isEmpty()) "/storage/$volume" else "/storage/$volume/$relative"
            }
        } catch (_: Exception) {
            null
        }
    }

    /**
     * Discovers all folders on Android internal storage & SD cards containing audio files
     * via MediaStore (works cleanly on Android 10–15+ with READ_MEDIA_AUDIO).
     */
    private fun queryMediaStoreAudioFolders(): List<Map<String, Any>> {
        val countsByFolder = LinkedHashMap<String, Int>()
        val allPaths = queryAllMediaStorePaths()

        for (filePath in allPaths) {
            val parent = File(filePath).parent ?: continue
            countsByFolder[parent] = (countsByFolder[parent] ?: 0) + 1
        }

        // Ensure standard /Music folder is visible even if empty before first import
        val musicDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MUSIC)
        if (musicDir != null && musicDir.exists() && !countsByFolder.containsKey(musicDir.absolutePath)) {
            countsByFolder[musicDir.absolutePath] = 0
        }

        return countsByFolder.entries
            .sortedBy { it.key.lowercase() }
            .map { (path, count) ->
                mapOf(
                    "path" to path,
                    "name" to (File(path).name.ifEmpty { path }),
                    "trackCount" to count
                )
            }
    }

    /**
     * Queries MediaStore for all supported audio files, optionally filtered to [allowedFolders]
     * (matching exact folder or any subfolder inside an allowed folder).
     */
    private fun queryMediaStoreAudioFiles(allowedFolders: List<String>): List<String> {
        val normalizedFolders = allowedFolders
            .map { it.trimEnd('/') }
            .filter { it.isNotEmpty() }

        val allPaths = queryAllMediaStorePaths()
        if (normalizedFolders.isEmpty()) {
            return allPaths.sorted()
        }

        return allPaths.filter { filePath ->
            normalizedFolders.any { folder ->
                filePath.startsWith("$folder/", ignoreCase = true)
            }
        }.sorted()
    }

    private fun queryAllMediaStorePaths(): Set<String> {
        val found = LinkedHashSet<String>()

        // 1. Primary query: MediaStore.Audio (fast, indexed, Scoped-Storage native)
        queryUriIntoSet(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, found)

        // 2. Secondary query: MediaStore.Files catches exotic lossless files (DSF/DFF/APE/WV)
        //    that Android's media scanner may classify as generic files rather than Audio.
        queryUriIntoSet(MediaStore.Files.getContentUri("external"), found)

        return found
    }

    private fun queryUriIntoSet(uri: Uri, target: MutableSet<String>) {
        val projection = arrayOf(MediaStore.MediaColumns.DATA)
        try {
            contentResolver.query(uri, projection, null, null, null)?.use { cursor ->
                val dataCol = cursor.getColumnIndex(MediaStore.MediaColumns.DATA)
                if (dataCol < 0) return
                while (cursor.moveToNext()) {
                    val path = cursor.getString(dataCol) ?: continue
                    val ext = path.substringAfterLast('.', "").lowercase()
                    if (ext in SUPPORTED_EXTENSIONS) {
                        val f = File(path)
                        if (f.exists() && f.isFile && f.length() > 0) {
                            target.add(path)
                        }
                    }
                }
            }
        } catch (_: Exception) {
            // Gracefully skip if permission not yet granted
        }
    }

    private fun getActiveOutputDeviceLabel(): String {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val devices = audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
        for (device in devices) {
            when (device.type) {
                AudioDeviceInfo.TYPE_USB_HEADSET,
                AudioDeviceInfo.TYPE_USB_DEVICE -> {
                    val name = device.productName?.toString()?.takeIf { it.isNotBlank() }
                    return name?.let { "USB DAC · $it" } ?: "USB-C DAC"
                }
                AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
                AudioDeviceInfo.TYPE_WIRED_HEADSET -> return "Wired 3.5mm"
                AudioDeviceInfo.TYPE_BLUETOOTH_A2DP -> {
                    val name = device.productName?.toString()?.takeIf { it.isNotBlank() }
                    return name?.let { "BT · $it" } ?: "Bluetooth Audio"
                }
                else -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                        device.type == AudioDeviceInfo.TYPE_BLE_HEADSET
                    ) {
                        return "LE Audio"
                    }
                }
            }
        }
        return "Device Speaker"
    }
}
