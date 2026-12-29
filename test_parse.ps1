# test_parse.ps1 - nodescatch_core 解析回归测试（脱敏样本，无真实凭据）
# 用法：powershell -ExecutionPolicy Bypass -File .\test_parse.ps1
# 全部通过退出码 0，任一失败退出码 1。

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Definition
. (Join-Path $Root 'nodescatch_core.ps1')

$script:Pass = 0
$script:Fail = 0
function Assert([string]$name, [bool]$cond) {
    if ($cond) {
        $script:Pass++
        Write-Host "[PASS] $name" -ForegroundColor Green
    } else {
        $script:Fail++
        Write-Host "[FAIL] $name" -ForegroundColor Red
    }
}

# ---------- 1. Clash YAML（vless-REALITY + ss） ----------
$yaml = @"
proxies:
  - name: '测试香港1'
    type: vless
    server: hk.example.com
    port: 443
    uuid: 00000000-0000-4000-8000-000000000001
    tls: true
    reality-opts:
      public-key: FAKEPUBLICKEYFORTESTONLY0000000000000000000
  - name: '测试日本1'
    type: ss
    server: jp.example.com
    port: 8388
    cipher: aes-256-gcm
    password: fake-password-for-test
"@
$r = Convert-SubscriptionToNodes -Content $yaml
Assert 'YAML 节点数=2' (@($r.Nodes).Count -eq 2)
Assert 'YAML IsYaml' ([bool]$r.IsYaml)
Assert 'YAML REALITY 协议识别' ($r.Nodes[0].Protocol -eq 'vless-reality')
Assert 'YAML ss 协议识别' ($r.Nodes[1].Protocol -eq 'ss')

# ---------- 2. Base64 链接订阅（含信息节点跳过） ----------
$links = @(
    'vless://00000000-0000-4000-8000-000000000002@sg.example.com:443?security=tls&type=tcp#测试新加坡1'
    'trojan://fake-password@us.example.com:443?sni=us.example.com#测试美国1'
    'vless://00000000-0000-4000-8000-000000000003@info.example.com:443?security=tls#剩余流量：100GB'
) -join "`n"
$b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($links))
$r = Convert-SubscriptionToNodes -Content $b64
Assert 'Base64 节点数=2（信息节点跳过）' (@($r.Nodes).Count -eq 2)
Assert 'Base64 info 计数=1' ([int]$r.Stats.info -eq 1)
Assert 'Base64 保留原始链接' ([string]$r.Nodes[0].Link -like 'vless://*')

# ---------- 3. 明文链接（hy2 + tuic + 坏 ssr） ----------
$plain = @(
    'hy2://fake-password@tw.example.com:8443?sni=tw.example.com#测试台湾HY'
    'tuic://00000000-0000-4000-8000-000000000004:fake-password@kr.example.com:443?sni=kr.example.com#测试韩国1'
    'ssr://fakeinvalidssrlink#坏节点'
) -join "`n"
$r = Convert-SubscriptionToNodes -Content $plain
Assert '明文节点数=2' (@($r.Nodes).Count -eq 2)
Assert 'hy2 归一为 hysteria2' ($r.Nodes[0].Protocol -eq 'hysteria2')
Assert 'tuic 协议识别' ($r.Nodes[1].Protocol -eq 'tuic')
Assert '坏节点 bad 计数>=1' ([int]$r.Stats.bad -ge 1)

# ---------- 4. subscription-userinfo 格式化 ----------
$expire = [DateTimeOffset]::new(2027, 1, 1, 0, 0, 0, [TimeSpan]::Zero).ToUnixTimeSeconds()
$info = Format-SubscriptionUserInfo "upload=1073741824; download=10737418240; total=107374182400; expire=$expire"
Assert '流量格式化含已用/剩余' ($info -match '已用' -and $info -match '剩余')
Assert '流量格式化含到期' ($info -match '到期 202')
Assert '空 userinfo 返回空串' ((Format-SubscriptionUserInfo '') -eq '')
$bigInfo = Format-SubscriptionUserInfo 'upload=1000; download=2000; total=925478799564; expire=0'
Assert '超大流量总量不溢出' ($bigInfo -match '剩余' -and $bigInfo -match 'TB')

# ---------- 5. 配置生成：鉴权开关 ----------
$nodes = @([pscustomobject]@{ Yaml = "  - name: 'x'`n    type: ss" })
$plainCfg = New-CoreConfigText $nodes 18080 19090
Assert '无鉴权配置不含 secret' ($plainCfg -notmatch 'secret:')
Assert '无鉴权配置不含 authentication' ($plainCfg -notmatch 'authentication:')
$authCfg = New-CoreConfigText $nodes 18080 19090 'fakesecret123' 'fakeuser' 'fakepass'
Assert '鉴权配置含 secret' ($authCfg -match "secret: 'fakesecret123'")
Assert '鉴权配置含 authentication' ($authCfg -match "authentication:" -and $authCfg -match 'fakeuser:fakepass')

# ---------- 6. 随机令牌 ----------
$tok = Get-RandomToken 24
Assert '随机令牌长度/字符集' ($tok.Length -eq 24 -and $tok -match '^[A-Za-z0-9]+$')

# ---------- 7. 从文件读取订阅（Get-SubscriptionText -InFile） ----------
$tmpFile = Join-Path $env:TEMP ('nodescatch_test_' + [Guid]::NewGuid().ToString('N') + '.txt')
try {
    [IO.File]::WriteAllText($tmpFile, $b64, (New-Object Text.UTF8Encoding($false)))
    $fetched = Get-SubscriptionText -Root $Root -InFile $tmpFile
    Assert 'InFile 来源=file' ($fetched.Source -eq 'file')
    Assert 'InFile 带 Parsed 且节点数=2' ($null -ne $fetched.Parsed -and @($fetched.Parsed.Nodes).Count -eq 2)
} finally {
    Remove-Item -LiteralPath $tmpFile -Force -ErrorAction SilentlyContinue
}

Write-Host ''
Write-Host ("通过 {0}，失败 {1}" -f $script:Pass, $script:Fail)
if ($script:Fail -gt 0) { exit 1 }
exit 0
