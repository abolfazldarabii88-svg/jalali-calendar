package com.example.jalali_app

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    // Refresh widgets so new events and date changes show up.
    override fun onPause() {
        super.onPause()
        DateWidget.updateAll(this)
    }
}
