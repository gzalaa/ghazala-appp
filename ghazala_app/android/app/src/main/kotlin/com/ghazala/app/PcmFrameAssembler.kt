package com.ghazala.app

/**
 * Converts arbitrary AudioRecord read sizes into fixed 10 ms PCM frames.
 *
 * Format: 48 kHz, mono, signed 16-bit little-endian (960 bytes per frame).
 * This is a framing utility only; it is not a WebRTC audio source.
 */
internal class PcmFrameAssembler(
    sampleRate: Int = SAMPLE_RATE,
    channels: Int = CHANNELS,
    bytesPerSample: Int = BYTES_PER_SAMPLE,
    frameDurationMs: Int = FRAME_DURATION_MS,
    private val onFrame: (ByteArray) -> Unit,
) {
    private val frameSize = sampleRate * channels * bytesPerSample * frameDurationMs / 1000
    private val frameBuffer = ByteArray(frameSize)
    private var bufferedBytes = 0

    init {
        require(sampleRate > 0 && channels > 0 && bytesPerSample > 0)
        require(frameDurationMs > 0 && frameSize > 0)
    }

    fun push(bytes: ByteArray, length: Int) {
        require(length in 0..bytes.size)
        var offset = 0
        while (offset < length) {
            val copyCount = minOf(frameSize - bufferedBytes, length - offset)
            System.arraycopy(bytes, offset, frameBuffer, bufferedBytes, copyCount)
            bufferedBytes += copyCount
            offset += copyCount

            if (bufferedBytes == frameSize) {
                onFrame(frameBuffer.copyOf())
                bufferedBytes = 0
            }
        }
    }

    fun reset() {
        bufferedBytes = 0
    }

    companion object {
        const val SAMPLE_RATE = 48000
        const val CHANNELS = 1
        const val BYTES_PER_SAMPLE = 2
        const val FRAME_DURATION_MS = 10
        const val FRAME_BYTES = 960
    }
}
