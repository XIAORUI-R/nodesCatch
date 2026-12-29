[简体中文](README.md) | [繁體中文](README.zh-TW.md) | [English](README.en.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [Español](README.es.md) | [Português](README.pt.md) | [Русский](README.ru.md)

# nodesCatch 节点自动测速工具

Windows 上给机场订阅做节点测速的 PowerShell WinForms 工具，底层用 mihomo（Clash Meta）内核。

## 功能

- 粘贴订阅链接拉取节点（Clash YAML / Base64 / 分享链接均可解析），显示订阅流量与到期时间
- 两阶段测速：先并发测全部节点延迟（中位数），再只给延迟靠前的节点测下载速度，整场约 1~2 分钟
- 慢节点早停、超时/低速状态区分；坏节点配置预检自动剔除
- 订阅链接遮罩显示；测速内核随机鉴权；临时配置测完即删
- 设置记忆、启动载入上次结果并与本次对比；右键复制单个节点
- 结果导出 Markdown + CSV（自动保留最近 20 份）

## 使用

需要 Windows + PowerShell 5.1，并把 mihomo 内核改名为 `clash-nodes.exe` 放在同目录（另需 `geoip.dat`、`geosite.dat`，可从 mihomo 发布包获取）。

运行 `nodesCatch.ps1`（或用自己的启动器），粘贴订阅链接 → 拉取节点 → 开始测速。

## 文件

- `nodesCatch.ps1` — 图形界面与测速调度
- `nodescatch_core.ps1` — 订阅拉取/解析、配置生成等核心逻辑
- `test_parse.ps1` — 解析器回归测试（脱敏样例）
- `flags/` — 旗帜图标

## 注意

订阅链接等同于账号凭据，不要分享截图或把 `nodeConfig.json`、订阅缓存、测速结果提交到仓库（已在 `.gitignore` 中排除）。
