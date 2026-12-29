# nodesCatch.ps1 - 节点自动测速工具 V2.2 (WinForms)
# V2.2：两阶段测速（延迟并发+前N名测速）、curl 早停、订阅链接遮罩、内核鉴权、设置记忆等
# 支持 VLESS-REALITY / Hysteria2 / TUIC / VLESS / VMess / Trojan / Shadowsocks
# 由 nodesCatch.exe 启动器调用；测速后端使用 mihomo（clash-nodes.exe）。

param(
    [switch]$NoAutoFetch
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
[System.Windows.Forms.Application]::SetCompatibleTextRenderingDefault($false)

$Root = Split-Path -Parent $MyInvocation.MyCommand.Definition
$Core = Join-Path $Root 'clash-nodes.exe'
$CoreLib = Join-Path $Root 'nodescatch_core.ps1'
$ConfigPath = Join-Path $Root 'nodeConfig.json'

if (-not (Test-Path -LiteralPath $CoreLib)) {
    [System.Windows.Forms.MessageBox]::Show("缺少核心库：$CoreLib", 'nodesCatch', 'OK', 'Error') | Out-Null
    exit 1
}
. $CoreLib

# 单实例（互斥名保留 V21，避免新旧版本同时运行）
$createdNew = $false
$script:Mutex = New-Object System.Threading.Mutex($true, 'Local\NodesCatchGuiV21', [ref]$createdNew)
if (-not $createdNew) {
    [System.Windows.Forms.MessageBox]::Show('节点自动测速工具已经在运行。', 'nodesCatch', 'OK', 'Information') | Out-Null
    exit 0
}

# ---------- 颜色 / 字体 ----------
$ColHeaderBg = [Drawing.Color]::FromArgb(15, 23, 42)
$ColHeaderSub = [Drawing.Color]::FromArgb(148, 163, 184)
$ColAccent = [Drawing.Color]::FromArgb(37, 99, 235)
$ColGreen = [Drawing.Color]::FromArgb(22, 163, 74)
$ColRed = [Drawing.Color]::FromArgb(220, 38, 38)
$ColSlate = [Drawing.Color]::FromArgb(100, 116, 139)
$ColText = [Drawing.Color]::FromArgb(30, 41, 59)
$ColMuted = [Drawing.Color]::FromArgb(100, 116, 139)
$ColBorder = [Drawing.Color]::FromArgb(226, 232, 240)
$ColWhite = [Drawing.Color]::White
$script:UiFont = New-Object Drawing.Font('Microsoft YaHei UI', 9)
$script:UiFontSmall = New-Object Drawing.Font('Microsoft YaHei UI', 8.5)
$script:BoldFont = New-Object Drawing.Font('Microsoft YaHei UI', 8.5, [Drawing.FontStyle]::Bold)
$script:HeaderFont = New-Object Drawing.Font('Microsoft YaHei UI', 13, [Drawing.FontStyle]::Bold)
$script:ButtonFont = New-Object Drawing.Font('Microsoft YaHei UI', 9, [Drawing.FontStyle]::Bold)
$script:LogFont = New-Object Drawing.Font('Consolas', 9)
$script:MonoFont = New-Object Drawing.Font('Consolas', 9)

# ---------- 界面多语言 ----------
$script:LangCode = 'zh-CN'
$script:LangTable = @{
    'zh-CN' = @{ Title = '节点自动测速工具(nodesCatch) - V2.2'; AppTitle = '节点自动测速工具'; SubTitle = 'nodesCatch V2.2  ·  mihomo 内核  ·  支持 VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = '订阅链接'; Show = '显示'; Hide = '隐藏'; Fetch = '拉取节点'; Filter = '筛选'; SelectAll = '全选'; SkipSpeed = '仅测延迟'; Size = '测速大小'; Timeout = '延迟超时'; Sec = '秒'; TopN = '测速前'; TopUnit = '名'; Start = '开始测速'; Stop = '停止'; Export = '导出结果'; ColSel = '选'; ColName = '节点名称'; ColProto = '协议'; ColServer = '服务器'; ColPort = '端口'; ColDelay = '延迟(ms)'; ColSpeed = '速度(MB/s)'; ColStatus = '状态'; CopyNode = '复制此节点'; Ready = '就绪' }
    'zh-TW' = @{ Title = '節點自動測速工具(nodesCatch) - V2.2'; AppTitle = '節點自動測速工具'; SubTitle = 'nodesCatch V2.2  ·  mihomo 內核  ·  支援 VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = '訂閱連結'; Show = '顯示'; Hide = '隱藏'; Fetch = '拉取節點'; Filter = '篩選'; SelectAll = '全選'; SkipSpeed = '僅測延遲'; Size = '測速大小'; Timeout = '延遲逾時'; Sec = '秒'; TopN = '測速前'; TopUnit = '名'; Start = '開始測速'; Stop = '停止'; Export = '匯出結果'; ColSel = '選'; ColName = '節點名稱'; ColProto = '協議'; ColServer = '伺服器'; ColPort = '連接埠'; ColDelay = '延遲(ms)'; ColSpeed = '速度(MB/s)'; ColStatus = '狀態'; CopyNode = '複製此節點'; Ready = '就緒' }
    'en' = @{ Title = 'Node Speed Test (nodesCatch) - V2.2'; AppTitle = 'Node Speed Test'; SubTitle = 'nodesCatch V2.2  ·  mihomo core  ·  Supports VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = 'Subscription URL'; Show = 'Show'; Hide = 'Hide'; Fetch = 'Fetch Nodes'; Filter = 'Filter'; SelectAll = 'Select All'; SkipSpeed = 'Latency Only'; Size = 'Test Size'; Timeout = 'Latency Timeout'; Sec = 's'; TopN = 'Speed-test Top'; TopUnit = 'nodes'; Start = 'Start Test'; Stop = 'Stop'; Export = 'Export Results'; ColSel = 'Sel'; ColName = 'Node Name'; ColProto = 'Protocol'; ColServer = 'Server'; ColPort = 'Port'; ColDelay = 'Latency (ms)'; ColSpeed = 'Speed (MB/s)'; ColStatus = 'Status'; CopyNode = 'Copy This Node'; Ready = 'Ready' }
    'ja' = @{ Title = 'ノード自動速度テスト (nodesCatch) - V2.2'; AppTitle = 'ノード自動速度テスト'; SubTitle = 'nodesCatch V2.2  ·  mihomo コア  ·  VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks 対応'; Url = 'サブスクリプションURL'; Show = '表示'; Hide = '非表示'; Fetch = 'ノード取得'; Filter = 'フィルター'; SelectAll = 'すべて選択'; SkipSpeed = '遅延のみ'; Size = 'テストサイズ'; Timeout = '遅延タイムアウト'; Sec = '秒'; TopN = '速度テスト上位'; TopUnit = '件'; Start = 'テスト開始'; Stop = '停止'; Export = '結果をエクスポート'; ColSel = '選択'; ColName = 'ノード名'; ColProto = 'プロトコル'; ColServer = 'サーバー'; ColPort = 'ポート'; ColDelay = '遅延(ms)'; ColSpeed = '速度(MB/s)'; ColStatus = '状態'; CopyNode = 'このノードをコピー'; Ready = '準備完了' }
    'ko' = @{ Title = '노드 자동 속도 테스트 (nodesCatch) - V2.2'; AppTitle = '노드 자동 속도 테스트'; SubTitle = 'nodesCatch V2.2  ·  mihomo 코어  ·  VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks 지원'; Url = '구독 링크'; Show = '표시'; Hide = '숨기기'; Fetch = '노드 가져오기'; Filter = '필터'; SelectAll = '모두 선택'; SkipSpeed = '지연만 측정'; Size = '테스트 크기'; Timeout = '지연 제한 시간'; Sec = '초'; TopN = '속도 측정 상위'; TopUnit = '개'; Start = '테스트 시작'; Stop = '중지'; Export = '결과 내보내기'; ColSel = '선택'; ColName = '노드 이름'; ColProto = '프로토콜'; ColServer = '서버'; ColPort = '포트'; ColDelay = '지연(ms)'; ColSpeed = '속도(MB/s)'; ColStatus = '상태'; CopyNode = '이 노드 복사'; Ready = '준비 완료' }
    'de' = @{ Title = 'Knoten-Geschwindigkeitstest (nodesCatch) - V2.2'; AppTitle = 'Knoten-Geschwindigkeitstest'; SubTitle = 'nodesCatch V2.2  ·  mihomo-Kern  ·  Unterstützt VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = 'Abo-Link'; Show = 'Anzeigen'; Hide = 'Ausblenden'; Fetch = 'Knoten laden'; Filter = 'Filter'; SelectAll = 'Alle auswählen'; SkipSpeed = 'Nur Latenz'; Size = 'Testgröße'; Timeout = 'Latenz-Timeout'; Sec = 's'; TopN = 'Speedtest Top'; TopUnit = 'Knoten'; Start = 'Test starten'; Stop = 'Stopp'; Export = 'Ergebnisse exportieren'; ColSel = 'Ausw.'; ColName = 'Knotenname'; ColProto = 'Protokoll'; ColServer = 'Server'; ColPort = 'Port'; ColDelay = 'Latenz (ms)'; ColSpeed = 'Geschwindigkeit (MB/s)'; ColStatus = 'Status'; CopyNode = 'Diesen Knoten kopieren'; Ready = 'Bereit' }
    'fr' = @{ Title = 'Test de vitesse des nœuds (nodesCatch) - V2.2'; AppTitle = 'Test de vitesse des nœuds'; SubTitle = 'nodesCatch V2.2  ·  noyau mihomo  ·  Prend en charge VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = 'Lien d''abonnement'; Show = 'Afficher'; Hide = 'Masquer'; Fetch = 'Récupérer les nœuds'; Filter = 'Filtre'; SelectAll = 'Tout sélectionner'; SkipSpeed = 'Latence uniquement'; Size = 'Taille du test'; Timeout = 'Délai de latence'; Sec = 's'; TopN = 'Test de vitesse : top'; TopUnit = 'nœuds'; Start = 'Démarrer le test'; Stop = 'Arrêter'; Export = 'Exporter les résultats'; ColSel = 'Sél.'; ColName = 'Nom du nœud'; ColProto = 'Protocole'; ColServer = 'Serveur'; ColPort = 'Port'; ColDelay = 'Latence (ms)'; ColSpeed = 'Vitesse (Mo/s)'; ColStatus = 'État'; CopyNode = 'Copier ce nœud'; Ready = 'Prêt' }
    'es' = @{ Title = 'Prueba de velocidad de nodos (nodesCatch) - V2.2'; AppTitle = 'Prueba de velocidad de nodos'; SubTitle = 'nodesCatch V2.2  ·  núcleo mihomo  ·  Compatible con VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = 'Enlace de suscripción'; Show = 'Mostrar'; Hide = 'Ocultar'; Fetch = 'Obtener nodos'; Filter = 'Filtro'; SelectAll = 'Seleccionar todo'; SkipSpeed = 'Solo latencia'; Size = 'Tamaño de prueba'; Timeout = 'Tiempo límite de latencia'; Sec = 's'; TopN = 'Prueba de velocidad: top'; TopUnit = 'nodos'; Start = 'Iniciar prueba'; Stop = 'Detener'; Export = 'Exportar resultados'; ColSel = 'Sel.'; ColName = 'Nombre del nodo'; ColProto = 'Protocolo'; ColServer = 'Servidor'; ColPort = 'Puerto'; ColDelay = 'Latencia (ms)'; ColSpeed = 'Velocidad (MB/s)'; ColStatus = 'Estado'; CopyNode = 'Copiar este nodo'; Ready = 'Listo' }
    'pt' = @{ Title = 'Teste de velocidade de nós (nodesCatch) - V2.2'; AppTitle = 'Teste de velocidade de nós'; SubTitle = 'nodesCatch V2.2  ·  núcleo mihomo  ·  Suporta VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = 'Link de assinatura'; Show = 'Mostrar'; Hide = 'Ocultar'; Fetch = 'Buscar nós'; Filter = 'Filtro'; SelectAll = 'Selecionar tudo'; SkipSpeed = 'Somente latência'; Size = 'Tamanho do teste'; Timeout = 'Tempo limite de latência'; Sec = 's'; TopN = 'Teste de velocidade: top'; TopUnit = 'nós'; Start = 'Iniciar teste'; Stop = 'Parar'; Export = 'Exportar resultados'; ColSel = 'Sel.'; ColName = 'Nome do nó'; ColProto = 'Protocolo'; ColServer = 'Servidor'; ColPort = 'Porta'; ColDelay = 'Latência (ms)'; ColSpeed = 'Velocidade (MB/s)'; ColStatus = 'Status'; CopyNode = 'Copiar este nó'; Ready = 'Pronto' }
    'ru' = @{ Title = 'Тест скорости узлов (nodesCatch) - V2.2'; AppTitle = 'Тест скорости узлов'; SubTitle = 'nodesCatch V2.2  ·  ядро mihomo  ·  Поддерживает VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = 'Ссылка подписки'; Show = 'Показать'; Hide = 'Скрыть'; Fetch = 'Получить узлы'; Filter = 'Фильтр'; SelectAll = 'Выбрать все'; SkipSpeed = 'Только задержка'; Size = 'Размер теста'; Timeout = 'Тайм-аут задержки'; Sec = 'с'; TopN = 'Тест скорости: топ'; TopUnit = 'узлов'; Start = 'Начать тест'; Stop = 'Стоп'; Export = 'Экспорт результатов'; ColSel = 'Выб.'; ColName = 'Имя узла'; ColProto = 'Протокол'; ColServer = 'Сервер'; ColPort = 'Порт'; ColDelay = 'Задержка (мс)'; ColSpeed = 'Скорость (МБ/с)'; ColStatus = 'Статус'; CopyNode = 'Копировать этот узел'; Ready = 'Готово' }
}
function T([string]$key) {
    $tbl = $script:LangTable[$script:LangCode]
    if ($tbl -and $tbl.ContainsKey($key)) { return [string]$tbl[$key] }
    if ($script:LangTable['zh-CN'].ContainsKey($key)) { return [string]$script:LangTable['zh-CN'][$key] }
    return $key
}

# ---------- 初始配置 ----------
$script:InitUrl = ''
$script:InitTimeout = 8
$script:Nodes = @()
$script:RowMap = @{}
$script:Busy = $false
$script:Mode = ''
$script:PS = $null
$script:Handle = $null
$script:Rs = $null
$script:Sync = $null
$script:Timer = $null
$script:GridUpdating = $false
$script:Processed = 0
$script:DoneEvent = $null
$script:WorkerError = ''
$script:SortCol = ''
$script:SortDesc = $true
$script:LowSpeed = 0.5
$script:SkipSpeed = $false
$script:InitSizeMB = 5
$script:InitSkipSpeed = $false
$script:InitFilter = ''
$script:InitLang = 'zh-CN'
$script:InitTopN = 15
$script:InitWinW = 0
$script:InitWinH = 0
$script:InitWinX = -1
$script:InitWinY = -1
$script:PendingFetchUrl = ''
$script:PrevResults = @{}
$script:HistoryLoaded = $false

if (Test-Path -LiteralPath $ConfigPath) {
    try {
        $cfg = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $sub = @($cfg.subItem | Where-Object { $_.enabled -and $_.url }) | Select-Object -First 1
        if ($sub) { $script:InitUrl = [string]$sub.url }
        if ($cfg.Timeout) {
            $t = 0
            if ([int]::TryParse([string]$cfg.Timeout, [ref]$t) -and $t -ge 1 -and $t -le 60) { $script:InitTimeout = $t }
        }
        if ($cfg.LowSpeed) {
            $ls = 0.0
            if ([double]::TryParse([string]$cfg.LowSpeed, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$ls) -and $ls -ge 0) { $script:LowSpeed = $ls }
        }
        if ($cfg.uiSettings) {
            $ui = $cfg.uiSettings
            $iv = 0
            if ($null -ne $ui.sizeMB -and [int]::TryParse([string]$ui.sizeMB, [ref]$iv) -and $iv -ge 1 -and $iv -le 100) { $script:InitSizeMB = $iv }
            if ($null -ne $ui.topN -and [int]::TryParse([string]$ui.topN, [ref]$iv) -and $iv -ge 1 -and $iv -le 100) { $script:InitTopN = $iv }
            if ($null -ne $ui.skipSpeed) { $script:InitSkipSpeed = [bool]$ui.skipSpeed }
            if ($ui.filter) { $script:InitFilter = [string]$ui.filter }
            if ($ui.Language -and $script:LangTable.ContainsKey([string]$ui.Language)) { $script:InitLang = [string]$ui.Language }
            if ($null -ne $ui.winW -and [int]::TryParse([string]$ui.winW, [ref]$iv) -and $iv -ge 1120) { $script:InitWinW = $iv }
            if ($null -ne $ui.winH -and [int]::TryParse([string]$ui.winH, [ref]$iv) -and $iv -ge 720) { $script:InitWinH = $iv }
            if ($null -ne $ui.winX -and [int]::TryParse([string]$ui.winX, [ref]$iv)) { $script:InitWinX = $iv }
            if ($null -ne $ui.winY -and [int]::TryParse([string]$ui.winY, [ref]$iv)) { $script:InitWinY = $iv }
        }
    } catch { }
}

if ($script:LangTable.ContainsKey($script:InitLang)) { $script:LangCode = $script:InitLang }

# ---------- 辅助函数 ----------
function New-FlatButton([string]$text, [Drawing.Color]$backColor, [int]$width) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text
    $b.Size = New-Object Drawing.Size($width, 32)
    $b.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $b.FlatAppearance.BorderSize = 0
    $b.BackColor = $backColor
    $b.ForeColor = [Drawing.Color]::White
    $b.Font = $script:ButtonFont
    $b.Cursor = [System.Windows.Forms.Cursors]::Hand
    $b.TabStop = $false
    return $b
}

function New-GhostButton([string]$text, [int]$width) {
    $b = New-FlatButton $text $ColWhite $width
    $b.ForeColor = [Drawing.Color]::FromArgb(51, 65, 85)
    $b.FlatAppearance.BorderSize = 1
    $b.FlatAppearance.BorderColor = [Drawing.Color]::FromArgb(203, 213, 225)
    $b.FlatAppearance.MouseOverBackColor = [Drawing.Color]::FromArgb(241, 245, 249)
    $b.Font = $script:UiFont
    return $b
}

function Get-ProtocolText([string]$p) {
    switch ($p) {
        'vless-reality' { return 'VLESS-REALITY' }
        'vless' { return 'VLESS' }
        'vmess' { return 'VMess' }
        'trojan' { return 'Trojan' }
        'ss' { return 'Shadowsocks' }
        'hysteria2' { return 'Hysteria2' }
        'tuic' { return 'TUIC' }
        default { return $p.ToUpperInvariant() }
    }
}

function Get-ProtocolColor([string]$p) {
    switch ($p) {
        'vless-reality' { return [Drawing.Color]::FromArgb(124, 58, 237) }
        'vless' { return [Drawing.Color]::FromArgb(37, 99, 235) }
        'vmess' { return [Drawing.Color]::FromArgb(71, 85, 105) }
        'trojan' { return [Drawing.Color]::FromArgb(180, 83, 9) }
        'ss' { return [Drawing.Color]::FromArgb(21, 128, 61) }
        'hysteria2' { return [Drawing.Color]::FromArgb(234, 88, 12) }
        'tuic' { return [Drawing.Color]::FromArgb(13, 148, 136) }
        default { return [Drawing.Color]::FromArgb(51, 65, 85) }
    }
}

function Add-Log([string]$message, [string]$level = 'info') {
    $rtb = $script:LogBox
    if (-not $rtb) { return }
    $color = switch ($level) {
        'ok' { [Drawing.Color]::FromArgb(74, 222, 128) }
        'fail' { [Drawing.Color]::FromArgb(248, 113, 113) }
        'step' { [Drawing.Color]::FromArgb(56, 189, 248) }
        'warn' { [Drawing.Color]::FromArgb(251, 191, 36) }
        default { [Drawing.Color]::FromArgb(203, 213, 225) }
    }
    $line = '[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $message
    $rtb.SelectionStart = $rtb.TextLength
    $rtb.SelectionLength = 0
    $rtb.SelectionColor = $color
    $rtb.AppendText($line + "`r`n")
    $rtb.SelectionColor = $rtb.ForeColor
    $rtb.ScrollToCaret()
}

function Set-Status([string]$text) {
    if ($script:StatusLabel) { $script:StatusLabel.Text = $text }
}

function Update-Counts {
    $nodes = @($script:Nodes)
    $total = $nodes.Count
    $selected = @($nodes | Where-Object { $_.Selected }).Count
    $available = @($nodes | Where-Object { $_.State -ne 'idle' -and $_.State -ne 'testing' -and $_.State -ne 'timeout' -and $null -ne $_.Delay -and [int]$_.Delay -gt 0 }).Count
    $measured = @($nodes | Where-Object { $null -ne $_.Speed }).Count
    if ($script:CountLabel) {
        $script:CountLabel.Text = "节点 $total · 已选 $selected · 延迟可用 $available · 已测速 $measured"
    }
}

function Update-UiState {
    $busy = [bool]$script:Busy
    $script:FetchBtn.Enabled = -not $busy
    $script:UrlBox.Enabled = -not $busy
    $script:StartBtn.Enabled = (-not $busy) -and (@($script:Nodes).Count -gt 0)
    $script:StopBtn.Enabled = $busy
    if ($script:ShowUrlBtn) { $script:ShowUrlBtn.Enabled = -not $busy }
    if ($script:TopNum) { $script:TopNum.Enabled = -not $busy }
    $script:ExportBtn.Enabled = (@($script:Nodes | Where-Object { $_.State -ne 'idle' -and $_.State -ne 'testing' })).Count -gt 0
    $script:SkipChk.Enabled = -not $busy
    $script:SizeNum.Enabled = -not $busy
    $script:TimeoutNum.Enabled = -not $busy
}

# 表格用 GDI 绘制，微软雅黑没有 emoji / 键帽 / 国旗字形，硬画会吃掉后面的汉字。
# 这里把无法显示的字符换成纯文本：国旗 🇯🇵 → JP、键帽 9️⃣ → 9，其余 emoji 直接去掉。
# 只影响界面显示，节点真实名称（用于 mihomo API、YAML、导出）保持不变。
# 节点名里的国旗（区域指示符）在 Windows 上画不出来，这里解析成两位国家代码，
# 再由 Get-FlagImage 取一张真实国旗小图，显示在名称左边的「国旗」列。
$script:FlagDir = Join-Path $Root 'flags'
$script:FlagCache = @{}
# 香港用区旗、台湾用中华民国旗帜（flags\hk.png / flags\tw.png）；澳门仍用中性文字标签
$script:RegionBadgeCodes = @('mo')
$script:FlagNameMap = @{
    '日本' = 'jp'; '香港' = 'hk'; '台湾' = 'tw'; '新加坡' = 'sg'; '美国' = 'us'; '韩国' = 'kr';
    '德国' = 'de'; '英国' = 'gb'; '法国' = 'fr'; '荷兰' = 'nl'; '加拿大' = 'ca'; '澳大利亚' = 'au';
    '俄罗斯' = 'ru'; '印度' = 'in'; '泰国' = 'th'; '马来西亚' = 'my'; '越南' = 'vn'; '菲律宾' = 'ph';
    '印尼' = 'id'; '澳门' = 'mo'; '土耳其' = 'tr'; '巴西' = 'br'; '阿根廷' = 'ar'; '迪拜' = 'ae';
    '瑞士' = 'ch'; '瑞典' = 'se'; '意大利' = 'it'; '西班牙' = 'es'; '波兰' = 'pl'; '芬兰' = 'fi';
    '挪威' = 'no'; '丹麦' = 'dk'; '爱尔兰' = 'ie'; '新西兰' = 'nz'; '南非' = 'za'; '墨西哥' = 'mx'
}

function Get-FlagCode([string]$name) {
    if ([string]::IsNullOrEmpty($name)) { return '' }
    $i = 0
    while ($i -lt $name.Length) {
        $c = $name[$i]
        if ([char]::IsHighSurrogate($c) -and ($i + 1) -lt $name.Length) {
            $cp = [char]::ConvertToUtf32($c, $name[$i + 1])
            if ($cp -ge 0x1F1E6 -and $cp -le 0x1F1FF) {
                $code = [string][char](0x41 + ($cp - 0x1F1E6))
                $i += 2
                if (($i + 1) -lt $name.Length -and [char]::IsHighSurrogate($name[$i])) {
                    $cp2 = [char]::ConvertToUtf32($name[$i], $name[$i + 1])
                    if ($cp2 -ge 0x1F1E6 -and $cp2 -le 0x1F1FF) {
                        $code += [string][char](0x41 + ($cp2 - 0x1F1E6))
                        $i += 2
                    }
                }
                return $code.ToLowerInvariant()
            }
            $i += 2
            continue
        }
        $i++
    }
    $m = [regex]::Match($name, '^\s*([A-Za-z]{2})(?=\s|$|[\d\u4e00-\u9fa5])')
    if ($m.Success) { return $m.Groups[1].Value.ToLowerInvariant() }
    foreach ($key in $script:FlagNameMap.Keys) {
        if ($name.Contains($key)) { return $script:FlagNameMap[$key] }
    }
    return ''
}

function New-RegionBadge([string]$code) {
    # 部分地区用中性标签代替旗帜图片，避免外部图片依赖
    $w = 40; $h = 26
    $bmp = New-Object Drawing.Bitmap($w, $h)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::ClearTypeGridFit
    $g.Clear([Drawing.Color]::Transparent)
    $path = New-Object Drawing.Drawing2D.GraphicsPath
    $rad = 5
    $path.AddArc(0, 0, $rad * 2, $rad * 2, 180, 90)
    $path.AddArc($w - $rad * 2 - 1, 0, $rad * 2, $rad * 2, 270, 90)
    $path.AddArc($w - $rad * 2 - 1, $h - $rad * 2 - 1, $rad * 2, $rad * 2, 0, 90)
    $path.AddArc(0, $h - $rad * 2 - 1, $rad * 2, $rad * 2, 90, 90)
    $path.CloseAllFigures()
    $g.FillPath((New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(255, 226, 232, 240))), $path)
    $f = New-Object Drawing.Font('Segoe UI', 8, [Drawing.FontStyle]::Bold)
    $fmt = New-Object Drawing.StringFormat
    $fmt.Alignment = [Drawing.StringAlignment]::Center
    $fmt.LineAlignment = [Drawing.StringAlignment]::Center
    $g.DrawString($code.ToUpperInvariant(), $f, (New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(255, 51, 65, 85))), (New-Object Drawing.RectangleF(0, 0, $w, $h)), $fmt)
    $f.Dispose(); $fmt.Dispose(); $path.Dispose(); $g.Dispose()
    return $bmp
}

function New-FlagChip([Drawing.Image]$flag) {
    # 把旗帜画进浅色圆角小卡里，白底国旗（如日本）也能看清边界
    $w = 40; $h = 26
    $chip = New-Object Drawing.Bitmap($w, $h)
    $g = [Drawing.Graphics]::FromImage($chip)
    $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.Clear([Drawing.Color]::Transparent)
    $rad = 4
    $path = New-Object Drawing.Drawing2D.GraphicsPath
    $path.AddArc(0, 0, $rad * 2, $rad * 2, 180, 90)
    $path.AddArc($w - $rad * 2 - 1, 0, $rad * 2, $rad * 2, 270, 90)
    $path.AddArc($w - $rad * 2 - 1, $h - $rad * 2 - 1, $rad * 2, $rad * 2, 0, 90)
    $path.AddArc(0, $h - $rad * 2 - 1, $rad * 2, $rad * 2, 90, 90)
    $path.CloseAllFigures()
    $g.FillPath([Drawing.Brushes]::White, $path)
    $g.SetClip($path)
    $innerW = $w - 6; $innerH = $h - 6
    $scale = [Math]::Min($innerW / $flag.Width, $innerH / $flag.Height)
    $dw = [int][Math]::Round($flag.Width * $scale)
    $dh = [int][Math]::Round($flag.Height * $scale)
    $dx = [int](($w - $dw) / 2); $dy = [int](($h - $dh) / 2)
    $g.DrawImage($flag, $dx, $dy, $dw, $dh)
    $g.ResetClip()
    $g.DrawPath((New-Object Drawing.Pen([Drawing.Color]::FromArgb(255, 203, 213, 225), 1)), $path)
    $path.Dispose(); $g.Dispose()
    return $chip
}

function Get-FlagImage([string]$code) {
    if ([string]::IsNullOrEmpty($code)) { return $null }
    $code = $code.ToLowerInvariant()
    if ($script:FlagCache.ContainsKey($code)) { return $script:FlagCache[$code] }
    if ($script:RegionBadgeCodes.Contains($code)) {
        $badge = New-RegionBadge $code
        $script:FlagCache[$code] = $badge
        return $badge
    }
    $img = $null
    $path = Join-Path $script:FlagDir "$code.png"
    try {
        if (-not (Test-Path -LiteralPath $path)) {
            if (-not (Test-Path -LiteralPath $script:FlagDir)) { New-Item -ItemType Directory -Force -Path $script:FlagDir | Out-Null }
            # 3 秒超时：新国家旗帜下载失败/慢时不长时间卡界面
            $req = [Net.HttpWebRequest]::Create("https://flagcdn.com/w160/$code.png")
            $req.UserAgent = 'nodesCatch/2.2'
            $req.Timeout = 3000
            $req.ReadWriteTimeout = 3000
            try {
                $resp = $req.GetResponse()
                try {
                    $inStream = $resp.GetResponseStream()
                    $outStream = [IO.File]::Create($path)
                    try { $inStream.CopyTo($outStream) } finally { $outStream.Dispose(); $inStream.Dispose() }
                } finally { $resp.Dispose() }
            } catch {
                try { Remove-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue } catch { }
                throw
            }
        }
        if ((Test-Path -LiteralPath $path) -and (Get-Item -LiteralPath $path).Length -gt 0) {
            $stream = New-Object IO.MemoryStream(,[IO.File]::ReadAllBytes($path))
            $raw = New-Object Drawing.Bitmap($stream)
            $stream.Dispose()
            $img = New-FlagChip $raw
            $raw.Dispose()
        }
    } catch { $img = $null }
    $script:FlagCache[$code] = $img
    return $img
}

function Get-DisplayName([string]$name) {
    if ([string]::IsNullOrEmpty($name)) { return '' }
    $sb = New-Object System.Text.StringBuilder
    $i = 0
    while ($i -lt $name.Length) {
        $c = $name[$i]
        if ([char]::IsHighSurrogate($c) -and ($i + 1) -lt $name.Length) {
            $cp = [char]::ConvertToUtf32($c, $name[$i + 1])
            if ($cp -ge 0x1F1E6 -and $cp -le 0x1F1FF) {
                [void]$sb.Append([char](0x41 + ($cp - 0x1F1E6)))
                $i += 2
                if (($i + 1) -lt $name.Length -and [char]::IsHighSurrogate($name[$i])) {
                    $cp2 = [char]::ConvertToUtf32($name[$i], $name[$i + 1])
                    if ($cp2 -ge 0x1F1E6 -and $cp2 -le 0x1F1FF) {
                        [void]$sb.Append([char](0x41 + ($cp2 - 0x1F1E6)))
                        $i += 2
                    }
                }
                continue
            }
            $i += 2
            continue
        }
        $cp = [int]$c
        if ($cp -eq 0xFE0F -or $cp -eq 0xFE0E -or $cp -eq 0x200D) { $i++; continue }
        if ($cp -eq 0x20E3) {
            # 键帽组合结束：后面紧跟汉字时补一个空格，避免「9日本」粘在一起
            if (($i + 1) -lt $name.Length -and [int]$name[$i + 1] -ge 0x2E80) { [void]$sb.Append(' ') }
            $i++
            continue
        }
        if ($cp -ge 0x2600 -and $cp -le 0x27BF) { $i++; continue }
        [void]$sb.Append($c)
        $i++
    }
    return ((($sb.ToString() -replace '\s{2,}', ' ') -replace '\s+([，。：、）])', '$1').Trim())
}

function Set-RowFromNode($row, $node) {
    $row.Cells['sel'].Value = [bool]$node.Selected
    $row.Cells['flag'].Value = (Get-FlagImage $node.Flag)
    $shown = $node.Display
    if ([string]::IsNullOrEmpty($shown)) { $shown = $node.Name }
    $row.Cells['name'].Value = $shown
    $row.Cells['proto'].Value = (Get-ProtocolText $node.Protocol)
    $row.Cells['server'].Value = $node.Server
    $row.Cells['port'].Value = $(if ([int]$node.Port -gt 0) { [string]$node.Port } else { '-' })

    $delayText = ''
    if ($node.State -eq 'timeout') { $delayText = '超时' }
    elseif ($null -ne $node.Delay -and [int]$node.Delay -gt 0) { $delayText = [string][int]$node.Delay }
    $row.Cells['delay'].Value = $delayText

    $speedText = '-'
    if ($null -ne $node.Speed) { $speedText = ('{0:0.00}' -f [double]$node.Speed) }
    $row.Cells['speed'].Value = $speedText
    $row.Cells['status'].Value = $node.Status

    $row.Cells['proto'].Style.ForeColor = Get-ProtocolColor $node.Protocol
    $row.Cells['proto'].Style.Font = $script:BoldFont
    $row.Cells['port'].Style.Alignment = [System.Windows.Forms.DataGridViewContentAlignment]::MiddleRight
    $row.Cells['delay'].Style.Alignment = [System.Windows.Forms.DataGridViewContentAlignment]::MiddleRight
    $row.Cells['speed'].Style.Alignment = [System.Windows.Forms.DataGridViewContentAlignment]::MiddleRight
    $row.Cells['speed'].Style.Font = $script:MonoFont
    $row.Cells['delay'].Style.Font = $script:MonoFont

    $back = $ColWhite
    $fore = $ColText
    $statusFore = $ColMuted
    switch ($node.State) {
        'testing' { $back = [Drawing.Color]::FromArgb(239, 246, 255); $statusFore = [Drawing.Color]::FromArgb(37, 99, 235) }
        'ok' { $statusFore = [Drawing.Color]::FromArgb(22, 163, 74) }
        'slow' { $statusFore = [Drawing.Color]::FromArgb(217, 119, 6) }
        'timeout' { $back = [Drawing.Color]::FromArgb(254, 242, 242); $statusFore = [Drawing.Color]::FromArgb(220, 38, 38) }
    }
    $row.DefaultCellStyle.BackColor = $back
    $row.DefaultCellStyle.ForeColor = $fore
    $row.Cells['status'].Style.ForeColor = $statusFore
    $row.Cells['delay'].Style.ForeColor = $statusFore
    if ($node.State -eq 'ok' -or $node.State -eq 'slow') { $row.Cells['speed'].Style.ForeColor = $statusFore } else { $row.Cells['speed'].Style.ForeColor = $fore }
}

function Sync-SelectAllState {
    $all = $true
    foreach ($row in $script:Grid.Rows) {
        if (-not $row.Visible) { continue }
        $n = $row.Tag
        if ($n -and -not $n.Selected) { $all = $false; break }
    }
    $script:GridUpdating = $true
    $script:SelectAll.Checked = $all
    $script:GridUpdating = $false
}

function Update-FilterVisibility {
    $pattern = $script:FilterBox.Text.Trim()
    $rx = $null
    if ($pattern) {
        try { $rx = New-Object regex($pattern, [Text.RegularExpressions.RegexOptions]::IgnoreCase) } catch { $rx = $null }
    }
    foreach ($row in $script:Grid.Rows) {
        $node = $row.Tag
        if (-not $node) { continue }
        if (-not $pattern) { $row.Visible = $true; continue }
        $hay = "$($node.Name) $($node.Protocol) $($node.Server)"
        if ($rx) { $row.Visible = $rx.IsMatch($hay) }
        else { $row.Visible = $hay.IndexOf($pattern, [StringComparison]::OrdinalIgnoreCase) -ge 0 }
    }
    Sync-SelectAllState
}

function Update-SortGlyphs {
    $base = @{ name = '节点名称'; proto = '协议'; delay = '延迟(ms)'; speed = '速度(MB/s)' }
    foreach ($key in $base.Keys) {
        $text = $base[$key]
        if ($script:SortCol -eq $key) {
            if ($script:SortDesc) { $text += ' ▼' } else { $text += ' ▲' }
        }
        $script:Grid.Columns[$key].HeaderText = $text
    }
}

function Rebuild-Grid {
    $script:GridUpdating = $true
    $script:Grid.SuspendLayout()
    $script:Grid.Rows.Clear()
    $script:RowMap = @{}
    foreach ($node in $script:Nodes) {
        $idx = $script:Grid.Rows.Add()
        $row = $script:Grid.Rows[$idx]
        $row.Tag = $node
        $script:RowMap[$node.Name] = $row
        Set-RowFromNode $row $node
    }
    $script:Grid.ResumeLayout()
    $script:GridUpdating = $false
    Update-FilterVisibility
}

function Update-NodeRow($node) {
    $row = $script:RowMap[$node.Name]
    if (-not $row) { return }
    $script:GridUpdating = $true
    Set-RowFromNode $row $node
    $script:GridUpdating = $false
}

function Sort-Nodes([string]$col, [bool]$desc) {
    $nodes = @($script:Nodes)
    switch ($col) {
        'speed' {
            $nodes = @($nodes | Sort-Object @{ Expression = { if ($null -ne $_.Speed) { 0 } else { 1 } } }, @{ Expression = { if ($null -ne $_.Speed) { if ($desc) { -[double]$_.Speed } else { [double]$_.Speed } } else { 0 } } }, @{ Expression = { if ($_.Delay -and [int]$_.Delay -gt 0) { [int]$_.Delay } else { 999999 } } })
        }
        'delay' {
            $nodes = @($nodes | Sort-Object @{ Expression = { if ($_.Delay -and [int]$_.Delay -gt 0) { 0 } else { 1 } } }, @{ Expression = { if ($_.Delay -and [int]$_.Delay -gt 0) { if ($desc) { -[int]$_.Delay } else { [int]$_.Delay } } else { 0 } } }, @{ Expression = { if ($null -ne $_.Speed) { -[double]$_.Speed } else { 0 } } })
        }
        'name' {
            $nodes = @($nodes | Sort-Object @{ Expression = { $_.Name }; Descending = $desc })
        }
        'proto' {
            $nodes = @($nodes | Sort-Object @{ Expression = { $_.Protocol }; Descending = $desc }, @{ Expression = { $_.Name } })
        }
        default { return }
    }
    $script:Nodes = $nodes
    $script:SortCol = $col
    $script:SortDesc = $desc
    Update-SortGlyphs
    Rebuild-Grid
}

function Save-SubUrl([string]$url) {
    if (-not (Test-Path -LiteralPath $ConfigPath)) { return }
    try {
        $raw = [IO.File]::ReadAllText($ConfigPath, [Text.Encoding]::UTF8)
        $cfg = $raw | ConvertFrom-Json
        if (-not $cfg.subItem -or @($cfg.subItem).Count -eq 0) { return }
        $item = @($cfg.subItem | Where-Object { $_.enabled -and $_.url }) | Select-Object -First 1
        if (-not $item) { $item = @($cfg.subItem)[0] }
        if ([string]$item.url -eq $url) { return }
        $bak = $ConfigPath + '.bak'
        if (-not (Test-Path -LiteralPath $bak)) {
            [IO.File]::WriteAllText($bak, $raw, (New-Object Text.UTF8Encoding($false)))
        }
        $item.url = $url
        if ($null -eq $item.enabled) { $item.enabled = $true }
        $json = $cfg | ConvertTo-Json -Depth 12
        [IO.File]::WriteAllText($ConfigPath, $json, (New-Object Text.UTF8Encoding($false)))
        Add-Log '订阅链接已保存到 nodeConfig.json（原文件备份为 nodeConfig.json.bak）' 'info'
    } catch {
        Add-Log "保存订阅链接失败：$($_.Exception.Message)" 'warn'
    }
}


function Save-UiSettings {
    # 把界面设置写回 nodeConfig.json 的 uiSettings（保留 subItem 等原有字段；文件不存在则跳过）
    if (-not (Test-Path -LiteralPath $ConfigPath)) { return }
    if (-not $script:SizeNum) { return }
    try {
        $raw = [IO.File]::ReadAllText($ConfigPath, [Text.Encoding]::UTF8)
        $cfg = $raw | ConvertFrom-Json
        $ui = [pscustomobject]@{
            sizeMB = [int]$script:SizeNum.Value
            topN = [int]$script:TopNum.Value
            skipSpeed = [bool]$script:SkipChk.Checked
            filter = [string]$script:FilterBox.Text
            Language = [string]$script:LangCode
            winW = [int]$(if ($form.WindowState -eq 'Normal') { $form.Width } else { $form.RestoreBounds.Width })
            winH = [int]$(if ($form.WindowState -eq 'Normal') { $form.Height } else { $form.RestoreBounds.Height })
            winX = [int]$(if ($form.WindowState -eq 'Normal') { $form.Location.X } else { $form.RestoreBounds.X })
            winY = [int]$(if ($form.WindowState -eq 'Normal') { $form.Location.Y } else { $form.RestoreBounds.Y })
        }
        if ($cfg.PSObject.Properties.Name -contains 'uiSettings') { $cfg.uiSettings = $ui }
        else { $cfg | Add-Member -NotePropertyName 'uiSettings' -NotePropertyValue $ui }
        if ($cfg.PSObject.Properties.Name -contains 'Timeout') { $cfg.Timeout = [int]$script:TimeoutNum.Value }
        else { $cfg | Add-Member -NotePropertyName 'Timeout' -NotePropertyValue ([int]$script:TimeoutNum.Value) }
        $bak = $ConfigPath + '.bak'
        if (-not (Test-Path -LiteralPath $bak)) {
            [IO.File]::WriteAllText($bak, $raw, (New-Object Text.UTF8Encoding($false)))
        }
        $json = $cfg | ConvertTo-Json -Depth 12
        [IO.File]::WriteAllText($ConfigPath, $json, (New-Object Text.UTF8Encoding($false)))
    } catch { }
}

function Load-LatestResult {
    # 启动时载入最近一份测速结果 csv 填充表格（历史数据，无节点配置，不能直接测速）
    try {
        $resultDir = Join-Path $Root '测速结果'
        $searchDirs = @($resultDir, $Root) | Where-Object { Test-Path -LiteralPath $_ }
        $latest = Get-ChildItem -LiteralPath $searchDirs -Filter '测速结果_*.csv' -File -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if (-not $latest) { return }
        $rows = @(Import-Csv -LiteralPath $latest.FullName -Encoding UTF8)
        if ($rows.Count -eq 0) { return }
        $list = New-Object System.Collections.ArrayList
        $prev = @{}
        foreach ($r in $rows) {
            $name = [string]$r.节点
            if (-not $name) { continue }
            $delay = $null
            $dv = 0
            if ([int]::TryParse([string]$r.延迟ms, [ref]$dv) -and $dv -gt 0) { $delay = $dv }
            $speed = $null
            $sv = 0.0
            if ([double]::TryParse([string]$r.速度MBps, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$sv)) { $speed = $sv }
            $status = '上次结果'
            if ($r.PSObject.Properties.Name -contains '状态' -and $r.状态) { $status = [string]$r.状态 }
            $state = 'ok'
            if ($null -eq $delay) { $state = 'timeout' }
            elseif ($null -ne $speed -and $speed -lt $script:LowSpeed) { $state = 'slow' }
            $port = 0
            [void][int]::TryParse([string]$r.端口, [ref]$port)
            $flagCode = Get-FlagCode $name
            $shownName = Get-DisplayName $name
            if ($flagCode -and $shownName -match '^[A-Z]{2}\s+') { $shownName = ($shownName -replace '^[A-Z]{2}\s+', '').Trim() }
            if (-not $shownName) { $shownName = $name }
            [void]$list.Add([pscustomobject]@{
                Name = $name; Display = $shownName; Flag = $flagCode
                Protocol = [string]$r.协议; Server = [string]$r.服务器; Port = $port
                Yaml = ''; Link = ''; Selected = $true
                Delay = $delay; Speed = $speed; State = $state; Status = $status
            })
            $prev[$name] = @{ Delay = $delay; Speed = $speed }
        }
        if ($list.Count -eq 0) { return }
        $script:Nodes = @($list)
        $script:PrevResults = $prev
        $script:HistoryLoaded = $true
        Rebuild-Grid
        Update-Counts
        Add-Log ("已载入上次结果（{0}，{1} 个节点）；拉取订阅后将替换为最新节点。" -f $latest.LastWriteTime.ToString('yyyy-MM-dd HH:mm'), $list.Count) 'info'
    } catch { }
}

function Log-ResultComparison {
    # 与上一次结果对比：速度升降个数 + 平均变化，然后把本次结果记为新的对比基准
    try {
        $prev = $script:PrevResults
        if ($prev -and $prev.Count -gt 0) {
            $up = 0; $down = 0; $same = 0; $sumPct = 0.0; $compared = 0
            foreach ($n in @($script:Nodes)) {
                if (-not $prev.ContainsKey($n.Name)) { continue }
                $old = $prev[$n.Name]
                if ($null -eq $old.Speed -or $null -eq $n.Speed -or [double]$old.Speed -le 0) { continue }
                $compared++
                $pct = ([double]$n.Speed - [double]$old.Speed) / [double]$old.Speed * 100
                $sumPct += $pct
                if ($pct -gt 5) { $up++ } elseif ($pct -lt -5) { $down++ } else { $same++ }
            }
            if ($compared -gt 0) {
                Add-Log ("与上次结果对比（{0} 个可比节点）：速度上升 {1}、下降 {2}、基本持平 {3}，平均变化 {4:+0.0;-0.0;0.0}%" -f $compared, $up, $down, $same, ($sumPct / $compared)) 'info'
            }
        }
        $snapshot = @{}
        foreach ($n in @($script:Nodes)) {
            if ($n.State -ne 'idle' -and $n.State -ne 'testing') {
                $snapshot[$n.Name] = @{ Delay = $n.Delay; Speed = $n.Speed }
            }
        }
        if ($snapshot.Count -gt 0) { $script:PrevResults = $snapshot }
    } catch { }
}

# ---------- 后台工作脚本 ----------
$script:FetchWorker = @'
param($Root, $Url, $CoreLibPath, $Sync)
$ErrorActionPreference = 'Stop'
try {
    . $CoreLibPath
    $fetched = Get-SubscriptionText -Root $Root -Url $Url -CancelFlag $Sync
    $parsed = $fetched.Parsed
    if (-not $parsed) { $parsed = Convert-SubscriptionToNodes -Content $fetched.Content }
    return [pscustomobject]@{ Ok = $true; Source = $fetched.Source; Notes = @($fetched.Notes); IsYaml = $parsed.IsYaml; Stats = $parsed.Stats; Nodes = @($parsed.Nodes); UserInfo = $fetched.UserInfo }
} catch {
    return [pscustomobject]@{ Ok = $false; Error = $_.Exception.Message; Notes = @(); Nodes = @(); UserInfo = $null }
}
'@

$script:MeasureWorker = @'
param($Root, $CoreLibPath, $CoreExe, $NodeData, $MixedPort, $ApiPort, $TestMB, $DelayTimeout, $SpeedTimeout, $SkipSpeed, $TopN, $Sync, $WorkDir)
$ErrorActionPreference = 'Stop'
. $CoreLibPath
# .NET Framework 默认同主机连接上限只有 2，不调高延迟并发会被框架排队
try { [Net.ServicePointManager]::DefaultConnectionLimit = 32 } catch { }
$proc = $null
$finishedOk = $false
function Emit($obj) { $Sync.Events.Enqueue($obj) }
function Emit-Log([string]$msg, [string]$level = 'info') { Emit @{ Type = 'log'; Message = $msg; Level = $level } }
try {
    # 本次运行随机鉴权：控制口 secret + 混合口账号密码，本机其他程序无法借用
    $secret = Get-RandomToken 32
    $proxyUser = 'nc' + (Get-RandomToken 8)
    $proxyPass = Get-RandomToken 24
    $configPath = Join-Path $WorkDir 'config.yaml'
    $allNodes = @($NodeData)
    $total = $allNodes.Count

    function Test-Nodes($nodes) {
        $cfgText = New-CoreConfigText @($nodes) $MixedPort $ApiPort $secret $proxyUser $proxyPass
        return Test-CoreConfigText $CoreExe $WorkDir $cfgText
    }

    # 配置预检：一个坏节点不应拖垮整场；先按报错点名剔除，不行再二分定位
    $activeNodes = $allNodes
    $removedNames = @()
    $pre = Test-Nodes $activeNodes
    if (-not $pre.Ok) {
        $preFirst = (@($pre.Output -split "`r?`n" | Where-Object { $_.Trim() }) | Select-Object -First 1)
        Emit-Log ("配置预检未通过，正在定位并剔除坏节点...（{0}）" -f $preFirst) 'warn'
        $suspects = @($activeNodes | Where-Object { $pre.Output -and $pre.Output.Contains([string]$_.Name) })
        $resolved = $false
        if ($suspects.Count -gt 0 -and $suspects.Count -lt $activeNodes.Count) {
            $candidate = @($activeNodes | Where-Object { $suspects -notcontains $_ })
            if ((Test-Nodes $candidate).Ok) {
                $removedNames = @($suspects | ForEach-Object { [string]$_.Name })
                $activeNodes = $candidate
                $resolved = $true
            }
        }
        if (-not $resolved) {
            $script:BadNames = New-Object System.Collections.ArrayList
            function Find-GoodNodes($nodes) {
                $nodes = @($nodes)
                if ($nodes.Count -eq 0) { return ,@() }
                if ((Test-Nodes $nodes).Ok) { return ,$nodes }
                if ($nodes.Count -eq 1) {
                    [void]$script:BadNames.Add([string]$nodes[0].Name)
                    return ,@()
                }
                $mid = [int][Math]::Floor($nodes.Count / 2)
                $left = Find-GoodNodes @($nodes[0..($mid - 1)])
                $right = Find-GoodNodes @($nodes[$mid..($nodes.Count - 1)])
                return ,@($left + $right)
            }
            $activeNodes = @(Find-GoodNodes $activeNodes)
            $removedNames = @($script:BadNames)
        }
        if ($activeNodes.Count -eq 0 -or $removedNames.Count -gt ($allNodes.Count / 2)) {
            # 预检把大半节点都判坏，多半是预检本身不可靠（如内核启动环境问题），
            # 此时不剔除，交给内核正式启动时报错，避免整场被误杀
            Emit-Log '预检结果异常（大半节点被判坏），已跳过剔除，按全部节点继续。' 'warn'
            $activeNodes = $allNodes
            $removedNames = @()
        }
        Emit-Log ("已剔除 {0} 个配置异常节点：{1}" -f $removedNames.Count, ($removedNames -join '、')) 'warn'
    }

    $configText = New-CoreConfigText $activeNodes $MixedPort $ApiPort $secret $proxyUser $proxyPass
    [IO.File]::WriteAllText($configPath, $configText, (New-Object Text.UTF8Encoding($false)))

    $stdout = Join-Path $WorkDir 'core.stdout.log'
    $stderr = Join-Path $WorkDir 'core.stderr.log'
    $arguments = @('-d', ('"{0}"' -f $WorkDir), '-f', ('"{0}"' -f $configPath))
    $proc = Start-Process $CoreExe -ArgumentList $arguments -WorkingDirectory $WorkDir -PassThru -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $Sync.CorePid = $proc.Id

    $api = "http://127.0.0.1:$ApiPort"
    $ready = $false
    for ($i = 0; $i -lt 30; $i++) {
        if ($Sync.Stop) { break }
        Start-Sleep -Milliseconds 500
        if ($proc.HasExited) { break }
        try {
            Invoke-CoreApi 'GET' "$api/version" '' 1200 $secret | Out-Null
            $ready = $true
            break
        } catch { }
    }
    if (-not $ready) {
        if ($Sync.Stop) { throw '测速已停止' }
        $detail = ''
        foreach ($log in @($stderr, $stdout)) {
            if (-not (Test-Path $log)) { continue }
            $lines = @(Get-Content $log -Encoding UTF8 | Where-Object { $_.Trim() })
            $errorLine = @($lines | Where-Object { $_ -match '(?i)(level=(fatal|error)|configuration file .* test failed)' } | Select-Object -Last 1)
            if ($errorLine.Count -gt 0) { $detail = $errorLine[0]; break }
            elseif ($lines.Count -gt 0 -and -not $detail) { $detail = $lines[-1] }
        }
        throw "内核启动失败：$detail"
    }
    Emit @{ Type = 'core_ready'; MixedPort = $MixedPort; ApiPort = $ApiPort }

    # 结果行（按勾选顺序），延迟/速度阶段逐步填充
    $rowsByName = @{}
    foreach ($node in $allNodes) {
        $rowsByName[[string]$node.Name] = [pscustomobject]@{
            节点 = [string]$node.Name
            协议 = [string]$node.Protocol
            服务器 = [string]$node.Server
            端口 = [int]$node.Port
            延迟ms = '超时'
            速度MBps = '-'
            状态 = '待测'
            _d = -1
            _s = -1
        }
    }
    $finalized = @{}
    $delayIndex = 0
    foreach ($name in $removedNames) {
        $delayIndex++
        $rowsByName[$name].状态 = '配置错误已剔除'
        $finalized[$name] = $true
        Emit @{ Type = 'delay'; Name = $name; Index = $delayIndex; Total = $total; Delay = -1; StatusText = '配置错误已剔除' }
        if (-not $SkipSpeed) {
            Emit @{ Type = 'result'; Name = $name; Index = $delayIndex; Total = $total; Delay = -1; Speed = $null; SpeedState = '配置错误已剔除' }
        }
    }

    # ---------- 阶段一：延迟并发（8 并发；成功且 <=3000ms 的节点测满 3 次取中位数） ----------
    Emit @{ Type = 'phase'; Text = '阶段一：并发测延迟'; ProgressMax = $(if ($SkipSpeed) { $total } else { $total * 2 }) }
    Emit-Log ("阶段一：{0} 个节点并发测延迟（8 并发，低延迟节点测 3 次取中位数）" -f $activeNodes.Count) 'step'
    $samples = @{}
    $eligible = @{}
    $queue = New-Object System.Collections.ArrayList
    foreach ($node in $activeNodes) { [void]$queue.Add(@{ Node = $node; Attempt = 1 }) }
    $activeReqs = New-Object System.Collections.ArrayList
    $delayUriBase = "$api/proxies/{0}/delay?url=http%3A%2F%2Fwww.gstatic.com%2Fgenerate_204&timeout=$($DelayTimeout * 1000)"

    function Complete-DelayNode($node) {
        $name = [string]$node.Name
        $list = @()
        if ($samples.ContainsKey($name)) { $list = @($samples[$name] | Sort-Object) }
        $delay = -1
        if ($list.Count -gt 0) {
            $mid = [int][Math]::Floor($list.Count / 2)
            if ($list.Count % 2 -eq 1) { $delay = [int]$list[$mid] }
            else { $delay = [int][Math]::Round(($list[$mid - 1] + $list[$mid]) / 2) }
        }
        $script:delayIndex++
        $finalized[$name] = $true
        $row = $rowsByName[$name]
        $row._d = $delay
        if ($delay -gt 0) {
            $row.延迟ms = $delay
            $row.状态 = $(if ($SkipSpeed) { '仅延迟' } else { '延迟可用' })
        } else {
            $row.状态 = '延迟超时'
        }
        Emit @{ Type = 'delay'; Name = $name; Index = $script:delayIndex; Total = $total; Delay = $delay; Samples = $list.Count }
    }

    while (($queue.Count -gt 0 -or $activeReqs.Count -gt 0) -and -not $Sync.Stop) {
        while ($activeReqs.Count -lt 8 -and $queue.Count -gt 0 -and -not $Sync.Stop) {
            $item = $queue[0]
            $queue.RemoveAt(0)
            $name = [string]$item.Node.Name
            try {
                $req = [Net.HttpWebRequest]::Create(($delayUriBase -f [Uri]::EscapeDataString($name)))
                $req.Method = 'GET'
                $req.Proxy = $null
                $req.Timeout = ($DelayTimeout + 1) * 1000
                $req.ReadWriteTimeout = ($DelayTimeout + 1) * 1000
                $req.Headers['Authorization'] = 'Bearer ' + $secret
                $async = $req.BeginGetResponse($null, $null)
                [void]$activeReqs.Add(@{ Item = $item; Req = $req; Async = $async; Deadline = (Get-Date).AddSeconds($DelayTimeout + 1) })
            } catch {
                # 请求创建即失败：按一次失败处理
                if ($item.Attempt -lt 3 -and $eligible.ContainsKey($name)) {
                    [void]$queue.Add(@{ Node = $item.Node; Attempt = $item.Attempt + 1 })
                } else {
                    Complete-DelayNode $item.Node
                }
            }
        }
        $progressed = $false
        foreach ($entry in @($activeReqs)) {
            $done = $entry.Async.IsCompleted
            $expired = (Get-Date) -gt $entry.Deadline
            if (-not $done -and -not $expired) { continue }
            $progressed = $true
            [void]$activeReqs.Remove($entry)
            $item = $entry.Item
            $name = [string]$item.Node.Name
            $delay = -1
            if ($done) {
                $resp = $null
                $reader = $null
                try {
                    $resp = $entry.Req.EndGetResponse($entry.Async)
                    $reader = New-Object IO.StreamReader($resp.GetResponseStream(), [Text.Encoding]::UTF8, $true)
                    $obj = $reader.ReadToEnd() | ConvertFrom-Json
                    if ($obj -and $obj.delay) { $delay = [int]$obj.delay }
                } catch { } finally {
                    if ($reader) { $reader.Dispose() }
                    if ($resp) { $resp.Dispose() }
                }
            } else {
                try { $entry.Req.Abort() } catch { }
            }
            if ($delay -gt 0) {
                if (-not $samples.ContainsKey($name)) { $samples[$name] = New-Object System.Collections.ArrayList }
                [void]$samples[$name].Add($delay)
                if ($item.Attempt -eq 1 -and $delay -le 3000) { $eligible[$name] = $true }
            }
            if ($item.Attempt -lt 3 -and $eligible.ContainsKey($name) -and -not $Sync.Stop) {
                [void]$queue.Add(@{ Node = $item.Node; Attempt = $item.Attempt + 1 })
            } else {
                Complete-DelayNode $item.Node
            }
        }
        if (-not $progressed) { Start-Sleep -Milliseconds 30 }
    }
    if ($Sync.Stop) {
        foreach ($entry in @($activeReqs)) { try { $entry.Req.Abort() } catch { } }
        $activeReqs.Clear()
        # 已有样本但未收尾的节点按已有样本结算；没测到的不进结果
        foreach ($node in $activeNodes) {
            $name = [string]$node.Name
            if (-not $finalized.ContainsKey($name) -and $samples.ContainsKey($name) -and $samples[$name].Count -gt 0) {
                Complete-DelayNode $node
            }
        }
    }

    # ---------- 阶段二：只给延迟前 N 名测下载速度 ----------
    if (-not $SkipSpeed) {
        $candidates = @($activeNodes | Where-Object { $finalized.ContainsKey([string]$_.Name) -and $rowsByName[[string]$_.Name]._d -gt 0 } |
            Sort-Object { $rowsByName[[string]$_.Name]._d })
        $topNodes = @($candidates | Select-Object -First $TopN)
        $beyondNodes = @($candidates | Select-Object -Skip $TopN)
        $timeoutNodes = @($activeNodes | Where-Object { $finalized.ContainsKey([string]$_.Name) -and $rowsByName[[string]$_.Name]._d -le 0 })
        $resultIndex = 0
        foreach ($node in $timeoutNodes) {
            $resultIndex++
            Emit @{ Type = 'result'; Name = [string]$node.Name; Index = $resultIndex; Total = $total; Delay = -1; Speed = $null; SpeedState = '延迟超时' }
        }
        foreach ($node in $beyondNodes) {
            $resultIndex++
            $name = [string]$node.Name
            $rowsByName[$name].状态 = '未测速（延迟靠后）'
            Emit @{ Type = 'result'; Name = $name; Index = $resultIndex; Total = $total; Delay = $rowsByName[$name]._d; Speed = $null; SpeedState = '未测速（延迟靠后）' }
        }
        if (-not $Sync.Stop -and $topNodes.Count -gt 0) {
            Emit-Log ("阶段二：延迟前 {0} 名测下载速度（每节点 {1} MB，低速自动早停；速度已扣除首字节等待时间）" -f $topNodes.Count, $TestMB) 'step'
        }
        $speedDone = 0
        foreach ($node in $topNodes) {
            $resultIndex++
            $name = [string]$node.Name
            $row = $rowsByName[$name]
            if ($Sync.Stop) {
                $row.状态 = '已停止'
                Emit @{ Type = 'result'; Name = $name; Index = $resultIndex; Total = $total; Delay = $row._d; Speed = $null; SpeedState = '已停止' }
                continue
            }
            $speedDone++
            Emit @{ Type = 'start'; Name = $name; Index = $speedDone; Total = $topNodes.Count; Phase = 'speed' }
            $speed = $null
            $speedState = '失败'
            try {
                $body = @{ name = $name } | ConvertTo-Json -Compress
                Invoke-CoreApi 'PUT' "$api/proxies/GLOBAL" $body 5000 $secret | Out-Null
                $bytes = $TestMB * 1048576
                $psi = New-Object Diagnostics.ProcessStartInfo
                $psi.FileName = 'curl.exe'
                $psi.Arguments = "--proxy `"http://${proxyUser}:${proxyPass}@127.0.0.1:$MixedPort`" --silent --connect-timeout 5 --speed-limit 102400 --speed-time 5 --output NUL --write-out `"%{http_code},%{size_download},%{speed_download},%{time_starttransfer},%{time_total}`" --max-time $SpeedTimeout `"https://speed.cloudflare.com/__down?bytes=$bytes`""
                $psi.UseShellExecute = $false
                $psi.RedirectStandardOutput = $true
                $psi.RedirectStandardError = $true
                $psi.CreateNoWindow = $true
                $cp = [Diagnostics.Process]::Start($psi)
                $outTask = $cp.StandardOutput.ReadToEndAsync()
                $errTask = $cp.StandardError.ReadToEndAsync()
                while (-not $cp.WaitForExit(150)) {
                    if ($Sync.Stop) {
                        try { $cp.Kill() } catch { }
                        break
                    }
                }
                $cp.WaitForExit()
                $curlOutput = $outTask.Result
                $null = $errTask.Result
                $curlExit = $cp.ExitCode
                $parts = (($curlOutput -join '') -split ',')
                if ($Sync.Stop) {
                    $speedState = '已停止'
                } elseif ($parts.Count -eq 5 -and $parts[0] -eq '200' -and [double]$parts[1] -gt 0 -and ($curlExit -eq 0 -or $curlExit -eq 28)) {
                    $sizeDown = [double]::Parse($parts[1], [Globalization.CultureInfo]::InvariantCulture)
                    $speedDown = [double]::Parse($parts[2], [Globalization.CultureInfo]::InvariantCulture)
                    $ttfb = [double]::Parse($parts[3], [Globalization.CultureInfo]::InvariantCulture)
                    $timeTotal = [double]::Parse($parts[4], [Globalization.CultureInfo]::InvariantCulture)
                    $effective = $timeTotal - $ttfb
                    if ($effective -ge 0.5) {
                        $speed = $sizeDown / $effective / 1048576
                    } else {
                        $speed = $speedDown / 1048576
                    }
                    if ($curlExit -eq 28 -or $sizeDown -lt $bytes * 0.95) {
                        $speedState = '超时（部分）'
                    } else {
                        $speedState = '完成'
                    }
                }
            } catch { }
            if ($null -ne $speed) {
                $row._s = $speed
                $row.速度MBps = [math]::Round($speed, 2)
                $row.状态 = $speedState
            } else {
                $row.状态 = $(if ($speedState -eq '已停止') { '已停止' } else { '测速失败' })
            }
            Emit @{ Type = 'result'; Name = $name; Index = $resultIndex; Total = $total; Delay = $row._d; Speed = $speed; SpeedState = $speedState }
        }
    }

    $results = @($allNodes | Where-Object { $finalized.ContainsKey([string]$_.Name) } | ForEach-Object { $rowsByName[[string]$_.Name] })
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $sorted = @($results | Sort-Object @{ Expression = '_s'; Descending = $true }, @{ Expression = '_d'; Descending = $false })
    $available = @($results | Where-Object { $_.延迟ms -ne '超时' }).Count
    $measured = @($results | Where-Object { $_.速度MBps -ne '-' }).Count
    $mdPath = ''
    $csvPath = ''
    if ($results.Count -gt 0) {
        $md = "# 订阅测速结果 $stamp`r`n`r`n节点总数: $($results.Count)   延迟可用: $available   完成测速: $measured`r`n`r`n| 节点 | 协议 | 延迟(ms) | 速度(MB/s) | 状态 |`r`n|---|---|---|---|---|`r`n"
        foreach ($r in $sorted) { $md += "| $(ConvertTo-MdCell $r.节点) | $($r.协议) | $($r.延迟ms) | $($r.速度MBps) | $($r.状态) |`r`n" }
        $resultDir = Join-Path $Root '测速结果'
        if (-not (Test-Path -LiteralPath $resultDir)) { [void](New-Item -ItemType Directory -Path $resultDir -Force) }
        $mdPath = Join-Path $resultDir "测速结果_$stamp.md"
        [IO.File]::WriteAllText($mdPath, $md, (New-Object Text.UTF8Encoding($false)))
        $csvPath = Join-Path $resultDir "测速结果_$stamp.csv"
        @($results | Select-Object 节点, 协议, 服务器, 端口, 延迟ms, 速度MBps, 状态) | Export-Csv -Path $csvPath -NoTypeInformation -Encoding UTF8
        Remove-OldResultFiles $resultDir 20
    }

    # 成功结束：先停内核，再删含凭据的临时目录
    if ($proc -and -not $proc.HasExited) {
        try { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } catch { }
        try { $proc.WaitForExit(3000) | Out-Null } catch { }
    }
    $finishedOk = $true
    $cleaned = $false
    try {
        Remove-Item -LiteralPath $WorkDir -Recurse -Force -ErrorAction Stop
        $cleaned = $true
    } catch { }
    Emit @{ Type = 'done'; Total = $results.Count; Available = $available; Measured = $measured; Stopped = [bool]$Sync.Stop; Md = $mdPath; Csv = $csvPath; Cleaned = $cleaned }
} catch {
    Emit @{ Type = 'error'; Message = $_.Exception.Message }
} finally {
    if ($proc -and -not $proc.HasExited) {
        try { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } catch { }
    }
    if (-not $finishedOk) {
        # 失败/停止时保留日志便于诊断，但含节点凭据的配置必须删除
        try { Remove-Item -LiteralPath (Join-Path $WorkDir 'config.yaml') -Force -ErrorAction SilentlyContinue } catch { }
        try { Remove-Item -LiteralPath (Join-Path $WorkDir 'preflight.yaml') -Force -ErrorAction SilentlyContinue } catch { }
    }
    $Sync.CorePid = 0
    Emit @{ Type = 'closed' }
}
'@

# ---------- 工作线程事件 ----------
function Handle-WorkerEvent($ev) {
    if (-not $ev) { return }
    switch ($ev.Type) {
        'core_ready' {
            Add-Log ("mihomo 内核已就绪（混合端口 {0}，控制端口 {1}，已启用随机鉴权）" -f $ev.MixedPort, $ev.ApiPort) 'ok'
        }
        'log' {
            Add-Log ([string]$ev.Message) ([string]$ev.Level)
        }
        'phase' {
            if ($ev.ProgressMax) {
                $script:Progress.Maximum = [Math]::Max(1, [int]$ev.ProgressMax)
                if ($script:Progress.Value -gt $script:Progress.Maximum) { $script:Progress.Value = $script:Progress.Maximum }
            }
            if ($ev.Text) { Set-Status ([string]$ev.Text) }
        }
        'delay' {
            $node = $script:RowMap[$ev.Name]
            if ($node) {
                $n = $node.Tag
                $delay = [int]$ev.Delay
                if ($delay -le 0) {
                    $n.Delay = -1
                    $n.Speed = $null
                    $n.State = 'timeout'
                    $n.Status = $(if ($ev.StatusText) { [string]$ev.StatusText } else { '延迟超时' })
                } else {
                    $n.Delay = $delay
                    $n.State = 'ok'
                    $n.Status = $(if ($script:SkipSpeed) { '仅延迟' } else { '延迟可用' })
                }
                Update-NodeRow $n
                if ($delay -le 0) {
                    Add-Log ("[延迟 {0}/{1}] {2}  {3}" -f $ev.Index, $ev.Total, $n.Name, $n.Status) 'fail'
                } else {
                    Add-Log ("[延迟 {0}/{1}] {2}  {3}ms" -f $ev.Index, $ev.Total, $n.Name, $delay) 'info'
                }
            }
            $script:Processed++
            $script:Progress.Value = [Math]::Min($script:Progress.Maximum, $script:Processed)
            Update-Counts
        }
        'start' {
            $node = $script:RowMap[$ev.Name]
            if ($node) {
                $n = $node.Tag
                $n.State = 'testing'
                $n.Status = '测速中...'
                $n.Speed = $null
                Update-NodeRow $n
            }
            Set-Status ("阶段二测速 [{0}/{1}]：{2}" -f $ev.Index, $ev.Total, (Get-DisplayName ([string]$ev.Name)))
        }
        'result' {
            $node = $script:RowMap[$ev.Name]
            if ($node) {
                $n = $node.Tag
                $delay = [int]$ev.Delay
                $speedState = [string]$ev.SpeedState
                if ($delay -le 0) {
                    $n.Delay = -1
                    $n.Speed = $null
                    $n.State = 'timeout'
                    $n.Status = $(if ($speedState -and $speedState -ne '失败') { $speedState } else { '延迟超时' })
                } else {
                    $n.Delay = $delay
                    if ($null -eq $ev.Speed) {
                        $n.Speed = $null
                        $n.State = 'ok'
                        if ($speedState -in @('跳过', '仅延迟')) { $n.Status = '仅延迟' }
                        elseif ($speedState) { $n.Status = $speedState }
                        else { $n.Status = '测速失败' }
                    } else {
                        $n.Speed = [double]$ev.Speed
                        if ($speedState -eq '超时（部分）') {
                            $n.State = 'slow'
                            $n.Status = '低速/超时（部分）'
                        } elseif ([double]$ev.Speed -lt $script:LowSpeed) {
                            $n.State = 'slow'
                            $n.Status = ('低速 (<{0})' -f $script:LowSpeed)
                        } else {
                            $n.State = 'ok'
                            $n.Status = '完成'
                        }
                    }
                }
                Update-NodeRow $n
                if ($delay -le 0) {
                    # 延迟超时已在阶段一记录，这里不重复
                } elseif ($null -eq $ev.Speed) {
                    Add-Log ("[测速] {0}  {1}ms  {2}" -f $n.Name, $delay, $n.Status) 'info'
                } else {
                    Add-Log ("[测速] {0}  {1}ms  {2:0.00} MB/s{3}" -f $n.Name, $delay, [double]$ev.Speed, $(if ($speedState -eq '超时（部分）') { '（部分）' } else { '' })) $(if ($n.State -eq 'slow') { 'warn' } else { 'ok' })
                }
            }
            $script:Processed++
            $script:Progress.Value = [Math]::Min($script:Progress.Maximum, $script:Processed)
            Update-Counts
        }
        'error' {
            $script:WorkerError = [string]$ev.Message
            Add-Log ("测速失败：{0}" -f $ev.Message) 'fail'
        }
        'done' {
            $script:DoneEvent = $ev
        }
        'closed' { }
    }
}

function Invoke-TimerTick {
    if ($script:Sync) {
        $ev = $null
        while ($script:Sync.Events.TryDequeue([ref]$ev)) { Handle-WorkerEvent $ev }
    }
    if ($script:PS -and $script:Handle -and $script:Handle.IsCompleted) {
        $ps = $script:PS
        $handle = $script:Handle
        $mode = $script:Mode
        $script:PS = $null
        $script:Handle = $null
        $result = $null
        $errText = ''
        try { $result = @($ps.EndInvoke($handle)) } catch { $errText = $_.Exception.Message }
        if ($ps.HadErrors) {
            $streamErrors = @($ps.Streams.Error | ForEach-Object { $_.Exception.Message })
            if ($streamErrors.Count -gt 0) { $errText = ($streamErrors -join '; ') }
        }
        try { $ps.Dispose() } catch { }
        try { $script:Rs.Close(); $script:Rs.Dispose() } catch { }
        $script:Rs = $null
        if ($mode -eq 'fetch') { Complete-Fetch $result $errText }
        elseif ($mode -eq 'measure') { Complete-Measure $result $errText }
    }
}

function Complete-Fetch($result, [string]$errText) {
    $script:Busy = $false
    $script:Mode = ''
    $script:Progress.Style = [System.Windows.Forms.ProgressBarStyle]::Continuous
    $script:Progress.Value = 0
    if ($errText) { Add-Log "拉取线程异常：$errText" 'fail' }
    $res = $null
    if ($result -and @($result).Count -gt 0) { $res = @($result)[0] }
    if (-not $res) {
        Add-Log '订阅拉取失败：没有返回结果。' 'fail'
        Set-Status '订阅拉取失败'
        Update-UiState
        return
    }
    if (-not $res.Ok) {
        if ([string]$res.Error -eq '拉取已取消') {
            Add-Log '拉取已取消。' 'warn'
            Set-Status '拉取已取消'
        } else {
            Add-Log ("订阅拉取失败：{0}" -f $res.Error) 'fail'
            Set-Status '订阅拉取失败，请检查订阅链接或网络'
        }
        Update-UiState
        return
    }
    # 拉取+解析成功后才保存链接，粘错/过期链接不会覆盖原本可用的配置
    if ($res.Source -eq 'url' -and $script:PendingFetchUrl) { Save-SubUrl $script:PendingFetchUrl }
    foreach ($note in @($res.Notes)) { if ($note) { Add-Log ([string]$note) 'info' } }
    $list = New-Object System.Collections.ArrayList
    foreach ($n in @($res.Nodes)) {
        $rawName = [string]$n.Name
        $flagCode = Get-FlagCode $rawName
        $shownName = Get-DisplayName $rawName
        # 已经有国旗列了，就把名字前缀里的两位国家代码去掉，避免重复
        if ($flagCode -and $shownName -match '^[A-Z]{2}\s+') { $shownName = ($shownName -replace '^[A-Z]{2}\s+', '').Trim() }
        if (-not $shownName) { $shownName = $rawName }
        [void]$list.Add([pscustomobject]@{
            Name = $rawName
            Display = $shownName
            Flag = $flagCode
            Protocol = [string]$n.Protocol
            Server = [string]$n.Server
            Port = [int]$n.Port
            Yaml = [string]$n.Yaml
            Link = [string]$n.Link
            Selected = $true
            Delay = $null
            Speed = $null
            State = 'idle'
            Status = '待测'
        })
    }
    $script:Nodes = @($list)
    $script:SortCol = ''
    $script:SortDesc = $true
    Update-SortGlyphs
    Rebuild-Grid
    $counts = @{}
    foreach ($n in $script:Nodes) { $counts[$n.Protocol] = 1 + [int]$counts[$n.Protocol] }
    $summary = (@($counts.Keys | Sort-Object | ForEach-Object { "$_=$($counts[$_])" })) -join '  '
    Add-Log ("解析完成：{0} 个节点  {1}" -f $script:Nodes.Count, $summary) 'ok'
    $script:HistoryLoaded = $false
    if ($res.Stats) {
        $badCount = 0; $infoCount = 0
        try { $badCount = [int]$res.Stats.bad } catch { }
        try { $infoCount = [int]$res.Stats.info } catch { }
        if ($badCount -gt 0 -or $infoCount -gt 0) {
            Add-Log ("解析跳过：信息节点 {0} 个，格式错误 {1} 个" -f $infoCount, $badCount) 'warn'
        }
    }
    if ($res.UserInfo) {
        $traffic = Format-SubscriptionUserInfo ([string]$res.UserInfo)
        if ($traffic) { Add-Log ("订阅流量：{0}" -f $traffic) 'info' }
    }
    Set-Status ("共 {0} 个节点，已全部勾选。设置参数后点击「开始测速」。" -f $script:Nodes.Count)
    Update-Counts
    Update-UiState
}

function Complete-Measure($result, [string]$errText) {
    if ($script:Sync) {
        $ev = $null
        while ($script:Sync.Events.TryDequeue([ref]$ev)) { Handle-WorkerEvent $ev }
    }
    $script:Busy = $false
    $script:Mode = ''
    if ($errText) { Add-Log "测速线程异常：$errText" 'fail' }
    $done = $script:DoneEvent
    if ($done) {
        if ($done.Stopped) { Add-Log ("测速已停止：已测 {0} 个，延迟可用 {1}，完成测速 {2}" -f $done.Total, $done.Available, $done.Measured) 'warn' }
        else { Add-Log ("测速结束：共 {0} 个，延迟可用 {1}，完成测速 {2}" -f $done.Total, $done.Available, $done.Measured) 'step' }
        if ($done.Md) { Add-Log "结果已保存：$($done.Md)" 'ok' }
        if ($done.Csv) { Add-Log "结果已保存：$($done.Csv)" 'ok' }
        if ($done.Cleaned) { Add-Log '临时目录已清理（含节点凭据的配置已删除）。' 'info' }
        elseif ($script:WorkDir) { Add-Log "诊断目录（已删除含凭据的配置）：$($script:WorkDir)" 'info' }
        Log-ResultComparison
        $script:Progress.Value = $script:Progress.Maximum
        if (@($script:Nodes | Where-Object { $_.State -ne 'idle' -and $_.State -ne 'testing' }).Count -gt 0) {
            Sort-Nodes 'speed' $true
        }
        Set-Status '测速完成，可按速度/延迟点击表头排序，或点击「导出结果」。'
    } elseif ($script:WorkerError) {
        Set-Status ('测速失败：' + $script:WorkerError)
    } else {
        Set-Status '测速结束'
    }
    $script:Progress.Style = [System.Windows.Forms.ProgressBarStyle]::Continuous
    $script:Sync = $null
    $script:DoneEvent = $null
    $script:WorkerError = ''
    if ($script:Timer) { $script:Timer.Stop() }
    Update-Counts
    Update-UiState
}

function Start-Fetch {
    if ($script:Busy) { return }
    $url = $script:UrlBox.Text.Trim()
    if (-not $url) {
        [System.Windows.Forms.MessageBox]::Show('请先填写订阅链接。', 'nodesCatch', 'OK', 'Information') | Out-Null
        return
    }
    if (-not (Test-Path -LiteralPath $Core)) {
        [System.Windows.Forms.MessageBox]::Show("找不到内核：$Core", 'nodesCatch', 'OK', 'Error') | Out-Null
        return
    }
    $script:PendingFetchUrl = $url
    $script:Busy = $true
    $script:Mode = 'fetch'
    $script:Sync = [hashtable]::Synchronized(@{
        Stop = $false
        CorePid = 0
        Events = (New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]')
    })
    $script:GridUpdating = $true
    $script:SelectAll.Checked = $true
    $script:GridUpdating = $false
    $script:Progress.Style = [System.Windows.Forms.ProgressBarStyle]::Marquee
    Add-Log ("开始拉取订阅：{0}" -f (Get-SafeUrl $url)) 'step'
    Set-Status '正在拉取订阅并解析节点...'
    Update-UiState

    $rs = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace()
    $rs.ApartmentState = 'MTA'
    $rs.Open()
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($script:FetchWorker).AddArgument($Root).AddArgument($url).AddArgument($CoreLib).AddArgument($script:Sync)
    $script:Rs = $rs
    $script:PS = $ps
    $script:Handle = $ps.BeginInvoke()
    $script:Timer.Start()
}

function Start-Measure {
    if ($script:Busy) { return }
    $selected = @($script:Nodes | Where-Object { $_.Selected })
    if ($selected.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show('请先勾选要测速的节点。', 'nodesCatch', 'OK', 'Information') | Out-Null
        return
    }
    if (-not (Test-Path -LiteralPath $Core)) {
        [System.Windows.Forms.MessageBox]::Show("找不到内核：$Core", 'nodesCatch', 'OK', 'Error') | Out-Null
        return
    }
    if (@($selected | Where-Object { -not $_.Yaml }).Count -gt 0) {
        [System.Windows.Forms.MessageBox]::Show('当前列表是上次测速的历史结果，没有节点配置。请先点击「拉取节点」再测速。', 'nodesCatch', 'OK', 'Information') | Out-Null
        return
    }
    Save-UiSettings
    $script:Busy = $true
    $script:Mode = 'measure'
    $script:Processed = 0
    $script:DoneEvent = $null
    $script:WorkerError = ''
    $script:SkipSpeed = [bool]$script:SkipChk.Checked
    $testMB = [int]$script:SizeNum.Value
    $delayTimeout = [int]$script:TimeoutNum.Value
    $speedTimeout = [Math]::Max(15, $testMB * 6)

    foreach ($n in $selected) {
        $n.Delay = $null
        $n.Speed = $null
        $n.State = 'idle'
        $n.Status = '待测'
        Update-NodeRow $n
    }

    $workDir = Join-Path $env:TEMP ('nodescatch_gui_' + (Get-Date -Format 'yyyyMMdd_HHmmss_fff') + '_' + $PID)
    New-Item -ItemType Directory -Force -Path $workDir | Out-Null
    $script:WorkDir = $workDir
    $mixedPort = Get-FreePort
    $apiPort = Get-FreePort
    while ($apiPort -eq $mixedPort) { $apiPort = Get-FreePort }
    $sync = [hashtable]::Synchronized(@{
        Stop = $false
        CorePid = 0
        Events = (New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]')
    })
    $script:Sync = $sync
    $nodeData = @($selected | ForEach-Object { @{ Name = $_.Name; Yaml = $_.Yaml; Protocol = $_.Protocol; Server = $_.Server; Port = $_.Port } })

    $topN = [int]$script:TopNum.Value
    $script:Progress.Style = [System.Windows.Forms.ProgressBarStyle]::Continuous
    $script:Progress.Minimum = 0
    $script:Progress.Maximum = $(if ($script:SkipSpeed) { $selected.Count } else { $selected.Count * 2 })
    $script:Progress.Value = 0
    Add-Log ("开始测速：{0} 个节点，每个 {1} MB，延迟超时 {2}s{3}" -f $selected.Count, $testMB, $delayTimeout, $(if ($script:SkipSpeed) { '，仅测延迟' } else { "，测速前 $topN 名" })) 'step'
    Set-Status '正在启动 mihomo 内核...'
    Update-Counts
    Update-UiState

    $rs = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace()
    $rs.ApartmentState = 'MTA'
    $rs.Open()
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($script:MeasureWorker).AddArgument($Root).AddArgument($CoreLib).AddArgument($Core).AddArgument($nodeData).AddArgument($mixedPort).AddArgument($apiPort).AddArgument($testMB).AddArgument($delayTimeout).AddArgument($speedTimeout).AddArgument([bool]$script:SkipSpeed).AddArgument($topN).AddArgument($sync).AddArgument($workDir)
    $script:Rs = $rs
    $script:PS = $ps
    $script:Handle = $ps.BeginInvoke()
    $script:Timer.Start()
}

function Stop-Measure {
    if ($script:Sync -and $script:Busy) {
        $script:Sync.Stop = $true
        if ($script:Mode -eq 'fetch') {
            Add-Log '已请求停止拉取...' 'warn'
        } else {
            Add-Log '已请求停止，正在等待当前阶段收尾...' 'warn'
        }
        Set-Status '正在停止...'
        $script:StopBtn.Enabled = $false
    }
}

function Export-Results {
    $doneNodes = @($script:Nodes | Where-Object { $_.State -ne 'idle' -and $_.State -ne 'testing' })
    if ($doneNodes.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show('还没有测速结果。', 'nodesCatch', 'OK', 'Information') | Out-Null
        return
    }
    $dlg = New-Object System.Windows.Forms.SaveFileDialog
    $dlg.Title = '导出测速结果'
    $dlg.FileName = ('测速结果_{0}.csv' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    $dlg.Filter = 'CSV 文件 (*.csv)|*.csv|Markdown 文件 (*.md)|*.md'
    $resultDir = Join-Path $Root '测速结果'
    if (Test-Path -LiteralPath $resultDir) { $dlg.InitialDirectory = $resultDir }
    if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return }
    $path = $dlg.FileName
    $rows = @($doneNodes | ForEach-Object {
        [pscustomobject]@{
            节点 = $_.Name
            协议 = $_.Protocol
            服务器 = $_.Server
            端口 = $_.Port
            延迟ms = $(if ($_.Delay -and [int]$_.Delay -gt 0) { [int]$_.Delay } else { '超时' })
            速度MBps = $(if ($null -ne $_.Speed) { [math]::Round([double]$_.Speed, 2) } else { '-' })
            状态 = $_.Status
        }
    })
    if ($path.ToLowerInvariant().EndsWith('.md')) {
        $md = "| 节点 | 协议 | 延迟(ms) | 速度(MB/s) | 状态 |`r`n|---|---|---|---|---|`r`n"
        foreach ($r in $rows) { $md += "| $(ConvertTo-MdCell ([string]$r.节点)) | $($r.协议) | $($r.延迟ms) | $($r.速度MBps) | $($r.状态) |`r`n" }
        [IO.File]::WriteAllText($path, $md, (New-Object Text.UTF8Encoding($false)))
    } else {
        $rows | Export-Csv -Path $path -NoTypeInformation -Encoding UTF8
    }
    Add-Log "已导出结果：$path" 'ok'
}

# ---------- 界面 ----------
# 给本进程一个独立 AppID，否则任务栏会把它归到 powershell.exe 分组、沿用 PowerShell 图标
try {
    if (-not ('NodesCatchAppId' -as [type])) {
        Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
public class NodesCatchAppId {
    [DllImport("shell32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    public static extern int SetCurrentProcessExplicitAppUserModelID(string appId);
}
'@
    }
    [void][NodesCatchAppId]::SetCurrentProcessExplicitAppUserModelID('NodesCatch.SpeedTest.V21')
} catch { }
$form = New-Object System.Windows.Forms.Form
$form.Text = (T 'Title')
$form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
$form.MinimumSize = New-Object Drawing.Size(1120, 720)
$form.Font = $script:UiFont
$form.BackColor = [Drawing.Color]::FromArgb(241, 245, 249)
# 窗口/任务栏图标：优先用随包的 节点测速.ico，其次用本启动器 exe 自带图标
foreach ($iconSrc in @((Join-Path $Root '节点测速.ico'), (Join-Path $Root 'nodesCatch.exe'))) {
    if (-not $iconSrc) { continue }
    if (-not (Test-Path -LiteralPath $iconSrc)) { continue }
    try {
        if ($iconSrc.ToLowerInvariant().EndsWith('.ico')) {
            $form.Icon = New-Object Drawing.Icon($iconSrc)
        } else {
            $form.Icon = [Drawing.Icon]::ExtractAssociatedIcon($iconSrc)
        }
        break
    } catch { }
}
$wa = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$initW = [Math]::Min(1640, [Math]::Max(1120, $wa.Width - 40))
$initH = [Math]::Min(900, [Math]::Max(720, $wa.Height - 40))
if ($script:InitWinW -ge 1120) { $initW = [Math]::Min($script:InitWinW, $wa.Width) }
if ($script:InitWinH -ge 720) { $initH = [Math]::Min($script:InitWinH, $wa.Height) }
$form.Size = New-Object Drawing.Size($initW, $initH)
if ($script:InitWinX -ge $wa.X -and $script:InitWinY -ge $wa.Y -and
    $script:InitWinX -lt ($wa.X + $wa.Width - 200) -and $script:InitWinY -lt ($wa.Y + $wa.Height - 100)) {
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
    $form.Location = New-Object Drawing.Point($script:InitWinX, $script:InitWinY)
}

$layout = New-Object System.Windows.Forms.TableLayoutPanel
$layout.Dock = [System.Windows.Forms.DockStyle]::Fill
$layout.ColumnCount = 1
$layout.RowCount = 3
$layout.BackColor = $form.BackColor
[void]$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute, 132)))
[void]$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent, 100)))
[void]$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute, 156)))
$form.Controls.Add($layout)

