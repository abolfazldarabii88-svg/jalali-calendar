package com.example.jalali_app

import org.junit.Assert.assertEquals
import org.junit.Test

class JalaliDayTest {
    @Test fun matchesDartEngine() {
        javaClass.getResource("/days.txt")!!.readText().trim().lines().forEach { line ->
            val (e, y, m, d, w) = line.split(" ").map { it.toInt() }
            assertEquals(line, JalaliDay(y, m, d, w), jalaliOf(e))
        }
    }
}
