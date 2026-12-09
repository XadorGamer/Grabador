package ai.notelia.notelia_ai

import android.content.Intent
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, "ai.notelia/recording_service").setMethodCallHandler { call, result ->
            val intent = Intent(this, RecordingService::class.java)
            when (call.method) {
                "start" -> {
                    intent.action = RecordingService.ACTION_START
                    intent.putExtra(RecordingService.EXTRA_TITLE, call.argument<String>("title"))
                    intent.putExtra(RecordingService.EXTRA_TEXT, call.argument<String>("text"))
                    try {
                        ContextCompat.startForegroundService(this, intent)
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("start_failed", e.message, null)
                    }
                }
                "update" -> {
                    intent.action = RecordingService.ACTION_UPDATE
                    intent.putExtra(RecordingService.EXTRA_TEXT, call.argument<String>("text"))
                    try { startService(intent) } catch (_: Exception) {}
                    result.success(null)
                }
                "stop" -> {
                    intent.action = RecordingService.ACTION_STOP
                    try { startService(intent) } catch (_: Exception) { stopService(intent) }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, "ai.notelia/media").setMethodCallHandler { call, result ->
            if (call.method != "decodeToWav") return@setMethodCallHandler result.notImplemented()
            val input = call.argument<String>("input")!!
            val output = call.argument<String>("output")!!
            worker.execute {
                try {
                    MediaDecoder.decodeToWav(input, output)
                    runOnUiThread { result.success(null) }
                } catch (e: Exception) {
                    runOnUiThread { result.error("decode_failed", e.message, null) }
                }
            }
        }
    }
}
