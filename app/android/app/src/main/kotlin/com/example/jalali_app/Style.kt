package com.example.jalali_app

import android.content.Context
import android.util.TypedValue
import android.widget.RemoteViews

val SKIN_NAMES = listOf("نیمه‌شب", "مشکی", "یخی", "شیشه نرم", "هایپرگلس", "اقیانوس", "اسطوخودوس", "زمردی", "گرم", "گرافیت")
private val SOLID = intArrayOf(R.drawable.skin0s, R.drawable.skin1s, R.drawable.skin2s, R.drawable.skin3s, R.drawable.skin4s,
    R.drawable.skin5s, R.drawable.skin6s, R.drawable.skin7s, R.drawable.skin8s, R.drawable.skin9s)
private val CLEAR = intArrayOf(R.drawable.skin0t, R.drawable.skin1t, R.drawable.skin2t, R.drawable.skin3t, R.drawable.skin4t,
    R.drawable.skin5t, R.drawable.skin6t, R.drawable.skin7t, R.drawable.skin8t, R.drawable.skin9t)

fun skinOf(c: Context, id: Int) =
    prefs(c).getInt("skin$id", if (prefs(c).getBoolean("light$id", false)) 2 else 0).coerceIn(0, 9)

/** Applies this instance's background and returns its text color. */
fun style(c: Context, id: Int, v: RemoteViews): Int {
    val skin = skinOf(c, id)
    val set = if (prefs(c).getBoolean("clear$id", false)) CLEAR else SOLID
    v.setInt(R.id.root, "setBackgroundResource", set[skin])
    return if (skin in listOf(2, 3, 6, 8)) 0xFF1B2A33.toInt() else 0xFFF4FBFF.toInt()
}

fun size(c: Context, id: Int, v: RemoteViews, view: Int, sp: Float) =
    v.setTextViewTextSize(view, TypedValue.COMPLEX_UNIT_SP, sp * prefs(c).getFloat("size$id", 1f))
