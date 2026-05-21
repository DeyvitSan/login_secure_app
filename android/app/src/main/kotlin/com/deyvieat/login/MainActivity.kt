package com.deyvieat.login

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Impide capturas de pantalla y grabación de pantalla
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}