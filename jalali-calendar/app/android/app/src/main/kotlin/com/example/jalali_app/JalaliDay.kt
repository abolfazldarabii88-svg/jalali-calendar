package com.example.jalali_app

val MONTHS = "فروردین اردیبهشت خرداد تیر مرداد شهریور مهر آبان آذر دی بهمن اسفند".split(" ")
val WEEKDAYS = listOf("شنبه", "یکشنبه", "دوشنبه", "سه‌شنبه", "چهارشنبه", "پنجشنبه", "جمعه")

data class JalaliDay(val year: Int, val month: Int, val day: Int, val weekday: Int)

fun fa(n: Int) = n.toString().map { '۰' + (it - '0') }.joinToString("")

/** [epochDay] is the local calendar day counted from 1970-01-01. Supports 1300..1500. */
fun jalaliOf(epochDay: Int): JalaliDay {
    require(epochDay >= NOWRUZ.first() && epochDay < NOWRUZ.last())
    val i = NOWRUZ.binarySearch(epochDay).let { if (it >= 0) it else -it - 2 }
    val d = epochDay - NOWRUZ[i]
    val month = if (d < 186) d / 31 + 1 else (d - 186) / 30 + 7
    val day = if (d < 186) d % 31 + 1 else (d - 186) % 30 + 1
    return JalaliDay(1300 + i, month, day, Math.floorMod(epochDay + 5, 7))
}
