package ai.drivesafe.drivesafe_app

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.telecom.TelecomManager
import android.telephony.SmsManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "ai.drivesafe/emergency_bridge"
    private val permissionReqCode = 4102

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isLocationEnabled" -> {
                        result.success(isDeviceLocationOn())
                    }

                    "promptOpenLocation" -> {
                        requestSafetyPermissionsIfNeeded()
                        val alreadyOn = isDeviceLocationOn()
                        if (!alreadyOn) {
                            val intent = Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                        }
                        result.success(true)
                    }

                    "autoDirectCallAndSendLocation" -> {
                        val phone = (call.argument<String>("phone") ?: "112")
                            .replace(Regex("[^0-9+]"), "")
                        val smsBody = call.argument<String>("message") ?: ""

                        var smsDispatched = false
                        var callDispatched = false

                        // 1. Automatic Zero-Touch Live Location SMS from User's SIM to Family Contact
                        if (smsBody.isNotBlank() && hasPerm(Manifest.permission.SEND_SMS)) {
                            try {
                                val smsManager: SmsManager =
                                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                                        applicationContext.getSystemService(SmsManager::class.java)
                                    } else {
                                        @Suppress("DEPRECATION")
                                        SmsManager.getDefault()
                                    }
                                val parts = smsManager.divideMessage(smsBody)
                                smsManager.sendMultipartTextMessage(phone, null, parts, null, null)
                                smsDispatched = true
                            } catch (_: Exception) {
                            }
                        }

                        // 2. Automatic Zero-Touch Direct Outgoing SIM Call (ACTION_CALL requires zero user tap!)
                        try {
                            val uri = Uri.parse("tel:$phone")
                            val callIntent = if (hasPerm(Manifest.permission.CALL_PHONE)) {
                                Intent(Intent.ACTION_CALL, uri)
                            } else {
                                Intent(Intent.ACTION_DIAL, uri)
                            }
                            callIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(callIntent)
                            callDispatched = true
                        } catch (_: Exception) {
                        }

                        result.success(
                            mapOf(
                                "call_dispatched" to callDispatched,
                                "sms_location_dispatched" to smsDispatched,
                                "target_phone" to phone
                            )
                        )
                    }

                    "cutOngoingCall" -> {
                        var ended = false
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P &&
                            hasPerm(Manifest.permission.ANSWER_PHONE_CALLS)
                        ) {
                            try {
                                val tm = getSystemService(Context.TELECOM_SERVICE) as TelecomManager
                                @Suppress("DEPRECATION")
                                ended = tm.endCall()
                            } catch (_: Exception) {
                            }
                        }
                        result.success(ended)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun isDeviceLocationOn(): Boolean {
        return try {
            val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
            lm.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
                lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        } catch (_: Exception) {
            false
        }
    }

    private fun hasPerm(perm: String): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            checkSelfPermission(perm) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun requestSafetyPermissionsIfNeeded() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        val needed = mutableListOf<String>()
        listOf(
            Manifest.permission.ACCESS_FINE_LOCATION,
            Manifest.permission.ACCESS_COARSE_LOCATION,
            Manifest.permission.CALL_PHONE,
            Manifest.permission.ANSWER_PHONE_CALLS,
            Manifest.permission.READ_PHONE_STATE,
            Manifest.permission.SEND_SMS,
            Manifest.permission.CAMERA
        ).forEach { perm ->
            if (checkSelfPermission(perm) != PackageManager.PERMISSION_GRANTED) {
                needed.add(perm)
            }
        }
        if (needed.isNotEmpty()) {
            requestPermissions(needed.toTypedArray(), permissionReqCode)
        }
    }
}