# 顶部：标题栏 + 工具栏
$top = New-Object System.Windows.Forms.TableLayoutPanel
$top.Dock = [System.Windows.Forms.DockStyle]::Fill
$top.ColumnCount = 1
$top.RowCount = 2
$top.Margin = New-Object System.Windows.Forms.Padding(0)
$top.BackColor = $ColWhite
[void]$top.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute, 46)))
[void]$top.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute, 86)))
$layout.Controls.Add($top, 0, 0)

$header = New-Object System.Windows.Forms.Panel
$header.Dock = [System.Windows.Forms.DockStyle]::Fill
$header.Margin = New-Object System.Windows.Forms.Padding(0)
$header.BackColor = $ColHeaderBg
$top.Controls.Add($header, 0, 0)

$title = New-Object System.Windows.Forms.Label
$title.Name = 'title'
$title.Text = (T 'AppTitle')
$title.AutoSize = $true
$title.ForeColor = [Drawing.Color]::White
$title.Font = $script:HeaderFont
$title.BackColor = [Drawing.Color]::Transparent
$title.Location = New-Object Drawing.Point(16, 8)
$header.Controls.Add($title)

$subTitle = New-Object System.Windows.Forms.Label
$subTitle.Name = 'subTitle'
$subTitle.Text = (T 'SubTitle')
$subTitle.AutoSize = $true
$subTitle.ForeColor = $ColHeaderSub
$subTitle.Font = $script:UiFont
$subTitle.BackColor = [Drawing.Color]::Transparent
$subTitle.Location = New-Object Drawing.Point(196, 15)
$header.Controls.Add($subTitle)

