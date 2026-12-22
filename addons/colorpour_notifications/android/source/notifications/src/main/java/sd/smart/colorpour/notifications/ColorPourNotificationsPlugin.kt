package sd.smart.colorpour.notifications

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.google.firebase.FirebaseApp
import com.google.firebase.FirebaseOptions
import com.google.firebase.messaging.FirebaseMessaging
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot

/**
 * Godot Android plugin exposing Firebase Cloud Messaging to GDScript.
 *
 * Method names are snake_case on purpose: Godot exposes them verbatim and
 * GDScript calls them as-is (same convention as the Poing AdMob plugin).
 *
 * Signals emitted to GDScript:
 *  - initialized(ok: bool)
 *  - permission_result(granted: bool)
 *  - token_received(token: String)            ("" on failure)
 *  - topic_result(topic: String, ok: bool, error: String)
 *  - message_received(title: String, body: String, data_json: String)
 *    (foreground messages only; background notification messages are
 *    displayed by the system / by ColorPourMessagingService)
 */
class ColorPourNotificationsPlugin(godot: Godot) : GodotPlugin(godot) {

    companion object {
        const val PLUGIN_NAME = "ColorPourNotifications"
        const val CHANNEL_ID = "colorpour_default"
        const val CHANNEL_NAME = "Color Pour"

        private const val TAG = "ColorPourFCM"
        private const val REQUEST_CODE = 8723

        // Values from google-services.json of Firebase project colorpour-sd.
        // These identifiers are not secrets (Firebase ships them in every app).
        private const val FIREBASE_APPLICATION_ID =
            "1:846279182092:android:38b8834f2b1653e3a36b29"
        private const val FIREBASE_PROJECT_ID = "colorpour-sd"
        private const val FIREBASE_API_KEY =
            "AIzaSyAoD5oyuJDo-Mv_1wpi2QAzw1iZtWjBDlc"
        private const val FIREBASE_GCM_SENDER_ID = "846279182092"
        private const val FIREBASE_STORAGE_BUCKET = "colorpour-sd.firebasestorage.app"

        @Volatile
        var instance: ColorPourNotificationsPlugin? = null

        @Volatile
        var inForeground: Boolean = false
    }

    init {
        instance = this
    }

    override fun onMainDestroy() {
        if (instance === this) {
            instance = null
        }
        inForeground = false
    }

    override fun onMainResume() {
        inForeground = true
    }

    override fun onMainPause() {
        inForeground = false
    }

    override fun getPluginName(): String = PLUGIN_NAME

    override fun getPluginMethods(): MutableList<String> = mutableListOf(
        "initialize",
        "has_notification_permission",
        "request_notification_permission",
        "get_token",
        "subscribe_to_topic",
        "unsubscribe_from_topic",
        "set_auto_init_enabled"
    )

    override fun getPluginSignals(): MutableSet<SignalInfo> = mutableSetOf(
        // java.lang.Boolean explicitly: Kotlin's Boolean::class.java is the
        // primitive boolean.class, which fails GodotPlugin's isInstance
        // validation ("Should be of type 'boolean' but is ... Boolean").
        SignalInfo("initialized", java.lang.Boolean::class.java),
        SignalInfo("permission_result", java.lang.Boolean::class.java),
        SignalInfo("token_received", String::class.java),
        SignalInfo(
            "topic_result",
            String::class.java,
            java.lang.Boolean::class.java,
            String::class.java
        ),
        SignalInfo("message_received", String::class.java, String::class.java, String::class.java)
    )

    private var messaging: FirebaseMessaging? = null

    @UsedByGodot
    fun initialize() {
        val ok = ensure_initialized()
        emitSignal("initialized", ok)
    }

    @UsedByGodot
    fun has_notification_permission(): Boolean {
        // POST_NOTIFICATIONS only exists from Android 13 (API 33).
        if (Build.VERSION.SDK_INT < 33) {
            return true
        }
        return ContextCompat.checkSelfPermission(
            context, Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
    }

    @UsedByGodot
    fun request_notification_permission() {
        if (has_notification_permission()) {
            emitSignal("permission_result", true)
            return
        }
        val hostActivity = activity
        if (hostActivity == null) {
            emitSignal("permission_result", false)
            return
        }
        ActivityCompat.requestPermissions(
            hostActivity,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            REQUEST_CODE
        )
    }

    override fun onMainRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<String>,
        grantResults: IntArray
    ) {
        if (requestCode != REQUEST_CODE) {
            return
        }
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        emitSignal("permission_result", granted)
    }

    @UsedByGodot
    fun get_token() {
        val firebase = messaging()
        if (firebase == null) {
            emitSignal("token_received", "")
            return
        }
        firebase.token.addOnCompleteListener { task ->
            emitSignal("token_received", if (task.isSuccessful) task.result ?: "" else "")
        }
    }

    @UsedByGodot
    fun subscribe_to_topic(topic: String) {
        topic_operation(topic, subscribe = true)
    }

    @UsedByGodot
    fun unsubscribe_from_topic(topic: String) {
        topic_operation(topic, subscribe = false)
    }

    private fun topic_operation(topic: String, subscribe: Boolean) {
        val firebase = messaging()
        if (firebase == null) {
            emitSignal("topic_result", topic, false, "not_initialized")
            return
        }
        val task = if (subscribe) {
            firebase.subscribeToTopic(topic)
        } else {
            firebase.unsubscribeFromTopic(topic)
        }
        task.addOnCompleteListener { result ->
            emitSignal(
                "topic_result",
                topic,
                result.isSuccessful,
                result.exception?.message ?: ""
            )
        }
    }

    @UsedByGodot
    fun set_auto_init_enabled(enabled: Boolean) {
        messaging()?.isAutoInitEnabled = enabled
    }

    /** Called by ColorPourMessagingService when a fresh FCM token arrives. */
    fun emit_token(token: String) {
        emitSignal("token_received", token)
    }

    /** Called by ColorPourMessagingService for foreground messages. */
    fun emit_message_received(title: String, body: String, dataJson: String) {
        emitSignal("message_received", title, body, dataJson)
    }

    private fun messaging(): FirebaseMessaging? {
        if (messaging == null) {
            ensure_initialized()
        }
        return messaging
    }

    private fun ensure_initialized(): Boolean {
        if (messaging != null) {
            return true
        }
        return try {
            val appContext = context.applicationContext
            val existing = FirebaseApp.getApps(appContext)
                .firstOrNull { it.name == FirebaseApp.DEFAULT_APP_NAME }
            val app = existing ?: FirebaseApp.initializeApp(
                appContext,
                FirebaseOptions.Builder()
                    .setApplicationId(FIREBASE_APPLICATION_ID)
                    .setProjectId(FIREBASE_PROJECT_ID)
                    .setApiKey(FIREBASE_API_KEY)
                    .setGcmSenderId(FIREBASE_GCM_SENDER_ID)
                    .setStorageBucket(FIREBASE_STORAGE_BUCKET)
                    .build()
            )
            // initializeApp above registered the default app; the
            // FirebaseApp overload of getInstance is package-private.
            messaging = FirebaseMessaging.getInstance()
            ensure_channel(appContext)
            Log.i(TAG, "Firebase initialized (project=$FIREBASE_PROJECT_ID)")
            true
        } catch (e: Exception) {
            Log.e(TAG, "Firebase initialization failed", e)
            false
        }
    }

    private fun ensure_channel(appContext: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val manager =
            appContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) == null) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_DEFAULT
            )
            channel.description = "Color Pour news, new levels and offers"
            manager.createNotificationChannel(channel)
        }
    }
}
