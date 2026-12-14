package com.example.job_crunchers

import android.app.*
import android.content.*
import android.net.Uri
import android.os.Build
import org.json.JSONObject

private const val CHANNEL = "interview_reminders"
private const val REMIND = "com.example.job_crunchers.REMIND"

class InterviewAlarms(private val context: Context) {
    private val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
    private val notices = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    private val saved = context.getSharedPreferences("interview_alarms", Context.MODE_PRIVATE)

    fun canSchedule() = Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms()

    fun notificationsEnabled(): Boolean {
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(CHANNEL, "Interviews and practice", NotificationManager.IMPORTANCE_HIGH)
            notices.createNotificationChannel(channel)
            if (notices.getNotificationChannel(CHANNEL)?.importance == NotificationManager.IMPORTANCE_NONE) return false
        }
        return Build.VERSION.SDK_INT < 24 || notices.areNotificationsEnabled()
    }

    // Each interview has two separate reminders.
    private fun alarmIntent(key: String, time: Long): PendingIntent {
        val intent = Intent(context, InterviewAlarmReceiver::class.java)
        intent.action = REMIND
        intent.data = Uri.parse("jobcrunchers://alarm/${Uri.encode(key)}")
        intent.putExtra("time", time)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, 0, intent, flags)
    }

    private fun schedule(key: String, time: Long) {
        alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, alarmIntent(key, time))
    }

    private fun cancel(key: String) {
        alarms.cancel(alarmIntent(key, 0))
        notices.cancel(key, 1)
    }

    fun save(id: String, interview: Long?, practice: Long?, label: String) {
        val times = mapOf("$id/interview" to interview, "$id/practice" to practice)
        val editor = saved.edit()
        try {
            for ((key, time) in times) {
                if (time == null) {
                    cancel(key)
                    editor.remove(key)
                } else {
                    schedule(key, time)
                    val data = JSONObject().put("time", time).put("label", label.take(180))
                    editor.putString(key, data.toString())
                }
            }
            editor.apply()
        } catch (error: Exception) {
            for (key in times.keys) cancel(key)
            restore()
            throw error
        }
    }

    fun read(id: String): Map<String, Long> {
        val times = mutableMapOf<String, Long>()
        for (type in listOf("interview", "practice")) {
            val data = saved.getString("$id/$type", null) ?: continue
            val time = JSONObject(data).getLong("time")
            if (time > System.currentTimeMillis()) times[type] = time
        }
        return times
    }

    fun clear(id: String) {
        val keys = if (id.isEmpty()) saved.all.keys else listOf("$id/interview", "$id/practice")
        for (key in keys) {
            cancel(key)
            saved.edit().remove(key).apply()
        }
    }

    // Put upcoming reminders back after a phone restart.
    fun restore() {
        if (!canSchedule()) return
        for ((key, value) in saved.all) {
            val time = JSONObject(value as String).getLong("time")
            if (time > System.currentTimeMillis()) schedule(key, time)
            else saved.edit().remove(key).apply()
        }
    }

    @Suppress("DEPRECATION")
    fun deliver(key: String, time: Long) {
        val data = JSONObject(saved.getString(key, null) ?: return)
        if (data.getLong("time") != time) return
        saved.edit().remove(key).apply()
        if (!notificationsEnabled()) return

        val title = if (key.endsWith("/practice")) "Time to practice" else "Interview reminder"
        val open = Intent(context, MainActivity::class.java)
        open.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val tap = PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_IMMUTABLE)
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL)
            else Notification.Builder(context).setPriority(Notification.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_ALL)

        val message = builder.setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(data.getString("label"))
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setCategory(Notification.CATEGORY_REMINDER)
            .setContentIntent(tap)
            .setAutoCancel(true)
            .build()
        notices.notify(key, 1, message)
    }
}

class InterviewAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val alarms = InterviewAlarms(context)
        try {
            if (intent.action == REMIND) {
                val key = intent.data?.lastPathSegment ?: return
                alarms.deliver(key, intent.getLongExtra("time", 0))
            } else {
                alarms.restore()
            }
        } catch (_: SecurityException) {
            // Android permissions changed.
        }
    }
}