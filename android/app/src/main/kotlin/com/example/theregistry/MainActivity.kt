package com.example.theregistry

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelId = "ongoing_sessions"
    private lateinit var bridge: MethodChannel
    private var rooms = emptyMap<String, Long>()
    private val manager get() = getSystemService(NOTIFICATION_SERVICE) as NotificationManager

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        bridge = MethodChannel(engine.dartExecutor.binaryMessenger, "skills_clinic/session_clock")
        bridge.setMethodCallHandler { call, result ->
            when (call.method) {
                "pendingRoom" -> result.success(takeRoom(intent))
                "sync" -> {
                    rooms = (call.arguments as Map<*, *>).entries.associate {
                        it.key as String to (it.value as Number).toLong()
                    }
                    updateNotifications()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun takeRoom(source: Intent?): String? {
        val room = source?.getStringExtra("room") ?: return null
        source.removeExtra("room")
        return room
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        takeRoom(intent)?.let { bridge.invokeMethod("openRoom", it) }
    }

    private fun updateNotifications() {
        val prefs = getSharedPreferences("session_clock", MODE_PRIVATE)
        val previous = prefs.getStringSet("rooms", emptySet()).orEmpty()
        for (room in previous - rooms.keys) manager.cancel(room, 1)
        prefs.edit().putStringSet("rooms", rooms.keys.toSet()).apply()
        if (rooms.isEmpty()) return
        if (Build.VERSION.SDK_INT >= 26) manager.createNotificationChannel(
            NotificationChannel(channelId, "Ongoing sessions", NotificationManager.IMPORTANCE_LOW)
        )
        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            if (!prefs.getBoolean("asked", false)) {
                prefs.edit().putBoolean("asked", true).apply()
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 81)
            }
            return
        }
        for ((room, start) in rooms) {
            val open = Intent(this, MainActivity::class.java).apply {
                action = "com.example.theregistry.OPEN_ROOM." + room
                putExtra("room", room)
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pending = PendingIntent.getActivity(this, 0, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            @Suppress("DEPRECATION")
            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, channelId) else Notification.Builder(this)
            manager.notify(room, 1, builder.setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                .setContentTitle("Session in progress").setContentText("Open session room")
                .setWhen(start).setUsesChronometer(true).setOngoing(true)
                .setOnlyAlertOnce(true).setContentIntent(pending).build())
        }
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code == 81 && results.firstOrNull() == PackageManager.PERMISSION_GRANTED) updateNotifications()
    }
}
