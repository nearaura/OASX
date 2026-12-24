package com.oas.oasx

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        UpdatePlugin(
            applicationContext,
            this,
            flutterEngine.dartExecutor.binaryMessenger,
        ).register()
    }
}
