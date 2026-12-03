# VitalKin

家庭健康紀錄 App — Android 手機 + Windows 桌機。技術棧：**Flutter（Dart）**。

> **技術選型已定案**：Flutter，決策見 [`docs/adr/ADR-0001-flutter.md`](docs/adr/ADR-0001-flutter.md)；Tauri 2 的完整評估保留於 [`docs/product-plan.md`](docs/product-plan.md) §13 供日後回顧。目前進入 Phase 1。

> **VitalKin** = Vital（生命徵象）+ Kin（親族）。中文可稱「親健」。
> 命名理由：涵蓋血壓/體重/心率等「生命徵象」，同時點出「家人」的使用情境；不含醫療療效宣稱，也不使用小米商標。

---

## 目前狀態

| 項目 | 狀態 |
|---|---|
| 需求與功能規格 | ✅ v1.5 → [`docs/product-plan.md`](docs/product-plan.md) |
| 專案骨架 | ✅ 目錄已建立（Flutter 結構） |
| 技術選型 | ✅ Flutter（2026-12-03，見 ADR-0001） |
| 程式碼 | ✅ Phase 1 進行中（P1-01～P1-08：血壓、體重、紀錄、趨勢） |

---

## 名稱對照

| 用途 | 值 |
|---|---|
| 顯示名稱（Android / Windows 標題） | `VitalKin` |
| 專案資料夾 | `vital-kin`（`M:\dev\projects\vital-kin`） |
| Dart 套件名 | `vital_kin` |
| Android applicationId | `com.vitalkin.app` |
| Windows 執行檔 | `vital_kin.exe`（Product name 設為 `VitalKin`） |
| Supabase 專案 | `vitalkin-dev`、`vitalkin-prod` |
| 本機資料庫檔 | `vital_kin_{accountId}.db` |
| Git repo | `vital_kin` |

> `applicationId` 一旦上架 Google Play 就不能改；目前為側載，仍建議一次定好。

---

## 環境需求

- Flutter 3.50.1 stable / Dart 3.14.0（裝在 `M:\dev\tools\flutter`）
- Visual Studio 2022 +「使用 C++ 的桌面開發」工作負載（含 C++ CMake tools，Windows 版建置必需）
- Android SDK（platform 36、build-tools 36）、JDK 21、Gradle
- 一支 Android 手機（Android 14 以上；Health Connect 已內建）
- Git
- nuget.exe（`M:\dev\tools\nuget`，Windows 建置 `flutter_tts` 需要）

開新終端先執行 `. M:\dev\tools\env.ps1`，它會設好 PATH、`JAVA_HOME`、`ANDROID_HOME`、`PUB_CACHE`。

---

## 建立專案（已完成 2026-12-03）

```powershell
cd M:\dev\projects\vital-kin
flutter create --org com.vitalkin --project-name vital_kin --platforms=android,windows .
flutter pub get
```

已產生 `android/`、`windows/`、`lib/main.dart`、`test/`；`flutter analyze` 與 `flutter test` 皆通過，Windows 版可成功建置。

---

## 目錄結構

```
vital-kin/
├─ README.md
├─ android/                    # Flutter 產生的 Android 專案
├─ windows/                    # Flutter 產生的 Windows 專案
├─ docs/
│  ├─ product-plan.md          # 規劃文件 v1.5（唯一真相來源）
│  ├─ adr/                     # 架構決策紀錄
│  └─ wireframes/              # 畫面草圖
├─ assets/
│  ├─ fonts/
│  ├─ icons/
│  └─ images/
├─ lib/
│  ├─ app/                     # 啟動、路由、主題
│  │  └─ theme/
│  ├─ core/                    # 跨功能共用
│  │  ├─ constants/
│  │  ├─ errors/
│  │  ├─ extensions/
│  │  └─ utils/
│  ├─ domain/                  # 純 Dart，100% 可測試
│  │  ├─ entities/
│  │  ├─ repositories/         # 抽象介面
│  │  ├─ rules/                # 血壓分級、BMI、MAP、統計
│  │  └─ validators/
│  ├─ data/
│  │  ├─ local/                # Drift / SQLite
│  │  │  ├─ daos/
│  │  │  └─ tables/
│  │  ├─ remote/               # Supabase Auth / API
│  │  ├─ repositories/         # 介面實作
│  │  └─ sync/                 # Outbox、增量拉取、衝突處理
│  ├─ features/                # 每個功能：pages/ widgets/ providers/
│  │  ├─ account/              # 登入、桌機帳號切換
│  │  ├─ blood_pressure/
│  │  ├─ dashboard/
│  │  ├─ profile/               # 我的資料
│  │  ├─ records/
│  │  ├─ settings/
│  │  ├─ sync/
│  │  ├─ trends/
│  │  └─ weight/
│  └─ l10n/
├─ test/
│  ├─ domain/rules/            # 計算規則單元測試（最優先）
│  ├─ data/
│  └─ widget/
├─ integration_test/
├─ supabase/
│  └─ migrations/              # SQL migration
└─ scripts/                    # 建置、匯出等輔助腳本
```

> 上方骨架即最終結構。分層規則的用意是計算規則集中、UI 與資料解耦。

### 分層規則（重要）

```
features → app → domain ← data
```

- `domain/` **不得** import Flutter、Drift、Supabase
- `features/` 只透過 `domain/repositories` 的介面取得資料
- 所有計算公式（規劃文件 §6）只能出現在 `domain/rules/`

---

## 使用前務必注意

1. **專案位置**：`M:\dev\projects\vital-kin`，不在 OneDrive 同步範圍，建置不會被雲端鎖檔影響。`build/` 可能長到數 GB，M 槽目前剩餘約 919 GB，足夠。
2. **不要提交金鑰**：Supabase 的 `service_role` key 只能放本機 `.env`，`.gitignore` 已排除。
3. **`docs/product-plan.md` 是唯一真相來源**，程式行為若與文件不符，先改文件再改程式。

---

## 文件

- [產品規劃與功能規格 v1.5](docs/product-plan.md)
- [ADR-0001：技術選型 Flutter](docs/adr/ADR-0001-flutter.md)
- [Spike 驗證報告 2026-12-03](docs/spike-report-2026-12-03.md)
- [實機驗收清單](docs/acceptance.md)
