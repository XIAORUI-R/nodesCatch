# nodescatch_core.ps1 - 公共核心库
# 订阅获取、节点解析（REALITY / Hysteria2 / TUIC / VLESS / VMess / Trojan / SS）、
# mihomo 配置生成与控制 API。被 measure_sub.ps1 与 nodesCatch.ps1 共同引用。

# ---------- 多语言（日志/错误文案） ----------
# 默认简体中文；主程序/后台线程通过 Set-CoreLanguage 切换，measure_sub.ps1 单独引用时保持中文。
$global:NodesCatchLangCode = 'zh-CN'
$script:CoreLangTable = @{
    'zh-CN' = @{}
    'zh-TW' = @{}
    'en' = @{}
    'ja' = @{}
    'ko' = @{}
    'de' = @{}
    'fr' = @{}
    'es' = @{}
    'pt' = @{}
    'ru' = @{}
}
$script:CoreLangTable['zh-CN'] += @{
    CoreCredHidden = '（凭据已隐藏）'; CoreBadSubUrl = '订阅地址（格式异常）'; CoreCancelled = '已取消'
    CoreDownloadTimeout = '下载超时'; CoreTrafficUsedTotal = '已用 {0} / 总量 {1}，剩余 {2}'; CoreTrafficUsed = '已用 {0}'
    CoreExpire = '到期 {0}'; CoreListSep = '，'; CorePreflightTimeout = '配置预检超时'
    CoreYamlNoProxies = 'Clash YAML 中没有顶层 proxies 列表（暂不支持仅含 proxy-providers 的订阅）'; CoreYamlEmpty = 'Clash YAML 的 proxies 列表为空或格式无法识别'; CoreNoLinks = '订阅里没有识别到节点链接；如果返回的是网页或错误文本，请先运行订阅体检。'
    CoreVmessB64 = 'vmess Base64 解码失败'; CoreSsB64 = 'ss Base64 解码失败'; CoreBadPort = '端口无效'
    CoreMissingUuid = '缺少 UUID'; CoreRealityNoKey = 'REALITY 节点缺少 public-key'; CoreVmessMissing = 'vmess 缺少地址或 UUID'
    CoreSsMissing = 'ss 缺少加密方式或密码'; CoreTuicMissing = 'TUIC 缺少 UUID 或密码'; CoreUnsupportedProto = '不支持的协议：{0}'
    CoreAllParseFail = '所有节点都解析失败（信息节点 {0} 个，格式错误 {1} 个）'; CoreReadConfigFail = '读取 nodeConfig.json 失败：{0}'; CoreFileNotFound = '文件不存在：{0}'
    CoreReadFile = '从文件读取：{0}'; CoreDownloadSub = '下载订阅：{0}'; CoreFetchCancelled = '拉取已取消'
    CoreUaFail = 'UA {0} 下载失败：{1}'; CoreHttpEmpty = 'HTTP {0} 但内容为空'; CoreUaEmpty = 'UA {0} 返回空内容，换下一个 UA'
    CoreZeroNodes = '解析出 0 个节点'; CoreUaParseFail = 'UA {0} 返回内容无法解析（{1}），换下一个 UA'; CoreReceived = '收到 {0} 字节（UA：{1}）'
    CoreCacheUpdateFail = '更新订阅缓存失败：{0}'; CoreSubDownloadFail = '订阅下载失败：{0}'; CoreUseCache = '改用历史缓存（{0}，不代表节点当前仍有效）'
    CoreCacheParseFail = '历史缓存也无法解析：{0}'; CoreNoContent = '没有可用订阅内容。请从机场面板重新复制链接，或用 -Url / -InFile 指定。'
}
$script:CoreLangTable['zh-TW'] += @{
    CoreCredHidden = '（憑據已隱藏）'; CoreBadSubUrl = '訂閱地址（格式異常）'; CoreCancelled = '已取消'
    CoreDownloadTimeout = '下載逾時'; CoreTrafficUsedTotal = '已用 {0} / 總量 {1}，剩餘 {2}'; CoreTrafficUsed = '已用 {0}'
    CoreExpire = '到期 {0}'; CoreListSep = '，'; CorePreflightTimeout = '設定預檢逾時'
    CoreYamlNoProxies = 'Clash YAML 中沒有頂層 proxies 列表（暫不支援僅含 proxy-providers 的訂閱）'; CoreYamlEmpty = 'Clash YAML 的 proxies 列表為空或格式無法識別'; CoreNoLinks = '訂閱裡沒有識別到節點連結；如果返回的是網頁或錯誤文本，請先運行訂閱體檢。'
    CoreVmessB64 = 'vmess Base64 解碼失敗'; CoreSsB64 = 'ss Base64 解碼失敗'; CoreBadPort = '連接埠無效'
    CoreMissingUuid = '缺少 UUID'; CoreRealityNoKey = 'REALITY 節點缺少 public-key'; CoreVmessMissing = 'vmess 缺少地址或 UUID'
    CoreSsMissing = 'ss 缺少加密方式或密碼'; CoreTuicMissing = 'TUIC 缺少 UUID 或密碼'; CoreUnsupportedProto = '不支援的協議：{0}'
    CoreAllParseFail = '所有節點都解析失敗（資訊節點 {0} 個，格式錯誤 {1} 個）'; CoreReadConfigFail = '讀取 nodeConfig.json 失敗：{0}'; CoreFileNotFound = '檔案不存在：{0}'
    CoreReadFile = '從檔案讀取：{0}'; CoreDownloadSub = '下載訂閱：{0}'; CoreFetchCancelled = '拉取已取消'
    CoreUaFail = 'UA {0} 下載失敗：{1}'; CoreHttpEmpty = 'HTTP {0} 但內容為空'; CoreUaEmpty = 'UA {0} 返回空內容，換下一個 UA'
    CoreZeroNodes = '解析出 0 個節點'; CoreUaParseFail = 'UA {0} 返回內容無法解析（{1}），換下一個 UA'; CoreReceived = '收到 {0} 字節（UA：{1}）'
    CoreCacheUpdateFail = '更新訂閱快取失敗：{0}'; CoreSubDownloadFail = '訂閱下載失敗：{0}'; CoreUseCache = '改用歷史快取（{0}，不代表節點目前仍有效）'
    CoreCacheParseFail = '歷史快取也無法解析：{0}'; CoreNoContent = '沒有可用訂閱內容。請從機場面板重新複製連結，或用 -Url / -InFile 指定。'
}
$script:CoreLangTable['en'] += @{
    CoreCredHidden = '(credentials hidden)'; CoreBadSubUrl = 'Subscription URL (invalid format)'; CoreCancelled = 'Cancelled'
    CoreDownloadTimeout = 'Download timed out'; CoreTrafficUsedTotal = 'Used {0} / total {1}, remaining {2}'; CoreTrafficUsed = 'Used {0}'
    CoreExpire = 'Expires {0}'; CoreListSep = ', '; CorePreflightTimeout = 'Config preflight timed out'
    CoreYamlNoProxies = 'No top-level proxies list in Clash YAML (subscriptions with only proxy-providers are not supported yet)'; CoreYamlEmpty = 'The proxies list in Clash YAML is empty or its format is not recognized'; CoreNoLinks = 'No node links recognized in the subscription; if it returned a web page or error text, run the subscription check first.'
    CoreVmessB64 = 'vmess Base64 decoding failed'; CoreSsB64 = 'ss Base64 decoding failed'; CoreBadPort = 'Invalid port'
    CoreMissingUuid = 'Missing UUID'; CoreRealityNoKey = 'REALITY node is missing public-key'; CoreVmessMissing = 'vmess is missing address or UUID'
    CoreSsMissing = 'ss is missing cipher or password'; CoreTuicMissing = 'TUIC is missing UUID or password'; CoreUnsupportedProto = 'Unsupported protocol: {0}'
    CoreAllParseFail = 'All nodes failed to parse ({0} info node(s), {1} malformed)'; CoreReadConfigFail = 'Failed to read nodeConfig.json: {0}'; CoreFileNotFound = 'File not found: {0}'
    CoreReadFile = 'Read from file: {0}'; CoreDownloadSub = 'Downloading subscription: {0}'; CoreFetchCancelled = 'Fetch cancelled'
    CoreUaFail = 'UA {0} download failed: {1}'; CoreHttpEmpty = 'HTTP {0} but content is empty'; CoreUaEmpty = 'UA {0} returned empty content; trying next UA'
    CoreZeroNodes = 'Parsed 0 nodes'; CoreUaParseFail = 'UA {0} returned unparsable content ({1}); trying next UA'; CoreReceived = 'Received {0} bytes (UA: {1})'
    CoreCacheUpdateFail = 'Failed to update subscription cache: {0}'; CoreSubDownloadFail = 'Subscription download failed: {0}'; CoreUseCache = 'Using cached copy instead ({0}; nodes may no longer be valid)'
    CoreCacheParseFail = 'Cached copy also cannot be parsed: {0}'; CoreNoContent = 'No usable subscription content. Copy the link again from your provider panel, or specify -Url / -InFile.'
}
$script:CoreLangTable['ja'] += @{
    CoreCredHidden = '（認証情報は非表示）'; CoreBadSubUrl = 'サブスクリプションアドレス（形式異常）'; CoreCancelled = 'キャンセル済み'
    CoreDownloadTimeout = 'ダウンロードタイムアウト'; CoreTrafficUsedTotal = '使用済み {0} / 合計 {1}、残り {2}'; CoreTrafficUsed = '使用済み {0}'
    CoreExpire = '有効期限 {0}'; CoreListSep = '、'; CorePreflightTimeout = '設定事前チェックのタイムアウト'
    CoreYamlNoProxies = 'Clash YAML にトップレベルの proxies リストがありません（proxy-providers のみのサブスクリプションは未対応）'; CoreYamlEmpty = 'Clash YAML の proxies リストが空、または形式を認識できません'; CoreNoLinks = 'サブスクリプション内にノードリンクが見つかりません。Webページやエラーテキストが返った場合は、先にサブスクリプションチェックを実行してください。'
    CoreVmessB64 = 'vmess Base64 デコード失敗'; CoreSsB64 = 'ss Base64 デコード失敗'; CoreBadPort = 'ポートが無効です'
    CoreMissingUuid = 'UUID がありません'; CoreRealityNoKey = 'REALITY ノードに public-key がありません'; CoreVmessMissing = 'vmess にアドレスまたは UUID がありません'
    CoreSsMissing = 'ss に暗号方式またはパスワードがありません'; CoreTuicMissing = 'TUIC に UUID またはパスワードがありません'; CoreUnsupportedProto = '未対応のプロトコル：{0}'
    CoreAllParseFail = 'すべてのノードの解析に失敗しました（情報ノード {0} 件、形式エラー {1} 件）'; CoreReadConfigFail = 'nodeConfig.json の読み込みに失敗：{0}'; CoreFileNotFound = 'ファイルが存在しません：{0}'
    CoreReadFile = 'ファイルから読み込み：{0}'; CoreDownloadSub = 'サブスクリプションをダウンロード中：{0}'; CoreFetchCancelled = '取得キャンセル'
    CoreUaFail = 'UA {0} ダウンロード失敗：{1}'; CoreHttpEmpty = 'HTTP {0} ですが内容が空です'; CoreUaEmpty = 'UA {0} が空の内容を返しました。次の UA を試します'
    CoreZeroNodes = '解析結果 0 ノード'; CoreUaParseFail = 'UA {0} の返却内容を解析できません（{1}）。次の UA を試します'; CoreReceived = '{0} バイト受信（UA：{1}）'
    CoreCacheUpdateFail = 'サブスクリプションキャッシュの更新に失敗：{0}'; CoreSubDownloadFail = 'サブスクリプションダウンロード失敗：{0}'; CoreUseCache = '履歴キャッシュを使用します（{0}、ノードが現在も有効とは限りません）'
    CoreCacheParseFail = '履歴キャッシュも解析できません：{0}'; CoreNoContent = '利用可能なサブスクリプション内容がありません。プロバイダーのパネルからリンクをコピーし直すか、-Url / -InFile で指定してください。'
}
$script:CoreLangTable['ko'] += @{
    CoreCredHidden = '(자격 증명 숨김)'; CoreBadSubUrl = '구독 주소 (형식 이상)'; CoreCancelled = '취소됨'
    CoreDownloadTimeout = '다운로드 시간 초과'; CoreTrafficUsedTotal = '사용 {0} / 전체 {1}, 남은 용량 {2}'; CoreTrafficUsed = '사용 {0}'
    CoreExpire = '만료 {0}'; CoreListSep = ', '; CorePreflightTimeout = '설정 사전 검사 시간 초과'
    CoreYamlNoProxies = 'Clash YAML에 최상위 proxies 목록이 없습니다 (proxy-providers만 있는 구독은 아직 지원되지 않음)'; CoreYamlEmpty = 'Clash YAML의 proxies 목록이 비어 있거나 형식을 인식할 수 없습니다'; CoreNoLinks = '구독에서 노드 링크를 인식하지 못했습니다. 웹페이지나 오류 텍스트가 반환된 경우 먼저 구독 점검을 실행하세요.'
    CoreVmessB64 = 'vmess Base64 디코딩 실패'; CoreSsB64 = 'ss Base64 디코딩 실패'; CoreBadPort = '포트가 유효하지 않습니다'
    CoreMissingUuid = 'UUID가 없습니다'; CoreRealityNoKey = 'REALITY 노드에 public-key가 없습니다'; CoreVmessMissing = 'vmess에 주소 또는 UUID가 없습니다'
    CoreSsMissing = 'ss에 암호화 방식 또는 비밀번호가 없습니다'; CoreTuicMissing = 'TUIC에 UUID 또는 비밀번호가 없습니다'; CoreUnsupportedProto = '지원되지 않는 프로토콜: {0}'
    CoreAllParseFail = '모든 노드 파싱 실패 (정보 노드 {0}개, 형식 오류 {1}개)'; CoreReadConfigFail = 'nodeConfig.json 읽기 실패: {0}'; CoreFileNotFound = '파일이 없습니다: {0}'
    CoreReadFile = '파일에서 읽음: {0}'; CoreDownloadSub = '구독 다운로드 중: {0}'; CoreFetchCancelled = '가져오기 취소됨'
    CoreUaFail = 'UA {0} 다운로드 실패: {1}'; CoreHttpEmpty = 'HTTP {0}이지만 내용이 비어 있습니다'; CoreUaEmpty = 'UA {0}이(가) 빈 내용을 반환했습니다. 다음 UA를 시도합니다'
    CoreZeroNodes = '파싱된 노드 0개'; CoreUaParseFail = 'UA {0}이(가) 파싱할 수 없는 내용을 반환했습니다 ({1}). 다음 UA를 시도합니다'; CoreReceived = '{0}바이트 수신 (UA: {1})'
    CoreCacheUpdateFail = '구독 캐시 업데이트 실패: {0}'; CoreSubDownloadFail = '구독 다운로드 실패: {0}'; CoreUseCache = '이전 캐시를 사용합니다 ({0}, 노드가 현재도 유효하다는 보장은 없습니다)'
    CoreCacheParseFail = '이전 캐시도 파싱할 수 없습니다: {0}'; CoreNoContent = '사용 가능한 구독 내용이 없습니다. 제공업체 패널에서 링크를 다시 복사하거나 -Url / -InFile로 지정하세요.'
}
$script:CoreLangTable['de'] += @{
    CoreCredHidden = '(Zugangsdaten ausgeblendet)'; CoreBadSubUrl = 'Abo-Adresse (ungültiges Format)'; CoreCancelled = 'Abgebrochen'
    CoreDownloadTimeout = 'Download-Timeout'; CoreTrafficUsedTotal = 'Verbraucht {0} / gesamt {1}, übrig {2}'; CoreTrafficUsed = 'Verbraucht {0}'
    CoreExpire = 'Läuft ab {0}'; CoreListSep = ', '; CorePreflightTimeout = 'Timeout bei der Konfigurationsprüfung'
    CoreYamlNoProxies = 'Keine proxies-Liste auf oberster Ebene im Clash-YAML (Abos nur mit proxy-providers werden noch nicht unterstützt)'; CoreYamlEmpty = 'Die proxies-Liste im Clash-YAML ist leer oder ihr Format wird nicht erkannt'; CoreNoLinks = 'Keine Knoten-Links im Abo erkannt; falls eine Webseite oder Fehlertext zurückkam, zuerst die Abo-Prüfung ausführen.'
    CoreVmessB64 = 'vmess-Base64-Dekodierung fehlgeschlagen'; CoreSsB64 = 'ss-Base64-Dekodierung fehlgeschlagen'; CoreBadPort = 'Ungültiger Port'
    CoreMissingUuid = 'UUID fehlt'; CoreRealityNoKey = 'REALITY-Knoten fehlt public-key'; CoreVmessMissing = 'vmess fehlt Adresse oder UUID'
    CoreSsMissing = 'ss fehlt Verschlüsselung oder Passwort'; CoreTuicMissing = 'TUIC fehlt UUID oder Passwort'; CoreUnsupportedProto = 'Nicht unterstütztes Protokoll: {0}'
    CoreAllParseFail = 'Alle Knoten konnten nicht geparst werden ({0} Info-Knoten, {1} fehlerhaft)'; CoreReadConfigFail = 'nodeConfig.json konnte nicht gelesen werden: {0}'; CoreFileNotFound = 'Datei nicht gefunden: {0}'
    CoreReadFile = 'Aus Datei gelesen: {0}'; CoreDownloadSub = 'Abo wird heruntergeladen: {0}'; CoreFetchCancelled = 'Laden abgebrochen'
    CoreUaFail = 'UA {0} Download fehlgeschlagen: {1}'; CoreHttpEmpty = 'HTTP {0}, aber Inhalt ist leer'; CoreUaEmpty = 'UA {0} lieferte leeren Inhalt; nächster UA wird versucht'
    CoreZeroNodes = '0 Knoten geparst'; CoreUaParseFail = 'UA {0} lieferte nicht parsebaren Inhalt ({1}); nächster UA wird versucht'; CoreReceived = '{0} Byte empfangen (UA: {1})'
    CoreCacheUpdateFail = 'Abo-Cache konnte nicht aktualisiert werden: {0}'; CoreSubDownloadFail = 'Abo-Download fehlgeschlagen: {0}'; CoreUseCache = 'Stattdessen wird der Cache verwendet ({0}; Knoten sind möglicherweise nicht mehr gültig)'
    CoreCacheParseFail = 'Auch der Cache kann nicht geparst werden: {0}'; CoreNoContent = 'Kein nutzbarer Abo-Inhalt. Link erneut aus dem Anbieter-Panel kopieren oder -Url / -InFile angeben.'
}
$script:CoreLangTable['fr'] += @{
    CoreCredHidden = '(identifiants masqués)'; CoreBadSubUrl = 'Adresse d''abonnement (format invalide)'; CoreCancelled = 'Annulé'
    CoreDownloadTimeout = 'Délai de téléchargement dépassé'; CoreTrafficUsedTotal = 'Utilisé {0} / total {1}, restant {2}'; CoreTrafficUsed = 'Utilisé {0}'
    CoreExpire = 'Expire le {0}'; CoreListSep = ', '; CorePreflightTimeout = 'Délai de vérification de configuration dépassé'
    CoreYamlNoProxies = 'Aucune liste proxies de premier niveau dans le YAML Clash (abonnements avec uniquement proxy-providers non pris en charge pour l''instant)'; CoreYamlEmpty = 'La liste proxies du YAML Clash est vide ou son format est inconnu'; CoreNoLinks = 'Aucun lien de nœud reconnu dans l''abonnement ; si une page web ou un texte d''erreur a été renvoyé, lancez d''abord la vérification d''abonnement.'
    CoreVmessB64 = 'Échec du décodage Base64 vmess'; CoreSsB64 = 'Échec du décodage Base64 ss'; CoreBadPort = 'Port invalide'
    CoreMissingUuid = 'UUID manquant'; CoreRealityNoKey = 'Nœud REALITY sans public-key'; CoreVmessMissing = 'vmess sans adresse ou UUID'
    CoreSsMissing = 'ss sans chiffrement ou mot de passe'; CoreTuicMissing = 'TUIC sans UUID ou mot de passe'; CoreUnsupportedProto = 'Protocole non pris en charge : {0}'
    CoreAllParseFail = 'Échec de l''analyse de tous les nœuds ({0} nœud(s) d''info, {1} mal formé(s))'; CoreReadConfigFail = 'Échec de la lecture de nodeConfig.json : {0}'; CoreFileNotFound = 'Fichier introuvable : {0}'
    CoreReadFile = 'Lu depuis le fichier : {0}'; CoreDownloadSub = 'Téléchargement de l''abonnement : {0}'; CoreFetchCancelled = 'Récupération annulée'
    CoreUaFail = 'UA {0} échec du téléchargement : {1}'; CoreHttpEmpty = 'HTTP {0} mais contenu vide'; CoreUaEmpty = 'UA {0} a renvoyé un contenu vide ; essai du prochain UA'
    CoreZeroNodes = '0 nœud analysé'; CoreUaParseFail = 'UA {0} a renvoyé un contenu impossible à analyser ({1}) ; essai du prochain UA'; CoreReceived = '{0} octets reçus (UA : {1})'
    CoreCacheUpdateFail = 'Échec de la mise à jour du cache d''abonnement : {0}'; CoreSubDownloadFail = 'Échec du téléchargement de l''abonnement : {0}'; CoreUseCache = 'Utilisation du cache à la place ({0} ; les nœuds ne sont peut-être plus valides)'
    CoreCacheParseFail = 'Le cache ne peut pas non plus être analysé : {0}'; CoreNoContent = 'Aucun contenu d''abonnement utilisable. Recopiez le lien depuis le panneau du fournisseur ou précisez -Url / -InFile.'
}
$script:CoreLangTable['es'] += @{
    CoreCredHidden = '(credenciales ocultas)'; CoreBadSubUrl = 'Dirección de suscripción (formato no válido)'; CoreCancelled = 'Cancelado'
    CoreDownloadTimeout = 'Descarga agotada por tiempo'; CoreTrafficUsedTotal = 'Usado {0} / total {1}, restante {2}'; CoreTrafficUsed = 'Usado {0}'
    CoreExpire = 'Vence el {0}'; CoreListSep = ', '; CorePreflightTimeout = 'Tiempo agotado en la comprobación de configuración'
    CoreYamlNoProxies = 'No hay lista proxies de nivel superior en el YAML de Clash (aún no se admiten suscripciones solo con proxy-providers)'; CoreYamlEmpty = 'La lista proxies del YAML de Clash está vacía o su formato no se reconoce'; CoreNoLinks = 'No se reconocieron enlaces de nodos en la suscripción; si devolvió una página web o texto de error, ejecute primero la comprobación de suscripción.'
    CoreVmessB64 = 'Error al decodificar Base64 de vmess'; CoreSsB64 = 'Error al decodificar Base64 de ss'; CoreBadPort = 'Puerto no válido'
    CoreMissingUuid = 'Falta el UUID'; CoreRealityNoKey = 'Al nodo REALITY le falta public-key'; CoreVmessMissing = 'A vmess le falta la dirección o el UUID'
    CoreSsMissing = 'A ss le falta el cifrado o la contraseña'; CoreTuicMissing = 'A TUIC le falta el UUID o la contraseña'; CoreUnsupportedProto = 'Protocolo no compatible: {0}'
    CoreAllParseFail = 'Todos los nodos fallaron al analizarse ({0} nodo(s) de información, {1} con formato erróneo)'; CoreReadConfigFail = 'Error al leer nodeConfig.json: {0}'; CoreFileNotFound = 'Archivo no encontrado: {0}'
    CoreReadFile = 'Leído desde archivo: {0}'; CoreDownloadSub = 'Descargando la suscripción: {0}'; CoreFetchCancelled = 'Obtención cancelada'
    CoreUaFail = 'UA {0} error de descarga: {1}'; CoreHttpEmpty = 'HTTP {0} pero el contenido está vacío'; CoreUaEmpty = 'UA {0} devolvió contenido vacío; probando el siguiente UA'
    CoreZeroNodes = 'Se analizaron 0 nodos'; CoreUaParseFail = 'UA {0} devolvió contenido no analizable ({1}); probando el siguiente UA'; CoreReceived = 'Recibidos {0} bytes (UA: {1})'
    CoreCacheUpdateFail = 'Error al actualizar la caché de la suscripción: {0}'; CoreSubDownloadFail = 'Error al descargar la suscripción: {0}'; CoreUseCache = 'Usando la caché en su lugar ({0}; los nodos pueden ya no ser válidos)'
    CoreCacheParseFail = 'La caché tampoco se puede analizar: {0}'; CoreNoContent = 'Sin contenido de suscripción utilizable. Copie de nuevo el enlace desde el panel del proveedor o especifique -Url / -InFile.'
}
$script:CoreLangTable['pt'] += @{
    CoreCredHidden = '(credenciais ocultas)'; CoreBadSubUrl = 'Endereço de assinatura (formato inválido)'; CoreCancelled = 'Cancelado'
    CoreDownloadTimeout = 'Tempo de download esgotado'; CoreTrafficUsedTotal = 'Usado {0} / total {1}, restante {2}'; CoreTrafficUsed = 'Usado {0}'
    CoreExpire = 'Expira em {0}'; CoreListSep = ', '; CorePreflightTimeout = 'Tempo esgotado na verificação de configuração'
    CoreYamlNoProxies = 'Sem lista proxies de nível superior no YAML do Clash (assinaturas apenas com proxy-providers ainda não são suportadas)'; CoreYamlEmpty = 'A lista proxies do YAML do Clash está vazia ou o formato não é reconhecido'; CoreNoLinks = 'Nenhum link de nó reconhecido na assinatura; se retornou uma página web ou texto de erro, execute primeiro a verificação de assinatura.'
    CoreVmessB64 = 'Falha ao decodificar Base64 do vmess'; CoreSsB64 = 'Falha ao decodificar Base64 do ss'; CoreBadPort = 'Porta inválida'
    CoreMissingUuid = 'UUID ausente'; CoreRealityNoKey = 'Nó REALITY sem public-key'; CoreVmessMissing = 'vmess sem endereço ou UUID'
    CoreSsMissing = 'ss sem criptografia ou senha'; CoreTuicMissing = 'TUIC sem UUID ou senha'; CoreUnsupportedProto = 'Protocolo não suportado: {0}'
    CoreAllParseFail = 'Todos os nós falharam na análise ({0} nó(s) de informação, {1} com formato inválido)'; CoreReadConfigFail = 'Falha ao ler nodeConfig.json: {0}'; CoreFileNotFound = 'Arquivo não encontrado: {0}'
    CoreReadFile = 'Lido do arquivo: {0}'; CoreDownloadSub = 'Baixando a assinatura: {0}'; CoreFetchCancelled = 'Busca cancelada'
    CoreUaFail = 'UA {0} falha no download: {1}'; CoreHttpEmpty = 'HTTP {0} mas o conteúdo está vazio'; CoreUaEmpty = 'UA {0} retornou conteúdo vazio; tentando o próximo UA'
    CoreZeroNodes = '0 nós analisados'; CoreUaParseFail = 'UA {0} retornou conteúdo não analisável ({1}); tentando o próximo UA'; CoreReceived = 'Recebidos {0} bytes (UA: {1})'
    CoreCacheUpdateFail = 'Falha ao atualizar o cache da assinatura: {0}'; CoreSubDownloadFail = 'Falha ao baixar a assinatura: {0}'; CoreUseCache = 'Usando o cache em vez disso ({0}; os nós podem não ser mais válidos)'
    CoreCacheParseFail = 'O cache também não pode ser analisado: {0}'; CoreNoContent = 'Sem conteúdo de assinatura utilizável. Copie o link novamente do painel do provedor ou especifique -Url / -InFile.'
}
$script:CoreLangTable['ru'] += @{
    CoreCredHidden = '(учётные данные скрыты)'; CoreBadSubUrl = 'Адрес подписки (неверный формат)'; CoreCancelled = 'Отменено'
    CoreDownloadTimeout = 'Тайм-аут загрузки'; CoreTrafficUsedTotal = 'Использовано {0} / всего {1}, осталось {2}'; CoreTrafficUsed = 'Использовано {0}'
    CoreExpire = 'Истекает {0}'; CoreListSep = ', '; CorePreflightTimeout = 'Тайм-аут предпроверки конфигурации'
    CoreYamlNoProxies = 'В Clash YAML нет списка proxies верхнего уровня (подписки только с proxy-providers пока не поддерживаются)'; CoreYamlEmpty = 'Список proxies в Clash YAML пуст или его формат не распознан'; CoreNoLinks = 'В подписке не распознано ссылок на узлы; если вернулась веб-страница или текст ошибки, сначала запустите проверку подписки.'
    CoreVmessB64 = 'Ошибка декодирования Base64 vmess'; CoreSsB64 = 'Ошибка декодирования Base64 ss'; CoreBadPort = 'Недопустимый порт'
    CoreMissingUuid = 'Отсутствует UUID'; CoreRealityNoKey = 'У узла REALITY отсутствует public-key'; CoreVmessMissing = 'У vmess отсутствует адрес или UUID'
    CoreSsMissing = 'У ss отсутствует шифр или пароль'; CoreTuicMissing = 'У TUIC отсутствует UUID или пароль'; CoreUnsupportedProto = 'Неподдерживаемый протокол: {0}'
    CoreAllParseFail = 'Все узлы не удалось разобрать (информационных {0}, с ошибкой формата {1})'; CoreReadConfigFail = 'Не удалось прочитать nodeConfig.json: {0}'; CoreFileNotFound = 'Файл не найден: {0}'
    CoreReadFile = 'Прочитано из файла: {0}'; CoreDownloadSub = 'Загрузка подписки: {0}'; CoreFetchCancelled = 'Загрузка отменена'
    CoreUaFail = 'UA {0} ошибка загрузки: {1}'; CoreHttpEmpty = 'HTTP {0}, но содержимое пусто'; CoreUaEmpty = 'UA {0} вернул пустое содержимое; пробуем следующий UA'
    CoreZeroNodes = 'Разобрано узлов: 0'; CoreUaParseFail = 'UA {0} вернул неразбираемое содержимое ({1}); пробуем следующий UA'; CoreReceived = 'Получено байт: {0} (UA: {1})'
    CoreCacheUpdateFail = 'Не удалось обновить кэш подписки: {0}'; CoreSubDownloadFail = 'Не удалось скачать подписку: {0}'; CoreUseCache = 'Используется кэш ({0}; узлы могут быть уже недействительны)'
    CoreCacheParseFail = 'Кэш также не удаётся разобрать: {0}'; CoreNoContent = 'Нет доступного содержимого подписки. Скопируйте ссылку заново из панели провайдера или укажите -Url / -InFile.'
}
function Set-CoreLanguage([string]$code) {
    if ($code -and $script:CoreLangTable.ContainsKey($code)) { $global:NodesCatchLangCode = $code }
}
function LT([string]$key) {
    $tbl = $script:CoreLangTable[[string]$global:NodesCatchLangCode]
    if ($tbl -and $tbl.ContainsKey($key)) { return [string]$tbl[$key] }
    if ($script:CoreLangTable['zh-CN'].ContainsKey($key)) { return [string]$script:CoreLangTable['zh-CN'][$key] }
    return $key
}

