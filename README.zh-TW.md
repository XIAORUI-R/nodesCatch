[简体中文](README.md) | [繁體中文](README.zh-TW.md) | [English](README.en.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [Español](README.es.md) | [Português](README.pt.md) | [Русский](README.ru.md)

# nodesCatch 節點自動測速工具

Windows 上給機場訂閱做節點測速的 PowerShell WinForms 工具，底層用 mihomo（Clash Meta）核心。

## 功能

- 貼上訂閱連結拉取節點（Clash YAML / Base64 / 分享連結均可解析），顯示訂閱流量與到期時間
- 兩階段測速：先並發測全部節點延遲（中位數），再只給延遲靠前的節點測下載速度，整場約 1~2 分鐘
- 慢節點早停、逾時/低速狀態區分；壞節點設定預檢自動剔除
- 訂閱連結遮罩顯示；測速核心隨機鑑權；臨時設定測完即刪
- 設定記憶、啟動載入上次結果並與本次對比；右鍵複製單個節點
- 結果匯出 Markdown + CSV（自動保留最近 20 份）

## 使用

需要 Windows + PowerShell 5.1，並把 mihomo 核心改名為 `clash-nodes.exe` 放在同目錄（另需 `geoip.dat`、`geosite.dat`，可從 mihomo 發布包取得）。

執行 `nodesCatch.ps1`（或用自己的啟動器），貼上訂閱連結 → 拉取節點 → 開始測速。

## 檔案

- `nodesCatch.ps1` — 圖形介面與測速排程
- `nodescatch_core.ps1` — 訂閱拉取/解析、設定產生等核心邏輯
- `test_parse.ps1` — 解析器迴歸測試（脫敏樣例）
- `flags/` — 旗幟圖示

## 注意

訂閱連結等同於帳號憑據，不要分享截圖或把 `nodeConfig.json`、訂閱快取、測速結果提交到倉庫（已在 `.gitignore` 中排除）。