$toolbar = New-Object System.Windows.Forms.Panel
$toolbar.Dock = [System.Windows.Forms.DockStyle]::Fill
$toolbar.Margin = New-Object System.Windows.Forms.Padding(0)
$toolbar.BackColor = $ColWhite
$top.Controls.Add($toolbar, 0, 1)

$lblUrl = New-Object System.Windows.Forms.Label
$lblUrl.Name = 'lblUrl'
$lblUrl.Text = (T 'Url')
$lblUrl.AutoSize = $true
$lblUrl.ForeColor = [Drawing.Color]::FromArgb(71, 85, 105)
$lblUrl.Location = New-Object Drawing.Point(16, 16)
$toolbar.Controls.Add($lblUrl)

$script:UrlBox = New-Object System.Windows.Forms.TextBox
$script:UrlBox.Location = New-Object Drawing.Point(82, 11)
$script:UrlBox.Size = New-Object Drawing.Size((1300 - 82 - 16 - 104 - 10 - 64), 28)
$script:UrlBox.Anchor = 'Top,Left,Right'
$script:UrlBox.Font = New-Object Drawing.Font('Microsoft YaHei UI', 9.5)
$script:UrlBox.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$script:UrlBox.PasswordChar = '●'
$script:UrlBox.Text = $script:InitUrl
$toolbar.Controls.Add($script:UrlBox)

