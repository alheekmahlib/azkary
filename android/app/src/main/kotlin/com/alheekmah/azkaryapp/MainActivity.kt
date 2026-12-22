package com.alheekmah.azkaryapp

import android.annotation.SuppressLint
import android.content.Context
import android.location.Location
import android.location.LocationManager
import android.os.Build
import androidx.core.content.ContextCompat
import androidx.core.location.LocationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.alheekmah.azkaryapp/location"
        ).setMethodCallHandler { call, result ->
            if (call.method == "approximate") approximateLocation(result)
            else result.notImplemented()
        }
    }

    /// الموقع التقريبي من مزود النظام. مزود GPS يتطلب إذن الموقع الدقيق فلا يُستعمل
    /// Approximate location from the system; GPS needs the precise permission
    @SuppressLint("MissingPermission")
    private fun approximateLocation(result: MethodChannel.Result) {
        val manager = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val enabled = manager.getProviders(true)
        val provider = when {
            Build.VERSION.SDK_INT >= 31 && LocationManager.FUSED_PROVIDER in enabled ->
                LocationManager.FUSED_PROVIDER
            LocationManager.NETWORK_PROVIDER in enabled -> LocationManager.NETWORK_PROVIDER
            else -> null
        }
        fun reply(location: Location?) =
            result.success(location?.let { listOf(it.latitude, it.longitude) })
        try {
            val last = provider?.let { manager.getLastKnownLocation(it) }
            val isRecent = last != null &&
                System.currentTimeMillis() - last.time < 60 * 60 * 1000
            if (provider == null || isRecent) return reply(last)
            LocationManagerCompat.getCurrentLocation(
                manager, provider, null as android.os.CancellationSignal?,
                ContextCompat.getMainExecutor(this)
            ) { reply(it ?: last) }
        } catch (e: SecurityException) {
            result.error("denied", e.message, null)
        }
    }
}
