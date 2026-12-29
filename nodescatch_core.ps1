# nodescatch_core.ps1 - 公共核心库
# 订阅获取、节点解析（REALITY / Hysteria2 / TUIC / VLESS / VMess / Trojan / SS）、
# mihomo 配置生成与控制 API。被 measure_sub.ps1 与 nodesCatch.ps1 共同引用。

function Get-SafeUrl([string]$u) {
    try {
        $uri = [Uri]$u
        return "$($uri.Scheme)://$($uri.Host)/...（凭据已隐藏）"
    } catch {
        return '订阅地址（格式异常）'
    }
}

function ConvertFrom-Base64Text([string]$value) {
    if ([string]::IsNullOrWhiteSpace($value)) { return $null }
    $b64 = ($value -replace '\s', '').Replace('-', '+').Replace('_', '/')
    if (-not $b64 -or $b64 -notmatch '^[A-Za-z0-9+/=]+$') { return $null }
    $b64 = $b64.PadRight(($b64.Length + 3) -band -4, '=')
    try {
        return [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($b64))
    } catch {
        return $null
    }
}

function Get-HttpContent([string]$u, [string]$ua, [int]$timeoutMs = 30000, $CancelFlag = $null) {
    $response = $null
    $reader = $null
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $request = [Net.HttpWebRequest]::Create($u)
        $request.UserAgent = $ua
        $request.Timeout = $timeoutMs
        $request.ReadWriteTimeout = $timeoutMs
        $request.AllowAutoRedirect = $true
        $request.AutomaticDecompression = [Net.DecompressionMethods]::GZip -bor [Net.DecompressionMethods]::Deflate
        if ($CancelFlag) {
            # 异步等待并轮询取消标志，拉取阶段点「停止」能及时中断（同步 GetResponse 无法取消）
            $async = $request.BeginGetResponse($null, $null)
            $deadline = (Get-Date).AddMilliseconds($timeoutMs)
            while (-not $async.AsyncWaitHandle.WaitOne(200)) {
                if ($CancelFlag.Stop) {
                    try { $request.Abort() } catch { }
                    return [pscustomobject]@{ Ok = $false; Status = 0; Body = ''; UserInfo = $null; UA = $ua; Error = '已取消'; Cancelled = $true }
                }
                if ((Get-Date) -gt $deadline) {
                    try { $request.Abort() } catch { }
                    return [pscustomobject]@{ Ok = $false; Status = 0; Body = ''; UserInfo = $null; UA = $ua; Error = '下载超时'; Cancelled = $false }
                }
            }
            $response = $request.EndGetResponse($async)
        } else {
            $response = $request.GetResponse()
        }
        $encoding = [Text.Encoding]::UTF8
        $contentType = [string]$response.ContentType
        if ($contentType -match '(?i)charset\s*=\s*([^;\s]+)') {
            try { $encoding = [Text.Encoding]::GetEncoding($matches[1].Trim('"', "'")) } catch { }
        }
        # 不使用 Invoke-WebRequest.Content：Windows PowerShell 5.1 会把无 charset 的 UTF-8 错读为拉丁字符。
        $reader = New-Object IO.StreamReader($response.GetResponseStream(), $encoding, $true)
        $body = $reader.ReadToEnd()
        return [pscustomobject]@{
            Ok = $true
            Status = [int]$response.StatusCode
            Body = $body
            UserInfo = $response.Headers['subscription-userinfo']
            UA = $ua
            Error = ''
            Cancelled = $false
        }
    } catch {
        $status = 0
        if ($_.Exception -is [Net.WebException] -and $_.Exception.Response) {
            try { $status = [int]$_.Exception.Response.StatusCode } catch { }
        }
        return [pscustomobject]@{ Ok = $false; Status = $status; Body = ''; UserInfo = $null; UA = $ua; Error = $_.Exception.Message; Cancelled = $false }
    } finally {
        if ($reader) { $reader.Dispose() }
        if ($response) { $response.Dispose() }
    }
}

function Get-Query([string]$query) {
    $table = @{}
    if ([string]::IsNullOrWhiteSpace($query)) { return $table }
    foreach ($item in $query.TrimStart('?').Split('&')) {
        if (-not $item) { continue }
        $parts = $item.Split('=', 2)
        $key = [Uri]::UnescapeDataString($parts[0]).ToLowerInvariant()
        $value = if ($parts.Count -gt 1) { [Uri]::UnescapeDataString($parts[1]) } else { '' }
        $table[$key] = $value
    }
    return $table
}

function Q([hashtable]$table, [string]$key, [string]$default = '') {
    if ($table.ContainsKey($key) -and -not [string]::IsNullOrWhiteSpace([string]$table[$key])) {
        return [string]$table[$key]
    }
    return $default
}

