# Spike 驗證報告 — 2026-12-03

對應 `docs/product-plan.md` §13.7 的六項驗證。目的：在進入 Phase 0 前，確認 Flutter 在實際裝置上能完成所有高風險整合。

## 環境

| 項目 | 版本 |
|---|---|
| Flutter / Dart | 3.50.1 stable / 3.14.0，`M:\dev\tools\flutter` |
| 測試機 | Redmi K60 Ultra（23078PND5G），Android 16（API 36） |
| 桌機 | Windows 11 25H2，VS2022 17.14（NativeDesktop 工作負載 + ATL） |
| Android SDK | platform 37、build-tools 36、NDK 28.2.13676358、JDK 21 |
| 使用套件 | drift 2.35.4、health 14.0.0、flutter_local_notifications 23.0.4、google_mlkit_text_recognition 1.0.3、image_picker 1.2.4 |

## 結果

| # | 項目 | 結果 | 證據 |
|---|---|---|---|
| 1 | release APK 可安裝並啟動 | ✅ | `adb install` 成功，`topResumedActivity=com.vitalkin.app/.MainActivity`，logcat 無 crash |
| 2 | 讀取 Health Connect 步數 | ⚠️ 機制可用、**無資料** | 授權 `true`，但昨日與近 7 天皆 0 步、0 筆紀錄 |
| 3 | App 關閉後 07:00 通知 | ✅ | `am kill` 後程序被喚醒，`dumpsys notification` 出現 `id=1` |
| 4 | SQLite 重啟後資料保留 | ✅ | 每次啟動寫一筆，跨十餘次重啟累計 `count=11` |
| 5 | 拍照 OCR 出三數字 | ⚠️ 可用但需修正 | ML Kit 讀出 `121` 與 `B9`（實為 89），已加混淆字元容忍 |
| 6 | Windows 版可執行 | ✅ | `flutter build windows --debug` 成功，視窗可啟動 |

## 關鍵發現（皆為可重現的實機行為）

### 1. Health Connect 沒有手環資料（影響 F-03，最高風險）

- 手環實際搭配的是 **Zepp Life 6.17.0**（套件 `com.xiaomi.hm.health`），不是小米運動健康。
- 該版本 manifest **沒有宣告任何 `android.permission.health.WRITE_*`**，因此不會把步數/心率/睡眠寫入 Health Connect；`com.mi.healthglobal` 同樣沒有。
- 實測我們取得 `READ_STEPS` 授權後，昨日與近 7 天資料皆為 0 筆。
- 結論：F-03 走 Health Connect 這條路，在這支手機上拿不到資料。需重新選擇來源（見 S1）。

### 2. `flutter_local_notifications` 23 的 receiver 必須由 App 宣告

- plugin 自 v23 起把 `ScheduledNotificationReceiver`、`ScheduledNotificationBootReceiver`、`ActionBroadcastReceiver` 從自己的 manifest 移除，改由 App 加入。
- 沒加時的症狀極具誤導性：鬧鐘會觸發、程序會被喚醒、`dumpsys alarm` 看得到 wakeup，但**沒有任何通知、也沒有任何錯誤日誌**。
- 已修正於 `android/app/src/main/AndroidManifest.xml`。

### 3. Health Connect 權限要求 `FlutterFragmentActivity`

- `MainActivity` 繼承 `FlutterActivity` 時，plugin 記錄 `Host Activity ... does not extend androidx.activity.ComponentActivity, so Health Connect permissions cannot be requested`，請求直接回 `false`。
- 已改為 `FlutterFragmentActivity`。

### 4. Health Connect 授權對話框一次只能處理一個請求

- plugin 原始碼：對話框開啟期間再發請求會直接回 `false`。
- 因此不可在 App 啟動時自動請求，再讓使用者手動點按鈕（先前撞到此問題）。

### 5. OCR 數字誤認是常態，不是例外

- 實測血壓計螢幕 `121 / 89`，ML Kit 回傳 `121 / B9`，另有 `FPM`、`JINDUI HAO`、`mmHg` 等雜訊。
- 已加入「僅在含數字的詞內」的混淆字元修正（B→8、O→0、S→5 等），並保留原文顯示供人工確認。
- 驗證：`test/spike/bp_numbers_test.dart` 8 個案例全數通過。

### 6. 建置條件（已寫入專案設定）

| 項目 | 值 | 原因 |
|---|---|---|
| `compileSdk` | 37 | health 14 與 flutter_local_notifications 23 要求 |
| `minSdk` | 29 | health 最低 26；規格 §9 為 Android 10+ |
| core library desugaring | 啟用 | flutter_local_notifications 要求 |
| VS 元件 | NativeDesktop 工作負載 + C++ ATL | Windows 版建置與 `flutter_local_notifications_windows` |

## 待決

| 編號 | 事項 | 狀態 |
|---|---|---|
| S1 | 手環資料來源（F-03） | ✅ 已決：Health Connect 不可行，F-03 降為 P2，改列 Zepp 雲端 / Gadgetbridge 為候選 |
| S2 | Spike 程式碼去留 | ✅ 已決：`lib/spike/` 與驗證用依賴已移除，保留 Drift 基礎依賴 |
| S3 | OCR 是否維持 P1 | 待決：另需在 UI 明確設計人工確認步驟 |

## 重現方式

```powershell
. M:\dev\tools\env.ps1
cd M:\dev\projects\vital-kin
flutter build apk --debug
adb install -r build\app\outputs\flutter-apk\app-debug.apk
adb logcat -s flutter:I    # 觀察 SPIKE 訊息
```
