package sd.smart.colorpour.notifications

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import org.json.JSONObject

/**
 * FCM entry point (declared in this AAR's manifest).
 *
 * Delivery matrix:
 *  - App in foreground  -> forwarded to GDScript via the plugin signal
 *    `message_received(title, body, data_json)`; nothing is shown by the
 *    system, the game decides what to do (e.g. an in-game toast).
 *  - App in background/killed + notification payload -> Firebase displays
 *    the notification automatically (default icon/channel from manifest
 *    meta-data). This service does nothing.
 *  - App in background/killed + data-only payload -> the system shows
 *    nothing, so this service builds the notification itself.
 */
class ColorPourMessagingService : FirebaseMessagingService() {

    override fun onMessageReceived(message: RemoteMessage) {
        val data = message.data
        val title = message.notification?.title
            ?: data["title"]
            ?: "Color Pour"
        val body = message.notification?.body
            ?: data["body"]
            ?: data["message"]
            ?: ""

        val plugin = ColorPourNotificationsPlugin.instance
        if (plugin != null && ColorPourNotificationsPlugin.inForeground) {
            plugin.emit_message_received(title, body, JSONObject(data).toString())
            return
        }

        if (message.notification == null && (title.isNotBlank() || body.isNotBlank())) {
            show_notification(title, body, data)
        }
    }

    override fun onNewToken(token: String) {
        Log.i(TAG, "FCM token refreshed")
        ColorPourNotificationsPlugin.instance?.emit_token(token)
    }

    private fun show_notification(title: String, body: String, data: Map<String, String>) {
        try {
            ensure_channel()
            if (!NotificationManagerCompat.from(this).areNotificationsEnabled()) {
                return
            }
            val launchIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
                flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                this,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val notification = NotificationCompat.Builder(
                this, ColorPourNotificationsPlugin.CHANNEL_ID
            )
                .setSmallIcon(R.drawable.ic_stat_colorpour)
                .setColor(ContextCompat.getColor(this, R.color.colorpour_notification))
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setAutoCancel(true)
                .setContentIntent(pendingIntent)
                .build()
            val idSource = data["id"] ?: (title + body)
            NotificationManagerCompat.from(this).notify(idSource.hashCode(), notification)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to show data-only notification", e)
        }
    }

    private fun ensure_channel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val manager =
            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(ColorPourNotificationsPlugin.CHANNEL_ID) == null) {
            val channel = NotificationChannel(
                ColorPourNotificationsPlugin.CHANNEL_ID,
                ColorPourNotificationsPlugin.CHANNEL_NAME,
                NotificationManager.IMPORTANCE_DEFAULT
            )
            channel.description = "Color Pour news, new levels and offers"
            manager.createNotificationChannel(channel)
        }
    }

    private companion object {
        const val TAG = "ColorPourFCM"
    }
}
