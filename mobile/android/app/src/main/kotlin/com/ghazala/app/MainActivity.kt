package com.ghazala.app

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.projection.MediaProjectionManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val methodChannelName = "com.ghazala.app/room_music_capture"
    private val eventChannelName = "com.ghazala.app/room_music_capture_events"
    private val projectionRequestCode = 7302
    private val audioPermissionRequestCode = 7303
    private var pendingStart: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName)
            .setStreamHandler(CaptureEvents)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        if (pendingStart != null) {
                            result.error("CAPTURE_BUSY", "طلب التقاط الصوت قيد التنفيذ", null)
                            return@setMethodCallHandler
                        }
                        pendingStart = result
                        requestCapturePermissions()
                    }
                    "stop" -> {
                        val stop = Intent(this, RoomMusicCaptureService::class.java)
                            .setAction(RoomMusicCaptureService.ACTION_STOP)
                        startService(stop)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun requestCapturePermissions() {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.RECORD_AUDIO),
                audioPermissionRequestCode
            )
            return
        }
        requestProjectionConsent()
    }

    private fun requestProjectionConsent() {
        val manager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
        startActivityForResult(manager.createScreenCaptureIntent(), projectionRequestCode)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != audioPermissionRequestCode) return
        if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
            requestProjectionConsent()
        } else {
            pendingStart?.error("RECORD_AUDIO_DENIED", "يلزم السماح بإذن الصوت لالتقاط صوت التطبيقات", null)
            pendingStart = null
        }
    }

    @Deprecated("Deprecated in Android API; retained for FlutterActivity compatibility")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != projectionRequestCode) return
        val callback = pendingStart
        pendingStart = null
        if (resultCode != Activity.RESULT_OK || data == null) {
            callback?.error("CAPTURE_DENIED", "لم تسمح بالتقاط صوت الهاتف", null)
            return
        }

        val serviceIntent = Intent(this, RoomMusicCaptureService::class.java)
            .setAction(RoomMusicCaptureService.ACTION_START)
            .putExtra(RoomMusicCaptureService.EXTRA_RESULT_CODE, resultCode)
            .putExtra(RoomMusicCaptureService.EXTRA_RESULT_DATA, data)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                ContextCompat.startForegroundService(this, serviceIntent)
            } else {
                startService(serviceIntent)
            }
            callback?.success(true)
        } catch (error: Exception) {
            callback?.error("CAPTURE_START_FAILED", error.message, null)
        }
    }
}