$script:ShowUrlBtn = New-GhostButton (T 'Show') 56
$script:ShowUrlBtn.Location = New-Object Drawing.Point((1300 - 16 - 104 - 8 - 56), 9)
$script:ShowUrlBtn.Anchor = 'Top,Right'
$toolbar.Controls.Add($script:ShowUrlBtn)

$script:FetchBtn = New-FlatButton (T 'Fetch') $ColAccent 104
$script:FetchBtn.Location = New-Object Drawing.Point((1300 - 16 - 104), 9)
$script:FetchBtn.Anchor = 'Top,Right'
$script:FetchBtn.FlatAppearance.MouseOverBackColor = [Drawing.Color]::FromArgb(29, 78, 216)
$toolbar.Controls.Add($script:FetchBtn)

$lblFilter = New-Object System.Windows.Forms.Label
$lblFilter.Name = 'lblFilter'
$lblFilter.Text = (T 'Filter')
$lblFilter.AutoSize = $true
$lblFilter.ForeColor = [Drawing.Color]::FromArgb(71, 85, 105)
$lblFilter.Location = New-Object Drawing.Point(16, 54)
$toolbar.Controls.Add($lblFilter)

$script:FilterBox = New-Object System.Windows.Forms.TextBox
$script:FilterBox.Location = New-Object Drawing.Point(48, 49)
$script:FilterBox.Size = New-Object Drawing.Size(160, 28)
$script:FilterBox.Text = $script:InitFilter
$script:FilterBox.Font = New-Object Drawing.Font('Microsoft YaHei UI', 9.5)
$script:FilterBox.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$toolbar.Controls.Add($script:FilterBox)

