package com.pindaiku.app

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity

/**
 * Menggunakan FlutterFragmentActivity agar plugin `local_auth`
 * (PIN/Sidik jari/Face Unlock) berjalan dengan benar di Android.
 */
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Opsional keamanan ekstra: cegah screenshot/preview recent apps
        // Aktifkan FLAG_SECURE saat kunci aplikasi diaktifkan.
        // window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
