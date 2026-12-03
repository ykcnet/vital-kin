# HANDOFF

> 新 session 接手先看「待決」，再看「下一步」。最新狀態放最上面。

## 2026-12-03 — P1-08 趨勢圖完成＋P1 改單人模型

### [已做]

- P1-08 趨勢圖（`fl_chart` 1.3.2）
  - `domain/rules/trend_series.dart`：7/30/90 天窗、血壓逐筆點位、體重逐筆＋7 日移動平均（純函式）
  - 分析頁：血壓／體重分頁、SBP/DBP 雙線＋目標虛線、體重曲線＋移動平均
  - 橫向縮放／拖動（`FlTransformationConfig`）、點擊顯示單筆時間與數值、空狀態引導
- P1 使用者模型改為**單人**（D14）
  - 一台裝置只建立、管理自己的資料；移除成員切換器、家庭頁、新增／刪除成員
  - 「家庭」分頁改為「我的」：`/me` 個人資料摘要＋`/profile` 編輯
  - `ProfileRepository` 改為 `get()/save()`；`myProfileProvider`＋`currentProfileProvider`
  - 升級清理：schema v2，v1（含單一成員）的資料一律清除；另有 `enforceSingleProfile()` 防禦多位成員
  - 出生資料只存年份（D15）：表單可輸入民國或西元出生年，即時換算年齡；schema v3 會把舊生日轉成年份並清空完整日期
  - 文件同步：`docs/product-plan.md` F-10、S-01、Phase 0/2/3、D10、新增 D14、v1.5
- P1-09 摘要：分析頁血壓分頁新增平均／最高／最低／達標率（跟著 7/30/90 切換）；體重分頁補平均／最高／最低／筆數
- 表單頁（血壓、體重、我的資料）底部補系統手勢列安全區，避免儲存按鈕被遮住
- P1-12 設定頁：個人資料入口、長輩模式開關（改用 `TextScaler` 即時套用字級）、隱私說明、版本與免責聲明
- P1-10 提醒（最小版）：血壓每日 07:30／21:30，可自行改時間；設定頁可各自開關，點通知直達 `/bp/new`；`flutter_local_notifications`＋`timezone`，Android 權限與 receiver 已宣告，P1 僅 Android 排程；**當天已有血壓紀錄時跳過當天提醒**（儲存後、App 開啟與復原時重排）
- P1-11 備份：加密 JSON（`.vkbak`），PBKDF2-HMAC-SHA256 12 萬次＋AES-256-GCM；設定頁匯出（系統分享）與還原（密碼、覆蓋確認）；還原後同步通知排程
- F-11 長輩模式（完整）：首頁只留「今天量了嗎？」＋大按鈕；血壓輸入隱藏時間與進階欄位、自動聚焦；儲存後全螢幕打勾＋震動＋語音「已記錄」；5 秒內可復原；字級 1.5×、最小 20sp；語音前若媒體音量太低／靜音會暫調到 0.7，播完恢復原值
- F-09 PDF 報告：A4 一頁（基本資料、近 30 天摘要、血壓／體重趨勢圖、免責聲明），嵌入 Noto Sans TC 子集字型；設定頁匯出並用系統分享
- F-13 OCR：血壓輸入頁可拍照／相簿選圖，ML Kit 辨識後解析數字並填入欄位（需人工確認，不會自動儲存）；僅 Android 顯示，Windows 維持手動輸入
- F-13 體重 OCR：體重頁可拍照辨識體重計（優先抓 kg、支援全形小數），只填入欄位供確認
- 紀錄編輯：紀錄頁點血壓／體重可直接修改（沿用新增頁、保留原 id）
- 一般模式儲存血壓／體重後也提供 5 秒「復原」（原本只有長輩模式）
- Release 建置：補 ML Kit 的 R8 `-dontwarn` 規則；APK release（104.4 MB universal）與 Windows release 成功，release APK 已實機啟動（無 debug banner）
- D7 血壓標準：profile 新增 `bpStandard`（schema v7），表單可選台灣居家／診間／AHA；首頁、紀錄、輸入頁分級都依設定
- OCR 強化：照片先轉正／轉 JPEG 再辨識，錯誤只顯示短訊息（細節寫 log），release 加 ML Kit keep 規則
- F-12 收尾：CSV 匯出（UTF-8 BOM、血壓＋體重、Excel 可讀）與「刪除全部資料」（確認後清空個人資料／紀錄／提醒、清除通知並回到建立畫面）
- F-12 資料庫加密：`sqlite3mc` hook（SQLite3MultipleCiphers）、金鑰放 `flutter_secure_storage`；既有明文 DB 首次啟動自動 `VACUUM INTO`＋`rekey`；實機確認檔頭已非明文、舊資料保留
- F-15 同步骨架：schema v4 新增 `sync_outbox`，profile／血壓／體重／提醒寫入與刪除都會排隊；`SyncService.pushPending()` 推送後標記已同步；`supabase/migrations/0001_init.sql` 建表＋RLS（owner_id = auth.uid()）
- F-15 登入骨架：`AuthService` 抽象＋Supabase Email OTP 實作、`/login` 驗證碼流程、設定頁帳號區塊（登入／登出）；設定從 `SUPABASE_URL`／`SUPABASE_PUBLISHABLE_KEY` 注入，未設定時只顯示說明
- F-15 遠端同步程式：Outbox 推送帶完整欄位、pull 以 `updatedAt` LWW 套用（含軟刪除）、camelCase↔snake_case 映射、Supabase remote；設定頁登入後可「立即同步」
- F-15 pull 游標：schema v5 `sync_state`，第二次起只抓 `updated_at` 之後的變更；`sync()` 整合推送＋拉取
- F-15 自動同步：App 啟動或登入後自動同步一次，成功後刷新血壓／體重／提醒；設定頁顯示待上傳筆數與上次同步時間
- F-07 洞察（體重↔收縮壓）：30 天內同日平均做線性迴歸，樣本 <14 天不顯示；分析頁顯示斜率、相關係數與「非因果」提醒
- F-04 語音輸入（Android）：中文／阿拉伯數字都能解析（例如「收縮壓一百三十五 舒張壓八十五」），填入欄位後仍需人工確認；麥克風權限與辨識服務查詢已加
- F-08「722 量測週」：分析頁顯示 7 天進度，每天中午前後各至少 2 筆才算完成
- F-08 安靜時段：可設定起訖（支援跨午夜），落在時段內的提醒不排程
- App 圖示重新設計：teal 底、白色愛心＋心跳線、右下淺珊瑚色小愛心代表家人；Android adaptive icon＋Windows ico（`flutter_launcher_icons`）
- 啟動畫面：teal 背景＋雙心 logo（Android 12+ splash 與舊版 launch background）；通知小圖示改為白色心跳線
- 測試：146 個全綠（含安靜時段）；`flutter analyze` 零問題
- `git init` 完成，首個 commit `bfc7381`（Phase 1 MVP），工作區乾淨