$script:SelectAll = New-Object System.Windows.Forms.CheckBox
$script:SelectAll.Text = (T 'SelectAll')
$script:SelectAll.AutoSize = $true
$script:SelectAll.Checked = $true
$script:SelectAll.ForeColor = [Drawing.Color]::FromArgb(51, 65, 85)
$script:SelectAll.Location = New-Object Drawing.Point(220, 52)
$script:SelectAll.UseVisualStyleBackColor = $true
$toolbar.Controls.Add($script:SelectAll)

$script:SkipChk = New-Object System.Windows.Forms.CheckBox
$script:SkipChk.Text = (T 'SkipSpeed')
$script:SkipChk.AutoSize = $true
$script:SkipChk.ForeColor = [Drawing.Color]::FromArgb(51, 65, 85)
$script:SkipChk.Checked = $script:InitSkipSpeed
$script:SkipChk.Location = New-Object Drawing.Point(282, 52)
$script:SkipChk.UseVisualStyleBackColor = $true
$toolbar.Controls.Add($script:SkipChk)

$lblSize = New-Object System.Windows.Forms.Label
$lblSize.Name = 'lblSize'
$lblSize.Text = (T 'Size')
$lblSize.AutoSize = $true
$lblSize.ForeColor = [Drawing.Color]::FromArgb(71, 85, 105)
$lblSize.Location = New-Object Drawing.Point(380, 54)
$toolbar.Controls.Add($lblSize)

