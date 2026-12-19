package com.ghazala.app

import android.util.Log
import io.flutter.plugin.common.EventChannel

/** Bridges captured PCM chunks to Dart. It does not create or publish a LiveKit track. */
object CaptureEvents : EventChannel.StreamHandler {
    @Volatile private var sink: EventChannel.EventSink? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    fun emitPcm(bytes: ByteArray) {
        sink?.success(bytes)
    }

    fun emitStarted() {
        sink?.success(mapOf("type" to "started", "sampleRate" to 48000, "channels" to 1, "encoding" to "pcm_s16le"))
    }

    fun emitStopped(message: String) {
        sink?.success(mapOf("type" to "stopped", "message" to message))
    }

    fun emitError(message: String) {
        Log.w("GhazalaMusicCapture", message)
        sink?.success(mapOf("type" to "error", "message" to message))
    }
}
