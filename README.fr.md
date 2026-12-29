[简体中文](README.md) | [繁體中文](README.zh-TW.md) | [English](README.en.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [Español](README.es.md) | [Português](README.pt.md) | [Русский](README.ru.md)

# nodesCatch Outil de test automatique de vitesse des nœuds

Un outil PowerShell WinForms sous Windows pour tester la vitesse des nœuds d'abonnement proxy, propulsé par le noyau mihomo (Clash Meta).

## Fonctionnalités

- Collez une URL d'abonnement pour récupérer les nœuds (Clash YAML / Base64 / liens de partage, tout est analysé), avec affichage du trafic et de l'expiration de l'abonnement
- Test en deux phases : d'abord la latence simultanée de tous les nœuds (médiane), puis la vitesse de téléchargement uniquement pour les nœuds à plus faible latence — un test complet prend environ 1 à 2 minutes
- Arrêt anticipé des nœuds lents, états distincts pour délai dépassé/vitesse faible ; les nœuds défectueux sont retirés par le précontrôle de configuration
- URL d'abonnement masquée ; authentification aléatoire du noyau de test ; configuration temporaire supprimée après le test
- Paramètres mémorisés, résultats précédents chargés au démarrage et comparés au test actuel ; clic droit pour copier un nœud
- Résultats exportés en Markdown + CSV (les 20 derniers sont conservés automatiquement)

## Utilisation

Nécessite Windows + PowerShell 5.1. Renommez le noyau mihomo en `clash-nodes.exe` et placez-le dans le même dossier (nécessite aussi `geoip.dat` et `geosite.dat`, disponibles dans le paquet de publication mihomo).

Exécutez `nodesCatch.ps1` (ou votre propre lanceur), collez l'URL d'abonnement → récupérez les nœuds → lancez le test.

## Fichiers

- `nodesCatch.ps1` — interface graphique et planification des tests
- `nodescatch_core.ps1` — logique principale : récupération/analyse de l'abonnement, génération de configuration, etc.
- `test_parse.ps1` — tests de régression de l'analyseur (exemples anonymisés)
- `flags/` — icônes de drapeaux

## Remarque

Une URL d'abonnement équivaut à des identifiants de compte. Ne partagez pas de captures d'écran et ne commitez ni `nodeConfig.json`, ni le cache d'abonnement, ni les résultats de test dans le dépôt (déjà exclus dans `.gitignore`).