$script:SizeNum = New-Object System.Windows.Forms.NumericUpDown
$script:SizeNum.Location = New-Object Drawing.Point(442, 50)
$script:SizeNum.Size = New-Object Drawing.Size(52, 26)
$script:SizeNum.Minimum = 1
$script:SizeNum.Maximum = 100
$script:SizeNum.Value = $script:InitSizeMB
$script:SizeNum.TextAlign = [System.Windows.Forms.HorizontalAlignment]::Center
$toolbar.Controls.Add($script:SizeNum)

$lblMB = New-Object System.Windows.Forms.Label
$lblMB.Text = 'MB'
$lblMB.AutoSize = $true
$lblMB.ForeColor = [Drawing.Color]::FromArgb(100, 116, 139)
$lblMB.Location = New-Object Drawing.Point(498, 54)
$toolbar.Controls.Add($lblMB)

$lblTimeout = New-Object System.Windows.Forms.Label
$lblTimeout.Name = 'lblTimeout'
$lblTimeout.Text = (T 'Timeout')
$lblTimeout.AutoSize = $true
$lblTimeout.ForeColor = [Drawing.Color]::FromArgb(71, 85, 105)
$lblTimeout.Location = New-Object Drawing.Point(530, 54)
$toolbar.Controls.Add($lblTimeout)

