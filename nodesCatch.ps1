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

# ---------- 界面多语言 ----------
$script:LangCode = 'zh-CN'
$script:LangTable = @{
    'zh-CN' = @{ Title = '节点自动测速工具(nodesCatch) - V2.2'; AppTitle = '节点自动测速工具'; SubTitle = 'nodesCatch V2.2  ·  mihomo 内核  ·  支持 VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = '订阅链接'; Show = '显示'; Hide = '隐藏'; History = '历史'; ClearHistory = '清空历史'; NoHistory = '暂无历史链接'; Fetch = '拉取节点'; Filter = '筛选'; SelectAll = '全选'; SkipSpeed = '仅测延迟'; Size = '测速大小'; Timeout = '延迟超时'; Sec = '秒'; TopN = '测速前'; TopUnit = '名'; Start = '开始测速'; Stop = '停止'; Export = '导出结果'; ColSel = '选'; ColName = '节点名称'; ColProto = '协议'; ColServer = '服务器'; ColPort = '端口'; ColDelay = '延迟(ms)'; ColSpeed = '速度(MB/s)'; ColStatus = '状态'; CopyNode = '复制此节点'; Ready = '就绪' }
    'zh-TW' = @{ Title = '節點自動測速工具(nodesCatch) - V2.2'; AppTitle = '節點自動測速工具'; SubTitle = 'nodesCatch V2.2  ·  mihomo 內核  ·  支援 VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = '訂閱連結'; Show = '顯示'; Hide = '隱藏'; History = '歷史'; ClearHistory = '清空歷史'; NoHistory = '暫無歷史連結'; Fetch = '拉取節點'; Filter = '篩選'; SelectAll = '全選'; SkipSpeed = '僅測延遲'; Size = '測速大小'; Timeout = '延遲逾時'; Sec = '秒'; TopN = '測速前'; TopUnit = '名'; Start = '開始測速'; Stop = '停止'; Export = '匯出結果'; ColSel = '選'; ColName = '節點名稱'; ColProto = '協議'; ColServer = '伺服器'; ColPort = '連接埠'; ColDelay = '延遲(ms)'; ColSpeed = '速度(MB/s)'; ColStatus = '狀態'; CopyNode = '複製此節點'; Ready = '就緒' }
    'en' = @{ Title = 'Node Speed Test (nodesCatch) - V2.2'; AppTitle = 'Node Speed Test'; SubTitle = 'nodesCatch V2.2  ·  mihomo core  ·  Supports VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = 'Subscription URL'; Show = 'Show'; Hide = 'Hide'; History = 'History'; ClearHistory = 'Clear history'; NoHistory = 'No history yet'; Fetch = 'Fetch Nodes'; Filter = 'Filter'; SelectAll = 'Select All'; SkipSpeed = 'Latency Only'; Size = 'Test Size'; Timeout = 'Latency Timeout'; Sec = 's'; TopN = 'Top'; TopUnit = 'nodes'; Start = 'Start Test'; Stop = 'Stop'; Export = 'Export Results'; ColSel = 'Sel'; ColName = 'Node Name'; ColProto = 'Protocol'; ColServer = 'Server'; ColPort = 'Port'; ColDelay = 'Latency (ms)'; ColSpeed = 'Speed (MB/s)'; ColStatus = 'Status'; CopyNode = 'Copy This Node'; Ready = 'Ready' }
    'ja' = @{ Title = 'ノード自動速度テスト (nodesCatch) - V2.2'; AppTitle = 'ノード自動速度テスト'; SubTitle = 'nodesCatch V2.2  ·  mihomo コア  ·  VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks 対応'; Url = 'サブスクリプションURL'; Show = '表示'; Hide = '非表示'; History = '履歴'; ClearHistory = '履歴を消去'; NoHistory = '履歴なし'; Fetch = 'ノード取得'; Filter = 'フィルター'; SelectAll = 'すべて選択'; SkipSpeed = '遅延のみ'; Size = 'テストサイズ'; Timeout = '遅延タイムアウト'; Sec = '秒'; TopN = '速度テスト上位'; TopUnit = '件'; Start = 'テスト開始'; Stop = '停止'; Export = '結果をエクスポート'; ColSel = '選択'; ColName = 'ノード名'; ColProto = 'プロトコル'; ColServer = 'サーバー'; ColPort = 'ポート'; ColDelay = '遅延(ms)'; ColSpeed = '速度(MB/s)'; ColStatus = '状態'; CopyNode = 'このノードをコピー'; Ready = '準備完了' }
    'ko' = @{ Title = '노드 자동 속도 테스트 (nodesCatch) - V2.2'; AppTitle = '노드 자동 속도 테스트'; SubTitle = 'nodesCatch V2.2  ·  mihomo 코어  ·  VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks 지원'; Url = '구독 링크'; Show = '표시'; Hide = '숨기기'; History = '기록'; ClearHistory = '기록 지우기'; NoHistory = '기록 없음'; Fetch = '노드 가져오기'; Filter = '필터'; SelectAll = '모두 선택'; SkipSpeed = '지연만 측정'; Size = '테스트 크기'; Timeout = '지연 제한 시간'; Sec = '초'; TopN = '속도 측정 상위'; TopUnit = '개'; Start = '테스트 시작'; Stop = '중지'; Export = '결과 내보내기'; ColSel = '선택'; ColName = '노드 이름'; ColProto = '프로토콜'; ColServer = '서버'; ColPort = '포트'; ColDelay = '지연(ms)'; ColSpeed = '속도(MB/s)'; ColStatus = '상태'; CopyNode = '이 노드 복사'; Ready = '준비 완료' }
    'de' = @{ Title = 'Knoten-Geschwindigkeitstest (nodesCatch) - V2.2'; AppTitle = 'Knoten-Geschwindigkeitstest'; SubTitle = 'nodesCatch V2.2  ·  mihomo-Kern  ·  Unterstützt VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = 'Abo-Link'; Show = 'Anzeigen'; Hide = 'Ausblenden'; History = 'Verlauf'; ClearHistory = 'Verlauf löschen'; NoHistory = 'Kein Verlauf'; Fetch = 'Knoten laden'; Filter = 'Filter'; SelectAll = 'Alle auswählen'; SkipSpeed = 'Nur Latenz'; Size = 'Testgröße'; Timeout = 'Latenz-Timeout'; Sec = 's'; TopN = 'Top'; TopUnit = 'Knoten'; Start = 'Test starten'; Stop = 'Stopp'; Export = 'Ergebnisse exportieren'; ColSel = 'Ausw.'; ColName = 'Knotenname'; ColProto = 'Protokoll'; ColServer = 'Server'; ColPort = 'Port'; ColDelay = 'Latenz (ms)'; ColSpeed = 'Geschwindigkeit (MB/s)'; ColStatus = 'Status'; CopyNode = 'Diesen Knoten kopieren'; Ready = 'Bereit' }
    'fr' = @{ Title = 'Test de vitesse des nœuds (nodesCatch) - V2.2'; AppTitle = 'Test de vitesse des nœuds'; SubTitle = 'nodesCatch V2.2  ·  noyau mihomo  ·  Prend en charge VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = 'Lien d''abonnement'; Show = 'Afficher'; Hide = 'Masquer'; History = 'Historique'; ClearHistory = 'Effacer l''historique'; NoHistory = 'Aucun historique'; Fetch = 'Récupérer les nœuds'; Filter = 'Filtre'; SelectAll = 'Tout sélectionner'; SkipSpeed = 'Latence uniquement'; Size = 'Taille du test'; Timeout = 'Délai de latence'; Sec = 's'; TopN = 'Top'; TopUnit = 'nœuds'; Start = 'Démarrer le test'; Stop = 'Arrêter'; Export = 'Exporter les résultats'; ColSel = 'Sél.'; ColName = 'Nom du nœud'; ColProto = 'Protocole'; ColServer = 'Serveur'; ColPort = 'Port'; ColDelay = 'Latence (ms)'; ColSpeed = 'Vitesse (Mo/s)'; ColStatus = 'État'; CopyNode = 'Copier ce nœud'; Ready = 'Prêt' }
    'es' = @{ Title = 'Prueba de velocidad de nodos (nodesCatch) - V2.2'; AppTitle = 'Prueba de velocidad de nodos'; SubTitle = 'nodesCatch V2.2  ·  núcleo mihomo  ·  Compatible con VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = 'Enlace de suscripción'; Show = 'Mostrar'; Hide = 'Ocultar'; History = 'Historial'; ClearHistory = 'Borrar historial'; NoHistory = 'Sin historial'; Fetch = 'Obtener nodos'; Filter = 'Filtro'; SelectAll = 'Seleccionar todo'; SkipSpeed = 'Solo latencia'; Size = 'Tamaño'; Timeout = 'Límite latencia'; Sec = 's'; TopN = 'Top'; TopUnit = 'nodos'; Start = 'Iniciar prueba'; Stop = 'Detener'; Export = 'Exportar resultados'; ColSel = 'Sel.'; ColName = 'Nombre del nodo'; ColProto = 'Protocolo'; ColServer = 'Servidor'; ColPort = 'Puerto'; ColDelay = 'Latencia (ms)'; ColSpeed = 'Velocidad (MB/s)'; ColStatus = 'Estado'; CopyNode = 'Copiar este nodo'; Ready = 'Listo' }
    'pt' = @{ Title = 'Teste de velocidade de nós (nodesCatch) - V2.2'; AppTitle = 'Teste de velocidade de nós'; SubTitle = 'nodesCatch V2.2  ·  núcleo mihomo  ·  Suporta VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = 'Link de assinatura'; Show = 'Mostrar'; Hide = 'Ocultar'; History = 'Histórico'; ClearHistory = 'Limpar histórico'; NoHistory = 'Sem histórico'; Fetch = 'Buscar nós'; Filter = 'Filtro'; SelectAll = 'Selecionar tudo'; SkipSpeed = 'Somente latência'; Size = 'Tamanho'; Timeout = 'Limite latência'; Sec = 's'; TopN = 'Top'; TopUnit = 'nós'; Start = 'Iniciar teste'; Stop = 'Parar'; Export = 'Exportar resultados'; ColSel = 'Sel.'; ColName = 'Nome do nó'; ColProto = 'Protocolo'; ColServer = 'Servidor'; ColPort = 'Porta'; ColDelay = 'Latência (ms)'; ColSpeed = 'Velocidade (MB/s)'; ColStatus = 'Status'; CopyNode = 'Copiar este nó'; Ready = 'Pronto' }
    'ru' = @{ Title = 'Тест скорости узлов (nodesCatch) - V2.2'; AppTitle = 'Тест скорости узлов'; SubTitle = 'nodesCatch V2.2  ·  ядро mihomo  ·  Поддерживает VLESS-REALITY / Hysteria2 / TUIC / VMess / Trojan / Shadowsocks'; Url = 'Ссылка подписки'; Show = 'Показать'; Hide = 'Скрыть'; History = 'История'; ClearHistory = 'Очистить историю'; NoHistory = 'История пуста'; Fetch = 'Получить узлы'; Filter = 'Фильтр'; SelectAll = 'Выбрать все'; SkipSpeed = 'Только задержка'; Size = 'Размер теста'; Timeout = 'Тайм-аут задержки'; Sec = 'с'; TopN = 'Топ'; TopUnit = 'узлов'; Start = 'Начать тест'; Stop = 'Стоп'; Export = 'Экспорт результатов'; ColSel = 'Выб.'; ColName = 'Имя узла'; ColProto = 'Протокол'; ColServer = 'Сервер'; ColPort = 'Порт'; ColDelay = 'Задержка (мс)'; ColSpeed = 'Скорость (МБ/с)'; ColStatus = 'Статус'; CopyNode = 'Копировать этот узел'; Ready = 'Готово' }
}
function T([string]$key) {
    $tbl = $script:LangTable[$script:LangCode]
    if ($tbl -and $tbl.ContainsKey($key)) { return [string]$tbl[$key] }
    if ($script:LangTable['zh-CN'].ContainsKey($key)) { return [string]$script:LangTable['zh-CN'][$key] }
    return $key
}


# 状态词内部保持中文（CSV 读写与逻辑比较不变），仅显示层翻译
$script:StatusKeys = @{
    '待测' = 'StPending'; '上次结果' = 'StLastResult'; '超时' = 'StTimeout'; '延迟超时' = 'StDelayTimeout'
    '延迟可用' = 'StDelayOk'; '仅延迟' = 'StLatencyOnly'; '配置错误已剔除' = 'StConfigRemoved'
    '未测速（延迟靠后）' = 'StNotTested'; '已停止' = 'StStopped'; '失败' = 'StFailed'; '测速失败' = 'StSpeedFailed'
    '超时（部分）' = 'StPartialTimeout'; '完成' = 'StDone'; '测速中...' = 'StTesting'
    '低速/超时（部分）' = 'StSlowPartial'; '跳过' = 'StSkipped'
}
function Get-StatusText([string]$status) {
    if ($script:StatusKeys.ContainsKey($status)) { return (T $script:StatusKeys[$status]) }
    if ($status -match '^低速 \(<(.+)\)$') { return ((T 'StSlow') -f $matches[1]) }
    return $status
}

# 日志 / 状态 / 弹窗文案（与界面文案同一语言表）
$script:LangTable['zh-CN'] += @{
    StPending = '待测'; StLastResult = '上次结果'; StTimeout = '超时'
    StDelayTimeout = '延迟超时'; StDelayOk = '延迟可用'; StLatencyOnly = '仅延迟'
    StConfigRemoved = '配置错误已剔除'; StNotTested = '未测速（延迟靠后）'; StStopped = '已停止'
    StFailed = '失败'; StSpeedFailed = '测速失败'; StPartialTimeout = '超时（部分）'
    StDone = '完成'; StTesting = '测速中...'; StSlowPartial = '低速/超时（部分）'
    StSlow = '低速 (<{0})'; StPartialSuffix = '（部分）'; StSkipped = '跳过'
    LogListSep = '、'; LogCounts = '节点 {0} · 已选 {1} · 延迟可用 {2} · 已测速 {3}'; LogSubSaved = '订阅链接已保存到 nodeConfig.json（原文件备份为 nodeConfig.json.bak）'
    LogSubSaveFail = '保存订阅链接失败：{0}'; LogLoadedLast = '已载入上次结果（{0}，{1} 个节点）；拉取订阅后将替换为最新节点。'; LogCompare = '与上次结果对比（{0} 个可比节点）：速度上升 {1}、下降 {2}、基本持平 {3}，平均变化 {4:+0.0;-0.0;0.0}%'
    LogPreflightFail = '配置预检未通过，正在定位并剔除坏节点...（{0}）'; LogPreflightAnomaly = '预检结果异常（大半节点被判坏），已跳过剔除，按全部节点继续。'; LogRemovedBad = '已剔除 {0} 个配置异常节点：{1}'
    LogMeasureStoppedThrow = '测速已停止'; LogCoreStartFail = '内核启动失败：{0}'; LogPhase1 = '阶段一：并发测延迟'
    LogPhase1Log = '阶段一：{0} 个节点并发测延迟（8 并发，低延迟节点测 3 次取中位数）'; LogPhase2Log = '阶段二：延迟前 {0} 名测下载速度（每节点 {1} MB，低速自动早停；速度已扣除首字节等待时间）'; MdTitle = '订阅测速结果 {0}'
    MdSummary = '节点总数: {0}   延迟可用: {1}   完成测速: {2}'; LogCoreReady = 'mihomo 内核已就绪（混合端口 {0}，控制端口 {1}，已启用随机鉴权）'; LogDelayFail = '[延迟 {0}/{1}] {2}  {3}'
    LogDelayOk = '[延迟 {0}/{1}] {2}  {3}ms'; StatusPhase2 = '阶段二测速 [{0}/{1}]：{2}'; LogSpeedLine = '[测速] {0}  {1}ms  {2}'
    LogSpeedOk = '[测速] {0}  {1}ms  {2:0.00} MB/s{3}'; LogMeasureFail = '测速失败：{0}'; LogFetchThreadErr = '拉取线程异常：{0}'
    LogFetchNoResult = '订阅拉取失败：没有返回结果。'; StatusFetchFailed = '订阅拉取失败'; LogFetchCancelled = '拉取已取消。'
    StatusFetchCancelled = '拉取已取消'; LogFetchFailed = '订阅拉取失败：{0}'; StatusFetchFailedHint = '订阅拉取失败，请检查订阅链接或网络'
    LogParsed = '解析完成：{0} 个节点  {1}'; LogParseSkipped = '解析跳过：信息节点 {0} 个，格式错误 {1} 个'; LogTraffic = '订阅流量：{0}'
    StatusFetched = '共 {0} 个节点，已全部勾选。设置参数后点击「开始测速」。'; LogMeasureThreadErr = '测速线程异常：{0}'; LogMeasureStoppedSummary = '测速已停止：已测 {0} 个，延迟可用 {1}，完成测速 {2}'
    LogMeasureDoneSummary = '测速结束：共 {0} 个，延迟可用 {1}，完成测速 {2}'; LogResultSaved = '结果已保存：{0}'; LogTempCleaned = '临时目录已清理（含节点凭据的配置已删除）。'
    LogDiagDir = '诊断目录（已删除含凭据的配置）：{0}'; StatusMeasureDone = '测速完成，可按速度/延迟点击表头排序，或点击「导出结果」。'; StatusMeasureEnded = '测速结束'
    MsgFillUrl = '请先填写订阅链接。'; MsgCoreNotFound = '找不到内核：{0}'; LogFetchStart = '开始拉取订阅：{0}'
    StatusFetching = '正在拉取订阅并解析节点...'; MsgSelectNodes = '请先勾选要测速的节点。'; MsgHistoryOnly = '当前列表是上次测速的历史结果，没有节点配置。请先点击「拉取节点」再测速。'
    LogMeasureStart = '开始测速：{0} 个节点，每个 {1} MB，延迟超时 {2}s{3}'; LogMeasureStartLatencyOnly = '，仅测延迟'; LogMeasureStartTop = '，测速前 {0} 名'
    StatusCoreStarting = '正在启动 mihomo 内核...'; LogStopFetch = '已请求停止拉取...'; LogStopMeasure = '已请求停止，正在等待当前阶段收尾...'
    StatusStopping = '正在停止...'; MsgNoResults = '还没有测速结果。'; DlgExportTitle = '导出测速结果'
    DlgFilter = 'CSV 文件 (*.csv)|*.csv|Markdown 文件 (*.md)|*.md'; LogExported = '已导出结果：{0}'; LogCopyKindLink = '原始链接'
    LogCopyKindYaml = 'YAML 配置块'; LogCopyNone = '该节点没有可复制的链接或配置（历史结果需先拉取订阅）。'; LogCopied = '已复制节点「{0}」的{1}到剪贴板。'
    LogCopyFail = '复制失败：{0}'; LogStarted = '节点自动测速工具 V2.2 已启动（mihomo 内核）'; LogCoreVersion = '内核版本：{0}'
    LogWorkDir = '工作目录：{0}'; StatusFillUrl = '请填写订阅链接后点击「拉取节点」。'; LogNoAutoFetch = '未自动拉取订阅：请填写订阅链接后点击「拉取节点」。'
    MsgMissingCoreLib = '缺少核心库：{0}'; MsgAlreadyRunning = '节点自动测速工具已经在运行。'
}
$script:LangTable['zh-TW'] += @{
    StPending = '待測'; StLastResult = '上次結果'; StTimeout = '逾時'
    StDelayTimeout = '延遲逾時'; StDelayOk = '延遲可用'; StLatencyOnly = '僅延遲'
    StConfigRemoved = '設定錯誤已剔除'; StNotTested = '未測速（延遲靠後）'; StStopped = '已停止'
    StFailed = '失敗'; StSpeedFailed = '測速失敗'; StPartialTimeout = '逾時（部分）'
    StDone = '完成'; StTesting = '測速中...'; StSlowPartial = '低速/逾時（部分）'
    StSlow = '低速 (<{0})'; StPartialSuffix = '（部分）'; StSkipped = '跳過'
    LogListSep = '、'; LogCounts = '節點 {0} · 已選 {1} · 延遲可用 {2} · 已測速 {3}'; LogSubSaved = '訂閱連結已儲存到 nodeConfig.json（原檔案備份為 nodeConfig.json.bak）'
    LogSubSaveFail = '儲存訂閱連結失敗：{0}'; LogLoadedLast = '已載入上次結果（{0}，{1} 個節點）；拉取訂閱後將替換為最新節點。'; LogCompare = '與上次結果對比（{0} 個可比節點）：速度上升 {1}、下降 {2}、基本持平 {3}，平均變化 {4:+0.0;-0.0;0.0}%'
    LogPreflightFail = '設定預檢未通過，正在定位並剔除壞節點...（{0}）'; LogPreflightAnomaly = '預檢結果異常（大半節點被判壞），已跳過剔除，按全部節點繼續。'; LogRemovedBad = '已剔除 {0} 個設定異常節點：{1}'
    LogMeasureStoppedThrow = '測速已停止'; LogCoreStartFail = '內核啟動失敗：{0}'; LogPhase1 = '階段一：並發測延遲'
    LogPhase1Log = '階段一：{0} 個節點並發測延遲（8 並發，低延遲節點測 3 次取中位數）'; LogPhase2Log = '階段二：延遲前 {0} 名測下載速度（每節點 {1} MB，低速自動早停；速度已扣除首字節等待時間）'; MdTitle = '訂閱測速結果 {0}'
    MdSummary = '節點總數: {0}   延遲可用: {1}   完成測速: {2}'; LogCoreReady = 'mihomo 內核已就緒（混合連接埠 {0}，控制連接埠 {1}，已啟用隨機鑑權）'; LogDelayFail = '[延遲 {0}/{1}] {2}  {3}'
    LogDelayOk = '[延遲 {0}/{1}] {2}  {3}ms'; StatusPhase2 = '階段二測速 [{0}/{1}]：{2}'; LogSpeedLine = '[測速] {0}  {1}ms  {2}'
    LogSpeedOk = '[測速] {0}  {1}ms  {2:0.00} MB/s{3}'; LogMeasureFail = '測速失敗：{0}'; LogFetchThreadErr = '拉取執行緒異常：{0}'
    LogFetchNoResult = '訂閱拉取失敗：沒有返回結果。'; StatusFetchFailed = '訂閱拉取失敗'; LogFetchCancelled = '拉取已取消。'
    StatusFetchCancelled = '拉取已取消'; LogFetchFailed = '訂閱拉取失敗：{0}'; StatusFetchFailedHint = '訂閱拉取失敗，請檢查訂閱連結或網路'
    LogParsed = '解析完成：{0} 個節點  {1}'; LogParseSkipped = '解析跳過：資訊節點 {0} 個，格式錯誤 {1} 個'; LogTraffic = '訂閱流量：{0}'
    StatusFetched = '共 {0} 個節點，已全部勾選。設定參數後點擊「開始測速」。'; LogMeasureThreadErr = '測速執行緒異常：{0}'; LogMeasureStoppedSummary = '測速已停止：已測 {0} 個，延遲可用 {1}，完成測速 {2}'
    LogMeasureDoneSummary = '測速結束：共 {0} 個，延遲可用 {1}，完成測速 {2}'; LogResultSaved = '結果已儲存：{0}'; LogTempCleaned = '暫存目錄已清理（含節點憑據的設定已刪除）。'
    LogDiagDir = '診斷目錄（已刪除含憑據的設定）：{0}'; StatusMeasureDone = '測速完成，可按速度/延遲點擊表頭排序，或點擊「匯出結果」。'; StatusMeasureEnded = '測速結束'
    MsgFillUrl = '請先填寫訂閱連結。'; MsgCoreNotFound = '找不到內核：{0}'; LogFetchStart = '開始拉取訂閱：{0}'
    StatusFetching = '正在拉取訂閱並解析節點...'; MsgSelectNodes = '請先勾選要測速的節點。'; MsgHistoryOnly = '目前列表是上次測速的歷史結果，沒有節點設定。請先點擊「拉取節點」再測速。'
    LogMeasureStart = '開始測速：{0} 個節點，每個 {1} MB，延遲逾時 {2}s{3}'; LogMeasureStartLatencyOnly = '，僅測延遲'; LogMeasureStartTop = '，測速前 {0} 名'
    StatusCoreStarting = '正在啟動 mihomo 內核...'; LogStopFetch = '已請求停止拉取...'; LogStopMeasure = '已請求停止，正在等待目前階段收尾...'
    StatusStopping = '正在停止...'; MsgNoResults = '還沒有測速結果。'; DlgExportTitle = '匯出測速結果'
    DlgFilter = 'CSV 檔案 (*.csv)|*.csv|Markdown 檔案 (*.md)|*.md'; LogExported = '已匯出結果：{0}'; LogCopyKindLink = '原始連結'
    LogCopyKindYaml = 'YAML 設定區塊'; LogCopyNone = '該節點沒有可複製的連結或設定（歷史結果需先拉取訂閱）。'; LogCopied = '已複製節點「{0}」的{1}到剪貼簿。'
    LogCopyFail = '複製失敗：{0}'; LogStarted = '節點自動測速工具 V2.2 已啟動（mihomo 內核）'; LogCoreVersion = '內核版本：{0}'
    LogWorkDir = '工作目錄：{0}'; StatusFillUrl = '請填寫訂閱連結後點擊「拉取節點」。'; LogNoAutoFetch = '未自動拉取訂閱：請填寫訂閱連結後點擊「拉取節點」。'
    MsgMissingCoreLib = '缺少核心庫：{0}'; MsgAlreadyRunning = '節點自動測速工具已經在運行。'
}
$script:LangTable['en'] += @{
    StPending = 'Pending'; StLastResult = 'Last result'; StTimeout = 'Timeout'
    StDelayTimeout = 'Latency timeout'; StDelayOk = 'Latency OK'; StLatencyOnly = 'Latency only'
    StConfigRemoved = 'Removed (bad config)'; StNotTested = 'Not speed-tested (higher latency)'; StStopped = 'Stopped'
    StFailed = 'Failed'; StSpeedFailed = 'Speed test failed'; StPartialTimeout = 'Timeout (partial)'
    StDone = 'Done'; StTesting = 'Testing...'; StSlowPartial = 'Slow/timeout (partial)'
    StSlow = 'Slow (<{0})'; StPartialSuffix = ' (partial)'; StSkipped = 'Skipped'
    LogListSep = ', '; LogCounts = 'Nodes {0} · Selected {1} · Latency OK {2} · Speed-tested {3}'; LogSubSaved = 'Subscription URL saved to nodeConfig.json (original backed up as nodeConfig.json.bak)'
    LogSubSaveFail = 'Failed to save subscription URL: {0}'; LogLoadedLast = 'Loaded last result ({0}, {1} nodes); fetching the subscription will replace them with the latest nodes.'; LogCompare = 'Compared with last result ({0} comparable nodes): faster {1}, slower {2}, about the same {3}, average change {4:+0.0;-0.0;0.0}%'
    LogPreflightFail = 'Config preflight failed; locating and removing bad nodes... ({0})'; LogPreflightAnomaly = 'Preflight result looks abnormal (most nodes flagged bad); skipping removal and continuing with all nodes.'; LogRemovedBad = 'Removed {0} node(s) with bad config: {1}'
    LogMeasureStoppedThrow = 'Speed test stopped'; LogCoreStartFail = 'Core failed to start: {0}'; LogPhase1 = 'Phase 1: concurrent latency test'
    LogPhase1Log = 'Phase 1: latency test for {0} nodes (8 concurrent; low-latency nodes measured 3 times, median taken)'; LogPhase2Log = 'Phase 2: download speed test for top {0} by latency ({1} MB per node, slow nodes stop early; time to first byte excluded)'; MdTitle = 'Subscription speed test results {0}'
    MdSummary = 'Total nodes: {0}   Latency OK: {1}   Speed-tested: {2}'; LogCoreReady = 'mihomo core ready (mixed port {0}, control port {1}, random authentication enabled)'; LogDelayFail = '[Latency {0}/{1}] {2}  {3}'
    LogDelayOk = '[Latency {0}/{1}] {2}  {3}ms'; StatusPhase2 = 'Phase 2 speed test [{0}/{1}]: {2}'; LogSpeedLine = '[Speed] {0}  {1}ms  {2}'
    LogSpeedOk = '[Speed] {0}  {1}ms  {2:0.00} MB/s{3}'; LogMeasureFail = 'Speed test failed: {0}'; LogFetchThreadErr = 'Fetch thread error: {0}'
    LogFetchNoResult = 'Subscription fetch failed: no result returned.'; StatusFetchFailed = 'Subscription fetch failed'; LogFetchCancelled = 'Fetch cancelled.'
    StatusFetchCancelled = 'Fetch cancelled'; LogFetchFailed = 'Subscription fetch failed: {0}'; StatusFetchFailedHint = 'Subscription fetch failed; check the subscription URL or your network'
    LogParsed = 'Parsed: {0} nodes  {1}'; LogParseSkipped = 'Skipped while parsing: {0} info node(s), {1} malformed'; LogTraffic = 'Subscription traffic: {0}'
    StatusFetched = '{0} nodes, all selected. Set parameters, then click "Start Test".'; LogMeasureThreadErr = 'Speed test thread error: {0}'; LogMeasureStoppedSummary = 'Speed test stopped: {0} tested, {1} with OK latency, {2} speed-tested'
    LogMeasureDoneSummary = 'Speed test finished: {0} total, {1} with OK latency, {2} speed-tested'; LogResultSaved = 'Result saved: {0}'; LogTempCleaned = 'Temp directory cleaned (config containing node credentials deleted).'
    LogDiagDir = 'Diagnostics directory (credential config deleted): {0}'; StatusMeasureDone = 'Speed test done. Click a column header to sort by speed/latency, or click "Export Results".'; StatusMeasureEnded = 'Speed test ended'
    MsgFillUrl = 'Please enter the subscription URL first.'; MsgCoreNotFound = 'Core not found: {0}'; LogFetchStart = 'Fetching subscription: {0}'
    StatusFetching = 'Fetching subscription and parsing nodes...'; MsgSelectNodes = 'Please select nodes to test first.'; MsgHistoryOnly = 'The current list is historical results from the last test, without node configs. Click "Fetch Nodes" first, then test.'
    LogMeasureStart = 'Starting speed test: {0} nodes, {1} MB each, latency timeout {2}s{3}'; LogMeasureStartLatencyOnly = ', latency only'; LogMeasureStartTop = ', speed-testing top {0}'
    StatusCoreStarting = 'Starting mihomo core...'; LogStopFetch = 'Stop requested for fetch...'; LogStopMeasure = 'Stop requested; waiting for the current phase to finish...'
    StatusStopping = 'Stopping...'; MsgNoResults = 'No speed test results yet.'; DlgExportTitle = 'Export speed test results'
    DlgFilter = 'CSV files (*.csv)|*.csv|Markdown files (*.md)|*.md'; LogExported = 'Results exported: {0}'; LogCopyKindLink = 'original link'
    LogCopyKindYaml = 'YAML config block'; LogCopyNone = 'This node has no link or config to copy (for historical results, fetch the subscription first).'; LogCopied = 'Copied the {1} of node "{0}" to the clipboard.'
    LogCopyFail = 'Copy failed: {0}'; LogStarted = 'Node Speed Test V2.2 started (mihomo core)'; LogCoreVersion = 'Core version: {0}'
    LogWorkDir = 'Working directory: {0}'; StatusFillUrl = 'Enter the subscription URL, then click "Fetch Nodes".'; LogNoAutoFetch = 'Subscription not fetched automatically: enter the URL, then click "Fetch Nodes".'
    MsgMissingCoreLib = 'Missing core library: {0}'; MsgAlreadyRunning = 'Node Speed Test is already running.'
}
$script:LangTable['ja'] += @{
    StPending = '未測定'; StLastResult = '前回の結果'; StTimeout = 'タイムアウト'
    StDelayTimeout = '遅延タイムアウト'; StDelayOk = '遅延OK'; StLatencyOnly = '遅延のみ'
    StConfigRemoved = '設定エラーのため除外'; StNotTested = '未測定（遅延が大きい）'; StStopped = '停止済み'
    StFailed = '失敗'; StSpeedFailed = '速度テスト失敗'; StPartialTimeout = 'タイムアウト（部分）'
    StDone = '完了'; StTesting = '測定中...'; StSlowPartial = '低速/タイムアウト（部分）'
    StSlow = '低速 (<{0})'; StPartialSuffix = '（部分）'; StSkipped = 'スキップ'
    LogListSep = '、'; LogCounts = 'ノード {0} · 選択 {1} · 遅延OK {2} · 速度測定済み {3}'; LogSubSaved = 'サブスクリプションURLを nodeConfig.json に保存しました（元ファイルは nodeConfig.json.bak にバックアップ）'
    LogSubSaveFail = 'サブスクリプションURLの保存に失敗：{0}'; LogLoadedLast = '前回の結果を読み込みました（{0}、{1} ノード）。サブスクリプション取得後に最新ノードへ置き換わります。'; LogCompare = '前回結果との比較（比較可能 {0} ノード）：速度上昇 {1}、低下 {2}、ほぼ同じ {3}、平均変化 {4:+0.0;-0.0;0.0}%'
    LogPreflightFail = '設定の事前チェックに失敗。問題のあるノードを特定して除外しています...（{0}）'; LogPreflightAnomaly = '事前チェック結果が異常です（大半のノードが不良判定）。除外をスキップし、全ノードで続行します。'; LogRemovedBad = '設定異常ノードを {0} 件除外しました：{1}'
    LogMeasureStoppedThrow = '速度テストを停止しました'; LogCoreStartFail = 'コアの起動に失敗：{0}'; LogPhase1 = 'フェーズ1：遅延の並行測定'
    LogPhase1Log = 'フェーズ1：{0} ノードの遅延を並行測定（8並行、低遅延ノードは3回測定して中央値）'; LogPhase2Log = 'フェーズ2：遅延上位 {0} 件のダウンロード速度を測定（各 {1} MB、低速は早期終了；初回バイト待ち時間は除外）'; MdTitle = 'サブスクリプション速度テスト結果 {0}'
    MdSummary = 'ノード総数: {0}   遅延OK: {1}   速度測定完了: {2}'; LogCoreReady = 'mihomo コア準備完了（混合ポート {0}、制御ポート {1}、ランダム認証有効）'; LogDelayFail = '[遅延 {0}/{1}] {2}  {3}'
    LogDelayOk = '[遅延 {0}/{1}] {2}  {3}ms'; StatusPhase2 = 'フェーズ2速度測定 [{0}/{1}]：{2}'; LogSpeedLine = '[速度] {0}  {1}ms  {2}'
    LogSpeedOk = '[速度] {0}  {1}ms  {2:0.00} MB/s{3}'; LogMeasureFail = '速度テスト失敗：{0}'; LogFetchThreadErr = '取得スレッドエラー：{0}'
    LogFetchNoResult = 'サブスクリプション取得失敗：結果が返りませんでした。'; StatusFetchFailed = 'サブスクリプション取得失敗'; LogFetchCancelled = '取得をキャンセルしました。'
    StatusFetchCancelled = '取得キャンセル'; LogFetchFailed = 'サブスクリプション取得失敗：{0}'; StatusFetchFailedHint = 'サブスクリプション取得失敗。URLまたはネットワークを確認してください'
    LogParsed = '解析完了：{0} ノード  {1}'; LogParseSkipped = '解析でスキップ：情報ノード {0} 件、形式エラー {1} 件'; LogTraffic = 'サブスクリプション通信量：{0}'
    StatusFetched = '全 {0} ノード、すべて選択済み。パラメータを設定して「テスト開始」をクリックしてください。'; LogMeasureThreadErr = '速度テストスレッドエラー：{0}'; LogMeasureStoppedSummary = '速度テスト停止：測定 {0} 件、遅延OK {1} 件、速度測定完了 {2} 件'
    LogMeasureDoneSummary = '速度テスト終了：全 {0} 件、遅延OK {1} 件、速度測定完了 {2} 件'; LogResultSaved = '結果を保存しました：{0}'; LogTempCleaned = '一時ディレクトリを削除しました（ノード認証情報を含む設定は削除済み）。'
    LogDiagDir = '診断ディレクトリ（認証情報を含む設定は削除済み）：{0}'; StatusMeasureDone = '速度テスト完了。列ヘッダーをクリックして速度/遅延で並べ替えるか、「結果をエクスポート」をクリックしてください。'; StatusMeasureEnded = '速度テスト終了'
    MsgFillUrl = 'まずサブスクリプションURLを入力してください。'; MsgCoreNotFound = 'コアが見つかりません：{0}'; LogFetchStart = 'サブスクリプション取得開始：{0}'
    StatusFetching = 'サブスクリプションを取得してノードを解析中...'; MsgSelectNodes = 'まずテストするノードを選択してください。'; MsgHistoryOnly = '現在のリストは前回の履歴結果で、ノード設定がありません。先に「ノード取得」をクリックしてからテストしてください。'
    LogMeasureStart = '速度テスト開始：{0} ノード、各 {1} MB、遅延タイムアウト {2}秒{3}'; LogMeasureStartLatencyOnly = '、遅延のみ'; LogMeasureStartTop = '、速度測定上位 {0} 件'
    StatusCoreStarting = 'mihomo コアを起動中...'; LogStopFetch = '取得の停止を要求しました...'; LogStopMeasure = '停止を要求しました。現在のフェーズの終了を待っています...'
    StatusStopping = '停止中...'; MsgNoResults = 'まだ速度テスト結果がありません。'; DlgExportTitle = '速度テスト結果をエクスポート'
    DlgFilter = 'CSV ファイル (*.csv)|*.csv|Markdown ファイル (*.md)|*.md'; LogExported = '結果をエクスポートしました：{0}'; LogCopyKindLink = '元のリンク'
    LogCopyKindYaml = 'YAML設定ブロック'; LogCopyNone = 'このノードにはコピーできるリンクや設定がありません（履歴結果の場合は先にサブスクリプションを取得してください）。'; LogCopied = 'ノード「{0}」の{1}をクリップボードにコピーしました。'
    LogCopyFail = 'コピー失敗：{0}'; LogStarted = 'ノード自動速度テスト V2.2 起動（mihomo コア）'; LogCoreVersion = 'コアバージョン：{0}'
    LogWorkDir = '作業ディレクトリ：{0}'; StatusFillUrl = 'サブスクリプションURLを入力して「ノード取得」をクリックしてください。'; LogNoAutoFetch = 'サブスクリプションは自動取得していません。URLを入力して「ノード取得」をクリックしてください。'
    MsgMissingCoreLib = 'コアライブラリがありません：{0}'; MsgAlreadyRunning = 'ノード自動速度テストはすでに実行中です。'
}
$script:LangTable['ko'] += @{
    StPending = '대기 중'; StLastResult = '지난 결과'; StTimeout = '시간 초과'
    StDelayTimeout = '지연 시간 초과'; StDelayOk = '지연 사용 가능'; StLatencyOnly = '지연만'
    StConfigRemoved = '설정 오류로 제외됨'; StNotTested = '미측정 (지연 높음)'; StStopped = '중지됨'
    StFailed = '실패'; StSpeedFailed = '속도 테스트 실패'; StPartialTimeout = '시간 초과 (부분)'
    StDone = '완료'; StTesting = '측정 중...'; StSlowPartial = '저속/시간 초과 (부분)'
    StSlow = '저속 (<{0})'; StPartialSuffix = ' (부분)'; StSkipped = '건너뜀'
    LogListSep = ', '; LogCounts = '노드 {0} · 선택 {1} · 지연 사용 가능 {2} · 속도 측정 {3}'; LogSubSaved = '구독 링크를 nodeConfig.json에 저장했습니다 (원본은 nodeConfig.json.bak으로 백업)'
    LogSubSaveFail = '구독 링크 저장 실패: {0}'; LogLoadedLast = '지난 결과를 불러왔습니다 ({0}, 노드 {1}개). 구독을 가져오면 최신 노드로 교체됩니다.'; LogCompare = '지난 결과와 비교 (비교 가능 노드 {0}개): 속도 상승 {1}, 하락 {2}, 거의 동일 {3}, 평균 변화 {4:+0.0;-0.0;0.0}%'
    LogPreflightFail = '설정 사전 검사 실패. 문제가 있는 노드를 찾아 제외 중... ({0})'; LogPreflightAnomaly = '사전 검사 결과가 비정상입니다 (대부분의 노드가 불량 판정). 제외를 건너뛰고 모든 노드로 계속합니다.'; LogRemovedBad = '설정 이상 노드 {0}개를 제외했습니다: {1}'
    LogMeasureStoppedThrow = '속도 테스트가 중지되었습니다'; LogCoreStartFail = '코어 시작 실패: {0}'; LogPhase1 = '1단계: 지연 동시 측정'
    LogPhase1Log = '1단계: 노드 {0}개 지연 동시 측정 (8개 동시, 저지연 노드는 3회 측정 후 중앙값)'; LogPhase2Log = '2단계: 지연 상위 {0}개 다운로드 속도 측정 (노드당 {1} MB, 저속 시 조기 종료; 첫 바이트 대기 시간 제외)'; MdTitle = '구독 속도 테스트 결과 {0}'
    MdSummary = '전체 노드: {0}   지연 사용 가능: {1}   속도 측정 완료: {2}'; LogCoreReady = 'mihomo 코어 준비 완료 (혼합 포트 {0}, 제어 포트 {1}, 무작위 인증 활성화)'; LogDelayFail = '[지연 {0}/{1}] {2}  {3}'
    LogDelayOk = '[지연 {0}/{1}] {2}  {3}ms'; StatusPhase2 = '2단계 속도 측정 [{0}/{1}]: {2}'; LogSpeedLine = '[속도] {0}  {1}ms  {2}'
    LogSpeedOk = '[속도] {0}  {1}ms  {2:0.00} MB/s{3}'; LogMeasureFail = '속도 테스트 실패: {0}'; LogFetchThreadErr = '가져오기 스레드 오류: {0}'
    LogFetchNoResult = '구독 가져오기 실패: 결과가 반환되지 않았습니다.'; StatusFetchFailed = '구독 가져오기 실패'; LogFetchCancelled = '가져오기가 취소되었습니다.'
    StatusFetchCancelled = '가져오기 취소됨'; LogFetchFailed = '구독 가져오기 실패: {0}'; StatusFetchFailedHint = '구독 가져오기 실패. 구독 링크나 네트워크를 확인하세요'
    LogParsed = '파싱 완료: 노드 {0}개  {1}'; LogParseSkipped = '파싱 중 건너뜀: 정보 노드 {0}개, 형식 오류 {1}개'; LogTraffic = '구독 트래픽: {0}'
    StatusFetched = '노드 {0}개, 모두 선택됨. 매개변수를 설정한 후 "테스트 시작"을 클릭하세요.'; LogMeasureThreadErr = '속도 테스트 스레드 오류: {0}'; LogMeasureStoppedSummary = '속도 테스트 중지: 측정 {0}개, 지연 사용 가능 {1}개, 속도 측정 완료 {2}개'
    LogMeasureDoneSummary = '속도 테스트 종료: 전체 {0}개, 지연 사용 가능 {1}개, 속도 측정 완료 {2}개'; LogResultSaved = '결과 저장됨: {0}'; LogTempCleaned = '임시 디렉터리를 정리했습니다 (노드 자격 증명이 포함된 설정 삭제됨).'
    LogDiagDir = '진단 디렉터리 (자격 증명 설정 삭제됨): {0}'; StatusMeasureDone = '속도 테스트 완료. 열 머리글을 클릭해 속도/지연순 정렬하거나 "결과 내보내기"를 클릭하세요.'; StatusMeasureEnded = '속도 테스트 종료'
    MsgFillUrl = '먼저 구독 링크를 입력하세요.'; MsgCoreNotFound = '코어를 찾을 수 없습니다: {0}'; LogFetchStart = '구독 가져오기 시작: {0}'
    StatusFetching = '구독을 가져와 노드를 파싱 중...'; MsgSelectNodes = '먼저 테스트할 노드를 선택하세요.'; MsgHistoryOnly = '현재 목록은 지난 테스트의 기록 결과로 노드 설정이 없습니다. 먼저 "노드 가져오기"를 클릭한 후 테스트하세요.'
    LogMeasureStart = '속도 테스트 시작: 노드 {0}개, 각 {1} MB, 지연 제한 {2}초{3}'; LogMeasureStartLatencyOnly = ', 지연만'; LogMeasureStartTop = ', 속도 측정 상위 {0}개'
    StatusCoreStarting = 'mihomo 코어 시작 중...'; LogStopFetch = '가져오기 중지를 요청했습니다...'; LogStopMeasure = '중지를 요청했습니다. 현재 단계가 끝나기를 기다리는 중...'
    StatusStopping = '중지 중...'; MsgNoResults = '아직 속도 테스트 결과가 없습니다.'; DlgExportTitle = '속도 테스트 결과 내보내기'
    DlgFilter = 'CSV 파일 (*.csv)|*.csv|Markdown 파일 (*.md)|*.md'; LogExported = '결과 내보냄: {0}'; LogCopyKindLink = '원본 링크'
    LogCopyKindYaml = 'YAML 설정 블록'; LogCopyNone = '이 노드에는 복사할 링크나 설정이 없습니다 (기록 결과는 먼저 구독을 가져오세요).'; LogCopied = '노드 "{0}"의 {1}을(를) 클립보드에 복사했습니다.'
    LogCopyFail = '복사 실패: {0}'; LogStarted = '노드 자동 속도 테스트 V2.2 시작됨 (mihomo 코어)'; LogCoreVersion = '코어 버전: {0}'
    LogWorkDir = '작업 디렉터리: {0}'; StatusFillUrl = '구독 링크를 입력한 후 "노드 가져오기"를 클릭하세요.'; LogNoAutoFetch = '구독을 자동으로 가져오지 않았습니다. 링크를 입력한 후 "노드 가져오기"를 클릭하세요.'
    MsgMissingCoreLib = '코어 라이브러리가 없습니다: {0}'; MsgAlreadyRunning = '노드 자동 속도 테스트가 이미 실행 중입니다.'
}
$script:LangTable['de'] += @{
    StPending = 'Ausstehend'; StLastResult = 'Letztes Ergebnis'; StTimeout = 'Timeout'
    StDelayTimeout = 'Latenz-Timeout'; StDelayOk = 'Latenz OK'; StLatencyOnly = 'Nur Latenz'
    StConfigRemoved = 'Entfernt (fehlerhafte Konfiguration)'; StNotTested = 'Nicht getestet (höhere Latenz)'; StStopped = 'Gestoppt'
    StFailed = 'Fehlgeschlagen'; StSpeedFailed = 'Speedtest fehlgeschlagen'; StPartialTimeout = 'Timeout (teilweise)'
    StDone = 'Fertig'; StTesting = 'Teste läuft...'; StSlowPartial = 'Langsam/Timeout (teilweise)'
    StSlow = 'Langsam (<{0})'; StPartialSuffix = ' (teilweise)'; StSkipped = 'Übersprungen'
    LogListSep = ', '; LogCounts = 'Knoten {0} · Ausgewählt {1} · Latenz OK {2} · Speedtest {3}'; LogSubSaved = 'Abo-Link in nodeConfig.json gespeichert (Original als nodeConfig.json.bak gesichert)'
    LogSubSaveFail = 'Abo-Link konnte nicht gespeichert werden: {0}'; LogLoadedLast = 'Letztes Ergebnis geladen ({0}, {1} Knoten); nach dem Laden des Abos werden sie durch die neuesten Knoten ersetzt.'; LogCompare = 'Vergleich mit letztem Ergebnis ({0} vergleichbare Knoten): schneller {1}, langsamer {2}, etwa gleich {3}, durchschnittliche Änderung {4:+0.0;-0.0;0.0}%'
    LogPreflightFail = 'Konfigurationsprüfung fehlgeschlagen; fehlerhafte Knoten werden gesucht und entfernt... ({0})'; LogPreflightAnomaly = 'Prüfergebnis auffällig (die meisten Knoten als fehlerhaft markiert); Entfernung übersprungen, weiter mit allen Knoten.'; LogRemovedBad = '{0} Knoten mit fehlerhafter Konfiguration entfernt: {1}'
    LogMeasureStoppedThrow = 'Speedtest gestoppt'; LogCoreStartFail = 'Kern konnte nicht gestartet werden: {0}'; LogPhase1 = 'Phase 1: gleichzeitige Latenzmessung'
    LogPhase1Log = 'Phase 1: Latenzmessung für {0} Knoten (8 gleichzeitig; Knoten mit niedriger Latenz 3× gemessen, Median)'; LogPhase2Log = 'Phase 2: Download-Speedtest für die {0} Knoten mit niedrigster Latenz ({1} MB pro Knoten, langsame stoppen früh; Zeit bis zum ersten Byte ausgeschlossen)'; MdTitle = 'Ergebnisse des Abo-Speedtests {0}'
    MdSummary = 'Knoten gesamt: {0}   Latenz OK: {1}   Speedtest fertig: {2}'; LogCoreReady = 'mihomo-Kern bereit (Mixed-Port {0}, Steuerport {1}, zufällige Authentifizierung aktiv)'; LogDelayFail = '[Latenz {0}/{1}] {2}  {3}'
    LogDelayOk = '[Latenz {0}/{1}] {2}  {3}ms'; StatusPhase2 = 'Phase 2 Speedtest [{0}/{1}]: {2}'; LogSpeedLine = '[Speedtest] {0}  {1}ms  {2}'
    LogSpeedOk = '[Speedtest] {0}  {1}ms  {2:0.00} MB/s{3}'; LogMeasureFail = 'Speedtest fehlgeschlagen: {0}'; LogFetchThreadErr = 'Fehler im Lade-Thread: {0}'
    LogFetchNoResult = 'Abo-Laden fehlgeschlagen: kein Ergebnis zurückgegeben.'; StatusFetchFailed = 'Abo-Laden fehlgeschlagen'; LogFetchCancelled = 'Laden abgebrochen.'
    StatusFetchCancelled = 'Laden abgebrochen'; LogFetchFailed = 'Abo-Laden fehlgeschlagen: {0}'; StatusFetchFailedHint = 'Abo-Laden fehlgeschlagen; Abo-Link oder Netzwerk prüfen'
    LogParsed = 'Geparst: {0} Knoten  {1}'; LogParseSkipped = 'Beim Parsen übersprungen: {0} Info-Knoten, {1} fehlerhaft'; LogTraffic = 'Abo-Traffic: {0}'
    StatusFetched = '{0} Knoten, alle ausgewählt. Parameter einstellen und auf „Test starten“ klicken.'; LogMeasureThreadErr = 'Fehler im Speedtest-Thread: {0}'; LogMeasureStoppedSummary = 'Speedtest gestoppt: {0} getestet, {1} mit OK-Latenz, {2} mit Speedtest'
    LogMeasureDoneSummary = 'Speedtest beendet: {0} gesamt, {1} mit OK-Latenz, {2} mit Speedtest'; LogResultSaved = 'Ergebnis gespeichert: {0}'; LogTempCleaned = 'Temp-Verzeichnis bereinigt (Konfiguration mit Knoten-Zugangsdaten gelöscht).'
    LogDiagDir = 'Diagnoseverzeichnis (Konfiguration mit Zugangsdaten gelöscht): {0}'; StatusMeasureDone = 'Speedtest fertig. Zum Sortieren nach Geschwindigkeit/Latenz auf eine Spaltenüberschrift klicken oder „Ergebnisse exportieren“ wählen.'; StatusMeasureEnded = 'Speedtest beendet'
    MsgFillUrl = 'Bitte zuerst den Abo-Link eingeben.'; MsgCoreNotFound = 'Kern nicht gefunden: {0}'; LogFetchStart = 'Abo wird geladen: {0}'
    StatusFetching = 'Abo wird geladen und Knoten werden geparst...'; MsgSelectNodes = 'Bitte zuerst Knoten zum Testen auswählen.'; MsgHistoryOnly = 'Die aktuelle Liste enthält historische Ergebnisse ohne Knoten-Konfigurationen. Zuerst „Knoten laden“ klicken, dann testen.'
    LogMeasureStart = 'Speedtest startet: {0} Knoten, je {1} MB, Latenz-Timeout {2}s{3}'; LogMeasureStartLatencyOnly = ', nur Latenz'; LogMeasureStartTop = ', Speedtest für Top {0}'
    StatusCoreStarting = 'mihomo-Kern wird gestartet...'; LogStopFetch = 'Stopp des Ladens angefordert...'; LogStopMeasure = 'Stopp angefordert; warte auf Abschluss der aktuellen Phase...'
    StatusStopping = 'Stoppe...'; MsgNoResults = 'Noch keine Speedtest-Ergebnisse.'; DlgExportTitle = 'Speedtest-Ergebnisse exportieren'
    DlgFilter = 'CSV-Dateien (*.csv)|*.csv|Markdown-Dateien (*.md)|*.md'; LogExported = 'Ergebnisse exportiert: {0}'; LogCopyKindLink = 'Original-Link'
    LogCopyKindYaml = 'YAML-Konfigurationsblock'; LogCopyNone = 'Dieser Knoten hat keinen Link und keine Konfiguration zum Kopieren (bei historischen Ergebnissen zuerst das Abo laden).'; LogCopied = '{1} des Knotens „{0}“ in die Zwischenablage kopiert.'
    LogCopyFail = 'Kopieren fehlgeschlagen: {0}'; LogStarted = 'Knoten-Geschwindigkeitstest V2.2 gestartet (mihomo-Kern)'; LogCoreVersion = 'Kernversion: {0}'
    LogWorkDir = 'Arbeitsverzeichnis: {0}'; StatusFillUrl = 'Abo-Link eingeben und auf „Knoten laden“ klicken.'; LogNoAutoFetch = 'Abo nicht automatisch geladen: Link eingeben und auf „Knoten laden“ klicken.'
    MsgMissingCoreLib = 'Kernbibliothek fehlt: {0}'; MsgAlreadyRunning = 'Der Knoten-Geschwindigkeitstest läuft bereits.'
}
$script:LangTable['fr'] += @{
    StPending = 'En attente'; StLastResult = 'Dernier résultat'; StTimeout = 'Délai dépassé'
    StDelayTimeout = 'Délai de latence dépassé'; StDelayOk = 'Latence OK'; StLatencyOnly = 'Latence uniquement'
    StConfigRemoved = 'Retiré (configuration invalide)'; StNotTested = 'Non testé (latence plus élevée)'; StStopped = 'Arrêté'
    StFailed = 'Échec'; StSpeedFailed = 'Échec du test de vitesse'; StPartialTimeout = 'Délai dépassé (partiel)'
    StDone = 'Terminé'; StTesting = 'Test en cours...'; StSlowPartial = 'Lent/délai dépassé (partiel)'
    StSlow = 'Lent (<{0})'; StPartialSuffix = ' (partiel)'; StSkipped = 'Ignoré'
    LogListSep = ', '; LogCounts = 'Nœuds {0} · Sélectionnés {1} · Latence OK {2} · Testés {3}'; LogSubSaved = 'Lien d''abonnement enregistré dans nodeConfig.json (original sauvegardé sous nodeConfig.json.bak)'
    LogSubSaveFail = 'Échec de l''enregistrement du lien d''abonnement : {0}'; LogLoadedLast = 'Dernier résultat chargé ({0}, {1} nœuds) ; la récupération de l''abonnement les remplacera par les derniers nœuds.'; LogCompare = 'Comparaison avec le dernier résultat ({0} nœuds comparables) : plus rapides {1}, plus lents {2}, quasi identiques {3}, variation moyenne {4:+0.0;-0.0;0.0} %'
    LogPreflightFail = 'Échec de la vérification de configuration ; recherche et retrait des nœuds défectueux... ({0})'; LogPreflightAnomaly = 'Résultat de vérification anormal (la plupart des nœuds jugés défectueux) ; retrait ignoré, poursuite avec tous les nœuds.'; LogRemovedBad = '{0} nœud(s) à configuration invalide retiré(s) : {1}'
    LogMeasureStoppedThrow = 'Test de vitesse arrêté'; LogCoreStartFail = 'Échec du démarrage du noyau : {0}'; LogPhase1 = 'Phase 1 : test de latence en parallèle'
    LogPhase1Log = 'Phase 1 : latence de {0} nœuds en parallèle (8 en simultané ; nœuds à faible latence mesurés 3 fois, médiane)'; LogPhase2Log = 'Phase 2 : vitesse de téléchargement des {0} meilleurs en latence ({1} Mo par nœud, arrêt anticipé si lent ; temps avant premier octet exclu)'; MdTitle = 'Résultats du test de vitesse de l''abonnement {0}'
    MdSummary = 'Nœuds au total : {0}   Latence OK : {1}   Testés : {2}'; LogCoreReady = 'Noyau mihomo prêt (port mixte {0}, port de contrôle {1}, authentification aléatoire activée)'; LogDelayFail = '[Latence {0}/{1}] {2}  {3}'
    LogDelayOk = '[Latence {0}/{1}] {2}  {3}ms'; StatusPhase2 = 'Phase 2 test de vitesse [{0}/{1}] : {2}'; LogSpeedLine = '[Vitesse] {0}  {1}ms  {2}'
    LogSpeedOk = '[Vitesse] {0}  {1}ms  {2:0.00} Mo/s{3}'; LogMeasureFail = 'Échec du test de vitesse : {0}'; LogFetchThreadErr = 'Erreur du fil de récupération : {0}'
    LogFetchNoResult = 'Échec de la récupération de l''abonnement : aucun résultat renvoyé.'; StatusFetchFailed = 'Échec de la récupération de l''abonnement'; LogFetchCancelled = 'Récupération annulée.'
    StatusFetchCancelled = 'Récupération annulée'; LogFetchFailed = 'Échec de la récupération de l''abonnement : {0}'; StatusFetchFailedHint = 'Échec de la récupération de l''abonnement ; vérifiez le lien ou le réseau'
    LogParsed = 'Analyse terminée : {0} nœuds  {1}'; LogParseSkipped = 'Ignorés à l''analyse : {0} nœud(s) d''info, {1} mal formé(s)'; LogTraffic = 'Trafic de l''abonnement : {0}'
    StatusFetched = '{0} nœuds, tous sélectionnés. Réglez les paramètres puis cliquez sur « Démarrer le test ».'; LogMeasureThreadErr = 'Erreur du fil de test de vitesse : {0}'; LogMeasureStoppedSummary = 'Test de vitesse arrêté : {0} testés, {1} avec latence OK, {2} avec test de vitesse'
    LogMeasureDoneSummary = 'Test de vitesse terminé : {0} au total, {1} avec latence OK, {2} avec test de vitesse'; LogResultSaved = 'Résultat enregistré : {0}'; LogTempCleaned = 'Répertoire temporaire nettoyé (configuration contenant les identifiants des nœuds supprimée).'
    LogDiagDir = 'Répertoire de diagnostic (configuration avec identifiants supprimée) : {0}'; StatusMeasureDone = 'Test de vitesse terminé. Cliquez sur un en-tête de colonne pour trier par vitesse/latence, ou sur « Exporter les résultats ».'; StatusMeasureEnded = 'Test de vitesse terminé'
    MsgFillUrl = 'Veuillez d''abord saisir le lien d''abonnement.'; MsgCoreNotFound = 'Noyau introuvable : {0}'; LogFetchStart = 'Récupération de l''abonnement : {0}'
    StatusFetching = 'Récupération de l''abonnement et analyse des nœuds...'; MsgSelectNodes = 'Veuillez d''abord sélectionner les nœuds à tester.'; MsgHistoryOnly = 'La liste actuelle contient les résultats historiques, sans configurations de nœuds. Cliquez d''abord sur « Récupérer les nœuds », puis testez.'
    LogMeasureStart = 'Démarrage du test de vitesse : {0} nœuds, {1} Mo chacun, délai de latence {2}s{3}'; LogMeasureStartLatencyOnly = ', latence uniquement'; LogMeasureStartTop = ', test de vitesse des {0} meilleurs'
    StatusCoreStarting = 'Démarrage du noyau mihomo...'; LogStopFetch = 'Arrêt de la récupération demandé...'; LogStopMeasure = 'Arrêt demandé ; attente de la fin de la phase en cours...'
    StatusStopping = 'Arrêt en cours...'; MsgNoResults = 'Aucun résultat de test de vitesse pour le moment.'; DlgExportTitle = 'Exporter les résultats du test de vitesse'
    DlgFilter = 'Fichiers CSV (*.csv)|*.csv|Fichiers Markdown (*.md)|*.md'; LogExported = 'Résultats exportés : {0}'; LogCopyKindLink = 'lien original'
    LogCopyKindYaml = 'bloc de configuration YAML'; LogCopyNone = 'Ce nœud n''a ni lien ni configuration à copier (pour les résultats historiques, récupérez d''abord l''abonnement).'; LogCopied = '{1} du nœud « {0} » copié dans le presse-papiers.'
    LogCopyFail = 'Échec de la copie : {0}'; LogStarted = 'Test de vitesse des nœuds V2.2 démarré (noyau mihomo)'; LogCoreVersion = 'Version du noyau : {0}'
    LogWorkDir = 'Répertoire de travail : {0}'; StatusFillUrl = 'Saisissez le lien d''abonnement puis cliquez sur « Récupérer les nœuds ».'; LogNoAutoFetch = 'Abonnement non récupéré automatiquement : saisissez le lien puis cliquez sur « Récupérer les nœuds ».'
    MsgMissingCoreLib = 'Bibliothèque du noyau manquante : {0}'; MsgAlreadyRunning = 'Le test de vitesse des nœuds est déjà en cours.'
}
$script:LangTable['es'] += @{
    StPending = 'Pendiente'; StLastResult = 'Último resultado'; StTimeout = 'Tiempo agotado'
    StDelayTimeout = 'Latencia agotada'; StDelayOk = 'Latencia OK'; StLatencyOnly = 'Solo latencia'
    StConfigRemoved = 'Eliminado (configuración errónea)'; StNotTested = 'Sin prueba de velocidad (latencia alta)'; StStopped = 'Detenido'
    StFailed = 'Falló'; StSpeedFailed = 'Prueba de velocidad fallida'; StPartialTimeout = 'Tiempo agotado (parcial)'
    StDone = 'Completado'; StTesting = 'Probando...'; StSlowPartial = 'Lento/tiempo agotado (parcial)'
    StSlow = 'Lento (<{0})'; StPartialSuffix = ' (parcial)'; StSkipped = 'Omitido'
    LogListSep = ', '; LogCounts = 'Nodos {0} · Seleccionados {1} · Latencia OK {2} · Con prueba {3}'; LogSubSaved = 'Enlace de suscripción guardado en nodeConfig.json (original respaldado como nodeConfig.json.bak)'
    LogSubSaveFail = 'Error al guardar el enlace de suscripción: {0}'; LogLoadedLast = 'Último resultado cargado ({0}, {1} nodos); al obtener la suscripción se reemplazarán por los nodos más recientes.'; LogCompare = 'Comparación con el último resultado ({0} nodos comparables): más rápidos {1}, más lentos {2}, casi iguales {3}, cambio medio {4:+0.0;-0.0;0.0}%'
    LogPreflightFail = 'La comprobación de configuración falló; localizando y eliminando nodos defectuosos... ({0})'; LogPreflightAnomaly = 'Resultado de comprobación anormal (la mayoría de nodos marcados como defectuosos); se omite la eliminación y se continúa con todos los nodos.'; LogRemovedBad = 'Se eliminaron {0} nodo(s) con configuración errónea: {1}'
    LogMeasureStoppedThrow = 'Prueba de velocidad detenida'; LogCoreStartFail = 'Error al iniciar el núcleo: {0}'; LogPhase1 = 'Fase 1: prueba de latencia concurrente'
    LogPhase1Log = 'Fase 1: latencia de {0} nodos en paralelo (8 simultáneos; nodos de baja latencia medidos 3 veces, mediana)'; LogPhase2Log = 'Fase 2: velocidad de descarga de los {0} mejores en latencia ({1} MB por nodo, parada anticipada si es lento; tiempo al primer byte excluido)'; MdTitle = 'Resultados de la prueba de velocidad de la suscripción {0}'
    MdSummary = 'Nodos totales: {0}   Latencia OK: {1}   Con prueba de velocidad: {2}'; LogCoreReady = 'Núcleo mihomo listo (puerto mixto {0}, puerto de control {1}, autenticación aleatoria activada)'; LogDelayFail = '[Latencia {0}/{1}] {2}  {3}'
    LogDelayOk = '[Latencia {0}/{1}] {2}  {3}ms'; StatusPhase2 = 'Fase 2 prueba de velocidad [{0}/{1}]: {2}'; LogSpeedLine = '[Velocidad] {0}  {1}ms  {2}'
    LogSpeedOk = '[Velocidad] {0}  {1}ms  {2:0.00} MB/s{3}'; LogMeasureFail = 'Prueba de velocidad fallida: {0}'; LogFetchThreadErr = 'Error en el hilo de obtención: {0}'
    LogFetchNoResult = 'Error al obtener la suscripción: no se devolvió ningún resultado.'; StatusFetchFailed = 'Error al obtener la suscripción'; LogFetchCancelled = 'Obtención cancelada.'
    StatusFetchCancelled = 'Obtención cancelada'; LogFetchFailed = 'Error al obtener la suscripción: {0}'; StatusFetchFailedHint = 'Error al obtener la suscripción; compruebe el enlace o la red'
    LogParsed = 'Análisis completado: {0} nodos  {1}'; LogParseSkipped = 'Omitidos al analizar: {0} nodo(s) de información, {1} con formato erróneo'; LogTraffic = 'Tráfico de la suscripción: {0}'
    StatusFetched = '{0} nodos, todos seleccionados. Ajuste los parámetros y haga clic en «Iniciar prueba».'; LogMeasureThreadErr = 'Error en el hilo de la prueba de velocidad: {0}'; LogMeasureStoppedSummary = 'Prueba de velocidad detenida: {0} probados, {1} con latencia OK, {2} con prueba de velocidad'
    LogMeasureDoneSummary = 'Prueba de velocidad finalizada: {0} en total, {1} con latencia OK, {2} con prueba de velocidad'; LogResultSaved = 'Resultado guardado: {0}'; LogTempCleaned = 'Directorio temporal limpio (configuración con credenciales de nodos eliminada).'
    LogDiagDir = 'Directorio de diagnóstico (configuración con credenciales eliminada): {0}'; StatusMeasureDone = 'Prueba de velocidad completada. Haga clic en un encabezado para ordenar por velocidad/latencia o en «Exportar resultados».'; StatusMeasureEnded = 'Prueba de velocidad finalizada'
    MsgFillUrl = 'Primero introduzca el enlace de suscripción.'; MsgCoreNotFound = 'Núcleo no encontrado: {0}'; LogFetchStart = 'Obteniendo la suscripción: {0}'
    StatusFetching = 'Obteniendo la suscripción y analizando nodos...'; MsgSelectNodes = 'Primero seleccione los nodos a probar.'; MsgHistoryOnly = 'La lista actual es el historial de la última prueba, sin configuraciones de nodos. Haga clic primero en «Obtener nodos» y luego pruebe.'
    LogMeasureStart = 'Iniciando prueba de velocidad: {0} nodos, {1} MB cada uno, límite de latencia {2}s{3}'; LogMeasureStartLatencyOnly = ', solo latencia'; LogMeasureStartTop = ', prueba de velocidad a los {0} mejores'
    StatusCoreStarting = 'Iniciando el núcleo mihomo...'; LogStopFetch = 'Se solicitó detener la obtención...'; LogStopMeasure = 'Parada solicitada; esperando a que termine la fase actual...'
    StatusStopping = 'Deteniendo...'; MsgNoResults = 'Aún no hay resultados de la prueba de velocidad.'; DlgExportTitle = 'Exportar resultados de la prueba de velocidad'
    DlgFilter = 'Archivos CSV (*.csv)|*.csv|Archivos Markdown (*.md)|*.md'; LogExported = 'Resultados exportados: {0}'; LogCopyKindLink = 'enlace original'
    LogCopyKindYaml = 'bloque de configuración YAML'; LogCopyNone = 'Este nodo no tiene enlace ni configuración para copiar (para resultados históricos, obtenga primero la suscripción).'; LogCopied = 'Se copió el {1} del nodo «{0}» al portapapeles.'
    LogCopyFail = 'Error al copiar: {0}'; LogStarted = 'Prueba de velocidad de nodos V2.2 iniciada (núcleo mihomo)'; LogCoreVersion = 'Versión del núcleo: {0}'
    LogWorkDir = 'Directorio de trabajo: {0}'; StatusFillUrl = 'Introduzca el enlace de suscripción y haga clic en «Obtener nodos».'; LogNoAutoFetch = 'Suscripción no obtenida automáticamente: introduzca el enlace y haga clic en «Obtener nodos».'
    MsgMissingCoreLib = 'Falta la biblioteca del núcleo: {0}'; MsgAlreadyRunning = 'La prueba de velocidad de nodos ya está en ejecución.'
}
$script:LangTable['pt'] += @{
    StPending = 'Pendente'; StLastResult = 'Último resultado'; StTimeout = 'Tempo esgotado'
    StDelayTimeout = 'Latência esgotada'; StDelayOk = 'Latência OK'; StLatencyOnly = 'Somente latência'
    StConfigRemoved = 'Removido (configuração inválida)'; StNotTested = 'Sem teste de velocidade (latência alta)'; StStopped = 'Parado'
    StFailed = 'Falhou'; StSpeedFailed = 'Teste de velocidade falhou'; StPartialTimeout = 'Tempo esgotado (parcial)'
    StDone = 'Concluído'; StTesting = 'Testando...'; StSlowPartial = 'Lento/tempo esgotado (parcial)'
    StSlow = 'Lento (<{0})'; StPartialSuffix = ' (parcial)'; StSkipped = 'Ignorado'
    LogListSep = ', '; LogCounts = 'Nós {0} · Selecionados {1} · Latência OK {2} · Testados {3}'; LogSubSaved = 'Link de assinatura salvo em nodeConfig.json (original com backup em nodeConfig.json.bak)'
    LogSubSaveFail = 'Falha ao salvar o link de assinatura: {0}'; LogLoadedLast = 'Último resultado carregado ({0}, {1} nós); ao buscar a assinatura, serão substituídos pelos nós mais recentes.'; LogCompare = 'Comparação com o último resultado ({0} nós comparáveis): mais rápidos {1}, mais lentos {2}, quase iguais {3}, variação média {4:+0.0;-0.0;0.0}%'
    LogPreflightFail = 'Falha na verificação de configuração; localizando e removendo nós defeituosos... ({0})'; LogPreflightAnomaly = 'Resultado de verificação anormal (maioria dos nós marcados como defeituosos); remoção ignorada, continuando com todos os nós.'; LogRemovedBad = 'Removidos {0} nó(s) com configuração inválida: {1}'
    LogMeasureStoppedThrow = 'Teste de velocidade parado'; LogCoreStartFail = 'Falha ao iniciar o núcleo: {0}'; LogPhase1 = 'Fase 1: teste de latência simultâneo'
    LogPhase1Log = 'Fase 1: latência de {0} nós em paralelo (8 simultâneos; nós de baixa latência medidos 3 vezes, mediana)'; LogPhase2Log = 'Fase 2: velocidade de download dos {0} melhores em latência ({1} MB por nó, parada antecipada se lento; tempo até o primeiro byte excluído)'; MdTitle = 'Resultados do teste de velocidade da assinatura {0}'
    MdSummary = 'Total de nós: {0}   Latência OK: {1}   Com teste de velocidade: {2}'; LogCoreReady = 'Núcleo mihomo pronto (porta mista {0}, porta de controle {1}, autenticação aleatória ativada)'; LogDelayFail = '[Latência {0}/{1}] {2}  {3}'
    LogDelayOk = '[Latência {0}/{1}] {2}  {3}ms'; StatusPhase2 = 'Fase 2 teste de velocidade [{0}/{1}]: {2}'; LogSpeedLine = '[Velocidade] {0}  {1}ms  {2}'
    LogSpeedOk = '[Velocidade] {0}  {1}ms  {2:0.00} MB/s{3}'; LogMeasureFail = 'Teste de velocidade falhou: {0}'; LogFetchThreadErr = 'Erro na thread de busca: {0}'
    LogFetchNoResult = 'Falha ao buscar a assinatura: nenhum resultado retornado.'; StatusFetchFailed = 'Falha ao buscar a assinatura'; LogFetchCancelled = 'Busca cancelada.'
    StatusFetchCancelled = 'Busca cancelada'; LogFetchFailed = 'Falha ao buscar a assinatura: {0}'; StatusFetchFailedHint = 'Falha ao buscar a assinatura; verifique o link ou a rede'
    LogParsed = 'Análise concluída: {0} nós  {1}'; LogParseSkipped = 'Ignorados na análise: {0} nó(s) de informação, {1} com formato inválido'; LogTraffic = 'Tráfego da assinatura: {0}'
    StatusFetched = '{0} nós, todos selecionados. Defina os parâmetros e clique em "Iniciar teste".'; LogMeasureThreadErr = 'Erro na thread do teste de velocidade: {0}'; LogMeasureStoppedSummary = 'Teste de velocidade parado: {0} testados, {1} com latência OK, {2} com teste de velocidade'
    LogMeasureDoneSummary = 'Teste de velocidade concluído: {0} no total, {1} com latência OK, {2} com teste de velocidade'; LogResultSaved = 'Resultado salvo: {0}'; LogTempCleaned = 'Diretório temporário limpo (configuração com credenciais dos nós excluída).'
    LogDiagDir = 'Diretório de diagnóstico (configuração com credenciais excluída): {0}'; StatusMeasureDone = 'Teste de velocidade concluído. Clique em um cabeçalho para ordenar por velocidade/latência ou em "Exportar resultados".'; StatusMeasureEnded = 'Teste de velocidade concluído'
    MsgFillUrl = 'Primeiro insira o link de assinatura.'; MsgCoreNotFound = 'Núcleo não encontrado: {0}'; LogFetchStart = 'Buscando a assinatura: {0}'
    StatusFetching = 'Buscando a assinatura e analisando nós...'; MsgSelectNodes = 'Primeiro selecione os nós a testar.'; MsgHistoryOnly = 'A lista atual é o histórico do último teste, sem configurações de nós. Clique primeiro em "Buscar nós" e depois teste.'
    LogMeasureStart = 'Iniciando teste de velocidade: {0} nós, {1} MB cada, limite de latência {2}s{3}'; LogMeasureStartLatencyOnly = ', somente latência'; LogMeasureStartTop = ', teste de velocidade dos {0} melhores'
    StatusCoreStarting = 'Iniciando o núcleo mihomo...'; LogStopFetch = 'Parada da busca solicitada...'; LogStopMeasure = 'Parada solicitada; aguardando o fim da fase atual...'
    StatusStopping = 'Parando...'; MsgNoResults = 'Ainda não há resultados do teste de velocidade.'; DlgExportTitle = 'Exportar resultados do teste de velocidade'
    DlgFilter = 'Arquivos CSV (*.csv)|*.csv|Arquivos Markdown (*.md)|*.md'; LogExported = 'Resultados exportados: {0}'; LogCopyKindLink = 'link original'
    LogCopyKindYaml = 'bloco de configuração YAML'; LogCopyNone = 'Este nó não tem link nem configuração para copiar (para resultados históricos, busque primeiro a assinatura).'; LogCopied = '{1} do nó "{0}" copiado para a área de transferência.'
    LogCopyFail = 'Falha ao copiar: {0}'; LogStarted = 'Teste de velocidade de nós V2.2 iniciado (núcleo mihomo)'; LogCoreVersion = 'Versão do núcleo: {0}'
    LogWorkDir = 'Diretório de trabalho: {0}'; StatusFillUrl = 'Insira o link de assinatura e clique em "Buscar nós".'; LogNoAutoFetch = 'Assinatura não buscada automaticamente: insira o link e clique em "Buscar nós".'
    MsgMissingCoreLib = 'Biblioteca do núcleo ausente: {0}'; MsgAlreadyRunning = 'O teste de velocidade de nós já está em execução.'
}
$script:LangTable['ru'] += @{
    StPending = 'Ожидание'; StLastResult = 'Прошлый результат'; StTimeout = 'Тайм-аут'
    StDelayTimeout = 'Тайм-аут задержки'; StDelayOk = 'Задержка OK'; StLatencyOnly = 'Только задержка'
    StConfigRemoved = 'Удалён (ошибка конфигурации)'; StNotTested = 'Без теста скорости (высокая задержка)'; StStopped = 'Остановлено'
    StFailed = 'Ошибка'; StSpeedFailed = 'Тест скорости не удался'; StPartialTimeout = 'Тайм-аут (частично)'
    StDone = 'Готово'; StTesting = 'Тестирование...'; StSlowPartial = 'Медленно/тайм-аут (частично)'
    StSlow = 'Медленно (<{0})'; StPartialSuffix = ' (частично)'; StSkipped = 'Пропущено'
    LogListSep = ', '; LogCounts = 'Узлов {0} · Выбрано {1} · Задержка OK {2} · Протестировано {3}'; LogSubSaved = 'Ссылка подписки сохранена в nodeConfig.json (оригинал сохранён как nodeConfig.json.bak)'
    LogSubSaveFail = 'Не удалось сохранить ссылку подписки: {0}'; LogLoadedLast = 'Загружен прошлый результат ({0}, узлов: {1}); после загрузки подписки они заменятся актуальными узлами.'; LogCompare = 'Сравнение с прошлым результатом (сопоставимых узлов: {0}): быстрее {1}, медленнее {2}, почти без изменений {3}, среднее изменение {4:+0.0;-0.0;0.0}%'
    LogPreflightFail = 'Предпроверка конфигурации не пройдена; поиск и удаление неисправных узлов... ({0})'; LogPreflightAnomaly = 'Аномальный результат предпроверки (большинство узлов признаны неисправными); удаление пропущено, продолжаем со всеми узлами.'; LogRemovedBad = 'Удалено узлов с ошибкой конфигурации: {0}: {1}'
    LogMeasureStoppedThrow = 'Тест скорости остановлен'; LogCoreStartFail = 'Не удалось запустить ядро: {0}'; LogPhase1 = 'Этап 1: параллельный тест задержки'
    LogPhase1Log = 'Этап 1: тест задержки для {0} узлов (8 параллельно; узлы с низкой задержкой измеряются 3 раза, берётся медиана)'; LogPhase2Log = 'Этап 2: тест скорости загрузки для {0} лучших по задержке ({1} МБ на узел, медленные останавливаются рано; время до первого байта исключено)'; MdTitle = 'Результаты теста скорости подписки {0}'
    MdSummary = 'Всего узлов: {0}   Задержка OK: {1}   Протестировано: {2}'; LogCoreReady = 'Ядро mihomo готово (смешанный порт {0}, порт управления {1}, случайная аутентификация включена)'; LogDelayFail = '[Задержка {0}/{1}] {2}  {3}'
    LogDelayOk = '[Задержка {0}/{1}] {2}  {3}ms'; StatusPhase2 = 'Этап 2, тест скорости [{0}/{1}]: {2}'; LogSpeedLine = '[Скорость] {0}  {1}ms  {2}'
    LogSpeedOk = '[Скорость] {0}  {1}ms  {2:0.00} МБ/с{3}'; LogMeasureFail = 'Тест скорости не удался: {0}'; LogFetchThreadErr = 'Ошибка потока загрузки: {0}'
    LogFetchNoResult = 'Не удалось загрузить подписку: результат не возвращён.'; StatusFetchFailed = 'Не удалось загрузить подписку'; LogFetchCancelled = 'Загрузка отменена.'
    StatusFetchCancelled = 'Загрузка отменена'; LogFetchFailed = 'Не удалось загрузить подписку: {0}'; StatusFetchFailedHint = 'Не удалось загрузить подписку; проверьте ссылку или сеть'
    LogParsed = 'Разбор завершён: узлов {0}  {1}'; LogParseSkipped = 'Пропущено при разборе: информационных узлов {0}, с ошибкой формата {1}'; LogTraffic = 'Трафик подписки: {0}'
    StatusFetched = 'Узлов: {0}, все выбраны. Настройте параметры и нажмите «Начать тест».'; LogMeasureThreadErr = 'Ошибка потока теста скорости: {0}'; LogMeasureStoppedSummary = 'Тест скорости остановлен: протестировано {0}, с нормальной задержкой {1}, со скоростью {2}'
    LogMeasureDoneSummary = 'Тест скорости завершён: всего {0}, с нормальной задержкой {1}, со скоростью {2}'; LogResultSaved = 'Результат сохранён: {0}'; LogTempCleaned = 'Временный каталог очищен (конфигурация с учётными данными узлов удалена).'
    LogDiagDir = 'Каталог диагностики (конфигурация с учётными данными удалена): {0}'; StatusMeasureDone = 'Тест скорости завершён. Нажмите заголовок столбца для сортировки по скорости/задержке или «Экспорт результатов».'; StatusMeasureEnded = 'Тест скорости завершён'
    MsgFillUrl = 'Сначала введите ссылку подписки.'; MsgCoreNotFound = 'Ядро не найдено: {0}'; LogFetchStart = 'Загрузка подписки: {0}'
    StatusFetching = 'Загрузка подписки и разбор узлов...'; MsgSelectNodes = 'Сначала выберите узлы для теста.'; MsgHistoryOnly = 'Текущий список — исторические результаты без конфигураций узлов. Сначала нажмите «Получить узлы», затем тестируйте.'
    LogMeasureStart = 'Запуск теста скорости: узлов {0}, по {1} МБ, тайм-аут задержки {2}с{3}'; LogMeasureStartLatencyOnly = ', только задержка'; LogMeasureStartTop = ', тест скорости для топ-{0}'
    StatusCoreStarting = 'Запуск ядра mihomo...'; LogStopFetch = 'Запрошена остановка загрузки...'; LogStopMeasure = 'Запрошена остановка; ожидание завершения текущего этапа...'
    StatusStopping = 'Остановка...'; MsgNoResults = 'Результатов теста скорости пока нет.'; DlgExportTitle = 'Экспорт результатов теста скорости'
    DlgFilter = 'Файлы CSV (*.csv)|*.csv|Файлы Markdown (*.md)|*.md'; LogExported = 'Результаты экспортированы: {0}'; LogCopyKindLink = 'исходную ссылку'
    LogCopyKindYaml = 'блок конфигурации YAML'; LogCopyNone = 'У этого узла нет ссылки или конфигурации для копирования (для исторических результатов сначала загрузите подписку).'; LogCopied = 'Скопировано в буфер обмена: {1} узла «{0}».'
    LogCopyFail = 'Не удалось скопировать: {0}'; LogStarted = 'Тест скорости узлов V2.2 запущен (ядро mihomo)'; LogCoreVersion = 'Версия ядра: {0}'
    LogWorkDir = 'Рабочий каталог: {0}'; StatusFillUrl = 'Введите ссылку подписки и нажмите «Получить узлы».'; LogNoAutoFetch = 'Подписка не загружена автоматически: введите ссылку и нажмите «Получить узлы».'
    MsgMissingCoreLib = 'Отсутствует библиотека ядра: {0}'; MsgAlreadyRunning = 'Тест скорости узлов уже запущен.'
}

# 提前读一次保存的语言，供核心库缺失/单实例等早期弹窗使用
try {
    if (Test-Path -LiteralPath $ConfigPath) {
        $earlyCfg = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($earlyCfg.uiSettings -and $earlyCfg.uiSettings.Language -and $script:LangTable.ContainsKey([string]$earlyCfg.uiSettings.Language)) {
            $script:LangCode = [string]$earlyCfg.uiSettings.Language
        }
    }
} catch { }


if (-not (Test-Path -LiteralPath $CoreLib)) {
    [System.Windows.Forms.MessageBox]::Show(((T 'MsgMissingCoreLib') -f $CoreLib), 'nodesCatch', 'OK', 'Error') | Out-Null
    exit 1
}
. $CoreLib

# 单实例（互斥名保留 V21，避免新旧版本同时运行）
$createdNew = $false
$script:Mutex = New-Object System.Threading.Mutex($true, 'Local\NodesCatchGuiV21', [ref]$createdNew)
if (-not $createdNew) {
    [System.Windows.Forms.MessageBox]::Show((T 'MsgAlreadyRunning'), 'nodesCatch', 'OK', 'Information') | Out-Null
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
$script:SubHistory = @()
$script:PrevResults = @{}
$script:HistoryLoaded = $false

if (Test-Path -LiteralPath $ConfigPath) {
    try {
        $cfg = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $sub = @($cfg.subItem | Where-Object { $_.enabled -and $_.url }) | Select-Object -First 1
        if ($sub) { $script:InitUrl = [string]$sub.url }
        if ($cfg.subHistory) {
            $script:SubHistory = @($cfg.subHistory | Where-Object { $_.url } | ForEach-Object { [pscustomobject]@{ url = [string]$_.url; at = [string]$_.at } })
        }
        if ($script:InitUrl -and -not ($script:SubHistory | Where-Object { $_.url -eq $script:InitUrl })) {
            $script:SubHistory = @([pscustomobject]@{ url = $script:InitUrl; at = '' }) + $script:SubHistory
        }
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
Set-CoreLanguage $script:LangCode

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
        $script:CountLabel.Text = ((T 'LogCounts') -f $total, $selected, $available, $measured)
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
    if ($node.State -eq 'timeout') { $delayText = (T 'StTimeout') }
    elseif ($null -ne $node.Delay -and [int]$node.Delay -gt 0) { $delayText = [string][int]$node.Delay }
    $row.Cells['delay'].Value = $delayText

    $speedText = '-'
    if ($null -ne $node.Speed) { $speedText = ('{0:0.00}' -f [double]$node.Speed) }
    $row.Cells['speed'].Value = $speedText
    $row.Cells['status'].Value = (Get-StatusText ([string]$node.Status))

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
    $base = @{ name = (T 'ColName'); proto = (T 'ColProto'); delay = (T 'ColDelay'); speed = (T 'ColSpeed') }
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

        $bak = $ConfigPath + '.bak'
        if (-not (Test-Path -LiteralPath $bak)) {
            [IO.File]::WriteAllText($bak, $raw, (New-Object Text.UTF8Encoding($false)))
        }
        $item.url = $url
        if ($null -eq $item.enabled) { $item.enabled = $true }
        $now = Get-Date -Format 'yyyy-MM-dd HH:mm'
        $script:SubHistory = @([pscustomobject]@{ url = $url; at = $now }) + @($script:SubHistory | Where-Object { $_.url -ne $url })
        if ($script:SubHistory.Count -gt 20) { $script:SubHistory = $script:SubHistory[0..19] }
        if ($cfg.PSObject.Properties.Name -contains 'subHistory') { $cfg.subHistory = $script:SubHistory }
        else { $cfg | Add-Member -NotePropertyName 'subHistory' -NotePropertyValue $script:SubHistory }
        $json = $cfg | ConvertTo-Json -Depth 12
        [IO.File]::WriteAllText($ConfigPath, $json, (New-Object Text.UTF8Encoding($false)))
        Add-Log (T 'LogSubSaved') 'info'
    } catch {
        Add-Log ((T 'LogSubSaveFail') -f $_.Exception.Message) 'warn'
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
        Add-Log ((T 'LogLoadedLast') -f $latest.LastWriteTime.ToString('yyyy-MM-dd HH:mm'), $list.Count) 'info'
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
                Add-Log ((T 'LogCompare') -f $compared, $up, $down, $same, ($sumPct / $compared)) 'info'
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
param($Root, $Url, $CoreLibPath, $Sync, $LangCode)
$ErrorActionPreference = 'Stop'
try {
    . $CoreLibPath
    Set-CoreLanguage $LangCode
    $fetched = Get-SubscriptionText -Root $Root -Url $Url -CancelFlag $Sync
    $parsed = $fetched.Parsed
    if (-not $parsed) { $parsed = Convert-SubscriptionToNodes -Content $fetched.Content }
    return [pscustomobject]@{ Ok = $true; Source = $fetched.Source; Notes = @($fetched.Notes); IsYaml = $parsed.IsYaml; Stats = $parsed.Stats; Nodes = @($parsed.Nodes); UserInfo = $fetched.UserInfo }
} catch {
    return [pscustomobject]@{ Ok = $false; Error = $_.Exception.Message; Notes = @(); Nodes = @(); UserInfo = $null }
}
'@

$script:MeasureWorker = @'
param($Root, $CoreLibPath, $CoreExe, $NodeData, $MixedPort, $ApiPort, $TestMB, $DelayTimeout, $SpeedTimeout, $SkipSpeed, $TopN, $Sync, $WorkDir, $LangCode, $LangTable)
$ErrorActionPreference = 'Stop'
. $CoreLibPath
Set-CoreLanguage $LangCode
function T([string]$key) {
    $tbl = $LangTable[$LangCode]
    if ($tbl -and $tbl.ContainsKey($key)) { return [string]$tbl[$key] }
    if ($LangTable['zh-CN'].ContainsKey($key)) { return [string]$LangTable['zh-CN'][$key] }
    return $key
}
$script:StatusKeys = @{
    '待测' = 'StPending'; '超时' = 'StTimeout'; '延迟超时' = 'StDelayTimeout'; '延迟可用' = 'StDelayOk'
    '仅延迟' = 'StLatencyOnly'; '配置错误已剔除' = 'StConfigRemoved'; '未测速（延迟靠后）' = 'StNotTested'
    '已停止' = 'StStopped'; '失败' = 'StFailed'; '测速失败' = 'StSpeedFailed'; '超时（部分）' = 'StPartialTimeout'
    '完成' = 'StDone'
}
function TS([string]$status) {
    if ($script:StatusKeys.ContainsKey($status)) { return (T $script:StatusKeys[$status]) }
    return $status
}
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
        Emit-Log ((T 'LogPreflightFail') -f $preFirst) 'warn'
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
            Emit-Log (T 'LogPreflightAnomaly') 'warn'
            $activeNodes = $allNodes
            $removedNames = @()
        }
        Emit-Log ((T 'LogRemovedBad') -f $removedNames.Count, ($removedNames -join (T 'LogListSep'))) 'warn'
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
        if ($Sync.Stop) { throw (T 'LogMeasureStoppedThrow') }
        $detail = ''
        foreach ($log in @($stderr, $stdout)) {
            if (-not (Test-Path $log)) { continue }
            $lines = @(Get-Content $log -Encoding UTF8 | Where-Object { $_.Trim() })
            $errorLine = @($lines | Where-Object { $_ -match '(?i)(level=(fatal|error)|configuration file .* test failed)' } | Select-Object -Last 1)
            if ($errorLine.Count -gt 0) { $detail = $errorLine[0]; break }
            elseif ($lines.Count -gt 0 -and -not $detail) { $detail = $lines[-1] }
        }
        throw ((T 'LogCoreStartFail') -f $detail)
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
    Emit @{ Type = 'phase'; Text = (T 'LogPhase1'); ProgressMax = $(if ($SkipSpeed) { $total } else { $total * 2 }) }
    Emit-Log ((T 'LogPhase1Log') -f $activeNodes.Count) 'step'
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
            Emit-Log ((T 'LogPhase2Log') -f $topNodes.Count, $TestMB) 'step'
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
                # Cloudflare 单次请求上限约 50MB，超过返回 403；分块下载累加
                $chunkMax = 25 * 1048576
                $sizeDown = 0.0; $timeTotal = 0.0; $ttfb = 0.0; $curlExit = 0; $httpOk = $true
                $remaining = $bytes
                while ($remaining -gt 0 -and -not $Sync.Stop) {
                    $chunk = [math]::Min($chunkMax, $remaining)
                    $psi = New-Object Diagnostics.ProcessStartInfo
                    $psi.FileName = 'curl.exe'
                    $psi.Arguments = "--proxy `"http://${proxyUser}:${proxyPass}@127.0.0.1:$MixedPort`" --silent --connect-timeout 5 --speed-limit 102400 --speed-time 5 --output NUL --write-out `"%{http_code},%{size_download},%{speed_download},%{time_starttransfer},%{time_total}`" --max-time $SpeedTimeout `"https://speed.cloudflare.com/__down?bytes=$chunk`""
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
                    if ($parts.Count -eq 5 -and $parts[0] -eq '200' -and [double]$parts[1] -gt 0) {
                        $sizeDown += [double]::Parse($parts[1], [Globalization.CultureInfo]::InvariantCulture)
                        $ttfb += [double]::Parse($parts[3], [Globalization.CultureInfo]::InvariantCulture)
                        $timeTotal += [double]::Parse($parts[4], [Globalization.CultureInfo]::InvariantCulture)
                    } else {
                        $httpOk = $false
                        break
                    }
                    $remaining -= $chunk
                    if ($curlExit -eq 28) { break }
                }
                if ($Sync.Stop) {
                    $speedState = '已停止'
                } elseif ($httpOk -and $sizeDown -gt 0 -and ($curlExit -eq 0 -or $curlExit -eq 28)) {
                    $speedDown = $(if ($timeTotal -gt 0) { $sizeDown / $timeTotal } else { 0 })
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
        $md = '# ' + ((T 'MdTitle') -f $stamp) + "`r`n`r`n" + ((T 'MdSummary') -f $results.Count, $available, $measured) + "`r`n`r`n| " + (T 'ColName') + ' | ' + (T 'ColProto') + ' | ' + (T 'ColDelay') + ' | ' + (T 'ColSpeed') + ' | ' + (T 'ColStatus') + " |`r`n|---|---|---|---|---|`r`n"
        foreach ($r in $sorted) { $md += "| $(ConvertTo-MdCell $r.节点) | $($r.协议) | $(if ($r.延迟ms -eq '超时') { T 'StTimeout' } else { $r.延迟ms }) | $($r.速度MBps) | $(TS ([string]$r.状态)) |`r`n" }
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
            Add-Log ((T 'LogCoreReady') -f $ev.MixedPort, $ev.ApiPort) 'ok'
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
                    Add-Log ((T 'LogDelayFail') -f $ev.Index, $ev.Total, $n.Name, (Get-StatusText ([string]$n.Status))) 'fail'
                } else {
                    Add-Log ((T 'LogDelayOk') -f $ev.Index, $ev.Total, $n.Name, $delay) 'info'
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
            Set-Status ((T 'StatusPhase2') -f $ev.Index, $ev.Total, (Get-DisplayName ([string]$ev.Name)))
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
                    Add-Log ((T 'LogSpeedLine') -f $n.Name, $delay, (Get-StatusText ([string]$n.Status))) 'info'
                } else {
                    Add-Log ((T 'LogSpeedOk') -f $n.Name, $delay, [double]$ev.Speed, $(if ($speedState -eq '超时（部分）') { T 'StPartialSuffix' } else { '' })) $(if ($n.State -eq 'slow') { 'warn' } else { 'ok' })
                }
            }
            $script:Processed++
            $script:Progress.Value = [Math]::Min($script:Progress.Maximum, $script:Processed)
            Update-Counts
        }
        'error' {
            $script:WorkerError = [string]$ev.Message
            Add-Log ((T 'LogMeasureFail') -f $ev.Message) 'fail'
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
    if ($errText) { Add-Log ((T 'LogFetchThreadErr') -f $errText) 'fail' }
    $res = $null
    if ($result -and @($result).Count -gt 0) { $res = @($result)[0] }
    if (-not $res) {
        Add-Log (T 'LogFetchNoResult') 'fail'
        Set-Status (T 'StatusFetchFailed')
        Update-UiState
        return
    }
    if (-not $res.Ok) {
        if ([string]$res.Error -eq (LT 'CoreFetchCancelled')) {
            Add-Log (T 'LogFetchCancelled') 'warn'
            Set-Status (T 'StatusFetchCancelled')
        } else {
            Add-Log ((T 'LogFetchFailed') -f $res.Error) 'fail'
            Set-Status (T 'StatusFetchFailedHint')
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
    Add-Log ((T 'LogParsed') -f $script:Nodes.Count, $summary) 'ok'
    $script:HistoryLoaded = $false
    if ($res.Stats) {
        $badCount = 0; $infoCount = 0
        try { $badCount = [int]$res.Stats.bad } catch { }
        try { $infoCount = [int]$res.Stats.info } catch { }
        if ($badCount -gt 0 -or $infoCount -gt 0) {
            Add-Log ((T 'LogParseSkipped') -f $infoCount, $badCount) 'warn'
        }
    }
    if ($res.UserInfo) {
        $traffic = Format-SubscriptionUserInfo ([string]$res.UserInfo)
        if ($traffic) { Add-Log ((T 'LogTraffic') -f $traffic) 'info' }
    }
    Set-Status ((T 'StatusFetched') -f $script:Nodes.Count)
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
    if ($errText) { Add-Log ((T 'LogMeasureThreadErr') -f $errText) 'fail' }
    $done = $script:DoneEvent
    if ($done) {
        if ($done.Stopped) { Add-Log ((T 'LogMeasureStoppedSummary') -f $done.Total, $done.Available, $done.Measured) 'warn' }
        else { Add-Log ((T 'LogMeasureDoneSummary') -f $done.Total, $done.Available, $done.Measured) 'step' }
        if ($done.Md) { Add-Log ((T 'LogResultSaved') -f $done.Md) 'ok' }
        if ($done.Csv) { Add-Log ((T 'LogResultSaved') -f $done.Csv) 'ok' }
        if ($done.Cleaned) { Add-Log (T 'LogTempCleaned') 'info' }
        elseif ($script:WorkDir) { Add-Log ((T 'LogDiagDir') -f $script:WorkDir) 'info' }
        Log-ResultComparison
        $script:Progress.Value = $script:Progress.Maximum
        if (@($script:Nodes | Where-Object { $_.State -ne 'idle' -and $_.State -ne 'testing' }).Count -gt 0) {
            Sort-Nodes 'speed' $true
        }
        Set-Status (T 'StatusMeasureDone')
    } elseif ($script:WorkerError) {
        Set-Status ((T 'LogMeasureFail') -f $script:WorkerError)
    } else {
        Set-Status (T 'StatusMeasureEnded')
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
        [System.Windows.Forms.MessageBox]::Show((T 'MsgFillUrl'), 'nodesCatch', 'OK', 'Information') | Out-Null
        return
    }
    if (-not (Test-Path -LiteralPath $Core)) {
        [System.Windows.Forms.MessageBox]::Show(((T 'MsgCoreNotFound') -f $Core), 'nodesCatch', 'OK', 'Error') | Out-Null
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
    Add-Log ((T 'LogFetchStart') -f (Get-SafeUrl $url)) 'step'
    Set-Status (T 'StatusFetching')
    Update-UiState

    $rs = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace()
    $rs.ApartmentState = 'MTA'
    $rs.Open()
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($script:FetchWorker).AddArgument($Root).AddArgument($url).AddArgument($CoreLib).AddArgument($script:Sync).AddArgument($script:LangCode)
    $script:Rs = $rs
    $script:PS = $ps
    $script:Handle = $ps.BeginInvoke()
    $script:Timer.Start()
}

function Start-Measure {
    if ($script:Busy) { return }
    $selected = @($script:Nodes | Where-Object { $_.Selected })
    if ($selected.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show((T 'MsgSelectNodes'), 'nodesCatch', 'OK', 'Information') | Out-Null
        return
    }
    if (-not (Test-Path -LiteralPath $Core)) {
        [System.Windows.Forms.MessageBox]::Show(((T 'MsgCoreNotFound') -f $Core), 'nodesCatch', 'OK', 'Error') | Out-Null
        return
    }
    if (@($selected | Where-Object { -not $_.Yaml }).Count -gt 0) {
        [System.Windows.Forms.MessageBox]::Show((T 'MsgHistoryOnly'), 'nodesCatch', 'OK', 'Information') | Out-Null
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
    Add-Log ((T 'LogMeasureStart') -f $selected.Count, $testMB, $delayTimeout, $(if ($script:SkipSpeed) { T 'LogMeasureStartLatencyOnly' } else { (T 'LogMeasureStartTop') -f $topN })) 'step'
    Set-Status (T 'StatusCoreStarting')
    Update-Counts
    Update-UiState

    $rs = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace()
    $rs.ApartmentState = 'MTA'
    $rs.Open()
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($script:MeasureWorker).AddArgument($Root).AddArgument($CoreLib).AddArgument($Core).AddArgument($nodeData).AddArgument($mixedPort).AddArgument($apiPort).AddArgument($testMB).AddArgument($delayTimeout).AddArgument($speedTimeout).AddArgument([bool]$script:SkipSpeed).AddArgument($topN).AddArgument($sync).AddArgument($workDir).AddArgument($script:LangCode).AddArgument($script:LangTable)
    $script:Rs = $rs
    $script:PS = $ps
    $script:Handle = $ps.BeginInvoke()
    $script:Timer.Start()
}

function Stop-Measure {
    if ($script:Sync -and $script:Busy) {
        $script:Sync.Stop = $true
        if ($script:Mode -eq 'fetch') {
            Add-Log (T 'LogStopFetch') 'warn'
        } else {
            Add-Log (T 'LogStopMeasure') 'warn'
        }
        Set-Status (T 'StatusStopping')
        $script:StopBtn.Enabled = $false
    }
}

function Export-Results {
    $doneNodes = @($script:Nodes | Where-Object { $_.State -ne 'idle' -and $_.State -ne 'testing' })
    if ($doneNodes.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show((T 'MsgNoResults'), 'nodesCatch', 'OK', 'Information') | Out-Null
        return
    }
    $dlg = New-Object System.Windows.Forms.SaveFileDialog
    $dlg.Title = (T 'DlgExportTitle')
    $dlg.FileName = ('测速结果_{0}.csv' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    $dlg.Filter = (T 'DlgFilter')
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
        $md = '| ' + (T 'ColName') + ' | ' + (T 'ColProto') + ' | ' + (T 'ColDelay') + ' | ' + (T 'ColSpeed') + ' | ' + (T 'ColStatus') + " |`r`n|---|---|---|---|---|`r`n"
        foreach ($r in $rows) { $md += "| $(ConvertTo-MdCell ([string]$r.节点)) | $($r.协议) | $(if ($r.延迟ms -eq '超时') { T 'StTimeout' } else { $r.延迟ms }) | $($r.速度MBps) | $(Get-StatusText ([string]$r.状态)) |`r`n" }
        [IO.File]::WriteAllText($path, $md, (New-Object Text.UTF8Encoding($false)))
    } else {
        $rows | Export-Csv -Path $path -NoTypeInformation -Encoding UTF8
    }
    Add-Log ((T 'LogExported') -f $path) 'ok'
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
$script:UrlBox.Size = New-Object Drawing.Size((1300 - 82 - 16 - 104 - 10 - 64 - 72), 28)
$script:UrlBox.Anchor = 'Top,Left,Right'
$script:UrlBox.Font = New-Object Drawing.Font('Microsoft YaHei UI', 9.5)
$script:UrlBox.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$script:UrlBox.PasswordChar = '●'
$script:UrlBox.Text = $script:InitUrl
$toolbar.Controls.Add($script:UrlBox)

$script:HistoryBtn = New-GhostButton (T 'History') 64
$script:HistoryBtn.Location = New-Object Drawing.Point((1300 - 16 - 104 - 8 - 56 - 8 - 64), 9)
$script:HistoryBtn.Anchor = 'Top,Right'
$toolbar.Controls.Add($script:HistoryBtn)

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
    if ($node.Link) { $text = [string]$node.Link; $kind = (T 'LogCopyKindLink') }
    elseif ($node.Yaml) { $text = [string]$node.Yaml; $kind = (T 'LogCopyKindYaml') }
    if (-not $text) {
        Add-Log (T 'LogCopyNone') 'warn'
        return
    }
    try {
        [System.Windows.Forms.Clipboard]::SetText($text)
        Add-Log ((T 'LogCopied') -f $node.Name, $kind) 'ok'
    } catch {
        Add-Log ((T 'LogCopyFail') -f $_.Exception.Message) 'fail'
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
$script:CountLabel.Text = ((T 'LogCounts') -f 0, 0, 0, 0)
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
    Set-CoreLanguage $script:LangCode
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
    $script:HistoryBtn.Text = (T 'History')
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
    Update-Counts
    Update-SortGlyphs
    foreach ($n in @($script:Nodes)) { Update-NodeRow $n }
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
$script:HistoryBtn.Add_Click({
    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    if (-not $script:SubHistory -or $script:SubHistory.Count -eq 0) {
        $none = $menu.Items.Add((T 'NoHistory'))
        $none.Enabled = $false
    } else {
        foreach ($h in $script:SubHistory) {
            $label = $h.url
            try {
                $u = [Uri]$h.url
                $label = $u.Host
                if ($u.AbsolutePath -and $u.AbsolutePath.Length -gt 1) {
                    $seg = $u.AbsolutePath.Trim('/')
                    if ($seg.Length -gt 12) { $seg = $seg.Substring(0, 12) + '…' }
                    $label += '/' + $seg
                }
            } catch { }
            if ($h.at) { $label += '  ·  ' + $h.at }
            if ($h.url -eq $script:UrlBox.Text.Trim()) { $label = '✓ ' + $label }
            $mi = $menu.Items.Add($label)
            $mi.Tag = $h.url
            $mi.Add_Click({ $script:UrlBox.Text = [string]$this.Tag })
        }
        [void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
        $clear = $menu.Items.Add((T 'ClearHistory'))
        $clear.Add_Click({
            $script:SubHistory = @()
            try {
                $raw = [IO.File]::ReadAllText($ConfigPath, [Text.Encoding]::UTF8)
                $cfg = $raw | ConvertFrom-Json
                if ($cfg.PSObject.Properties.Name -contains 'subHistory') {
                    $cfg.subHistory = @()
                    [IO.File]::WriteAllText($ConfigPath, ($cfg | ConvertTo-Json -Depth 12), (New-Object Text.UTF8Encoding($false)))
                }
            } catch { }
        })
    }
    $menu.Show($script:HistoryBtn, (New-Object Drawing.Point(0, $script:HistoryBtn.Height)))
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
    Add-Log (T 'LogStarted') 'step'
    try {
        $ver = (& $Core -v 2>&1 | Select-Object -First 1)
        if ($ver) { Add-Log ((T 'LogCoreVersion') -f $ver) 'info' }
    } catch { }
    Add-Log ((T 'LogWorkDir') -f $Root) 'info'
    Load-LatestResult
    if ($script:InitUrl -and -not $NoAutoFetch) {
        $script:UrlBox.Text = $script:InitUrl
        Start-Fetch
    } else {
        Set-Status (T 'StatusFillUrl')
        Add-Log (T 'LogNoAutoFetch') 'info'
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
