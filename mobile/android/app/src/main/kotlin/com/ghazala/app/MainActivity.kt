package com.ghazala.app

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.media.projection.MediaProjectionManager
import android.os.Build
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val methodChannelName = "com.ghazala.app/room_music_capture"
    private val eventChannelName = "com.ghazala.app/room_music_capture_events"
    private val projectionRequestCode = 7302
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
                        val manager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
                        startActivityForResult(manager.createScreenCaptureIntent(), projectionRequestCode)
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