function Y([object]$value) {
    # YAML 单引号字符串，避免名称、密码、IPv6 或路径中的冒号、#、引号破坏配置。
    return "'" + (([string]$value) -replace "'", "''") + "'"
}

function Decode-Uri([string]$value) {
    if ($null -eq $value) { return '' }
    return [Uri]::UnescapeDataString($value)
}

function Get-FreePort {
    $listener = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Loopback, 0)
    try {
        $listener.Start()
        return ([Net.IPEndPoint]$listener.LocalEndpoint).Port
    } finally {
        $listener.Stop()
    }
}

function Invoke-CoreApi([string]$method, [string]$uri, [string]$body = '', [int]$timeoutMs = 8000, [string]$secret = '') {
    $response = $null
    $reader = $null
    $writer = $null
    try {
        $request = [Net.HttpWebRequest]::Create($uri)
        $request.Method = $method
        $request.Timeout = $timeoutMs
        $request.ReadWriteTimeout = $timeoutMs
        $request.Proxy = $null
        if ($secret) { $request.Headers['Authorization'] = 'Bearer ' + $secret }
        if ($body) {
            $request.ContentType = 'application/json; charset=utf-8'
            $bytes = [Text.Encoding]::UTF8.GetBytes($body)
            $request.ContentLength = $bytes.Length
            $writer = $request.GetRequestStream()
            $writer.Write($bytes, 0, $bytes.Length)
            $writer.Dispose()
            $writer = $null
        }
        $response = $request.GetResponse()
        $reader = New-Object IO.StreamReader($response.GetResponseStream(), [Text.Encoding]::UTF8, $true)
        $json = $reader.ReadToEnd()
        if ([string]::IsNullOrWhiteSpace($json)) { return $null }
        return $json | ConvertFrom-Json
    } finally {
        if ($writer) { $writer.Dispose() }
        if ($reader) { $reader.Dispose() }
        if ($response) { $response.Dispose() }
    }
}


function Get-RandomToken([int]$length = 24) {
    # 仅字母数字，可安全放进 YAML / URL / curl 参数
    $chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
    $bytes = New-Object byte[] $length
    $rng = New-Object Security.Cryptography.RNGCryptoServiceProvider
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    $sb = New-Object Text.StringBuilder
    foreach ($b in $bytes) { [void]$sb.Append($chars[$b % $chars.Length]) }
    return $sb.ToString()
}

function Format-ByteSize([double]$bytes) {
    if ($bytes -ge 1099511627776) { return ('{0:0.00} TB' -f ($bytes / 1099511627776)) }
    if ($bytes -ge 1073741824) { return ('{0:0.00} GB' -f ($bytes / 1073741824)) }
    if ($bytes -ge 1048576) { return ('{0:0.0} MB' -f ($bytes / 1048576)) }
    if ($bytes -ge 1024) { return ('{0:0.0} KB' -f ($bytes / 1024)) }
    return ('{0:0} B' -f $bytes)
}

function Format-SubscriptionUserInfo([string]$info) {
    # 解析响应头 subscription-userinfo: upload=..; download=..; total=..; expire=..
    if ([string]::IsNullOrWhiteSpace($info)) { return '' }
    $map = @{}
    foreach ($part in ($info -split ';')) {
        $kv = $part.Trim().Split('=', 2)
        if ($kv.Count -eq 2) { $map[$kv[0].Trim().ToLowerInvariant()] = $kv[1].Trim() }
    }
    $parts = New-Object System.Collections.ArrayList
    $used = 0.0; $total = 0.0
    $hasUsed = $false
    foreach ($k in @('upload', 'download')) {
        $v = 0.0
        if ($map.ContainsKey($k) -and [double]::TryParse($map[$k], [ref]$v)) { $used += $v; $hasUsed = $true }
    }
    if ($map.ContainsKey('total')) { [void][double]::TryParse($map['total'], [ref]$total) }
    if ($hasUsed -and $total -gt 0) {
        [void]$parts.Add(('已用 {0} / 总量 {1}，剩余 {2}' -f (Format-ByteSize $used), (Format-ByteSize $total), (Format-ByteSize ([Math]::Max(0.0, $total - $used)))))
    } elseif ($hasUsed) {
        [void]$parts.Add(('已用 {0}' -f (Format-ByteSize $used)))
    }
    $expire = 0L
    if ($map.ContainsKey('expire') -and [long]::TryParse($map['expire'], [ref]$expire) -and $expire -gt 0) {
        try {
            $dt = [DateTimeOffset]::FromUnixTimeSeconds($expire).LocalDateTime
            [void]$parts.Add(('到期 {0}' -f $dt.ToString('yyyy-MM-dd')))
        } catch { }
    }
    return ($parts -join '，')
}

