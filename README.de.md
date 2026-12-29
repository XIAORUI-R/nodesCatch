[简体中文](README.md) | [繁體中文](README.zh-TW.md) | [English](README.en.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [Español](README.es.md) | [Português](README.pt.md) | [Русский](README.ru.md)

# nodesCatch Automatisches Knoten-Geschwindigkeitstest-Tool

Ein PowerShell-WinForms-Tool unter Windows zum Geschwindigkeitstest von Proxy-Abonnementknoten, angetrieben vom mihomo-Kern (Clash Meta).

## Funktionen

- Abonnement-URL einfügen, um Knoten abzurufen (Clash YAML / Base64 / Freigabelinks werden alle geparst), mit Anzeige von Abonnement-Traffic und Ablaufdatum
- Zweiphasiger Test: zuerst gleichzeitige Latenz aller Knoten (Median), dann Downloadgeschwindigkeit nur für die Knoten mit der geringsten Latenz — ein kompletter Lauf dauert etwa 1–2 Minuten
- Früher Stopp bei langsamen Knoten, getrennte Timeout-/Niedriggeschwindigkeits-Zustände; fehlerhafte Knoten werden per Konfigurations-Preflight entfernt
- Abonnement-URL maskiert; zufällige Authentifizierung für den Testkern; temporäre Konfiguration wird nach dem Test gelöscht
- Einstellungen werden gespeichert, vorherige Ergebnisse werden beim Start geladen und mit dem aktuellen Lauf verglichen; Rechtsklick kopiert einen einzelnen Knoten
- Ergebnisse als Markdown + CSV exportiert (die letzten 20 werden automatisch behalten)

## Verwendung

Erfordert Windows + PowerShell 5.1. Benennen Sie den mihomo-Kern in `clash-nodes.exe` um und legen Sie ihn in denselben Ordner (ebenfalls erforderlich: `geoip.dat` und `geosite.dat`, erhältlich aus dem mihomo-Releasepaket).

Führen Sie `nodesCatch.ps1` aus (oder Ihren eigenen Launcher), fügen Sie die Abonnement-URL ein → Knoten abrufen → Test starten.

## Dateien

- `nodesCatch.ps1` — GUI und Testplanung
- `nodescatch_core.ps1` — Kernlogik: Abonnement-Abruf/-Parsing, Konfigurationserzeugung usw.
- `test_parse.ps1` — Parser-Regressionstests (anonymisierte Beispiele)
- `flags/` — Flaggen-Symbole

## Hinweis

Eine Abonnement-URL entspricht Anmeldeinformationen. Teilen Sie keine Screenshots und committen Sie weder `nodeConfig.json` noch den Abonnement-Cache oder Testergebnisse ins Repository (bereits in `.gitignore` ausgeschlossen).
