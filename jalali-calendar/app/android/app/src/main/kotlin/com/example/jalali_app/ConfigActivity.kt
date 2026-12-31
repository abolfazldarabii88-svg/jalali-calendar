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
        val light = CheckBox(this).apply { text = "ظاهر روشن"; isChecked = prefs(context).getBoolean("light$id", false) }
        if (kindOf(AppWidgetManager.getInstance(this), id) != DateWidget::class.java) year.visibility = View.GONE
        val latin = CheckBox(this).apply { text = "ارقام لاتین"; isChecked = prefs(context).getBoolean("latin$id", false) }
        val save = Button(this).apply {
            text = "ذخیره"
            setOnClickListener {
                prefs(context).edit().putBoolean("year$id", year.isChecked)
                    .putBoolean("light$id", light.isChecked).putBoolean("latin$id", latin.isChecked).apply()
                DateWidget.render(context, AppWidgetManager.getInstance(context), id)
                setResult(RESULT_OK, result)
                finish()
            }
        }
        setContentView(LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setPadding(48, 48, 48, 48)
            listOf(year, light, latin, save).forEach { addView(it) }
        })
    }
}
