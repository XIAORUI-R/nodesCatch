[简体中文](README.md) | [繁體中文](README.zh-TW.md) | [English](README.en.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [Español](README.es.md) | [Português](README.pt.md) | [Русский](README.ru.md)

# nodesCatch ノード自動速度測定ツール

Windows 上でプロキシサブスクリプションのノード速度を測定する PowerShell WinForms ツール。内部では mihomo（Clash Meta）コアを使用します。

## 機能

- サブスクリプション URL を貼り付けてノードを取得（Clash YAML / Base64 / 共有リンクすべて解析可能）、サブスクリプションのトラフィックと有効期限を表示
- 2 段階測定：まず全ノードの遅延を並行測定（中央値）し、次に遅延の小さいノードだけダウンロード速度を測定。全体で約 1〜2 分
- 遅いノードの早期停止、タイムアウト/低速状態の区別。不良ノードは設定プリフライトで自動除外
- サブスクリプション URL のマスク表示。測定コアのランダム認証。一時設定は測定後に削除
- 設定の記憶、起動時に前回の結果を読み込んで今回と比較。右クリックで単一ノードをコピー
- 結果を Markdown + CSV でエクスポート（最新 20 件を自動保持）

## 使い方

Windows + PowerShell 5.1 が必要です。mihomo コアを `clash-nodes.exe` にリネームして同じフォルダに置いてください（`geoip.dat`、`geosite.dat` も必要で、mihomo のリリースパッケージから入手できます）。

`nodesCatch.ps1`（または自前のランチャー）を実行し、サブスクリプション URL を貼り付け → ノード取得 → 測定開始。

## ファイル

- `nodesCatch.ps1` — GUI と測定スケジューリング
- `nodescatch_core.ps1` — サブスクリプション取得/解析、設定生成などのコアロジック
- `test_parse.ps1` — パーサー回帰テスト（匿名化サンプル）
- `flags/` — 国旗アイコン

## 注意

サブスクリプション URL はアカウント認証情報と同等です。スクリーンショットを共有したり、`nodeConfig.json`、サブスクリプションキャッシュ、測定結果をリポジトリにコミットしたりしないでください（`.gitignore` で除外済み）。
