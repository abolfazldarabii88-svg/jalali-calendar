package com.example.jalali_app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.widget.RemoteViews

class MonthWidget : DateWidget()

fun renderMonth(c: Context, m: AppWidgetManager, id: Int, today: Int, kind: Class<out DateWidget>) {
    val j = jalaliOf(today)
    val greg = calOf(c, id) == 1
    val current = if (greg) gDay(today) else j.day
    val first = today - current + 1
    val length = if (greg) gLength(today) else (29..31).last { jalaliOf(first + it - 1).month == j.month }
    val all0 = rawEvents(c)
    val v = RemoteViews(c.packageName, R.layout.widget_month)
    val ink = style(c, id, v)
    fun cell(text: String, color: Int = ink) = RemoteViews(c.packageName, R.layout.widget_cell).apply {
        setTextViewText(R.id.cell, text)
        setTextColor(R.id.cell, color)
        size(c, id, this, R.id.cell, 12f)
    }
    v.setTextViewText(R.id.title, if (greg) G_MONTHS[gMonth(today)] + " " + gYear(today)
        else MONTHS[j.month - 1] + " " + num(c, id, j.year) + if (calOf(c, id) == 2) " | " + G_MONTHS[gMonth(today)] else "")
    v.setTextColor(R.id.title, ink)
    v.removeAllViews(R.id.grid)
    val blanks = jalaliOf(first).weekday
    val all = WEEKDAYS.map { cell(it.take(1)) } + List(blanks) { cell("") } + (1..length).map { d ->
        val date = first + d - 1
        val text = num(c, id, d) + if (all0.any { occurs(it, date) }) "•" else ""
        cell(if (d == current) "[$text]" else text,
            if (jalaliOf(date).weekday == 6) 0xFFE5737B.toInt() else ink)
    }
    // The week widget keeps the header and today's row; compact drops the header.
    val start = 7 + (blanks + current - 1) / 7 * 7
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