function Test-CoreConfigText([string]$CoreExe, [string]$WorkDir, [string]$ConfigText) {
    # 用 mihomo -t 预检配置；预检文件含节点凭据，测完立即删除
    $testPath = Join-Path $WorkDir 'preflight.yaml'
    $outPath = Join-Path $WorkDir 'preflight.stdout.log'
    $errPath = Join-Path $WorkDir 'preflight.stderr.log'
    try {
        [IO.File]::WriteAllText($testPath, $ConfigText, (New-Object Text.UTF8Encoding($false)))
        $coreDir = Split-Path -Parent $CoreExe
        $arguments = @('-t', '-d', ('"{0}"' -f $coreDir), '-f', ('"{0}"' -f $testPath))
        $proc = Start-Process $CoreExe -ArgumentList $arguments -WorkingDirectory $WorkDir -PassThru -WindowStyle Hidden -RedirectStandardOutput $outPath -RedirectStandardError $errPath
        if (-not $proc.WaitForExit(20000)) {
            try { $proc.Kill() } catch { }
            return [pscustomobject]@{ Ok = $false; Output = '配置预检超时' }
        }
        $proc.WaitForExit()
        $proc.Refresh()
        $text = ''
        foreach ($f in @($errPath, $outPath)) {
            if (Test-Path -LiteralPath $f) { $text += [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8) }
        }
        $ok = ($proc.ExitCode -eq 0) -or ($text -match 'test is successful')
        return [pscustomobject]@{ Ok = $ok; Output = $text }
    } catch {
        return [pscustomobject]@{ Ok = $false; Output = $_.Exception.Message }
    } finally {
        try { Remove-Item -LiteralPath $testPath -Force -ErrorAction SilentlyContinue } catch { }
    }
}

function Remove-OldResultFiles([string]$Root, [int]$Keep = 20) {
    # 结果 md/csv 按时间戳成对保留最近 Keep 份，其余删除
    try {
        $mds = @(Get-ChildItem -LiteralPath $Root -Filter '测速结果_*.md' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
        if ($mds.Count -le $Keep) { return }
        foreach ($f in @($mds | Select-Object -Skip $Keep)) {
            $csv = [IO.Path]::ChangeExtension($f.FullName, '.csv')
            try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue } catch { }
            try { Remove-Item -LiteralPath $csv -Force -ErrorAction SilentlyContinue } catch { }
        }
    } catch { }
}

function ConvertTo-MdCell([string]$value) {
    return (($value -replace '\|', '\|') -replace '[\r\n]+', ' ')
}

function ConvertFrom-YamlScalar([string]$raw) {
    if ($null -eq $raw) { return '' }
    $s = $raw.Trim()
    if ($s.Length -eq 0) { return '' }
    if ($s[0] -eq "'") {
        $sb = New-Object Text.StringBuilder
        for ($i = 1; $i -lt $s.Length; $i++) {
            if ($s[$i] -eq "'") {
                if ($i + 1 -lt $s.Length -and $s[$i + 1] -eq "'") { [void]$sb.Append("'"); $i++; continue }
                break
            }
            [void]$sb.Append($s[$i])
        }
        return $sb.ToString()
    }
    if ($s[0] -eq '"') {
        $sb = New-Object Text.StringBuilder
        for ($i = 1; $i -lt $s.Length; $i++) {
            $c = $s[$i]
            if ($c -eq '\' -and $i + 1 -lt $s.Length) {
                $n = $s[$i + 1]
                switch ($n) {
                    'n' { [void]$sb.Append("`n") }
                    't' { [void]$sb.Append("`t") }
                    'r' { [void]$sb.Append("`r") }
                    default { [void]$sb.Append($n) }
                }
                $i++
                continue
            }
            if ($c -eq '"') { break }
            [void]$sb.Append($c)
        }
        return $sb.ToString()
    }
    $idx = $s.IndexOf(' #')
    if ($idx -ge 0) { $s = $s.Substring(0, $idx).TrimEnd() }
    return $s
}

function Split-YamlFlow([string]$inner) {
    $parts = New-Object System.Collections.ArrayList
    $sb = New-Object Text.StringBuilder
    $quote = [char]0
    for ($i = 0; $i -lt $inner.Length; $i++) {
        $c = $inner[$i]
        if ($quote -ne [char]0) {
            [void]$sb.Append($c)
            if ($quote -eq '"' -and $c -eq '\' -and $i + 1 -lt $inner.Length) {
                [void]$sb.Append($inner[$i + 1])
                $i++
                continue
            }
            if ($c -eq $quote) {
                if ($quote -eq "'" -and $i + 1 -lt $inner.Length -and $inner[$i + 1] -eq "'") {
                    [void]$sb.Append($inner[$i + 1])
                    $i++
                    continue
                }
                $quote = [char]0
            }
            continue
        }
        if ($c -eq '"' -or $c -eq "'") { $quote = $c; [void]$sb.Append($c); continue }
        if ($c -eq ',') { [void]$parts.Add($sb.ToString().Trim()); [void]$sb.Clear(); continue }
        [void]$sb.Append($c)
    }
    if ($sb.Length -gt 0) { [void]$parts.Add($sb.ToString().Trim()) }
    return @($parts)
}

