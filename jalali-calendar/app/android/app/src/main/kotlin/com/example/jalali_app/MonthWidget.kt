package com.example.jalali_app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.widget.RemoteViews

class MonthWidget : DateWidget()

fun renderMonth(c: Context, m: AppWidgetManager, id: Int, today: Int, kind: Class<out DateWidget>) {
    val j = jalaliOf(today)
    val first = today - j.day + 1
    val length = (29..31).last { jalaliOf(first + it - 1).month == j.month }
    val marked = events(c).map { it.first }.toSet()
    val light = prefs(c).getBoolean("light$id", false)
    val ink = if (light) 0xFF12343F.toInt() else 0xFFF4FBFF.toInt()
    fun cell(text: String, color: Int = ink) = RemoteViews(c.packageName, R.layout.widget_cell).apply {
        setTextViewText(R.id.cell, text)
        setTextColor(R.id.cell, color)
    }
    val v = RemoteViews(c.packageName, R.layout.widget_month)
    v.setInt(R.id.root, "setBackgroundResource", if (light) R.drawable.glass_light else R.drawable.glass_dark)
    v.setTextViewText(R.id.title, MONTHS[j.month - 1] + " " + num(c, id, j.year))
    v.setTextColor(R.id.title, ink)
    v.removeAllViews(R.id.grid)
    val blanks = jalaliOf(first).weekday
    val all = WEEKDAYS.map { cell(it.take(1)) } + List(blanks) { cell("") } + (1..length).map { d ->
        val date = first + d - 1
        val text = num(c, id, d) + if (date in marked) "•" else ""
        cell(if (d == j.day) "[$text]" else text,
            if (jalaliOf(date).weekday == 6) 0xFFE5737B.toInt() else ink)
    }
    // The week widget keeps the header and today's row; compact drops the header.
    val start = 7 + (blanks + j.day - 1) / 7 * 7
    val cells = when (kind) {
        WeekWidget::class.java -> all.take(7) + all.subList(start, minOf(start + 7, all.size))
        CompactWidget::class.java -> all.drop(7)
        else -> all
    }
    cells.chunked(7).forEach { week ->
        val row = RemoteViews(c.packageName, R.layout.widget_row)
        week.forEach { row.addView(R.id.row, it) }
        repeat(7 - week.size) { row.addView(R.id.row, cell("")) }
        v.addView(R.id.grid, row)
    }
        v.setOnClickPendingIntent(R.id.root, openApp(c))
    m.updateAppWidget(id, v)
}
