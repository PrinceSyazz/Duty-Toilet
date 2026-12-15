package com.dutytoilet.duty

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var floatingTimerEvents: EventChannel.EventSink? = null
    private var receiverRegistered = false

    private val sessionStoppedReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            val profileId = intent?.getIntExtra(
                FloatingTimerService.EXTRA_PROFILE_ID,
                -1,
            ) ?: -1
            if (profileId > 0) {
                floatingTimerEvents?.success(mapOf("profileId" to profileId))
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasOverlayPermission" -> result.success(
                    Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                        Settings.canDrawOverlays(this),
                )
                "requestOverlayPermission" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                        Settings.canDrawOverlays(this)
                    ) {
                        result.success(null)
                    } else {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName"),
                        )
                        startActivity(intent)
                        result.success(null)
                    }
                }
                "startFloatingTimer" -> {
                    val profileId = call.argument<Int>("profileId")
                    val startTimeMillis = call.argument<Long>("startTimeMillis")
                    if (profileId == null || startTimeMillis == null) {
                        result.error(
                            "INVALID_TIMER",
                            "A profile ID and timer start timestamp are required.",
                            null,
                        )
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                        !Settings.canDrawOverlays(this)
                    ) {
                        result.error(
                            "OVERLAY_PERMISSION_DENIED",
                            "Allow DUTY to display over other apps first.",
                            null,
                        )
                    } else {
                        val intent = Intent(this, FloatingTimerService::class.java)
                            .setAction(FloatingTimerService.ACTION_START)
                            .putExtra(FloatingTimerService.EXTRA_PROFILE_ID, profileId)
                            .putExtra(
                                FloatingTimerService.EXTRA_START_TIME_MILLIS,
                                startTimeMillis,
                            )
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(null)
                    }
                }
                "stopFloatingTimer" -> {
                    stopService(Intent(this, FloatingTimerService::class.java))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EVENT_CHANNEL_NAME,
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                floatingTimerEvents = events
            }

            override fun onCancel(arguments: Any?) {
                floatingTimerEvents = null
            }
        })
    }

    override fun onResume() {
        super.onResume()
        if (receiverRegistered) {
            return
        }
        val filter = IntentFilter(FloatingTimerService.ACTION_SESSION_STOPPED)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(sessionStoppedReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(sessionStoppedReceiver, filter)
        }
        receiverRegistered = true
    }

    override fun onPause() {
        if (receiverRegistered) {
            unregisterReceiver(sessionStoppedReceiver)
            receiverRegistered = false
        }
        super.onPause()
    }

    companion object {
        private const val CHANNEL_NAME = "duty/floating_timer"
        private const val EVENT_CHANNEL_NAME = "duty/floating_timer_events"
    }
}
