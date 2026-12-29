package com.example.jalali_app

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.*

class ConfigActivity : Activity() {
    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        val none = AppWidgetManager.INVALID_APPWIDGET_ID
        val id = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, none)
        val result = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
        setResult(RESULT_CANCELED, result)
        if (id == none) return finish()
        val year = CheckBox(this).apply { text = "نمایش سال"; isChecked = prefs(context).getBoolean("year$id", false) }
        fun spinner(items: List<String>, at: Int) = Spinner(this).apply {
            adapter = ArrayAdapter(context, android.R.layout.simple_spinner_dropdown_item, items)
            setSelection(at.coerceAtLeast(0))
        }
        val cal = spinner(listOf("شمسی", "میلادی", "شمسی و میلادی"), calOf(this, id))
        val skin = spinner(SKIN_NAMES, skinOf(this, id))
        val clear = CheckBox(this).apply { text = "پس‌زمینهٔ نیمه‌شفاف"; isChecked = prefs(context).getBoolean("clear$id", false) }
        val sizes = listOf(.85f, 1f, 1.2f)
        val size = spinner(listOf("متن کوچک", "متن معمولی", "متن بزرگ"), sizes.indexOf(prefs(this).getFloat("size$id", 1f)))
        val now = (System.currentTimeMillis() + java.util.TimeZone.getDefault().getOffset(System.currentTimeMillis())) / 86400000L
        val upcoming = events(this).filter { it.first >= now }
        val keys = upcoming.map { it.key }
        val target = spinner(listOf("هدف خودکار") + upcoming.map { it.second },
            keys.indexOf(prefs(this).getString("target$id", null)) + 1)
        if (kindOf(AppWidgetManager.getInstance(this), id) != CountdownWidget::class.java) target.visibility = View.GONE
        if (kindOf(AppWidgetManager.getInstance(this), id) != DateWidget::class.java) year.visibility = View.GONE
        val latin = CheckBox(this).apply { text = "ارقام لاتین"; isChecked = prefs(context).getBoolean("latin$id", false) }
        val save = Button(this).apply {
            text = "ذخیره"
            setOnClickListener {
                prefs(context).edit().putBoolean("year$id", year.isChecked)
                    .putInt("cal$id", cal.selectedItemPosition).putInt("skin$id", skin.selectedItemPosition)
                    .putBoolean("clear$id", clear.isChecked)
                    .putFloat("size$id", sizes[size.selectedItemPosition])
                    .putString("target$id", keys.getOrNull(target.selectedItemPosition - 1)).putBoolean("latin$id", latin.isChecked).apply()
                DateWidget.render(context, AppWidgetManager.getInstance(context), id)
                setResult(RESULT_OK, result)
                finish()
            }
        }
        setContentView(LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setPadding(48, 48, 48, 48)
            listOf(cal, skin, clear, size, target, year, latin, save).forEach { addView(it) }
        })
    }
}
