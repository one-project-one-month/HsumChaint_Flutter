package com.example.hsum_chaint

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Android only drops down a pop-up for high-importance channels.
            // The server sends to this same ID (FirebaseNotificationProvider.cs).
            val channel = NotificationChannel(
                "hsum_chaint_alerts",
                "အသိပေးချက်များ",
                NotificationManager.IMPORTANCE_HIGH,
            )
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }
}
