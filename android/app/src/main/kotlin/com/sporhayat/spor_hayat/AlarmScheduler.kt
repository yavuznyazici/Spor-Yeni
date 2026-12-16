package com.sporhayat.spor_hayat

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Bundle

object AlarmScheduler {
    const val ID_BASE = 100
    const val ID_COUNT = 100
    private const val ACTION = "com.sporhayat.spor_hayat.ALARM"

    private fun alarmIntent(context: Context): Intent =
        Intent(context, AlarmReceiver::class.java).apply { action = ACTION }

    fun schedule(context: Context, id: Int, atMs: Long, title: String, body: String, ring: Boolean) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = alarmIntent(context)
        intent.putExtras(Bundle().apply {
            putString("title", title)
            putString("body", body)
            putBoolean("ring", ring)
        })
        val pi = PendingIntent.getBroadcast(
            context, id, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val open = PendingIntent.getActivity(
            context, 0,
            Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        try {
            // Uyku (Doze) modunda bile tam zamanında çalan "çalar saat" türü alarm.
            am.setAlarmClock(AlarmManager.AlarmClockInfo(atMs, open), pi)
        } catch (e: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMs, pi)
        }
    }

    fun cancelAll(context: Context) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (id in ID_BASE until ID_BASE + ID_COUNT) {
            val pi = PendingIntent.getBroadcast(
                context, id, alarmIntent(context),
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pi != null) {
                am.cancel(pi)
                pi.cancel()
            }
        }
    }
}
