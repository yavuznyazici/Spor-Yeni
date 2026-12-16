package com.sporhayat.spor_hayat

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sporhayat/alarm")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "schedule" -> {
                            val id = (call.argument<Any>("id") as Number).toInt()
                            val atMs = (call.argument<Any>("atMs") as Number).toLong()
                            val title = call.argument<String>("title") ?: "Spor Hayat"
                            val body = call.argument<String>("body") ?: ""
                            val ring = call.argument<Boolean>("ring") ?: false
                            AlarmScheduler.schedule(this, id, atMs, title, body, ring)
                            result.success(true)
                        }
                        "cancelAll" -> {
                            AlarmScheduler.cancelAll(this)
                            result.success(true)
                        }
                        "stop" -> {
                            stopService(Intent(this, AlarmService::class.java))
                            result.success(true)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("ALARM_ERROR", e.message, null)
                }
            }
    }
}
