package com.example.jalali_app

import android.app.*
import android.content.*
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.*

fun rawEvents(c: Context): List<JSONObject> = try {
    val a = JSONArray(c.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE).getString("flutter.events", "[]"))
    (0 until a.length()).map { a.getJSONObject(it) }
} catch (e: org.json.JSONException) {
    emptyList()
}

private fun utc(day: Int) = GregorianCalendar(TimeZone.getTimeZone("UTC")).apply { timeInMillis = day * 86400000L }
fun gDay(day: Int) = utc(day).get(Calendar.DAY_OF_MONTH)
fun gMonth(day: Int) = utc(day).get(Calendar.MONTH)
fun gYear(day: Int) = utc(day).get(Calendar.YEAR)
fun gLength(day: Int) = utc(day).getActualMaximum(Calendar.DAY_OF_MONTH)
val G_MONTHS = java.text.DateFormatSymbols(Locale.US).months

private fun startsOn(e: JSONObject, day: Int): Boolean {
    val start = e.getInt("d")
    val r = e.optInt("r")
    if (day < start) return false
    if (r == 0) return day == start
    if (r == 1) return true
    if (r == 2) return (day - start) % 7 == 0
    if (e.optString("cal") == "g") {
        return (r == 3 || gMonth(start) == gMonth(day)) && gDay(day) == minOf(gDay(start), gLength(day))
    }
    val a = jalaliOf(start)
    val b = jalaliOf(day)
    val length = b.day + (1..31).takeWhile { jalaliOf(day + it).month == b.month }.size
    return (r == 3 || a.month == b.month) && b.day == minOf(a.day, length)
}

fun occurs(e: JSONObject, day: Int) = (0..(e.optInt("e", e.getInt("d")) - e.getInt("d"))).any { startsOn(e, day - it) }

/** first = next day it occurs, second = title. */
data class Ev(val first: Int, val second: String, val key: String, val pin: Boolean)

fun events(c: Context): List<Ev> {
    val now = System.currentTimeMillis()
    val today = Math.floorDiv(now + TimeZone.getDefault().getOffset(now), 86400000L).toInt()
    return rawEvents(c).mapNotNull { e ->
        val next = (today..today + 400).firstOrNull { occurs(e, it) } ?: e.getInt("d").takeIf { it >= today }
        next?.let { Ev(it, e.getString("t"), "${e.getInt("d")}|${e.getString("t")}", e.optBoolean("p")) }
    }.sortedBy { it.first }
}

/** 0 Jalali, 1 Gregorian, 2 both; stored per widget instance. */
fun calOf(c: Context, id: Int) = prefs(c).getInt("cal$id", 0)

fun dayText(c: Context, id: Int, day: Int): String {
    val j = jalaliOf(day)
    val jalali = num(c, id, j.day) + " " + MONTHS[j.month - 1]
    val greg = "${gDay(day)} ${G_MONTHS[gMonth(day)]}"
    return when (calOf(c, id)) { 1 -> greg; 2 -> "$jalali | $greg"; else -> jalali }
}

class Reminders : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        val at = i.getLongExtra("at", 0L)
        if (at > 0) {
            val manager = c.getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= 26) manager.createNotificationChannel(
                NotificationChannel("events", "یادآور رویداد", NotificationManager.IMPORTANCE_HIGH))
            due(c, at - 1).filter { it.first == at }.forEach { (_, title) ->
                @Suppress("DEPRECATION")
                val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, "events") else Notification.Builder(c)
                manager.notify(title.hashCode(), b.setSmallIcon(R.mipmap.ic_launcher).setContentTitle(title)
                    .setContentText("یادآور رویداد").setContentIntent(openApp(c)).setAutoCancel(true).build())
            }
            prefs(c).edit().putLong("fired", at).apply()
        }
        schedule(c)
    }

    companion object {
        /** Reminder times after the given moment, with titles. All-day events count from 09:00. */
        private fun due(c: Context, after: Long): List<Pair<Long, String>> {
            val today = (after / 86400000L).toInt()
            return rawEvents(c).flatMap { e ->
                val m = e.optJSONArray("m") ?: return@flatMap emptyList<Pair<Long, String>>()
                (0 until m.length()).mapNotNull { n ->
                    (today - 1..today + 400).asSequence().filter { startsOn(e, it) }.map { day ->
                        val minutes = e.optInt("s", 540)
                        GregorianCalendar().apply {
                            clear()
                            set(gYear(day), gMonth(day), gDay(day), minutes / 60, minutes % 60)
                        }.timeInMillis - m.getInt(n) * 60000L
                    }.firstOrNull { it > after }?.let { it to e.getString("t") }
                }
            }
        }

        fun schedule(c: Context) {
            val alarm = c.getSystemService(AlarmManager::class.java)
            val after = maxOf(prefs(c).getLong("fired", 0L), System.currentTimeMillis() - 3600000L)
            val at = due(c, after).minOfOrNull { it.first }
            val intent = Intent(c, Reminders::class.java).putExtra("at", at ?: 0L)
            val pending = PendingIntent.getBroadcast(c, 1, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            alarm.cancel(pending)
            // Inexact on purpose: needs no exact-alarm permission.
            if (at != null) alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
        }
    }
}
