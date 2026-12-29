[简体中文](README.md) | [繁體中文](README.zh-TW.md) | [English](README.en.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [Español](README.es.md) | [Português](README.pt.md) | [Русский](README.ru.md)

# nodesCatch Ferramenta automática de teste de velocidade de nós

Uma ferramenta PowerShell WinForms no Windows para testar a velocidade dos nós de assinatura proxy, com o núcleo mihomo (Clash Meta).

## Recursos

- Cole uma URL de assinatura para buscar nós (Clash YAML / Base64 / links de compartilhamento, tudo é analisado), exibindo o tráfego e a validade da assinatura
- Teste em duas fases: primeiro a latência simultânea de todos os nós (mediana), depois a velocidade de download apenas para os nós de menor latência — uma execução completa leva cerca de 1–2 minutos
- Parada antecipada de nós lentos, estados distintos de tempo esgotado/velocidade baixa; nós defeituosos são removidos pela pré-verificação de configuração
- URL de assinatura mascarada; autenticação aleatória do núcleo de teste; configuração temporária excluída após o teste
- Configurações lembradas, resultados anteriores carregados na inicialização e comparados com a execução atual; clique com o botão direito para copiar um nó
- Resultados exportados em Markdown + CSV (os últimos 20 são mantidos automaticamente)

## Uso

Requer Windows + PowerShell 5.1. Renomeie o núcleo mihomo para `clash-nodes.exe` e coloque-o na mesma pasta (também precisa de `geoip.dat` e `geosite.dat`, disponíveis no pacote de lançamento do mihomo).

Execute `nodesCatch.ps1` (ou seu próprio inicializador), cole a URL de assinatura → busque os nós → inicie o teste.

## Arquivos

- `nodesCatch.ps1` — interface gráfica e agendamento de testes
- `nodescatch_core.ps1` — lógica principal: busca/análise da assinatura, geração de configuração, etc.
- `test_parse.ps1` — testes de regressão do analisador (exemplos anonimizados)
- `flags/` — ícones de bandeiras

## Observação

Uma URL de assinatura equivale às credenciais da conta. Não compartilhe capturas de tela nem envie `nodeConfig.json`, o cache de assinatura ou resultados de teste ao repositório (já excluídos no `.gitignore`).
