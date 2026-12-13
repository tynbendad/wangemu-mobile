package com.tynbendad.wangemu_mobile

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.PI
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    private val bellChannelName = "wangemu/bell"
    private var bellTrack: AudioTrack? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, bellChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "playBell") {
                    playBell()
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun ensureBellTrack(): AudioTrack? {
        bellTrack?.let { if (it.state == AudioTrack.STATE_INITIALIZED) return it }
        return try {
            val sampleRate = 44100
            val numSamples = (sampleRate * 0.10).toInt() // 100 ms
            val fadeSamples = (sampleRate * 0.003).toInt() // 3 ms fade-in/out
            val freq = 1100.0 // Wang 2200 CRT bell frequency
            val clip = 0.70
            val gain = 0.55

            val samples = ShortArray(numSamples)
            for (n in 0 until numSamples) {
                val raw = sin(2.0 * PI * freq * n / sampleRate)
                val clipped = raw.coerceIn(-clip, clip) / clip
                val env = when {
                    n < fadeSamples -> n.toDouble() / fadeSamples
                    n >= numSamples - fadeSamples -> (numSamples - 1 - n).toDouble() / fadeSamples
                    else -> 1.0
                }
                samples[n] = (clipped * env * gain * Short.MAX_VALUE).toInt().toShort()
            }

            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()

            val format = AudioFormat.Builder()
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setSampleRate(sampleRate)
                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                .build()

            val track = AudioTrack.Builder()
                .setAudioAttributes(attrs)
                .setAudioFormat(format)
                .setBufferSizeInBytes(samples.size * 2)
                .setTransferMode(AudioTrack.MODE_STATIC)
                .build()

            track.write(samples, 0, samples.size)
            bellTrack = track
            track
        } catch (_: Throwable) {
            null
        }
    }

    private fun playBell() {
        try {
            val track = ensureBellTrack() ?: return
            if (track.state != AudioTrack.STATE_INITIALIZED) return
            if (track.playState != AudioTrack.PLAYSTATE_STOPPED) {
                track.stop()
            }
            track.reloadStaticData()
            track.play()
        } catch (_: Throwable) {
            // Ignore audio hardware failures
        }
    }

    override fun onDestroy() {
        try {
            bellTrack?.release()
        } catch (_: Throwable) {
        }
        bellTrack = null
        super.onDestroy()
    }
}
