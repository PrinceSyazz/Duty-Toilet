package com.dutytoilet.duty

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.ServiceInfo
import android.database.sqlite.SQLiteDatabase
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import android.view.Gravity
import android.view.MotionEvent
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import android.provider.Settings
import java.time.Duration
import java.time.Instant
import java.util.Locale

class FloatingTimerService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private var windowManager: WindowManager? = null
    private var overlayView: LinearLayout? = null
    private var timerText: TextView? = null
    private var controlRow: LinearLayout? = null
    private var layoutParams: WindowManager.LayoutParams? = null
    private var profileId: Int? = null
    private var startTimeMillis: Long = 0
    private var isExpanded = false
    private var startRawX = 0f
    private var startRawY = 0f
    private var startViewX = 0
    private var startViewY = 0
    private var didMove = false

    private val tick = object : Runnable {
        override fun run() {
            updateTimerText()
            handler.postDelayed(this, TICK_INTERVAL_MILLIS)
        }
    }

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP_AND_SAVE -> {
                val requestedProfileId = intent.getIntExtra(EXTRA_PROFILE_ID, -1)
                if (requestedProfileId > 0) {
                    stopAndSave(requestedProfileId)
                } else {
                    stopSelf()
                }
                return START_NOT_STICKY
            }
            ACTION_START -> {
                profileId = intent.getIntExtra(EXTRA_PROFILE_ID, -1)
                    .takeIf { it > 0 }
                startTimeMillis = intent.getLongExtra(
                    EXTRA_START_TIME_MILLIS,
                    System.currentTimeMillis(),
                )
                saveTimerState()
            }
            null -> restoreTimerState()
            else -> return START_NOT_STICKY
        }

        if (profileId == null) {
            stopSelf()
            return START_NOT_STICKY
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            !Settings.canDrawOverlays(this)
        ) {
            stopSelf()
            return START_NOT_STICKY
        }

        startForeground(NOTIFICATION_ID, buildNotification())
        showOverlay()
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        handler.removeCallbacks(tick)
        removeOverlay()
        super.onDestroy()
    }

    private fun showOverlay() {
        if (overlayView != null) {
            updateTimerText()
            return
        }

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(14), dp(10), dp(14), dp(10))
            background = roundedBackground(YELLOW, dp(22).toFloat())
            elevation = dp(8).toFloat()
        }
        val header = TextView(this).apply {
            gravity = Gravity.CENTER
            setTextColor(BROWN)
            textSize = 18f
            typeface = Typeface.create("sans-serif", Typeface.BOLD)
            setPadding(dp(2), dp(3), dp(2), dp(3))
        }
        timerText = header
        header.setOnTouchListener { _, event -> handleDrag(event) }
        root.addView(
            header,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ),
        )

        val controls = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            visibility = android.view.View.GONE
            setPadding(0, dp(8), 0, 0)
        }
        val stopButton = controlButton("STOP") {
            stopAndSave(profileId ?: return@controlButton)
        }
        val collapseButton = controlButton("−") {
            setExpanded(false)
        }
        controls.addView(
            stopButton,
            LinearLayout.LayoutParams(dp(82), dp(40)).apply {
                marginEnd = dp(8)
            },
        )
        controls.addView(
            collapseButton,
            LinearLayout.LayoutParams(dp(48), dp(40)),
        )
        controlRow = controls
        root.addView(controls)

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            },
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = dp(18)
            y = dp(160)
        }
        try {
            windowManager?.addView(root, params)
            overlayView = root
            layoutParams = params
            setExpanded(isExpanded)
            updateTimerText()
            handler.removeCallbacks(tick)
            handler.post(tick)
        } catch (error: RuntimeException) {
            Log.e(TAG, "Unable to display the floating timer overlay.", error)
            stopSelf()
        }
    }

    private fun handleDrag(event: MotionEvent): Boolean {
        val params = layoutParams ?: return false
        when (event.action) {
            MotionEvent.ACTION_DOWN -> {
                startRawX = event.rawX
                startRawY = event.rawY
                startViewX = params.x
                startViewY = params.y
                didMove = false
                return true
            }
            MotionEvent.ACTION_MOVE -> {
                val deltaX = (event.rawX - startRawX).toInt()
                val deltaY = (event.rawY - startRawY).toInt()
                if (kotlin.math.abs(deltaX) > dp(4) ||
                    kotlin.math.abs(deltaY) > dp(4)
                ) {
                    didMove = true
                    params.x = startViewX + deltaX
                    params.y = startViewY + deltaY
                    try {
                        windowManager?.updateViewLayout(overlayView, params)
                    } catch (error: RuntimeException) {
                        Log.w(TAG, "Unable to move the floating timer.", error)
                    }
                }
                return true
            }
            MotionEvent.ACTION_UP -> {
                if (!didMove) {
                    setExpanded(!isExpanded)
                }
                return true
            }
        }
        return false
    }

    private fun setExpanded(expanded: Boolean) {
        isExpanded = expanded
        controlRow?.visibility =
            if (expanded) android.view.View.VISIBLE else android.view.View.GONE
        overlayView?.let {
            try {
                windowManager?.updateViewLayout(it, layoutParams)
            } catch (error: RuntimeException) {
                Log.w(TAG, "Unable to resize the floating timer.", error)
            }
        }
    }

    private fun updateTimerText() {
        val elapsedSeconds = ((System.currentTimeMillis() - startTimeMillis) / 1000)
            .coerceAtLeast(0)
        val hours = elapsedSeconds / 3600
        val minutes = (elapsedSeconds % 3600) / 60
        val seconds = elapsedSeconds % 60
        timerText?.text = if (hours > 0) {
            String.format(Locale.ROOT, "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            String.format(Locale.ROOT, "%02d:%02d", minutes, seconds)
        }
    }

    private fun stopAndSave(id: Int) {
        try {
            val databaseFile = getDatabasePath(DATABASE_NAME)
            if (!databaseFile.exists()) {
                throw IllegalStateException("The DUTY database could not be found.")
            }
            val database = SQLiteDatabase.openDatabase(
                databaseFile.absolutePath,
                null,
                SQLiteDatabase.OPEN_READWRITE,
            )
            var saved = false
            var missingActiveSession = false
            try {
                database.beginTransaction()
                val cursor = database.query(
                    TABLE_ACTIVE_SESSIONS,
                    arrayOf("id", "start_time"),
                    "user_id = ?",
                    arrayOf(id.toString()),
                    null,
                    null,
                    null,
                    "1",
                )
                val active = cursor.use {
                    if (it.moveToFirst()) {
                        it.getLong(0) to it.getString(1)
                    } else {
                        null
                    }
                }
                if (active == null) {
                    database.setTransactionSuccessful()
                    missingActiveSession = true
                } else {
                    val start = Instant.parse(active.second)
                    val end = Instant.now()
                    val elapsedSeconds = Duration.between(start, end).seconds
                        .coerceAtLeast(0)
                    val values = android.content.ContentValues().apply {
                        put("user_id", id)
                        put("start_time", start.toString())
                        put("end_time", end.toString())
                        put("duration_seconds", elapsedSeconds)
                    }
                    database.insertOrThrow(TABLE_SESSIONS, null, values)
                    database.delete(
                        TABLE_ACTIVE_SESSIONS,
                        "id = ?",
                        arrayOf(active.first.toString()),
                    )
                    database.setTransactionSuccessful()
                    saved = true
                }
            } finally {
                database.endTransaction()
                database.close()
            }

            if (saved) {
                sendBroadcast(
                    Intent(ACTION_SESSION_STOPPED)
                        .setPackage(packageName)
                        .putExtra(EXTRA_PROFILE_ID, id),
                )
                stopForegroundAndRemoveNotification()
                clearTimerState()
                stopSelf()
            } else if (missingActiveSession) {
                stopForegroundAndRemoveNotification()
                clearTimerState()
                stopSelf()
            } else {
                showSaveError("No active session was found to save.")
            }
        } catch (error: Exception) {
            Log.e(TAG, "Unable to save the session from the floating timer.", error)
            showSaveError("Could not save your session. Open DUTY and try again.")
        }
    }

    private fun showSaveError(message: String) {
        handler.post {
            Toast.makeText(applicationContext, message, Toast.LENGTH_LONG).show()
        }
    }

    private fun stopForegroundAndRemoveNotification() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    private fun buildNotification(): Notification {
        val openAppIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentIntent = PendingIntent.getActivity(
            this,
            REQUEST_OPEN_APP,
            openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val stopIntent = Intent(this, FloatingTimerService::class.java)
            .setAction(ACTION_STOP_AND_SAVE)
            .putExtra(EXTRA_PROFILE_ID, profileId)
        val stopAction = PendingIntent.getService(
            this,
            REQUEST_STOP_TIMER,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, NOTIFICATION_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(android.R.drawable.ic_menu_recent_history)
            .setContentTitle("DUTY timer running")
            .setContentText("Tap to return to your session.")
            .setContentIntent(contentIntent)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .addAction(
                android.R.drawable.ic_media_pause,
                "Stop & save",
                stopAction,
            )
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val channel = NotificationChannel(
            NOTIFICATION_CHANNEL_ID,
            "Floating timer",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Shows an active DUTY timer and stop control."
        }
        getSystemService(NotificationManager::class.java)
            .createNotificationChannel(channel)
    }

    private fun controlButton(label: String, onClick: () -> Unit): Button {
        return Button(this).apply {
            text = label
            isAllCaps = true
            textSize = 12f
            setTextColor(Color.WHITE)
            background = roundedBackground(BROWN, dp(14).toFloat())
            setOnClickListener { onClick() }
        }
    }

    private fun roundedBackground(color: Int, radius: Float): GradientDrawable {
        return GradientDrawable().apply {
            setColor(color)
            cornerRadius = radius
        }
    }

    private fun dp(value: Int): Int {
        return (value * resources.displayMetrics.density).toInt()
    }

    private fun saveTimerState() {
        timerPreferences().edit()
            .putInt(PREF_PROFILE_ID, profileId ?: -1)
            .putLong(PREF_START_TIME_MILLIS, startTimeMillis)
            .apply()
    }

    private fun restoreTimerState() {
        val preferences = timerPreferences()
        profileId = preferences.getInt(PREF_PROFILE_ID, -1).takeIf { it > 0 }
        startTimeMillis = preferences.getLong(
            PREF_START_TIME_MILLIS,
            System.currentTimeMillis(),
        )
    }

    private fun clearTimerState() {
        timerPreferences().edit().clear().apply()
    }

    private fun timerPreferences(): SharedPreferences {
        return getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
    }

    private fun removeOverlay() {
        handler.removeCallbacks(tick)
        val view = overlayView ?: return
        try {
            windowManager?.removeViewImmediate(view)
        } catch (error: IllegalArgumentException) {
            Log.w(TAG, "Floating timer overlay was already removed.", error)
        } finally {
            overlayView = null
            timerText = null
            controlRow = null
            layoutParams = null
        }
    }

    companion object {
        const val ACTION_SESSION_STOPPED =
            "com.dutytoilet.duty.FLOATING_TIMER_SESSION_STOPPED"
        const val EXTRA_PROFILE_ID = "profileId"
        const val EXTRA_START_TIME_MILLIS = "startTimeMillis"

        private const val TAG = "DutyFloatingTimer"
        const val ACTION_START = "com.dutytoilet.duty.FLOATING_TIMER_START"
        private const val ACTION_STOP_AND_SAVE =
            "com.dutytoilet.duty.FLOATING_TIMER_STOP_AND_SAVE"
        private const val DATABASE_NAME = "duty.db"
        private const val TABLE_ACTIVE_SESSIONS = "active_sessions"
        private const val TABLE_SESSIONS = "sessions"
        private const val NOTIFICATION_ID = 2401
        private const val NOTIFICATION_CHANNEL_ID = "duty_floating_timer"
        private const val REQUEST_OPEN_APP = 2402
        private const val REQUEST_STOP_TIMER = 2403
        private const val PREFERENCES_NAME = "duty_floating_timer"
        private const val PREF_PROFILE_ID = "profile_id"
        private const val PREF_START_TIME_MILLIS = "start_time_millis"
        private const val TICK_INTERVAL_MILLIS = 1000L
        private const val YELLOW = 0xFFF6C94D.toInt()
        private const val BROWN = 0xFF8B5938.toInt()
    }
}