$script:TimeoutNum = New-Object System.Windows.Forms.NumericUpDown
$script:TimeoutNum.Location = New-Object Drawing.Point(592, 50)
$script:TimeoutNum.Size = New-Object Drawing.Size(52, 26)
$script:TimeoutNum.Minimum = 1
$script:TimeoutNum.Maximum = 60
$script:TimeoutNum.Value = $script:InitTimeout
$script:TimeoutNum.TextAlign = [System.Windows.Forms.HorizontalAlignment]::Center
$toolbar.Controls.Add($script:TimeoutNum)

$lblSec = New-Object System.Windows.Forms.Label
$lblSec.Name = 'lblSec'
$lblSec.Text = (T 'Sec')
$lblSec.AutoSize = $true
$lblSec.ForeColor = [Drawing.Color]::FromArgb(100, 116, 139)
$lblSec.Location = New-Object Drawing.Point(648, 54)
$toolbar.Controls.Add($lblSec)

$lblTopN = New-Object System.Windows.Forms.Label
$lblTopN.Name = 'lblTopN'
$lblTopN.Text = (T 'TopN')
$lblTopN.AutoSize = $true
$lblTopN.ForeColor = [Drawing.Color]::FromArgb(71, 85, 105)
$lblTopN.Location = New-Object Drawing.Point(682, 54)
$toolbar.Controls.Add($lblTopN)

$script:TopNum = New-Object System.Windows.Forms.NumericUpDown
$script:TopNum.Location = New-Object Drawing.Point(732, 50)
$script:TopNum.Size = New-Object Drawing.Size(52, 26)
$script:TopNum.Minimum = 1
$script:TopNum.Maximum = 100
$script:TopNum.Value = $script:InitTopN
$script:TopNum.TextAlign = [System.Windows.Forms.HorizontalAlignment]::Center
$toolbar.Controls.Add($script:TopNum)

$lblTopUnit = New-Object System.Windows.Forms.Label
$lblTopUnit.Name = 'lblTopUnit'
$lblTopUnit.Text = (T 'TopUnit')
$lblTopUnit.AutoSize = $true
$lblTopUnit.ForeColor = [Drawing.Color]::FromArgb(100, 116, 139)
$lblTopUnit.Location = New-Object Drawing.Point(788, 54)
$toolbar.Controls.Add($lblTopUnit)

$script:StartBtn = New-FlatButton (T 'Start') $ColGreen 120
$script:StartBtn.Location = New-Object Drawing.Point((1300 - 16 - 92 - 8 - 72 - 8 - 120), 48)
$script:StartBtn.Anchor = 'Top,Right'
$script:StartBtn.FlatAppearance.MouseOverBackColor = [Drawing.Color]::FromArgb(21, 128, 61)
$toolbar.Controls.Add($script:StartBtn)

$script:StopBtn = New-GhostButton (T 'Stop') 72
$script:StopBtn.Location = New-Object Drawing.Point((1300 - 16 - 92 - 8 - 72), 48)
$script:StopBtn.Anchor = 'Top,Right'
$script:StopBtn.Enabled = $false
$toolbar.Controls.Add($script:StopBtn)

$script:ExportBtn = New-GhostButton (T 'Export') 92
$script:ExportBtn.Location = New-Object Drawing.Point((1300 - 16 - 92), 48)
$script:ExportBtn.Anchor = 'Top,Right'
$script:ExportBtn.Enabled = $false
$toolbar.Controls.Add($script:ExportBtn)

# 节点列表
$script:Grid = New-Object System.Windows.Forms.DataGridView
$script:Grid.Dock = [System.Windows.Forms.DockStyle]::Fill
$script:Grid.Margin = New-Object System.Windows.Forms.Padding(12, 8, 12, 4)
$script:Grid.AllowUserToAddRows = $false
$script:Grid.AllowUserToDeleteRows = $false
$script:Grid.AllowUserToResizeRows = $false
$script:Grid.RowHeadersVisible = $false
$script:Grid.SelectionMode = [System.Windows.Forms.DataGridViewSelectionMode]::FullRowSelect
$script:Grid.MultiSelect = $false
$script:Grid.BackgroundColor = $ColWhite
$script:Grid.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$script:Grid.CellBorderStyle = [System.Windows.Forms.DataGridViewCellBorderStyle]::SingleHorizontal
$script:Grid.GridColor = $ColBorder
$script:Grid.EnableHeadersVisualStyles = $false
$script:Grid.ColumnHeadersHeight = 34
$script:Grid.ColumnHeadersHeightSizeMode = [System.Windows.Forms.DataGridViewColumnHeadersHeightSizeMode]::DisableResizing
$script:Grid.ColumnHeadersDefaultCellStyle.BackColor = [Drawing.Color]::FromArgb(241, 245, 249)
$script:Grid.ColumnHeadersDefaultCellStyle.ForeColor = [Drawing.Color]::FromArgb(51, 65, 85)
$script:Grid.ColumnHeadersDefaultCellStyle.Font = $script:ButtonFont
$script:Grid.ColumnHeadersDefaultCellStyle.Alignment = [System.Windows.Forms.DataGridViewContentAlignment]::MiddleLeft
$script:Grid.ColumnHeadersDefaultCellStyle.Padding = New-Object System.Windows.Forms.Padding(4, 0, 0, 0)
$script:Grid.DefaultCellStyle.Font = $script:UiFont
$script:Grid.DefaultCellStyle.ForeColor = $ColText
$script:Grid.DefaultCellStyle.SelectionBackColor = [Drawing.Color]::FromArgb(219, 234, 254)
$script:Grid.DefaultCellStyle.SelectionForeColor = $ColHeaderBg
$script:Grid.DefaultCellStyle.Padding = New-Object System.Windows.Forms.Padding(4, 0, 0, 0)
$script:Grid.RowTemplate.Height = 30
$script:Grid.ShowCellToolTips = $true

$colSel = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
$colSel.Name = 'sel'
$colSel.HeaderText = (T 'ColSel')
$colSel.Width = 44
$colSel.SortMode = [System.Windows.Forms.DataGridViewColumnSortMode]::NotSortable
[void]$script:Grid.Columns.Add($colSel)

$colFlag = New-Object System.Windows.Forms.DataGridViewImageColumn
$colFlag.Name = 'flag'
$colFlag.HeaderText = ''
$colFlag.Width = 38
$colFlag.ImageLayout = [System.Windows.Forms.DataGridViewImageCellLayout]::Zoom
$colFlag.DefaultCellStyle.Alignment = [System.Windows.Forms.DataGridViewContentAlignment]::MiddleCenter
$colFlag.DefaultCellStyle.NullValue = $null
$colFlag.DefaultCellStyle.Padding = New-Object System.Windows.Forms.Padding(4, 3, 4, 3)
$colFlag.SortMode = [System.Windows.Forms.DataGridViewColumnSortMode]::NotSortable
$colFlag.Resizable = [System.Windows.Forms.DataGridViewTriState]::False
[void]$script:Grid.Columns.Add($colFlag)

