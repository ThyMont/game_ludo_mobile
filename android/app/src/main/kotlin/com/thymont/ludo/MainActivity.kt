package com.thymont.ludo

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    // Reaberto pela lista de apps recentes, o Android repete o link que abriu
    // o app da outra vez: esse convite já foi usado.
    override fun getInitialRoute(): String? {
        val fromHistory =
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        return if (fromHistory) "/" else super.getInitialRoute()
    }
}
