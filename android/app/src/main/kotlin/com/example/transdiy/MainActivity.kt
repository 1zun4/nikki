package com.deliacheminot.mona

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity: FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(BackupFolder())
        flutterEngine.plugins.add(HealthConnect())
        flutterEngine.plugins.add(PrivateWindow())
    }
}
