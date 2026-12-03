package com.muktar.dailyexpense

import android.Manifest
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isSupported" -> result.success(true)
                "hasReadPermission" -> result.success(hasSharedStorageAccess())
                "requestReadPermission" -> requestStoragePermission(result)
                "write" -> writeBackup(call, result)
                "read" -> runCatching { readBackup() }.fold(
                    onSuccess = { result.success(it) },
                    onFailure = {
                        Log.w(TAG, "read failed", it)
                        result.error("READ_FAILED", it.message, null)
                    },
                )
                "delete" -> runCatching { deleteBackup() }.fold(
                    onSuccess = { result.success(it) },
                    onFailure = {
                        Log.w(TAG, "delete failed", it)
                        result.error("DELETE_FAILED", it.message, null)
                    },
                )
                else -> result.notImplemented()
            }
        }
    }

    override fun onResume() {
        super.onResume()
        // The "All files access" screen is a separate activity, so the pending
        // MethodChannel reply is completed here once the user comes back.
        val pending = pendingPermissionResult ?: return
        if (Build.VERSION.SDK_INT >= 30) {
            val granted = hasSharedStorageAccess()
            Log.i(TAG, "permission result on resume granted=$granted")
            pending.success(granted)
            pendingPermissionResult = null
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == PERMISSION_REQUEST) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            Log.i(TAG, "permission result granted=$granted")
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun hasSharedStorageAccess(): Boolean {
        if (Build.VERSION.SDK_INT >= 30) {
            // MediaStore rows for non-media files are only readable after a
            // reinstall with "All files access".
            return Environment.isExternalStorageManager()
        }
        if (Build.VERSION.SDK_INT >= 23) {
            return checkSelfPermission(Manifest.permission.READ_EXTERNAL_STORAGE) ==
                PackageManager.PERMISSION_GRANTED
        }
        return true
    }

    private fun requestStoragePermission(result: MethodChannel.Result) {
        if (hasSharedStorageAccess()) {
            result.success(true)
            return
        }
        Log.i(TAG, "requesting shared storage access")
        pendingPermissionResult?.success(false)
        pendingPermissionResult = result

        if (Build.VERSION.SDK_INT >= 30) {
            try {
                startActivity(
                    Intent(
                        Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                        Uri.parse("package:$packageName"),
                    ),
                )
            } catch (error: Exception) {
                Log.w(TAG, "app-specific access screen unavailable", error)
                startActivity(
                    Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION),
                )
            }
        } else {
            requestPermissions(
                arrayOf(
                    Manifest.permission.READ_EXTERNAL_STORAGE,
                    Manifest.permission.WRITE_EXTERNAL_STORAGE,
                ),
                PERMISSION_REQUEST,
            )
        }
    }

    private fun writeBackup(call: MethodCall, result: MethodChannel.Result) {
        val json = call.argument<String>("json")
        if (json.isNullOrEmpty()) {
            result.error("INVALID_JSON", "No backup content supplied", null)
            return
        }
        try {
            val candidates = backupUris()
            Log.i(TAG, "write: candidates=${candidates.size}")
            for (uri in candidates) {
                try {
                    openAndWrite(uri, json)
                    cleanupOthers(uri)
                    ensureCanonicalName(uri)
                    Log.i(TAG, "write: updated $uri")
                    result.success(true)
                    return
                } catch (error: Exception) {
                    Log.w(TAG, "write: cannot update $uri", error)
                }
            }

            val collection = MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL)
            val uri = contentResolver.insert(
                collection,
                ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, FILE_NAME)
                    put(MediaStore.MediaColumns.MIME_TYPE, "application/json")
                    put(
                        MediaStore.MediaColumns.RELATIVE_PATH,
                        "${Environment.DIRECTORY_DOWNLOADS}/$DIRECTORY_NAME",
                    )
                    put(MediaStore.MediaColumns.IS_PENDING, 1)
                },
            )
            if (uri == null) {
                result.success(false)
                return
            }
            openAndWrite(uri, json)
            contentResolver.update(
                uri,
                ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) },
                null,
                null,
            )
            ensureCanonicalName(uri)
            Log.i(TAG, "write: created $uri")
            result.success(true)
        } catch (error: Exception) {
            Log.w(TAG, "write failed", error)
            result.error("WRITE_FAILED", error.message, null)
        }
    }

    private fun openAndWrite(uri: Uri, json: String) {
        val stream = contentResolver.openOutputStream(uri, "wt")
            ?: throw IllegalStateException("Could not open $uri for writing")
        stream.use { it.write(json.toByteArray(Charsets.UTF_8)) }
    }

    private fun cleanupOthers(keep: Uri) {
        for (uri in backupUris()) {
            if (uri == keep) continue
            runCatching { contentResolver.delete(uri, null, null) }
                .onFailure { Log.w(TAG, "cleanup: cannot delete $uri", it) }
        }
    }

    /// MediaStore appends " (1)", " (2)" when a name is taken. Now that the
    /// other snapshots are gone, rename the surviving file back to the plain
    /// name so the folder stays easy to understand.
    private fun ensureCanonicalName(uri: Uri) {
        try {
            val name = contentResolver.query(
                uri,
                arrayOf(MediaStore.MediaColumns.DISPLAY_NAME),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) cursor.getString(0) else null
            }
            if (name == null || name == FILE_NAME) return
            contentResolver.update(
                uri,
                ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, FILE_NAME)
                },
                null,
                null,
            )
            Log.i(TAG, "write: renamed $name to $FILE_NAME")
        } catch (error: Exception) {
            Log.w(TAG, "write: could not rename $uri", error)
        }
    }

    private fun readBackup(): String? {
        val candidates = backupUris()
        Log.i(TAG, "read: candidates=${candidates.size}")
        var emptyFallback: String? = null
        for (uri in candidates) {
            try {
                val text = contentResolver.openInputStream(uri)?.use { stream ->
                    stream.bufferedReader(Charsets.UTF_8).readText()
                }
                if (text.isNullOrEmpty()) continue
                val count = expenseCount(text)
                Log.i(TAG, "read: uri=$uri expenses=$count")
                if (count > 0) return text
                if (emptyFallback == null) emptyFallback = text
            } catch (error: Exception) {
                Log.w(TAG, "read: cannot open $uri", error)
            }
        }

        // Some devices leave a stale MediaStore row after an uninstall. The
        // file on disk is still authoritative.
        val direct = directFile()
        if (direct.exists()) {
            try {
                Log.i(TAG, "read: direct fallback ${direct.absolutePath}")
                val text = direct.readText(Charsets.UTF_8)
                val count = expenseCount(text)
                Log.i(TAG, "read: direct expenses=$count")
                if (count > 0) return text
                if (emptyFallback == null) emptyFallback = text
            } catch (error: Exception) {
                Log.w(TAG, "read: direct failed", error)
            }
        }
        return emptyFallback
    }

    private fun expenseCount(json: String): Int {
        return runCatching {
            JSONObject(json).optJSONArray("expenses")?.length() ?: 0
        }.getOrDefault(0)
    }

    private fun deleteBackup(): Boolean {
        for (uri in backupUris()) {
            runCatching { contentResolver.delete(uri, null, null) }
                .onFailure { Log.w(TAG, "delete: cannot delete $uri", it) }
        }
        // Remove a legacy file that MediaStore no longer knows about.
        val direct = directFile()
        if (direct.exists()) {
            runCatching { direct.delete() }
                .onFailure { Log.w(TAG, "delete: cannot delete ${direct.absolutePath}", it) }
        }
        val remaining = backupUris().size
        val stillThere = direct.exists()
        Log.i(TAG, "delete: remainingRows=$remaining directExists=$stillThere")
        return remaining == 0 && !stillThere
    }

    private fun backupUris(): List<Uri> {
        // Only the Downloads collection: querying MediaStore.Files as well
        // would return a second URI for the same physical file, and deleting
        // that "duplicate" would delete the backup we just wrote.
        val uris = LinkedHashSet<Uri>()
        collectUris(
            uris,
            MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL),
        )
        return uris.toList()
    }

    private fun collectUris(target: MutableSet<Uri>, collection: Uri) {
        try {
            contentResolver.query(
                collection,
                arrayOf(MediaStore.MediaColumns._ID),
                "${MediaStore.MediaColumns.DISPLAY_NAME} LIKE ?",
                arrayOf("$FILE_PREFIX%"),
                "${MediaStore.MediaColumns._ID} DESC",
            )?.use { cursor ->
                while (cursor.moveToNext()) {
                    target.add(
                        ContentUris.withAppendedId(collection, cursor.getLong(0)),
                    )
                }
            }
        } catch (error: Exception) {
            Log.w(TAG, "query failed for $collection", error)
        }
    }

    private fun directFile(): File {
        val downloads = Environment.getExternalStoragePublicDirectory(
            Environment.DIRECTORY_DOWNLOADS,
        )
        return File(File(downloads, DIRECTORY_NAME), FILE_NAME)
    }

    private companion object {
        const val TAG = "DailyExpenseBackup"
        const val CHANNEL = "com.muktar.dailyexpense/local_backup"
        const val FILE_PREFIX = "daily_expense_auto_backup"
        const val FILE_NAME = "$FILE_PREFIX.json"
        const val DIRECTORY_NAME = "DailyExpense"
        const val PERMISSION_REQUEST = 4711
    }
}