### [待決]

- 實機驗收趨勢圖（縮放、tooltip、90 天多筆的流暢度）與「我的」頁
- 實機驗收出生年輸入（民國/西元）與年齡換算顯示
- 實機驗收提醒：Android 13+ 通知權限、Xiaomi 背景限制下 07:30／21:30 是否準時；當天已量血壓不再提醒
- 趨勢圖 1000 筆資料的渲染時間尚未實測（F-05 驗收條件）
- 實機驗收備份匯出／還原（含跨手機、密碼錯誤、還原後通知排程）
- 實機驗收長輩模式：語音、震動、5 秒復原、最小字級與對比
- 實機驗收 PDF 分享與中文顯示；PDF 未加密，分享前需提醒使用者
- 實機驗收 OCR：光線、螢幕反光、數字誤判與重拍流程；**相簿辨識失敗已修（轉 JPEG＋短錯誤），待使用者重測**
- 實機驗收血壓標準切換（台灣居家／診間／AHA）在首頁、紀錄、輸入頁的分級
- 實機驗收語音輸入：中文數字、環境噪音與麥克風權限
- 實機驗收 CSV（Excel 開啟中文）與刪除全部資料
- Release 仍用 debug keystore 簽章；正式側載前需建立自己的 keystore
- APK 為 universal 104 MB；若要縮小可做 `--split-per-abi`
- 金鑰存在系統安全儲存：重裝／清除安全儲存會失去金鑰，舊 DB 無法解密；需提醒使用者先做加密備份
- F-15 尚未接遠端實測：缺 Supabase 專案 URL／key、OTP 設定；自動同步已做，但沒有後端可驗
- `assets/fonts/NotoSansTC-Regular.ttf` 約 5.7 MB，APK 會變大；若需縮小再做 Big5 常用字子集
- 舊多成員資料目前直接整庫清除；若之後有真實使用者需改為先匯出再清除

### [下一步]

1. 重測 OCR 相簿辨識；若仍失敗，抓 `adb logcat` 的 `OCR failed` 詳細錯誤
2. 實機驗收：照 `docs/acceptance.md` 逐項測試（提醒、OCR、語音、PDF、備份、長輩模式）
2. 趨勢圖若在 Windows 桌機縮放手感不佳，再調整 `FlTransformationConfig`
3. F-12 已完成；F-15 同步、登入、pull 游標完成，等 Supabase 專案做端到端測試與自動同步