function Get-YamlProxyBlocks([string]$yaml) {
    $lines = $yaml -split "`r?`n"
    $start = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^proxies\s*:\s*(?:#.*)?$') { $start = $i; break }
    }
    if ($start -lt 0) { throw 'Clash YAML 中没有顶层 proxies 列表（暂不支持仅含 proxy-providers 的订阅）' }
    $sectionLines = New-Object System.Collections.ArrayList
    for ($i = $start + 1; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^\S') { break }
        [void]$sectionLines.Add($lines[$i])
    }
    $blocks = New-Object System.Collections.ArrayList
    $current = $null
    $itemIndent = -1
    foreach ($line in $sectionLines) {
        if ($line -match '^(\s*)-\s') {
            $indent = $matches[1].Length
            if ($itemIndent -lt 0) { $itemIndent = $indent }
            if ($indent -eq $itemIndent) {
                if ($current) { [void]$blocks.Add((($current -join "`n").TrimEnd())) }
                $current = New-Object System.Collections.ArrayList
                [void]$current.Add($line)
                continue
            }
        }
        if ($null -ne $current) { [void]$current.Add($line) }
    }
    if ($current) { [void]$blocks.Add((($current -join "`n").TrimEnd())) }
    if ($blocks.Count -eq 0) { throw 'Clash YAML 的 proxies 列表为空或格式无法识别' }
    return @($blocks)
}

function Get-YamlField([string]$block, [string]$key) {
    $m = [regex]::Match($block, '(?im)^\s*(?:-\s*)?' + [regex]::Escape($key) + '\s*:\s*(.+?)\s*$')
    if ($m.Success) { return ConvertFrom-YamlScalar $m.Groups[1].Value }
    return ''
}

function Get-YamlProxyMeta([string]$block) {
    $name = ''; $type = ''; $server = ''; $port = ''
    $flow = [regex]::Match($block, '(?s)^\s*-\s*\{(.*)\}\s*$')
    if ($flow.Success) {
        foreach ($part in (Split-YamlFlow $flow.Groups[1].Value)) {
            $idx = $part.IndexOf(':')
            if ($idx -lt 0) { continue }
            $k = $part.Substring(0, $idx).Trim().ToLowerInvariant()
            $v = ConvertFrom-YamlScalar $part.Substring($idx + 1)
            switch ($k) {
                'name' { $name = $v }
                'type' { $type = $v }
                'server' { $server = $v }
                'port' { $port = $v }
            }
        }
    } else {
        $name = Get-YamlField $block 'name'
        $type = Get-YamlField $block 'type'
        $server = Get-YamlField $block 'server'
        $port = Get-YamlField $block 'port'
    }
    $type = $type.ToLowerInvariant()
    $protocol = $type
    if ($type -eq 'vless' -and $block -match 'reality-opts\s*:') { $protocol = 'vless-reality' }
    $portNum = 0
    [void][int]::TryParse($port, [ref]$portNum)
    return [pscustomobject]@{ Name = $name; Type = $type; Protocol = $protocol; Server = $server; Port = $portNum }
}

