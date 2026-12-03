package com.vitalkin.app

import io.flutter.embedding.android.FlutterFragmentActivity

// Health Connect 權限請求需要 ComponentActivity，FlutterActivity 不支援（見 ADR-0001 與 F-03）。
class MainActivity : FlutterFragmentActivity()
