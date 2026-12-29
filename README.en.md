[简体中文](README.md) | [繁體中文](README.zh-TW.md) | [English](README.en.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [Español](README.es.md) | [Português](README.pt.md) | [Русский](README.ru.md)

# nodesCatch Node Speed Test Tool

A PowerShell WinForms tool on Windows for speed-testing proxy subscription nodes, powered by the mihomo (Clash Meta) core.

## Features

- Paste a subscription URL to fetch nodes (Clash YAML / Base64 / share links all parse), with subscription traffic and expiry shown
- Two-phase testing: concurrent latency for all nodes first (median), then download speed only for the lowest-latency nodes — a full run takes about 1–2 minutes
- Early stop for slow nodes, distinct timeout/low-speed states; bad nodes are removed by config preflight
- Subscription URL masked; random authentication for the test core; temporary config deleted after testing
- Settings remembered, previous results loaded on startup and compared with the current run; right-click to copy a single node
- Results exported as Markdown + CSV (the latest 20 are kept automatically)

## Usage

Requires Windows + PowerShell 5.1. Rename the mihomo core to `clash-nodes.exe` and place it in the same folder (also needs `geoip.dat` and `geosite.dat`, available from the mihomo release package).

Run `nodesCatch.ps1` (or your own launcher), paste the subscription URL → fetch nodes → start testing.

## Files

- `nodesCatch.ps1` — GUI and test scheduling
- `nodescatch_core.ps1` — core logic: subscription fetching/parsing, config generation, etc.
- `test_parse.ps1` — parser regression tests (sanitized samples)
- `flags/` — flag icons

## Note

A subscription URL is equivalent to account credentials. Do not share screenshots or commit `nodeConfig.json`, the subscription cache, or test results to the repository (already excluded in `.gitignore`).
