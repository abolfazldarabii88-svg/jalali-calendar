package com.example.jalali_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.*
import android.view.View
import android.widget.RemoteViews
import java.util.*

private const val MIDNIGHT = "com.example.jalali_app.MIDNIGHT"
private const val FLAGS = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

fun prefs(c: Context): SharedPreferences = c.getSharedPreferences("widgets", Context.MODE_PRIVATE)

open class DateWidget : AppWidgetProvider() {
    override fun onReceive(c: Context, i: Intent) {
        super.onReceive(c, i)
        if (i.action != AppWidgetManager.ACTION_APPWIDGET_UPDATE) updateAll(c)
    }

    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) {
        ids.forEach { render(c, m, it) }
        schedule(c)
    }

    override fun onDeleted(c: Context, ids: IntArray) {
        val e = prefs(c).edit()
        ids.forEach { e.remove("cal$it").remove("skin$it").remove("clear$it").remove("size$it").remove("target$it").remove("year$it").remove("light$it").remove("latin$it") }
        e.apply()
    }

    override fun onDisabled(c: Context) {
        alarms(c).cancel(midnight(c))
        updateAll(c)
    }

    companion object {
        private fun alarms(c: Context) = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        private fun midnight(c: Context) = PendingIntent.getBroadcast(
            c, 0, Intent(c, DateWidget::class.java).setAction(MIDNIGHT), FLAGS)

        fun updateAll(c: Context) {
            val m = AppWidgetManager.getInstance(c)
            val ids = KINDS
                .flatMap { m.getAppWidgetIds(ComponentName(c, it)).toList() }
            if (ids.isEmpty()) return
            ids.forEach { render(c, m, it) }
            schedule(c)
        }

        // Inexact, so no special permission; Android may run it a little late.
        private fun schedule(c: Context) {
            val next = Calendar.getInstance().apply {
                add(Calendar.DATE, 1)
                set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 1)
            }
            alarms(c).setAndAllowWhileIdle(AlarmManager.RTC, next.timeInMillis, midnight(c))
        }

        fun render(c: Context, m: AppWidgetManager, id: Int) {
            val now = GregorianCalendar()
            val utc = GregorianCalendar(TimeZone.getTimeZone("UTC")).apply {
                clear()
                set(now.get(Calendar.YEAR), now.get(Calendar.MONTH), now.get(Calendar.DATE))
            }
            val today = Math.floorDiv(utc.timeInMillis, 86400000L).toInt()
            val kind = kindOf(m, id)
            if (kind != DateWidget::class.java) {
                renderKind(c, m, id, today, kind)
                return
            }
            val j = jalaliOf(today)
            val v = RemoteViews(c.packageName, R.layout.widget_date)
            val ink = style(c, id, v)
            size(c, id, v, R.id.weekday, 13f)
            size(c, id, v, R.id.month, 15f)
            size(c, id, v, R.id.year, 11f)
            listOf(R.id.weekday, R.id.day, R.id.month, R.id.year).forEach { v.setTextColor(it, ink) }
            v.setTextViewText(R.id.weekday, WEEKDAYS[j.weekday])
            val cal = calOf(c, id)
            v.setTextViewText(R.id.day, num(c, id, if (cal == 1) gDay(today) else j.day))
            v.setTextViewText(R.id.month, when (cal) { 1 -> G_MONTHS[gMonth(today)]; 2 -> MONTHS[j.month - 1] + " | ${gDay(today)} " + G_MONTHS[gMonth(today)]; else -> MONTHS[j.month - 1] })
            v.setTextViewText(R.id.year, num(c, id, if (cal == 1) gYear(today) else j.year))
            v.setViewVisibility(R.id.year,
                if (prefs(c).getBoolean("year$id", false)) View.VISIBLE else View.GONE)
            val open = Intent(c, MainActivity::class.java)
            v.setOnClickPendingIntent(R.id.root, PendingIntent.getActivity(c, 0, open, FLAGS))
            m.updateAppWidget(id, v)
        }
    }
}
