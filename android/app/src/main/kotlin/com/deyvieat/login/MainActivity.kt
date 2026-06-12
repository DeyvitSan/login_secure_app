package com.deyvieat.login

import android.content.pm.PackageManager
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.example.app/fake_gps"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    //canal para detectar apps de Fake GPS
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkMockLocationApps" -> result.success(hasMockLocationApp())
                else -> result.notImplemented()
            }
        }
    }

    //revisa si hay apps instaladas con permiso de mock location
    private fun hasMockLocationApp(): Boolean {
        val pm = packageManager
        val installedApps = pm.getInstalledApplications(PackageManager.GET_META_DATA)

        for (appInfo in installedApps) {
            val hasMockPermission = pm.checkPermission(
                "android.permission.ACCESS_MOCK_LOCATION",
                appInfo.packageName
            ) == PackageManager.PERMISSION_GRANTED

            if (hasMockPermission && appInfo.packageName != packageName) {
                return true
            }
        }
        return false
    }
}