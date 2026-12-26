package com.thymont.ludo

import android.app.Application
import android.content.pm.PackageManager
import com.google.android.gms.games.PlayGamesSdk

/**
 * Inicia o Google Play Games ao abrir o app, como o Google pede.
 *
 * O número do projeto só existe no sabor prod (src/prod/AndroidManifest.xml).
 * Sem ele, ou enquanto for 0, o SDK não é iniciado e nada vai para o Google.
 */
class LudoApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        val id = packageManager
            .getApplicationInfo(packageName, PackageManager.GET_META_DATA)
            .metaData?.getString("com.google.android.gms.games.APP_ID")
        if (id != null && id != "0") PlayGamesSdk.initialize(this)
    }
}