$colName = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colName.Name = 'name'
$colName.HeaderText = (T 'ColName')
$colName.AutoSizeMode = [System.Windows.Forms.DataGridViewAutoSizeColumnMode]::Fill
$colName.FillWeight = 100
$colName.MinimumWidth = 220
$colName.SortMode = [System.Windows.Forms.DataGridViewColumnSortMode]::NotSortable
[void]$script:Grid.Columns.Add($colName)

$colProto = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colProto.Name = 'proto'
$colProto.HeaderText = (T 'ColProto')
$colProto.Width = 118
$colProto.SortMode = [System.Windows.Forms.DataGridViewColumnSortMode]::NotSortable
[void]$script:Grid.Columns.Add($colProto)

$colServer = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colServer.Name = 'server'
$colServer.HeaderText = (T 'ColServer')
$colServer.Width = 190
$colServer.SortMode = [System.Windows.Forms.DataGridViewColumnSortMode]::NotSortable
[void]$script:Grid.Columns.Add($colServer)

$colPort = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colPort.Name = 'port'
$colPort.HeaderText = (T 'ColPort')
$colPort.Width = 64
$colPort.SortMode = [System.Windows.Forms.DataGridViewColumnSortMode]::NotSortable
[void]$script:Grid.Columns.Add($colPort)

$colDelay = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colDelay.Name = 'delay'
$colDelay.HeaderText = (T 'ColDelay')
$colDelay.Width = 88
$colDelay.SortMode = [System.Windows.Forms.DataGridViewColumnSortMode]::NotSortable
[void]$script:Grid.Columns.Add($colDelay)

$colSpeed = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colSpeed.Name = 'speed'
$colSpeed.HeaderText = (T 'ColSpeed')
$colSpeed.Width = 96
$colSpeed.SortMode = [System.Windows.Forms.DataGridViewColumnSortMode]::NotSortable
[void]$script:Grid.Columns.Add($colSpeed)

$colStatus = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colStatus.Name = 'status'
$colStatus.HeaderText = (T 'ColStatus')
$colStatus.Width = 116
$colStatus.SortMode = [System.Windows.Forms.DataGridViewColumnSortMode]::NotSortable
[void]$script:Grid.Columns.Add($colStatus)

$layout.Controls.Add($script:Grid, 0, 1)

# 右键菜单：复制此节点（链接订阅复制原始链接，YAML 订阅复制节点 YAML 块）
$script:GridMenu = New-Object System.Windows.Forms.ContextMenuStrip
$copyItem = New-Object System.Windows.Forms.ToolStripMenuItem
$copyItem.Text = (T 'CopyNode')
$copyItem.Add_Click({
    $row = $script:Grid.CurrentRow
    if (-not $row) { return }
    $node = $row.Tag
    if (-not $node) { return }
    $text = ''
    $kind = ''
    if ($node.Link) { $text = [string]$node.Link; $kind = '原始链接' }
    elseif ($node.Yaml) { $text = [string]$node.Yaml; $kind = 'YAML 配置块' }
    if (-not $text) {
        Add-Log '该节点没有可复制的链接或配置（历史结果需先拉取订阅）。' 'warn'
        return
    }
    try {
        [System.Windows.Forms.Clipboard]::SetText($text)
        Add-Log ("已复制节点「{0}」的{1}到剪贴板。" -f $node.Name, $kind) 'ok'
    } catch {
        Add-Log ("复制失败：{0}" -f $_.Exception.Message) 'fail'
    }
})
[void]$script:GridMenu.Items.Add($copyItem)
$script:Grid.ContextMenuStrip = $script:GridMenu
$script:Grid.Add_CellMouseDown({
    param($sender, $e)
    if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Right -and $e.RowIndex -ge 0) {
        $sender.ClearSelection()
        $sender.Rows[$e.RowIndex].Selected = $true
        $sender.CurrentCell = $sender.Rows[$e.RowIndex].Cells['name']
    }
})

# 底部：日志 + 状态栏
$bottom = New-Object System.Windows.Forms.TableLayoutPanel
$bottom.Dock = [System.Windows.Forms.DockStyle]::Fill
$bottom.ColumnCount = 1
$bottom.RowCount = 2
$bottom.Margin = New-Object System.Windows.Forms.Padding(12, 0, 12, 8)
$bottom.BackColor = [Drawing.Color]::FromArgb(11, 18, 32)
[void]$bottom.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent, 100)))
[void]$bottom.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute, 28)))
$layout.Controls.Add($bottom, 0, 2)

$script:LogBox = New-Object System.Windows.Forms.RichTextBox
$script:LogBox.Dock = [System.Windows.Forms.DockStyle]::Fill
$script:LogBox.Margin = New-Object System.Windows.Forms.Padding(0)
$script:LogBox.BorderStyle = [System.Windows.Forms.BorderStyle]::None
$script:LogBox.BackColor = [Drawing.Color]::FromArgb(11, 18, 32)
$script:LogBox.ForeColor = [Drawing.Color]::FromArgb(203, 213, 225)
$script:LogBox.Font = $script:LogFont
$script:LogBox.ReadOnly = $true
$script:LogBox.WordWrap = $false
$script:LogBox.ScrollBars = [System.Windows.Forms.RichTextBoxScrollBars]::Vertical
$script:LogBox.DetectUrls = $false
$bottom.Controls.Add($script:LogBox, 0, 0)

$status = New-Object System.Windows.Forms.StatusStrip
$status.Dock = [System.Windows.Forms.DockStyle]::Fill
$status.SizingGrip = $false
$status.BackColor = $ColWhite
$status.ShowItemToolTips = $true

$script:StatusLabel = New-Object System.Windows.Forms.ToolStripStatusLabel
$script:StatusLabel.Text = (T 'Ready')
$script:StatusLabel.Spring = $true
$script:StatusLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleLeft
$script:StatusLabel.ForeColor = [Drawing.Color]::FromArgb(51, 65, 85)
[void]$status.Items.Add($script:StatusLabel)

$script:CountLabel = New-Object System.Windows.Forms.ToolStripStatusLabel
$script:CountLabel.Text = '节点 0 · 已选 0 · 延迟可用 0 · 已测速 0'
$script:CountLabel.ForeColor = $ColMuted
[void]$status.Items.Add($script:CountLabel)

$script:Progress = New-Object System.Windows.Forms.ToolStripProgressBar
$script:Progress.Size = New-Object Drawing.Size(200, 16)
$script:Progress.Style = [System.Windows.Forms.ProgressBarStyle]::Continuous
$script:Progress.Minimum = 0
$script:Progress.Maximum = 100
$script:Progress.Value = 0
[void]$status.Items.Add($script:Progress)
$bottom.Controls.Add($status, 0, 1)


# ---------- 语言切换 ----------
function Apply-Language {
    $form.Text = (T 'Title')
    $title.Text = (T 'AppTitle')
    $subTitle.Text = (T 'SubTitle')
    $subTitle.Location = New-Object Drawing.Point((32 + $title.Width), 15)
    $lblUrl.Text = (T 'Url')
    $lblFilter.Text = (T 'Filter')
    $lblSize.Text = (T 'Size')
    $lblTimeout.Text = (T 'Timeout')
    $lblSec.Text = (T 'Sec')
    $lblTopN.Text = (T 'TopN')
    $lblTopUnit.Text = (T 'TopUnit')
    if ($script:UrlBox.PasswordChar -eq [char]0) { $script:ShowUrlBtn.Text = (T 'Hide') }
    else { $script:ShowUrlBtn.Text = (T 'Show') }
    $script:FetchBtn.Text = (T 'Fetch')
    $script:SelectAll.Text = (T 'SelectAll')
    $script:SkipChk.Text = (T 'SkipSpeed')
    $script:StartBtn.Text = (T 'Start')
    $script:StopBtn.Text = (T 'Stop')
    $script:ExportBtn.Text = (T 'Export')
    $colSel.HeaderText = (T 'ColSel')
    $colName.HeaderText = (T 'ColName')
    $colProto.HeaderText = (T 'ColProto')
    $colServer.HeaderText = (T 'ColServer')
    $colPort.HeaderText = (T 'ColPort')
    $colDelay.HeaderText = (T 'ColDelay')
    $colSpeed.HeaderText = (T 'ColSpeed')
    $colStatus.HeaderText = (T 'ColStatus')
    $copyItem.Text = (T 'CopyNode')
    if (-not $script:Busy) { $script:StatusLabel.Text = (T 'Ready') }
    # 第二行按标签实际宽度顺序排布，避免长文案语言下重叠
    $x = 380
    foreach ($pair in @(@($lblSize, 54), @($script:SizeNum, 50), @($lblMB, 54), @($lblTimeout, 54), @($script:TimeoutNum, 50), @($lblSec, 54), @($lblTopN, 54), @($script:TopNum, 50), @($lblTopUnit, 54))) {
        $ctl = $pair[0]
        $ctl.Location = New-Object Drawing.Point($x, [int]$pair[1])
        $x += $ctl.Width + 8
    }
}

$script:LangCodes = @('zh-CN', 'zh-TW', 'en', 'ja', 'ko', 'de', 'fr', 'es', 'pt', 'ru')
$script:LangBox = New-Object System.Windows.Forms.ComboBox
$script:LangBox.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
$script:LangBox.Font = $script:UiFont
$script:LangBox.Size = New-Object Drawing.Size(150, 28)
$script:LangBox.Location = New-Object Drawing.Point((1300 - 16 - 150), 9)
$script:LangBox.Anchor = 'Top,Right'
foreach ($langName in @('简体中文', '繁體中文', 'English', '日本語', '한국어', 'Deutsch', 'Français', 'Español', 'Português', 'Русский')) {
    [void]$script:LangBox.Items.Add($langName)
}
$script:LangBox.SelectedIndex = [Math]::Max(0, [Array]::IndexOf($script:LangCodes, $script:LangCode))
$header.Controls.Add($script:LangBox)
Apply-Language
$script:LangBox.Add_SelectedIndexChanged({
    $idx = $script:LangBox.SelectedIndex
    if ($idx -lt 0 -or $idx -ge $script:LangCodes.Count) { return }
    $script:LangCode = $script:LangCodes[$idx]
    Apply-Language
    Save-UiSettings
})

# ---------- 事件 ----------
$script:Timer = New-Object System.Windows.Forms.Timer
$script:Timer.Interval = 150
$script:Timer.Add_Tick({ Invoke-TimerTick })

$script:FetchBtn.Add_Click({ Start-Fetch })
$script:ShowUrlBtn.Add_Click({
    if ($script:UrlBox.PasswordChar -eq [char]0) {
        $script:UrlBox.PasswordChar = '●'
        $script:ShowUrlBtn.Text = (T 'Show')
    } else {
        $script:UrlBox.PasswordChar = [char]0
        $script:ShowUrlBtn.Text = (T 'Hide')
    }
})
$script:UrlBox.Add_KeyDown({
    param($sender, $e)
    if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Enter) {
        $e.SuppressKeyPress = $true
        Start-Fetch
    }
})
$script:StartBtn.Add_Click({ Start-Measure })
$script:StopBtn.Add_Click({ Stop-Measure })
$script:ExportBtn.Add_Click({ Export-Results })
$script:FilterBox.Add_TextChanged({ Update-FilterVisibility })

$script:Grid.Add_ColumnHeaderMouseClick({
    param($sender, $e)
    $col = $sender.Columns[$e.ColumnIndex].Name
    if ($col -notin @('name', 'proto', 'delay', 'speed')) { return }
    if ($script:Busy -and $script:Mode -eq 'measure') { return }
    if ($script:SortCol -eq $col) { $desc = -not $script:SortDesc }
    elseif ($col -in @('name', 'proto')) { $desc = $false }
    else { $desc = $true }
    Sort-Nodes $col $desc
    Update-Counts
})

$script:Grid.Add_CurrentCellDirtyStateChanged({
    if ($script:GridUpdating) { return }
    if ($script:Grid.IsCurrentCellDirty) {
        $cell = $script:Grid.CurrentCell
        if ($cell -and $cell.ColumnIndex -eq 0) {
            [void]$script:Grid.CommitEdit([System.Windows.Forms.DataGridViewDataErrorContexts]::Commit)
        }
    }
})

$script:Grid.Add_CellValueChanged({
    param($sender, $e)
    if ($script:GridUpdating) { return }
    if ($e.ColumnIndex -ne 0) { return }
    $row = $sender.Rows[$e.RowIndex]
    $node = $row.Tag
    if ($node) {
        $node.Selected = [bool]$row.Cells['sel'].Value
        Update-Counts
        Sync-SelectAllState
    }
})

$script:SelectAll.Add_CheckedChanged({
    if ($script:GridUpdating) { return }
    $val = [bool]$script:SelectAll.Checked
    $script:GridUpdating = $true
    foreach ($row in $script:Grid.Rows) {
        if (-not $row.Visible) { continue }
        $node = $row.Tag
        if ($node) {
            $node.Selected = $val
            $row.Cells['sel'].Value = $val
        }
    }
    $script:GridUpdating = $false
    Update-Counts
})

$form.Add_Shown({
    $form.Activate()
    Add-Log '节点自动测速工具 V2.2 已启动（mihomo 内核）' 'step'
    try {
        $ver = (& $Core -v 2>&1 | Select-Object -First 1)
        if ($ver) { Add-Log ("内核版本：{0}" -f $ver) 'info' }
    } catch { }
    Add-Log ("工作目录：{0}" -f $Root) 'info'
    Load-LatestResult
    if ($script:InitUrl -and -not $NoAutoFetch) {
        $script:UrlBox.Text = $script:InitUrl
        Start-Fetch
    } else {
        Set-Status '请填写订阅链接后点击「拉取节点」。'
        Add-Log '未自动拉取订阅：请填写订阅链接后点击「拉取节点」。' 'info'
        Update-UiState
    }
})

$form.Add_FormClosing({
    param($sender, $e)
    Save-UiSettings
    if ($script:Sync) { $script:Sync.Stop = $true }
    if ($script:Timer) { $script:Timer.Stop() }
    if ($script:PS) {
        $deadline = (Get-Date).AddSeconds(3)
        while ($script:PS -and (Get-Date) -lt $deadline) {
            [System.Windows.Forms.Application]::DoEvents()
            Start-Sleep -Milliseconds 100
            if ($script:Handle -and $script:Handle.IsCompleted) {
                try { $ps = $script:PS; $h = $script:Handle; $null = $ps.EndInvoke($h); $ps.Dispose() } catch { }
                $script:PS = $null
                $script:Handle = $null
                try { $script:Rs.Close(); $script:Rs.Dispose() } catch { }
                $script:Rs = $null
            }
        }
        if ($script:Sync -and $script:Sync.CorePid) {
            try { Stop-Process -Id ([int]$script:Sync.CorePid) -Force -ErrorAction SilentlyContinue } catch { }
        }
    }
    try { $script:Mutex.ReleaseMutex() } catch { }
})

Update-UiState
[void][System.Windows.Forms.Application]::Run($form)
