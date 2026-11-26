package com.example.campusconnent

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.provider.CallLog
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "classo/dnd"

    override fun onResume() {
        super.onResume()
        // Stop playing reminder alarm when user brings app to the foreground
        ClassReminderReceiver.stopAlarm()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            val audioAttributes = AudioAttributes.Builder()
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .setUsage(AudioAttributes.USAGE_ALARM)
                .build()

            val channel = android.app.NotificationChannel(
                "classo_alarm_channel_v3",
                "Class Alarms & Reminders",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Loud ringtone alerts before upcoming scheduled classes"
                enableVibration(true)
                setSound(soundUri, audioAttributes)
            }
            notificationManager.createNotificationChannel(channel)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 101)
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            when (call.method) {
                "openDndSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "isDndGranted" -> {
                    try {
                        val isGranted = notificationManager.isNotificationPolicyAccessGranted
                        result.success(isGranted)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "setDndMode" -> {
                    try {
                        val enable = call.argument<Boolean>("enable") ?: false
                        if (notificationManager.isNotificationPolicyAccessGranted) {
                            if (enable) {
                                notificationManager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)
                            } else {
                                notificationManager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALL)
                            }
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "isDndActive" -> {
                    try {
                        val filter = notificationManager.currentInterruptionFilter
                        val isActive = filter != NotificationManager.INTERRUPTION_FILTER_ALL
                        result.success(isActive)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "scheduleDndAlarms" -> {
                    try {
                        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                        val alarms = call.argument<List<Map<String, Any>>>("alarms") ?: emptyList()
                        for (item in alarms) {
                            val id = (item["id"] as? Number)?.toInt() ?: continue
                            val timeMillis = (item["timeMillis"] as? Number)?.toLong() ?: continue
                            val enable = (item["enable"] as? Boolean) ?: false

                            val intent = Intent(applicationContext, DndAlarmReceiver::class.java).apply {
                                action = if (enable) {
                                    "com.example.campusconnent.ACTION_ENABLE_DND"
                                } else {
                                    "com.example.campusconnent.ACTION_DISABLE_DND"
                                }
                                putExtra("enable", enable)
                                putExtra("title", item["title"] as? String ?: "Class")
                                putExtra("startMillis", (item["startMillis"] as? Number)?.toLong() ?: 0L)
                                putExtra("endMillis", (item["endMillis"] as? Number)?.toLong() ?: timeMillis)
                            }
                            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                            } else {
                                PendingIntent.FLAG_UPDATE_CURRENT
                            }
                            val pendingIntent = PendingIntent.getBroadcast(applicationContext, id, intent, flags)

                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                alarmManager.setExactAndAllowWhileIdle(
                                    AlarmManager.RTC_WAKEUP,
                                    timeMillis,
                                    pendingIntent
                                )
                            } else {
                                alarmManager.setExact(
                                    AlarmManager.RTC_WAKEUP,
                                    timeMillis,
                                    pendingIntent
                                )
                            }
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "scheduleClassReminders" -> {
                    try {
                        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                        val reminders = call.argument<List<Map<String, Any>>>("reminders") ?: emptyList()
                        for (item in reminders) {
                            val id = (item["id"] as? Number)?.toInt() ?: continue
                            val timeMillis = (item["timeMillis"] as? Number)?.toLong() ?: continue
                            val title = (item["title"] as? String) ?: "Upcoming Class"
                            val message = (item["message"] as? String) ?: "Starting soon"

                            val intent = Intent(applicationContext, ClassReminderReceiver::class.java).apply {
                                action = "com.example.campusconnent.ACTION_CLASS_REMINDER_$id"
                                putExtra("id", id)
                                putExtra("title", title)
                                putExtra("message", message)
                            }
                            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                            } else {
                                PendingIntent.FLAG_UPDATE_CURRENT
                            }
                            val pendingIntent = PendingIntent.getBroadcast(applicationContext, id, intent, flags)

                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                alarmManager.setExactAndAllowWhileIdle(
                                    AlarmManager.RTC_WAKEUP,
                                    timeMillis,
                                    pendingIntent
                                )
                            } else {
                                alarmManager.setExact(
                                    AlarmManager.RTC_WAKEUP,
                                    timeMillis,
                                    pendingIntent
                                )
                            }
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "isCallLogPermissionGranted" -> {
                    val granted = checkSelfPermission(android.Manifest.permission.READ_CALL_LOG) ==
                        android.content.pm.PackageManager.PERMISSION_GRANTED
                    result.success(granted)
                }
                "requestCallLogPermission" -> {
                    requestPermissions(arrayOf(android.Manifest.permission.READ_CALL_LOG), 102)
                    result.success(true)
                }
                "getMissedCalls" -> {
                    try {
                        val startMillis = (call.argument<Number>("startMillis"))?.toLong() ?: 0L
                        val endMillis = (call.argument<Number>("endMillis"))?.toLong() ?: System.currentTimeMillis()

                        if (checkSelfPermission(android.Manifest.permission.READ_CALL_LOG) !=
                            android.content.pm.PackageManager.PERMISSION_GRANTED) {
                            result.success(emptyList<Map<String, Any>>())
                        } else {
                            val missedCalls = mutableListOf<Map<String, Any>>()
                            val projection = arrayOf(
                                CallLog.Calls.CACHED_NAME,
                                CallLog.Calls.NUMBER,
                                CallLog.Calls.DATE
                            )
                            val selection = "${CallLog.Calls.TYPE} = ? AND ${CallLog.Calls.DATE} >= ? AND ${CallLog.Calls.DATE} <= ?"
                            val selectionArgs = arrayOf(
                                CallLog.Calls.MISSED_TYPE.toString(),
                                startMillis.toString(),
                                endMillis.toString()
                            )

                            contentResolver.query(
                                CallLog.Calls.CONTENT_URI,
                                projection,
                                selection,
                                selectionArgs,
                                "${CallLog.Calls.DATE} DESC"
                            )?.use { cursor ->
                                val nameIdx = cursor.getColumnIndex(CallLog.Calls.CACHED_NAME)
                                val numberIdx = cursor.getColumnIndex(CallLog.Calls.NUMBER)
                                val dateIdx = cursor.getColumnIndex(CallLog.Calls.DATE)

                                while (cursor.moveToNext()) {
                                    val name = if (nameIdx != -1) cursor.getString(nameIdx) else null
                                    val number = if (numberIdx != -1) cursor.getString(numberIdx) else "Unknown"
                                    val date = if (dateIdx != -1) cursor.getLong(dateIdx) else 0L

                                    missedCalls.add(mapOf(
                                        "name" to (name ?: number),
                                        "number" to number,
                                        "timestamp" to date
                                    ))
                                }
                            }
                            result.success(missedCalls)
                        }
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "testReminderSound" -> {
                    try {
                        val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
                            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                        val ringtone = RingtoneManager.getRingtone(applicationContext, soundUri)
                        ringtone?.play()
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
}