function Set-YamlProxyName([string]$block, [string]$newName) {
    $quoted = "'" + ($newName -replace "'", "''") + "'"
    $repl = '${1}' + $quoted.Replace('$', '$$')
    if ($block -match '(?s)^\s*-\s*\{') {
        return [regex]::Replace($block, '(?i)(\bname\s*:\s*)("(?:[^"\\]|\\.)*"|''(?:[^'']|'''')*''|[^,}]*)', $repl, 1)
    }
    return [regex]::Replace($block, '(?im)^(\s*(?:-\s*)?name\s*:\s*).*$', $repl, 1)
}

function Convert-SubscriptionToNodes([string]$content) {
    $stat = @{ vless = 0; vmess = 0; trojan = 0; ss = 0; hysteria2 = 0; tuic = 0; info = 0; bad = 0 }
    $nodes = New-Object System.Collections.ArrayList

    $text = $content
    if ($text -notmatch '(?m)^proxies\s*:') {
        $decoded = ConvertFrom-Base64Text $text
        if ($decoded -and $decoded -match '://') { $text = $decoded }
    }
    $text = $text -replace '(?<=\S)[ \t]+(?=(?:vless|vmess|trojan|ss|ssr|hysteria2?|hy2|tuic)://)', "`n"
    $isYaml = $text -match '(?m)^proxies\s*:'
    $skipPattern = '(剩余流量|距离下次重置|套餐到期|到期时间|过期时间|官网|订阅地址|客服|防失联|通知|公告)'

    if ($isYaml) {
        $blocks = @(Get-YamlProxyBlocks $text)
        $used = @{}
        foreach ($block in $blocks) {
            $meta = Get-YamlProxyMeta $block
            $name = $meta.Name
            if (-not $name) { $name = "$($meta.Type)-$($nodes.Count + 1)" }
            $name = ($name -replace '[\r\n\t]+', ' ').Trim()
            if ($used.ContainsKey($name)) {
                $base = $name
                $suffix = 1
                while ($used.ContainsKey($name)) { $suffix++; $name = "$base [$suffix]" }
                $block = Set-YamlProxyName $block $name
            }
            $used[$name] = $true
            if ($stat.ContainsKey($meta.Type)) { $stat[$meta.Type]++ }
            [void]$nodes.Add([pscustomobject]@{
                Name = $name; Protocol = $meta.Protocol; Server = $meta.Server; Port = $meta.Port; Yaml = $block; Link = ''
            })
        }
    } else {
        $lines = @($text -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -match '^(vless|vmess|trojan|ss|ssr|hysteria2?|hy2|tuic)://' })
        if ($lines.Count -eq 0) { throw '订阅里没有识别到节点链接；如果返回的是网页或错误文本，请先运行订阅体检。' }
        $usedNames = @{}

        foreach ($line in $lines) {
            $scheme = ([regex]::Match($line, '^([^:]+)://')).Groups[1].Value.ToLowerInvariant()
            if ($scheme -eq 'hy2') { $scheme = 'hysteria2' }
            $name = ''
            $hashIndex = $line.IndexOf('#')
            if ($hashIndex -ge 0) { $name = Decode-Uri $line.Substring($hashIndex + 1) }
            $name = ($name -replace '[\r\n\t]+', ' ').Trim()
            if ($name -match $skipPattern) { $stat.info++; continue }

            $sb = New-Object System.Text.StringBuilder
            try {
                $u = $null
                $vmess = $null
                if ($scheme -eq 'vmess') {
                    $encoded = $line.Substring(8).Split('#')[0]
                    $json = ConvertFrom-Base64Text $encoded
                    if (-not $json) { throw 'vmess Base64 解码失败' }
                    $vmess = $json | ConvertFrom-Json
                    if (-not $name -and $vmess.ps) { $name = [string]$vmess.ps }
                } elseif ($scheme -eq 'ss' -and $line.Substring(5).Split('#')[0] -notmatch '@') {
                    $ssBody = $line.Substring(5).Split('#')[0].Split('?')[0]
                    $ssDecoded = ConvertFrom-Base64Text $ssBody
                    if (-not $ssDecoded) { throw 'ss Base64 解码失败' }
                    $u = [Uri]('ss://' + $ssDecoded.Split('#')[0])
                } elseif ($scheme -ne 'ssr') {
                    $u = [Uri]($line.Split('#')[0])
                }

                if (-not $name) {
                    if ($u) { $name = "$($u.Host):$($u.Port)" } else { $name = "$scheme-$($usedNames.Count + 1)" }
                }
                $baseName = $name
                $suffix = 1
                while ($usedNames.ContainsKey($name)) { $suffix++; $name = "$baseName [$suffix]" }
                $usedNames[$name] = $true

                $query = if ($u) { Get-Query $u.Query } else { @{} }
                if ($u -and ($u.Port -lt 1 -or $u.Port -gt 65535)) { throw '端口无效' }

                $protocol = $scheme
                $serverAddr = if ($u) { $u.Host } else { '' }
                $serverPort = if ($u) { $u.Port } else { 0 }

                switch ($scheme) {
                    'vless' {
                        $network = (Q $query 'type' 'tcp').ToLowerInvariant()
                        $security = (Q $query 'security' 'none').ToLowerInvariant()
                        $serverName = Q $query 'sni' (Q $query 'servername' (Q $query 'peer' ''))
                        $uuid = Decode-Uri $u.UserInfo
                        if (-not $uuid) { throw '缺少 UUID' }
                        if ($security -eq 'reality' -and -not (Q $query 'pbk')) { throw 'REALITY 节点缺少 public-key' }
                        [void]$sb.AppendLine("  - name: $(Y $name)")
                        [void]$sb.AppendLine("    type: vless")
                        [void]$sb.AppendLine("    server: $(Y $u.Host)`n    port: $($u.Port)")
                        [void]$sb.AppendLine("    uuid: $(Y $uuid)")
                        [void]$sb.AppendLine("    udp: true`n    skip-cert-verify: true")
                        if ($security -in @('tls', 'reality')) { [void]$sb.AppendLine('    tls: true') }
                        if ($serverName) { [void]$sb.AppendLine("    servername: $(Y $serverName)") }
                        if (Q $query 'flow') { [void]$sb.AppendLine("    flow: $(Y (Q $query 'flow'))") }
                        [void]$sb.AppendLine("    client-fingerprint: $(Y (Q $query 'fp' 'chrome'))")
                        if ($security -eq 'reality') {
                            [void]$sb.AppendLine("    reality-opts:`n      public-key: $(Y (Q $query 'pbk'))")
                            if (Q $query 'sid') { [void]$sb.AppendLine("      short-id: $(Y (Q $query 'sid'))") }
                            $protocol = 'vless-reality'
                        }
                        [void]$sb.AppendLine("    network: $(Y $network)")
                        if ($network -eq 'ws') {
                            [void]$sb.AppendLine("    ws-opts:`n      path: $(Y (Q $query 'path' '/'))")
                            if (Q $query 'host') { [void]$sb.AppendLine("      headers:`n        Host: $(Y (Q $query 'host'))") }
                        }
                        if ($network -eq 'grpc') { [void]$sb.AppendLine("    grpc-opts:`n      grpc-service-name: $(Y (Q $query 'serviceName' ''))") }
                        $stat.vless++
                    }
                    'vmess' {
                        $network = if ($vmess.net) { [string]$vmess.net } else { 'tcp' }
                        $aid = if ($null -ne $vmess.aid -and "$($vmess.aid)" -ne '') { [int]$vmess.aid } else { 0 }
                        if (-not $vmess.add -or -not $vmess.id) { throw 'vmess 缺少地址或 UUID' }
                        $serverAddr = [string]$vmess.add
                        $serverPort = [int]$vmess.port
                        if ($serverPort -lt 1 -or $serverPort -gt 65535) { throw '端口无效' }
                        [void]$sb.AppendLine("  - name: $(Y $name)")
                        [void]$sb.AppendLine("    type: vmess")
                        [void]$sb.AppendLine("    server: $(Y $vmess.add)`n    port: $serverPort")
                        [void]$sb.AppendLine("    uuid: $(Y $vmess.id)`n    alterId: $aid`n    cipher: $(Y $(if ($vmess.scy) { $vmess.scy } else { 'auto' }))")
                        [void]$sb.AppendLine('    udp: true`n    skip-cert-verify: true')
                        if ("$($vmess.tls)" -match '^(?i:tls|true)$') {
                            [void]$sb.AppendLine('    tls: true')
                            if ($vmess.sni) { [void]$sb.AppendLine("    servername: $(Y $vmess.sni)") }
                        }
                        [void]$sb.AppendLine("    network: $(Y $network)")
                        if ($network -eq 'ws') {
                            [void]$sb.AppendLine("    ws-opts:`n      path: $(Y $(if ($vmess.path) { $vmess.path } else { '/' }))")
                            if ($vmess.host) { [void]$sb.AppendLine("      headers:`n        Host: $(Y $vmess.host)") }
                        }
                        if ($network -eq 'grpc') { [void]$sb.AppendLine("    grpc-opts:`n      grpc-service-name: $(Y $vmess.path)") }
                        $stat.vmess++
                    }
                    'trojan' {
                        $network = (Q $query 'type' 'tcp').ToLowerInvariant()
                        [void]$sb.AppendLine("  - name: $(Y $name)")
                        [void]$sb.AppendLine('    type: trojan')
                        [void]$sb.AppendLine("    server: $(Y $u.Host)`n    port: $($u.Port)")
                        [void]$sb.AppendLine("    password: $(Y (Decode-Uri $u.UserInfo))")
                        if (Q $query 'sni') { [void]$sb.AppendLine("    sni: $(Y (Q $query 'sni'))") }
                        [void]$sb.AppendLine("    udp: true`n    skip-cert-verify: true`n    network: $(Y $network)")
                        if ($network -eq 'ws') {
                            [void]$sb.AppendLine("    ws-opts:`n      path: $(Y (Q $query 'path' '/'))")
                            if (Q $query 'host') { [void]$sb.AppendLine("      headers:`n        Host: $(Y (Q $query 'host'))") }
                        }
                        if ($network -eq 'grpc') { [void]$sb.AppendLine("    grpc-opts:`n      grpc-service-name: $(Y (Q $query 'serviceName' ''))") }
                        $stat.trojan++
                    }
                    'ss' {
                        $userInfo = Decode-Uri $u.UserInfo
                        $decodedUser = ConvertFrom-Base64Text $userInfo
                        if ($decodedUser -and $decodedUser -match '^[^:]+:\S') { $userInfo = $decodedUser }
                        if ($userInfo -notmatch ':') { throw 'ss 缺少加密方式或密码' }
                        $method = $userInfo.Split(':', 2)[0]
                        $password = $userInfo.Split(':', 2)[1]
                        [void]$sb.AppendLine("  - name: $(Y $name)")
                        [void]$sb.AppendLine('    type: ss')
                        [void]$sb.AppendLine("    server: $(Y $u.Host)`n    port: $($u.Port)")
                        [void]$sb.AppendLine("    cipher: $(Y $method)`n    password: $(Y $password)")
                        [void]$sb.AppendLine('    udp: true')
                        $stat.ss++
                    }
                    'hysteria2' {
                        $password = Decode-Uri $u.UserInfo
                        if ($password.Contains(':')) { $password = $password.Split(':', 2)[1] }
                        [void]$sb.AppendLine("  - name: $(Y $name)")
                        [void]$sb.AppendLine('    type: hysteria2')
                        [void]$sb.AppendLine("    server: $(Y $u.Host)`n    port: $($u.Port)")
                        [void]$sb.AppendLine("    password: $(Y $password)")
                        if (Q $query 'sni') { [void]$sb.AppendLine("    sni: $(Y (Q $query 'sni'))") }
                        if (Q $query 'obfs') { [void]$sb.AppendLine("    obfs: $(Y (Q $query 'obfs'))") }
                        if (Q $query 'obfs-password') { [void]$sb.AppendLine("    obfs-password: $(Y (Q $query 'obfs-password'))") }
                        [void]$sb.AppendLine('    skip-cert-verify: true')
                        $stat.hysteria2++
                    }
                    'tuic' {
                        $userInfo = Decode-Uri $u.UserInfo
                        if (-not $userInfo.Contains(':')) { throw 'TUIC 缺少 UUID 或密码' }
                        $uuid = $userInfo.Split(':', 2)[0]
                        $password = $userInfo.Split(':', 2)[1]
                        [void]$sb.AppendLine("  - name: $(Y $name)")
                        [void]$sb.AppendLine('    type: tuic')
                        [void]$sb.AppendLine("    server: $(Y $u.Host)`n    port: $($u.Port)")
                        [void]$sb.AppendLine("    uuid: $(Y $uuid)`n    password: $(Y $password)")
                        [void]$sb.AppendLine("    udp: true`n    skip-cert-verify: true")
                        if (Q $query 'sni') { [void]$sb.AppendLine("    sni: $(Y (Q $query 'sni'))") }
                        if (Q $query 'congestion_control') { [void]$sb.AppendLine("    congestion-controller: $(Y (Q $query 'congestion_control'))") }
                        if (Q $query 'udp_relay_mode') { [void]$sb.AppendLine("    udp-relay-mode: $(Y (Q $query 'udp_relay_mode'))") }
                        if (Q $query 'alpn') {
                            $alpn = @((Q $query 'alpn') -split ',' | ForEach-Object { Y $_.Trim() })
                            [void]$sb.AppendLine("    alpn: [$($alpn -join ', ')]")
                        }
                        $stat.tuic++
                    }
                    default { throw '不支持的协议：' + $scheme }
                }
                [void]$nodes.Add([pscustomobject]@{
                    Name = $name; Protocol = $protocol; Server = $serverAddr; Port = $serverPort; Yaml = $sb.ToString().TrimEnd(); Link = $line
                })
            } catch {
                $stat.bad++
            }
        }
        if ($nodes.Count -eq 0) { throw "所有节点都解析失败（信息节点 $($stat.info) 个，格式错误 $($stat.bad) 个）" }
    }

    return [pscustomobject]@{ IsYaml = $isYaml; Nodes = @($nodes); Stats = $stat }
}

function Get-SubscriptionText([string]$Root, [string]$Url = '', [string]$InFile = '', [string]$CachePath = '', $CancelFlag = $null) {
    # 成功标准：拿到内容且能解析出 >0 个节点。UA 逐个试（每个 15 秒），都不行再回退缓存。
    # 返回 Content/Source/Notes/UserInfo/Parsed（Parsed 为已解析结果，调用方可直接用，避免重复解析）。
    $notes = New-Object System.Collections.ArrayList
    $content = ''
    $source = ''
    $userInfo = $null
    $parsed = $null
    $subUrl = $Url
    if (-not $CachePath) { $CachePath = Join-Path $Root '订阅缓存.txt' }
    if (-not $InFile -and -not $subUrl) {
        $cfgPath = Join-Path $Root 'nodeConfig.json'
        if (Test-Path -LiteralPath $cfgPath) {
            try {
                $cfg = Get-Content -LiteralPath $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json
                $item = $cfg.subItem | Where-Object { $_.enabled -and $_.url } | Select-Object -First 1
                if ($item) { $subUrl = [string]$item.url }
            } catch {
                [void]$notes.Add('读取 nodeConfig.json 失败：' + $_.Exception.Message)
            }
        }
    }
    if ($InFile) {
        if (-not (Test-Path -LiteralPath $InFile)) { throw "文件不存在：$InFile" }
        $content = [IO.File]::ReadAllText($InFile, [Text.Encoding]::UTF8)
        $parsed = Convert-SubscriptionToNodes -Content $content
        $source = 'file'
        [void]$notes.Add("从文件读取：$InFile")
    } elseif ($subUrl) {
        [void]$notes.Add("下载订阅：$(Get-SafeUrl $subUrl)")
        $lastError = ''
        foreach ($ua in @('clash-verge/v1.6.6', 'clash.meta/v1.19.36', 'v2rayN/6.60')) {
            if ($CancelFlag -and $CancelFlag.Stop) { throw '拉取已取消' }
            $current = Get-HttpContent $subUrl $ua 15000 $CancelFlag
            if ($current.Cancelled) { throw '拉取已取消' }
            if (-not $current.Ok) {
                $lastError = $current.Error
                [void]$notes.Add("UA $ua 下载失败：$($current.Error)")
                Start-Sleep -Milliseconds 400
                continue
            }
            if ([string]::IsNullOrWhiteSpace($current.Body)) {
                $lastError = "HTTP $($current.Status) 但内容为空"
                [void]$notes.Add("UA $ua 返回空内容，换下一个 UA")
                continue
            }
            try {
                $tryParsed = Convert-SubscriptionToNodes -Content $current.Body
                if (@($tryParsed.Nodes).Count -eq 0) { throw '解析出 0 个节点' }
            } catch {
                # 机场可能返回 HTML 错误页/验证页：HTTP 200 不算成功，继续试下一个 UA
                $lastError = $_.Exception.Message
                [void]$notes.Add("UA $ua 返回内容无法解析（$($_.Exception.Message)），换下一个 UA")
                continue
            }
            $content = $current.Body
            $parsed = $tryParsed
            $userInfo = $current.UserInfo
            $source = 'url'
            [void]$notes.Add("收到 $([Text.Encoding]::UTF8.GetByteCount($content)) 字节（UA：$ua）")
            # 拉取成功后更新缓存，断网回退时尽量新
            try {
                [IO.File]::WriteAllText($CachePath, $content, (New-Object Text.UTF8Encoding($false)))
            } catch {
                [void]$notes.Add('更新订阅缓存失败：' + $_.Exception.Message)
            }
            break
        }
        if (-not $content -and $lastError) {
            [void]$notes.Add("订阅下载失败：$lastError")
        }
    }
    if ([string]::IsNullOrWhiteSpace($content)) {
        if ((Test-Path -LiteralPath $CachePath) -and (Get-Item -LiteralPath $CachePath).Length -gt 0) {
            $cacheItem = Get-Item -LiteralPath $CachePath
            $cacheText = [IO.File]::ReadAllText($CachePath, [Text.Encoding]::UTF8)
            try {
                $cacheParsed = Convert-SubscriptionToNodes -Content $cacheText
                if (@($cacheParsed.Nodes).Count -eq 0) { throw '解析出 0 个节点' }
                $content = $cacheText
                $parsed = $cacheParsed
                $source = 'cache'
                [void]$notes.Add("改用历史缓存（$($cacheItem.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))，不代表节点当前仍有效）")
            } catch {
                [void]$notes.Add('历史缓存也无法解析：' + $_.Exception.Message)
            }
        }
    }
    if ([string]::IsNullOrWhiteSpace($content)) {
        throw '没有可用订阅内容。请从机场面板重新复制链接，或用 -Url / -InFile 指定。'
    }
    return [pscustomobject]@{ Content = $content; Source = $source; Notes = @($notes); UserInfo = $userInfo; Parsed = $parsed }
}

function New-CoreConfigText([object[]]$Nodes, [int]$MixedPort, [int]$ApiPort, [string]$Secret = '', [string]$ProxyUser = '', [string]$ProxyPass = '') {
    $head = "mixed-port: $MixedPort`r`nallow-lan: false`r`nmode: global`r`nlog-level: warning`r`nipv6: false`r`nexternal-controller: 127.0.0.1:$ApiPort`r`nunified-delay: true`r`ntcp-concurrent: true`r`n"
    if ($Secret) { $head += "secret: $(Y $Secret)`r`n" }
    if ($ProxyUser -and $ProxyPass) { $head += "authentication:`r`n  - $(Y ($ProxyUser + ':' + $ProxyPass))`r`n" }
    $blocks = @($Nodes | ForEach-Object { [string]$_.Yaml })
    return $head + "proxies:`r`n" + ($blocks -join "`r`n") + "`r`n"
}

function Get-CoreProxyNames([string]$ApiBase) {
    $all = Invoke-CoreApi 'GET' "$ApiBase/proxies"
    $reserved = @('DIRECT', 'REJECT', 'GLOBAL', 'PASS', 'COMPATIBLE', 'PASS-RULE', 'REJECT-DROP')
    $properties = @($all.proxies.PSObject.Properties | Where-Object {
        $_.Name -notin $reserved -and $_.Value.PSObject.Properties.Name -notcontains 'all'
    })
    return @($properties | ForEach-Object { $_.Name })
}