### [限制]

- Riverpod 3 已移除 `AutoDispose*` 型別與 `valueOrNull`，family provider 型別需靠推斷
- 手環資料仍無來源（F-03 為 P2）
- 單人模型下，家人資料檢視需等 F-15 帳號與邀請（Phase 3）

## 2026-12-03 — Phase 1 進行中（P1-01～P1-07 完成）

### [已做]

- P1-01 計算規則：`domain/rules/` 的 BMI、MAP、脈壓、三種血壓標準分級、7 日窗筛选、平均/SD/CV/變化率/達標率、單筆評估 `assessBp`
- P1-02／03 血壓與體重實體、repository 介面、Drift 實作（軟刪除、UTC、保留 createdAt、60 秒重複偵測）
- P1-04 血壓輸入頁 `/bp/new`：三欄大字、時間可改、進階欄位收折、重複提示、≥180/120 就醫提醒
- P1-06 首頁「今天血壓」卡片顯示最新一筆與分級，未量時顯示引導
- P1-05 體重輸入頁 `/weight/new`（0.1 kg、體脂選填、空腹、備註、>3 kg 確認）與首頁「最新體重」卡片
- P1-07 紀錄頁：血壓／體重兩個分頁、刪除（軟刪除）、空狀態
- 67 個測試全綠、`flutter analyze` 零問題、雙平台建置成功

### [待決]

- 實機驗收體重與紀錄頁（記錄體重 → 紀錄分頁 → 刪除）
- 備份加密方案尚未實作（規劃：AES-GCM + `flutter_secure_storage`）

### [下一步]

1. P1-08 趨勢圖（fl_chart，血壓雙線＋目標線、7/30/90 切換、縮放）
2. P1-09 摘要（平均／最高／最低／達標率）
3. P1-12 設定頁、P1-10 提醒（記得補 receiver 宣告）、P1-11 備份
4. 建議 P1-08 前先加 `fl_chart` 依賴並確認 Windows 端渲染正常

### [限制]

- Riverpod 3 已移除 `AutoDispose*` 型別與 `valueOrNull`，family provider 型別需靠推斷
- 手環資料仍無來源（F-03 為 P2）

## 2026-12-03 — Phase 0 完成（已驗收）

### [已做]

- 技術選型定案 **Flutter 3.50.1 / Dart 3.14.0**（ADR-0001），Tauri 2 否決
- Spike 六項驗證完成，報告：`docs/spike-report-2026-12-03.md`
- F-03 手環匯入由 P1 **降為 P2**（Health Connect 無資料，D13）
- Phase 0 程式（P0-01～P0-08）全部完成：
  - 分層骨架 `lib/app` `core` `domain` `data` `features`
  - 主題含長輩模式字級（`lib/app/theme/app_theme.dart`）
  - go_router 五分頁 + `routerProvider`（每次啟動新 router，測試可隔離）
  - Drift schema v1：7 張表、軟刪除、UTC、`(profile_id, day)` unique
  - Profile 實體／Repository 介面／Drift 實作
  - 成員表單（驗證抽到 `domain/validators`）與頂部切換器
- 21 個測試全綠；`flutter analyze` 零問題；Android 與 Windows 均建置成功
- critic 複查 8 項問題已全部修正（編輯讀錯成員、band_daily 缺 unique、四表缺軟刪除欄位、下拉初始值、儲存無錯誤處理、編輯偷換選取、首頁錯誤偽裝空狀態、刪除文案）
- 環境：`M:\dev\tools\env.ps1` 已設 Flutter/JDK/Android；VS 已補 NativeDesktop 工作負載與 ATL

### [待決]

- ~~P0-09 實機驗收~~ 已通過：重啟後成員仍在，DB 落地 `app_flutter/vital_kin_dev.sqlite`
- 是否現在 `git init`（README 寫了 repo 名稱但尚未初始化）
- Spike 報告 S3：OCR 是否維持 P1，需在 UI 明確定義人工確認步驟

### [下一步]

1. ~~P0-09~~ 已完成 → Phase 0 done
2. Phase 1 拆解（F-01 血壓、F-02 體重、F-05 趨勢、F-06 計算規則、F-08 提醒、F-12 備份）
3. 建議先做 F-06 計算規則（純 Dart + 測試），再做輸入與圖表

### [限制]

- 手環資料：Health Connect 收不到（Zepp Life 6.17 未寫入），F-03 需另案評估
- 實機是 Redmi K60 Ultra / Android 16，`adb shell input` 被拒
- 專案仍非 git repo

### [環境]

```powershell
. M:\dev\tools\env.ps1
cd M:\dev\projects\vital-kin
flutter test
flutter analyze
flutter build apk --debug
flutter build windows --debug
```
