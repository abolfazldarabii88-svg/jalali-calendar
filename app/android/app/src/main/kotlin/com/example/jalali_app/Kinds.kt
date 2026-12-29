package com.example.jalali_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.*

class DualWidget : DateWidget()
class ClockWidget : DateWidget()
class AgendaWidget : DateWidget()
class CountdownWidget : DateWidget()
class WeekWidget : DateWidget()
class CompactWidget : DateWidget()

val KINDS: List<Class<out DateWidget>> = listOf(DateWidget::class.java, MonthWidget::class.java,
    DualWidget::class.java, ClockWidget::class.java, AgendaWidget::class.java,
    CountdownWidget::class.java, WeekWidget::class.java, CompactWidget::class.java)

fun kindOf(m: AppWidgetManager, id: Int): Class<out DateWidget> =
    KINDS.firstOrNull { it.name == m.getAppWidgetInfo(id)?.provider?.className } ?: DateWidget::class.java

fun num(c: Context, id: Int, n: Int) = if (prefs(c).getBoolean("latin$id", false)) n.toString() else fa(n)

fun openApp(c: Context): PendingIntent = PendingIntent.getActivity(c, 0, Intent(c, MainActivity::class.java),
    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

fun gregorian(day: Int): String = SimpleDateFormat("d MMMM yyyy", Locale.US)
    .apply { timeZone = TimeZone.getTimeZone("UTC") }.format(Date(day * 86400000L))

fun renderKind(c: Context, m: AppWidgetManager, id: Int, today: Int, kind: Class<out DateWidget>) {
    if (kind == MonthWidget::class.java || kind == WeekWidget::class.java || kind == CompactWidget::class.java) {
        renderMonth(c, m, id, today, kind)
        return
    }
    val j = jalaliOf(today)
    val date = WEEKDAYS[j.weekday] + " " + dayText(c, id, today)
    val clock = kind == ClockWidget::class.java
    val v = RemoteViews(c.packageName, if (clock) R.layout.widget_clock else R.layout.widget_text)
    val ink = style(c, id, v)
    if (clock) {
        size(c, id, v, R.id.big, 40f)
        size(c, id, v, R.id.sub, 14f)
    } else {
        size(c, id, v, R.id.title, 14f)
        size(c, id, v, R.id.big, 34f)
        size(c, id, v, R.id.sub, 12f)
    }
    fun put(view: Int, text: String?) {
        if (text != null) v.setTextViewText(view, text)
        v.setTextColor(view, ink)
    }
    val next = events(c).filter { it.first >= today }
    when (kind) {
        ClockWidget::class.java -> { put(R.id.big, null); put(R.id.sub, date) }
        DualWidget::class.java -> {
            put(R.id.title, date)
            put(R.id.big, num(c, id, if (calOf(c, id) == 1) gDay(today) else j.day))
            put(R.id.sub, if (calOf(c, id) == 1) num(c, id, j.day) + " " + MONTHS[j.month - 1] else gregorian(today))
        }
        AgendaWidget::class.java -> {
            put(R.id.title, date)
            put(R.id.big, if (next.isEmpty()) "رویدادی در پیش نیست" else "")
            put(R.id.sub, next.take(4).joinToString("\n") {
                dayText(c, id, it.first) + " — " + it.second
            })
        }
        else -> {
            // This widget's own target; falls back to the app's pinned event, then the nearest.
            val own = prefs(c).getString("target$id", null)
            val e = next.firstOrNull { it.key == own } ?: next.firstOrNull { it.pin } ?: next.firstOrNull()
            put(R.id.title, e?.second ?: "رویدادی در پیش نیست")
            put(R.id.big, e?.let { num(c, id, it.first - today) } ?: "")
            put(R.id.sub, if (e == null) "" else "روز مانده")
        }
    }
    v.setOnClickPendingIntent(R.id.root, openApp(c))
    m.updateAppWidget(id, v)
}
