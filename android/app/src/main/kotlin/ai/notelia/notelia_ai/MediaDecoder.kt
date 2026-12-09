package ai.notelia.notelia_ai

import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * Decodifica cualquier audio/vídeo compatible con Android (MP3, M4A/AAC,
 * OGG/Opus, FLAC, WAV, MP4, WebM...) a WAV PCM 16 bits mono 16 kHz,
 * escribiendo en disco de forma incremental (apto para archivos de horas).
 */
object MediaDecoder {
    private const val TARGET_RATE = 16000
    private const val TIMEOUT_US = 10_000L

    fun decodeToWav(input: String, output: String) {
        val extractor = MediaExtractor()
        extractor.setDataSource(input)
        var track = -1
        var format: MediaFormat? = null
        for (i in 0 until extractor.trackCount) {
            val f = extractor.getTrackFormat(i)
            if (f.getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true) {
                track = i; format = f; break
            }
        }
        if (track < 0 || format == null) {
            extractor.release()
            throw IllegalArgumentException("El archivo no contiene una pista de audio")
        }
        extractor.selectTrack(track)
        val mime = format.getString(MediaFormat.KEY_MIME)!!
        val codec = MediaCodec.createDecoderByType(mime)
        codec.configure(format, null, null, 0)
        codec.start()

        var srcRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        var pcmEncoding = 2 // AudioFormat.ENCODING_PCM_16BIT
        val outFile = File(output)
        outFile.parentFile?.mkdirs()
        val out = BufferedOutputStream(FileOutputStream(outFile), 1 shl 16)
        out.write(ByteArray(44)) // cabecera provisional
        var dataBytes = 0L
        // Remuestreo lineal incremental (posición fraccional en la fuente).
        var pos = 0.0
        var prev = 0f
        var havePrev = false
        val info = MediaCodec.BufferInfo()
        var inputDone = false
        var outputDone = false
        val outBuf = ByteBuffer.allocate(1 shl 16).order(ByteOrder.LITTLE_ENDIAN)

        fun emit(sample: Float) {
            val s = (sample.coerceIn(-1f, 1f) * 32767f).toInt().toShort()
            if (outBuf.remaining() < 2) {
                out.write(outBuf.array(), 0, outBuf.position()); outBuf.clear()
            }
            outBuf.putShort(s); dataBytes += 2
        }

        try {
            while (!outputDone) {
                if (!inputDone) {
                    val inIdx = codec.dequeueInputBuffer(TIMEOUT_US)
                    if (inIdx >= 0) {
                        val buf = codec.getInputBuffer(inIdx)!!
                        val n = extractor.readSampleData(buf, 0)
                        if (n < 0) {
                            codec.queueInputBuffer(inIdx, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputDone = true
                        } else {
                            codec.queueInputBuffer(inIdx, 0, n, extractor.sampleTime, 0)
                            extractor.advance()
                        }
                    }
                }
                val outIdx = codec.dequeueOutputBuffer(info, TIMEOUT_US)
                if (outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val f = codec.outputFormat
                    srcRate = f.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    channels = f.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                    if (f.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
                        pcmEncoding = f.getInteger(MediaFormat.KEY_PCM_ENCODING)
                    }
                } else if (outIdx >= 0) {
                    val buf = codec.getOutputBuffer(outIdx)!!.order(ByteOrder.LITTLE_ENDIAN)
                    buf.position(info.offset); buf.limit(info.offset + info.size)
                    val step = srcRate.toDouble() / TARGET_RATE
                    val isFloat = pcmEncoding == 4 // ENCODING_PCM_FLOAT
                    val frameBytes = channels * (if (isFloat) 4 else 2)
                    val frames = info.size / frameBytes
                    for (fi in 0 until frames) {
                        var acc = 0f
                        for (c in 0 until channels) {
                            acc += if (isFloat) buf.float else buf.short / 32768f
                        }
                        val cur = acc / channels
                        if (!havePrev) { prev = cur; havePrev = true }
                        // Emite todas las muestras de salida que caen entre prev y cur.
                        while (pos <= 1.0) {
                            emit(prev + (cur - prev) * pos.toFloat())
                            pos += step
                        }
                        pos -= 1.0
                        prev = cur
                    }
                    codec.releaseOutputBuffer(outIdx, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) outputDone = true
                }
            }
            if (outBuf.position() > 0) out.write(outBuf.array(), 0, outBuf.position())
        } finally {
            out.flush(); out.close()
            try { codec.stop() } catch (_: Exception) {}
            codec.release()
            extractor.release()
        }
        if (dataBytes == 0L) throw IllegalStateException("No se pudo decodificar audio")
        writeHeader(outFile, dataBytes)
    }

    private fun writeHeader(f: File, dataBytes: Long) {
        val h = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
        h.put("RIFF".toByteArray()); h.putInt((36 + dataBytes).coerceAtMost(0xFFFFFFFFL).toInt())
        h.put("WAVE".toByteArray()); h.put("fmt ".toByteArray()); h.putInt(16)
        h.putShort(1); h.putShort(1); h.putInt(TARGET_RATE); h.putInt(TARGET_RATE * 2)
        h.putShort(2); h.putShort(16)
        h.put("data".toByteArray()); h.putInt(dataBytes.coerceAtMost(0xFFFFFFFFL).toInt())
        RandomAccessFile(f, "rw").use { it.seek(0); it.write(h.array()) }
    }
}
