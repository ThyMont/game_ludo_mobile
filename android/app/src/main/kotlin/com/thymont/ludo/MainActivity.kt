package com.thymont.ludo

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    private var restored = false

    override fun onCreate(savedInstanceState: Bundle?) {
        restored = savedInstanceState != null
        super.onCreate(savedInstanceState)
    }

    // Reaberto pelos apps recentes, o Android repete o link que abriu o app
    // da outra vez, e esse convite já foi usado. Vale também quando ele tinha
    // encerrado o app em segundo plano e agora restaura a tela. Um convite
    // novo tocado nessa hora chega por onNewIntent.
    override fun getInitialRoute(): String? {
        val fromHistory =
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        return if (restored || fromHistory) "/" else super.getInitialRoute()
    }
}
