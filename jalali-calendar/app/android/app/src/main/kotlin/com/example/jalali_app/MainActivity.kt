package com.example.jalali_app

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(state: android.os.Bundle?) {
        super.onCreate(state)
        if (android.os.Build.VERSION.SDK_INT >= 33) requestPermissions(arrayOf("android.permission.POST_NOTIFICATIONS"), 1)
    }

    // Refresh widgets so new events and date changes show up.
    override fun onPause() {
        super.onPause()
        DateWidget.updateAll(this)
        Reminders.schedule(this)
    }
}
