package com.example.job_crunchers

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {
        super.configureFlutterEngine(flutterEngine)

        val alarms = InterviewAlarms(this)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "job_crunchers/alarms"
        ).setMethodCallHandler { call, result ->

            try {
                val id = call.argument<String>("id").orEmpty()

                when (call.method) {

                    "read" -> {
                        result.success(alarms.read(id))
                    }

                    "clear", "clearAll" -> {
                        if (call.method == "clear") {
                            require(id.isNotBlank())
                        }

                        alarms.clear(
                            if (call.method == "clearAll") "" else id
                        )

                        result.success(null)
                    }

                    "settings" -> {
                        val app = Uri.parse("package:$packageName")

                        val intent = if (
                            call.argument<String>("type") == "exact" &&
                            Build.VERSION.SDK_INT >= 31
                        ) {
                            Intent(
                                Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                                app
                            )
                        } else if (Build.VERSION.SDK_INT >= 26) {
                            Intent(
                                Settings.ACTION_APP_NOTIFICATION_SETTINGS
                            ).putExtra(
                                Settings.EXTRA_APP_PACKAGE,
                                packageName
                            )
                        } else {
                            Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                app
                            )
                        }

                        startActivity(intent)
                        result.success(null)
                    }

                    "save" -> {
                        val interview = call
                            .argument<Number>("interview")
                            ?.toLong()

                        val practice = call
                            .argument<Number>("practice")
                            ?.toLong()

                        val now = System.currentTimeMillis()

                        require(id.isNotBlank())

                        if (interview == null && practice == null) {
                            alarms.clear(id)
                            result.success(null)

                        } else if (
                            listOfNotNull(interview, practice)
                                .any { it <= now }
                        ) {
                            result.error(
                                "past",
                                "Choose a future time.",
                                null
                            )

                        } else if (!alarms.notificationsEnabled()) {
                            result.error(
                                "notifications",
                                "Allow notifications for JobCrunchers.",
                                null
                            )

                        } else if (!alarms.canSchedule()) {
                            result.error(
                                "exact",
                                "Allow alarms and reminders for JobCrunchers.",
                                null
                            )

                        } else {
                            alarms.save(
                                id,
                                interview,
                                practice,
                                call.argument<String>("label").orEmpty()
                            )

                            result.success(null)
                        }
                    }

                    else -> result.notImplemented()
                }

            } catch (e: Exception) {
                result.error(
                    "alarm",
                    e.message ?: "Could not update alarms.",
                    null
                )
            }
        }
    }
}