function Get-SafeUrl([string]$u) {
    try {
        $uri = [Uri]$u
        return "$($uri.Scheme)://$($uri.Host)/..." + (LT 'CoreCredHidden')
    } catch {
        return (LT 'CoreBadSubUrl')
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
                    return [pscustomobject]@{ Ok = $false; Status = 0; Body = ''; UserInfo = $null; UA = $ua; Error = (LT 'CoreCancelled'); Cancelled = $true }
                }
                if ((Get-Date) -gt $deadline) {
                    try { $request.Abort() } catch { }
                    return [pscustomobject]@{ Ok = $false; Status = 0; Body = ''; UserInfo = $null; UA = $ua; Error = (LT 'CoreDownloadTimeout'); Cancelled = $false }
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
        [void]$parts.Add(((LT 'CoreTrafficUsedTotal') -f (Format-ByteSize $used), (Format-ByteSize $total), (Format-ByteSize ([Math]::Max(0.0, $total - $used)))))
    } elseif ($hasUsed) {
        [void]$parts.Add(((LT 'CoreTrafficUsed') -f (Format-ByteSize $used)))
    }
    $expire = 0L
    if ($map.ContainsKey('expire') -and [long]::TryParse($map['expire'], [ref]$expire) -and $expire -gt 0) {
        try {
            $dt = [DateTimeOffset]::FromUnixTimeSeconds($expire).LocalDateTime
            [void]$parts.Add(((LT 'CoreExpire') -f $dt.ToString('yyyy-MM-dd')))
        } catch { }
    }
    return ($parts -join (LT 'CoreListSep'))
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
            return [pscustomobject]@{ Ok = $false; Output = (LT 'CorePreflightTimeout') }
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
    if ($start -lt 0) { throw (LT 'CoreYamlNoProxies') }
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
    if ($blocks.Count -eq 0) { throw (LT 'CoreYamlEmpty') }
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
        if ($lines.Count -eq 0) { throw (LT 'CoreNoLinks') }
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
                    if (-not $json) { throw (LT 'CoreVmessB64') }
                    $vmess = $json | ConvertFrom-Json
                    if (-not $name -and $vmess.ps) { $name = [string]$vmess.ps }
                } elseif ($scheme -eq 'ss' -and $line.Substring(5).Split('#')[0] -notmatch '@') {
                    $ssBody = $line.Substring(5).Split('#')[0].Split('?')[0]
                    $ssDecoded = ConvertFrom-Base64Text $ssBody
                    if (-not $ssDecoded) { throw (LT 'CoreSsB64') }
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
                if ($u -and ($u.Port -lt 1 -or $u.Port -gt 65535)) { throw (LT 'CoreBadPort') }

                $protocol = $scheme
                $serverAddr = if ($u) { $u.Host } else { '' }
                $serverPort = if ($u) { $u.Port } else { 0 }

                switch ($scheme) {
                    'vless' {
                        $network = (Q $query 'type' 'tcp').ToLowerInvariant()
                        $security = (Q $query 'security' 'none').ToLowerInvariant()
                        $serverName = Q $query 'sni' (Q $query 'servername' (Q $query 'peer' ''))
                        $uuid = Decode-Uri $u.UserInfo
                        if (-not $uuid) { throw (LT 'CoreMissingUuid') }
                        if ($security -eq 'reality' -and -not (Q $query 'pbk')) { throw (LT 'CoreRealityNoKey') }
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
                        if (-not $vmess.add -or -not $vmess.id) { throw (LT 'CoreVmessMissing') }
                        $serverAddr = [string]$vmess.add
                        $serverPort = [int]$vmess.port
                        if ($serverPort -lt 1 -or $serverPort -gt 65535) { throw (LT 'CoreBadPort') }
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
                        if ($userInfo -notmatch ':') { throw (LT 'CoreSsMissing') }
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
                        if (-not $userInfo.Contains(':')) { throw (LT 'CoreTuicMissing') }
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
                    default { throw ((LT 'CoreUnsupportedProto') -f $scheme) }
                }
                [void]$nodes.Add([pscustomobject]@{
                    Name = $name; Protocol = $protocol; Server = $serverAddr; Port = $serverPort; Yaml = $sb.ToString().TrimEnd(); Link = $line
                })
            } catch {
                $stat.bad++
            }
        }
        if ($nodes.Count -eq 0) { throw ((LT 'CoreAllParseFail') -f $stat.info, $stat.bad) }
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
                [void]$notes.Add(((LT 'CoreReadConfigFail') -f $_.Exception.Message))
            }
        }
    }
    if ($InFile) {
        if (-not (Test-Path -LiteralPath $InFile)) { throw ((LT 'CoreFileNotFound') -f $InFile) }
        $content = [IO.File]::ReadAllText($InFile, [Text.Encoding]::UTF8)
        $parsed = Convert-SubscriptionToNodes -Content $content
        $source = 'file'
        [void]$notes.Add(((LT 'CoreReadFile') -f $InFile))
    } elseif ($subUrl) {
        [void]$notes.Add(((LT 'CoreDownloadSub') -f (Get-SafeUrl $subUrl)))
        $lastError = ''
        foreach ($ua in @('clash-verge/v1.6.6', 'clash.meta/v1.19.36', 'v2rayN/6.60')) {
            if ($CancelFlag -and $CancelFlag.Stop) { throw (LT 'CoreFetchCancelled') }
            $current = Get-HttpContent $subUrl $ua 15000 $CancelFlag
            if ($current.Cancelled) { throw (LT 'CoreFetchCancelled') }
            if (-not $current.Ok) {
                $lastError = $current.Error
                [void]$notes.Add(((LT 'CoreUaFail') -f $ua, $current.Error))
                Start-Sleep -Milliseconds 400
                continue
            }
            if ([string]::IsNullOrWhiteSpace($current.Body)) {
                $lastError = ((LT 'CoreHttpEmpty') -f $current.Status)
                [void]$notes.Add(((LT 'CoreUaEmpty') -f $ua))
                continue
            }
            try {
                $tryParsed = Convert-SubscriptionToNodes -Content $current.Body
                if (@($tryParsed.Nodes).Count -eq 0) { throw (LT 'CoreZeroNodes') }
            } catch {
                # 机场可能返回 HTML 错误页/验证页：HTTP 200 不算成功，继续试下一个 UA
                $lastError = $_.Exception.Message
                [void]$notes.Add(((LT 'CoreUaParseFail') -f $ua, $_.Exception.Message))
                continue
            }
            $content = $current.Body
            $parsed = $tryParsed
            $userInfo = $current.UserInfo
            $source = 'url'
            [void]$notes.Add(((LT 'CoreReceived') -f [Text.Encoding]::UTF8.GetByteCount($content), $ua))
            # 拉取成功后更新缓存，断网回退时尽量新
            try {
                [IO.File]::WriteAllText($CachePath, $content, (New-Object Text.UTF8Encoding($false)))
            } catch {
                [void]$notes.Add(((LT 'CoreCacheUpdateFail') -f $_.Exception.Message))
            }
            break
        }
        if (-not $content -and $lastError) {
            [void]$notes.Add(((LT 'CoreSubDownloadFail') -f $lastError))
        }
    }
    if ([string]::IsNullOrWhiteSpace($content)) {
        if ((Test-Path -LiteralPath $CachePath) -and (Get-Item -LiteralPath $CachePath).Length -gt 0) {
            $cacheItem = Get-Item -LiteralPath $CachePath
            $cacheText = [IO.File]::ReadAllText($CachePath, [Text.Encoding]::UTF8)
            try {
                $cacheParsed = Convert-SubscriptionToNodes -Content $cacheText
                if (@($cacheParsed.Nodes).Count -eq 0) { throw (LT 'CoreZeroNodes') }
                $content = $cacheText
                $parsed = $cacheParsed
                $source = 'cache'
                [void]$notes.Add(((LT 'CoreUseCache') -f $cacheItem.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))
            } catch {
                [void]$notes.Add(((LT 'CoreCacheParseFail') -f $_.Exception.Message))
            }
        }
    }
    if ([string]::IsNullOrWhiteSpace($content)) {
        throw (LT 'CoreNoContent')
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
