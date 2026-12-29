[简体中文](README.md) | [繁體中文](README.zh-TW.md) | [English](README.en.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [Español](README.es.md) | [Português](README.pt.md) | [Русский](README.ru.md)

# nodesCatch Herramienta automática de prueba de velocidad de nodos

Una herramienta PowerShell WinForms en Windows para probar la velocidad de los nodos de suscripción proxy, con el núcleo mihomo (Clash Meta).

## Funciones

- Pega una URL de suscripción para obtener nodos (Clash YAML / Base64 / enlaces compartidos, todo se analiza), mostrando el tráfico y la caducidad de la suscripción
- Prueba en dos fases: primero la latencia simultánea de todos los nodos (mediana) y luego la velocidad de descarga solo para los nodos de menor latencia; una ejecución completa tarda unos 1–2 minutos
- Detención temprana de nodos lentos, estados distintos de tiempo de espera/velocidad baja; los nodos defectuosos se eliminan con la comprobación previa de configuración
- URL de suscripción oculta; autenticación aleatoria del núcleo de prueba; configuración temporal eliminada tras la prueba
- Ajustes recordados, resultados anteriores cargados al inicio y comparados con la ejecución actual; clic derecho para copiar un nodo
- Resultados exportados en Markdown + CSV (se conservan automáticamente los últimos 20)

## Uso

Requiere Windows + PowerShell 5.1. Renombra el núcleo mihomo a `clash-nodes.exe` y colócalo en la misma carpeta (también necesita `geoip.dat` y `geosite.dat`, disponibles en el paquete de lanzamiento de mihomo).

Ejecuta `nodesCatch.ps1` (o tu propio lanzador), pega la URL de suscripción → obtén los nodos → inicia la prueba.

## Archivos

- `nodesCatch.ps1` — interfaz gráfica y programación de pruebas
- `nodescatch_core.ps1` — lógica principal: obtención/análisis de la suscripción, generación de configuración, etc.
- `test_parse.ps1` — pruebas de regresión del analizador (ejemplos anonimizados)
- `flags/` — iconos de banderas

## Nota

Una URL de suscripción equivale a las credenciales de la cuenta. No compartas capturas de pantalla ni subas `nodeConfig.json`, la caché de suscripción o los resultados de prueba al repositorio (ya excluidos en `.gitignore`).
