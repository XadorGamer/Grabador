package ai.notelia.notelia_ai

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat

/**
 * Servicio en primer plano de tipo "microphone". Mantiene viva la grabación
 * con la pantalla apagada o la app en segundo plano y muestra la
 * notificación persistente obligatoria. La captura de audio la realiza el
 * plugin `record` dentro del proceso de la app; este servicio solo garantiza
 * que Android no lo detenga y sostiene un wakelock parcial (CPU), que se
 * libera siempre al detener.
 */
class RecordingService : Service() {
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopSelfSafely()
                return START_NOT_STICKY
            }
            ACTION_UPDATE -> {
                val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                nm.notify(NOTIFICATION_ID, build(intent.getStringExtra(EXTRA_TITLE) ?: lastTitle,
                    intent.getStringExtra(EXTRA_TEXT) ?: ""))
                return START_NOT_STICKY
            }
        }
        lastTitle = intent?.getStringExtra(EXTRA_TITLE) ?: "Notelia AI"
        val notification = build(lastTitle, intent?.getStringExtra(EXTRA_TEXT) ?: "")
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R)
            ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE else 0
        ServiceCompat.startForeground(this, NOTIFICATION_ID, notification, type)
        acquireWakeLock()
        // Si el sistema mata el proceso, no se reinicia solo: la app detecta
        // la grabación interrumpida al abrirse y la recupera.
        return START_NOT_STICKY
    }

    private fun acquireWakeLock() {
        if (wakeLock?.isHeld == true) return
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "notelia:recording").apply {
            setReferenceCounted(false)
            // Límite de seguridad (12 h) por si la app no llegara a liberarlo.
            acquire(12L * 60 * 60 * 1000)
        }
    }

    private fun stopSelfSafely() {
        wakeLock?.let { if (it.isHeld) it.release() }
        wakeLock = null
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() {
        wakeLock?.let { if (it.isHeld) it.release() }
        wakeLock = null
        super.onDestroy()
    }

    private fun build(title: String, text: String): Notification {
        ensureChannel(this)
        val open = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pi = PendingIntent.getActivity(this, 0, open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_mic)
            .setContentTitle(title)
            .setContentText(text)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .setContentIntent(pi)
            .build()
    }

    companion object {
        const val CHANNEL_ID = "notelia_recording"
        const val NOTIFICATION_ID = 4107
        const val ACTION_START = "ai.notelia.action.START"
        const val ACTION_UPDATE = "ai.notelia.action.UPDATE"
        const val ACTION_STOP = "ai.notelia.action.STOP"
        const val EXTRA_TITLE = "title"
        const val EXTRA_TEXT = "text"
        private var lastTitle = "Notelia AI"

        fun ensureChannel(ctx: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) != null) return
            nm.createNotificationChannel(NotificationChannel(
                CHANNEL_ID, "Grabación", NotificationManager.IMPORTANCE_LOW).apply {
                description = "Notificación mientras Notelia AI está grabando"
                setShowBadge(false)
            })
        }
    }
}
