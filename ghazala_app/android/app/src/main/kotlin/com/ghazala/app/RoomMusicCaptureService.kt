package com.ghazala.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat

/**
 * Captures eligible device playback as PCM. This service does not publish to LiveKit;
 * Dart/native WebRTC publishing is a separate integration stage.
 */
class RoomMusicCaptureService : Service() {
    private var projection: MediaProjection? = null
    private var recorder: AudioRecord? = null
    @Volatile private var capturing = false
    private var captureThread: Thread? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopCapture()
            stopSelf()
            return START_NOT_STICKY
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            CaptureEvents.emitError("يتطلب التقاط صوت التطبيقات Android 10 أو أحدث")
            stopSelf()
            return START_NOT_STICKY
        }

        val resultCode = intent?.getIntExtra(EXTRA_RESULT_CODE, 0) ?: 0
        val resultData = if (Build.VERSION.SDK_INT >= 33) {
            intent?.getParcelableExtra(EXTRA_RESULT_DATA, Intent::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent?.getParcelableExtra(EXTRA_RESULT_DATA)
        }
        if (resultData == null) {
            CaptureEvents.emitError("لم يتم استلام موافقة النظام على التقاط الصوت")
            stopSelf()
            return START_NOT_STICKY
        }

        createNotificationChannel()
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION or
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        try {
            val manager = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            projection = manager.getMediaProjection(resultCode, resultData)
            startPlaybackCapture()
        } catch (error: Exception) {
            Log.e(TAG, "Unable to start playback capture", error)
            CaptureEvents.emitError("تعذر بدء التقاط صوت الهاتف: ${error.message ?: "خطأ غير معروف"}")
            stopCapture()
            stopSelf()
        }
        return START_NOT_STICKY
    }

    private fun startPlaybackCapture() {
        val activeProjection = projection ?: error("MediaProjection is unavailable")
        val config = android.media.AudioPlaybackCaptureConfiguration.Builder(activeProjection)
            .addMatchingUsage(android.media.AudioAttributes.USAGE_MEDIA)
            .addMatchingUsage(android.media.AudioAttributes.USAGE_GAME)
            .build()
        val format = AudioFormat.Builder()
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
            .setSampleRate(SAMPLE_RATE)
            .setChannelMask(AudioFormat.CHANNEL_IN_MONO)
            .build()
        val minBuffer = AudioRecord.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        )
        require(minBuffer > 0) { "AudioRecord buffer configuration is unsupported" }
        val bufferSize = maxOf(minBuffer * 2, SAMPLE_RATE / 5)
        val audioRecord = AudioRecord.Builder()
            .setAudioFormat(format)
            .setBufferSizeInBytes(bufferSize)
            .setAudioPlaybackCaptureConfig(config)
            .build()
        require(audioRecord.state == AudioRecord.STATE_INITIALIZED) { "AudioRecord initialization failed" }
        recorder = audioRecord

        activeProjection.registerCallback(object : MediaProjection.Callback() {
            override fun onStop() {
                CaptureEvents.emitStopped("أوقف النظام مشاركة صوت الهاتف")
                stopCapture()
                stopSelf()
            }
        }, null)

        audioRecord.startRecording()
        capturing = true
        captureThread = Thread({
            val buffer = ByteArray(bufferSize.coerceAtMost(SAMPLE_RATE / 2))
            val frameAssembler = PcmFrameAssembler { frame ->
                CaptureEvents.emitPcm(frame)
            }
            while (capturing) {
                val count = try {
                    audioRecord.read(buffer, 0, buffer.size, AudioRecord.READ_BLOCKING)
                } catch (error: Exception) {
                    Log.e(TAG, "Playback read failed", error)
                    -1
                }
                if (count > 0 && capturing) {
                    frameAssembler.push(buffer, count)
                } else if (count < 0) {
                    CaptureEvents.emitError("توقف التقاط صوت الهاتف")
                    break
                }
            }
            stopSelf()
        }, "GhazalaRoomMusicCapture").also { it.start() }
        CaptureEvents.emitStarted()
    }

    private fun stopCapture() {
        capturing = false
        try { recorder?.stop() } catch (_: Exception) {}
        try { recorder?.release() } catch (_: Exception) {}
        recorder = null
        try { projection?.stop() } catch (_: Exception) {}
        projection = null
        captureThread = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    override fun onDestroy() {
        stopCapture()
        CaptureEvents.emitStopped("تم إيقاف التقاط صوت الهاتف")
        super.onDestroy()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "مشاركة موسيقى الغرفة",
                NotificationManager.IMPORTANCE_LOW
            )
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification =
        NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setContentTitle("غزالة")
            .setContentText("مشاركة صوت الهاتف في الغرفة")
            .setOngoing(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()

    companion object {
        const val ACTION_START = "com.ghazala.app.music.START"
        const val ACTION_STOP = "com.ghazala.app.music.STOP"
        const val EXTRA_RESULT_CODE = "projection_result_code"
        const val EXTRA_RESULT_DATA = "projection_result_data"
        private const val TAG = "GhazalaMusicCapture"
        private const val CHANNEL_ID = "ghazala_room_music"
        private const val NOTIFICATION_ID = 7301
        private const val SAMPLE_RATE = 48000
    }
}
