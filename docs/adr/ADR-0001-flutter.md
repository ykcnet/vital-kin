# ADR-0001：技術選型採用 Flutter

| 項目 | 內容 |
|---|---|
| 狀態 | Accepted |
| 日期 | 2026-12-03 |
| 決策者 | 專案擁有者 |
| 影響範圍 | 全專案（§8、§10、§13） |

## 背景

VitalKin 需同時支援 Android 手機與 Windows 桌機，且具備四項特徵：

1. 本體是 **Android App + UI 密集表單**，不是 CLI 或資料處理工具
2. 必須整合三個 Android 原生能力：Health Connect、ML Kit OCR、排程通知
3. 使用者包含 60–80 歲長輩，需自行操作（F-11 為 M2 阻斷項）
4. 資料敏感，需本機加密與離線優先

候選方案為 Flutter（Dart）與 Tauri 2（Rust + TS + Kotlin）。

## 決策

採 **Flutter**，單一程式庫支援 Android 與 Windows。

## 理由

- **原生整合成本**：Tauri 的 Health Connect、OCR、通知三者均需自寫 Kotlin plugin。開發者 Kotlin／Android 原生經驗為零，實際成本由原估 2.5–4 人日上修至 10–15 人日。
- **風險形狀**：Tauri 的風險集中在三個 plugin，任一卡住即整段停擺；Flutter 的風險分散在學習曲線上，最壞情況是變慢而非歸零。
- **長輩模式**：Flutter 原生字體縮放與 Semantics 直接滿足 F-11 規格，WebView 需自行模擬系統字級。
- **語言適配**：本案為 Android App 主體，本就不符合「適合 Rust」的條件；Rust 僅在 CLI、批次處理、單一執行檔等情境具優勢。

## 後果

- 需投入 5–8 人日建立 Dart／Flutter 能力，佔總工時約 10%
- 既有 Rust 資產無法沿用
- Windows 端仍需處理通知、字型、檔案路徑的平台差異
- Tauri 2 不再列為選項；完整評估保留於 product-plan §13 供回顧
- Phase 0 起即以 Flutter 專案結構動工；§13.7 六項 Spike 改以 Flutter 套件執行
