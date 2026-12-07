package com.pvjio.mamadera

import android.content.Context
import android.net.wifi.WifiManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// The one platform channel Mamadera's LAN sync (B3) needs.
///
/// Android stops delivering multicast and broadcast to an idle app, which would
/// make discovery fail on exactly the phone lying screen-down on the table. The
/// fix is the platform's own reference-counted `WIFI_MULTICAST_LOCK`; taking it
/// is a Java call Dart cannot make, and a plugin for four lines is a dependency,
/// an audit and an F-Droid anti-feature flag we do not need.
///
/// The lock is taken when a discovery window opens and released when it closes —
/// never across a pairing or a transfer, because holding it is a battery cost.
/// Reference counting is the OS's job; our calls are balanced by the discovery
/// layer's `finally`, and a release from a window that never acquired is a no-op.
class MainActivity : FlutterActivity() {
    private var multicastLock: WifiManager.MulticastLock? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "mamadera/sync_multicast",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "acquire" -> {
                    val lock = multicastLock ?: wifiLock().also { multicastLock = it }
                    if (lock != null && !lock.isHeld) lock.acquire()
                    result.success(null)
                }

                "release" -> {
                    val lock = multicastLock
                    if (lock != null && lock.isHeld) lock.release()
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun wifiLock(): WifiManager.MulticastLock? {
        val wifi = applicationContext.getSystemService(Context.WIFI_SERVICE)
            as? WifiManager ?: return null
        return wifi.createMulticastLock("mamadera-sync-discovery")
    }
}
