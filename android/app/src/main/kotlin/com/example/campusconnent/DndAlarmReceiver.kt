package com.example.campusconnent

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.CallLog
import androidx.core.app.NotificationCompat

class DndAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val notificationManager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

        if (!notificationManager.isNotificationPolicyAccessGranted) {
            return
        }

        val enable = intent.action == "com.example.campusconnent.ACTION_ENABLE_DND" ||
            intent.getBooleanExtra("enable", false)

        if (enable) {
            notificationManager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)
        } else {
            notificationManager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALL)

            // When class ends and DND is restored, check for missed calls during class!
            checkAndNotifyMissedCalls(context, intent, notificationManager)
        }
    }

    private fun checkAndNotifyMissedCalls(
        context: Context,
        intent: Intent,
        notificationManager: NotificationManager
    ) {
        if (context.checkSelfPermission(android.Manifest.permission.READ_CALL_LOG) !=
            PackageManager.PERMISSION_GRANTED) {
            return
        }

        val startMillis = intent.getLongExtra("startMillis", 0L)
        val endMillis = intent.getLongExtra("endMillis", System.currentTimeMillis())
        val title = intent.getStringExtra("title") ?: "Class"

        if (startMillis == 0L) {
            return
        }

        try {
            val missedCalls = mutableListOf<String>()
            val projection = arrayOf(CallLog.Calls.CACHED_NAME, CallLog.Calls.NUMBER)
            val selection = "${CallLog.Calls.TYPE} = ? AND ${CallLog.Calls.DATE} >= ? AND ${CallLog.Calls.DATE} <= ?"
            val selectionArgs = arrayOf(
                CallLog.Calls.MISSED_TYPE.toString(),
                startMillis.toString(),
                endMillis.toString()
            )

            context.contentResolver.query(
                CallLog.Calls.CONTENT_URI,
                projection,
                selection,
                selectionArgs,
                "${CallLog.Calls.DATE} DESC"
            )?.use { cursor ->
                val nameIdx = cursor.getColumnIndex(CallLog.Calls.CACHED_NAME)
                val numberIdx = cursor.getColumnIndex(CallLog.Calls.NUMBER)
                while (cursor.moveToNext()) {
                    val name = if (nameIdx != -1) cursor.getString(nameIdx) else null
                    val number = if (numberIdx != -1) cursor.getString(numberIdx) else "Unknown"
                    missedCalls.add(name ?: number)
                }
            }

            if (missedCalls.isNotEmpty()) {
                val channelId = "classo_missed_calls_channel"
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    val channel = NotificationChannel(
                        channelId,
                        "Missed Calls During Class",
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        description = "Notifies when calls were silenced while class was in session"
                        enableVibration(true)
                    }
                    notificationManager.createNotificationChannel(channel)
                }

                val count = missedCalls.size
                val callList = missedCalls.take(3).joinToString(", ")
                val extraText = if (count > 3) " and ${count - 3} more" else ""

                val launchIntent = Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                }
                val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                } else {
                    PendingIntent.FLAG_UPDATE_CURRENT
                }
                val pendingIntent = PendingIntent.getActivity(context, 2001, launchIntent, flags)

                val notification = NotificationCompat.Builder(context, channelId)
                    .setSmallIcon(R.mipmap.ic_launcher)
                    .setContentTitle("DND Ended · $count Silenced Call${if (count > 1) "s" else ""}")
                    .setContentText("During $title: $callList$extraText")
                    .setPriority(NotificationCompat.PRIORITY_HIGH)
                    .setAutoCancel(true)
                    .setContentIntent(pendingIntent)
                    .build()

                notificationManager.notify(2001, notification)
            }
        } catch (_: Exception) {}
    }
}
