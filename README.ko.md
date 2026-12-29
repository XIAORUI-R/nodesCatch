[简体中文](README.md) | [繁體中文](README.zh-TW.md) | [English](README.en.md) | [日本語](README.ja.md) | [한국어](README.ko.md) | [Deutsch](README.de.md) | [Français](README.fr.md) | [Español](README.es.md) | [Português](README.pt.md) | [Русский](README.ru.md)

# nodesCatch 노드 자동 속도 측정 도구

Windows에서 프록시 구독 노드의 속도를 측정하는 PowerShell WinForms 도구로, 내부적으로 mihomo(Clash Meta) 코어를 사용합니다.

## 기능

- 구독 URL을 붙여넣어 노드 가져오기(Clash YAML / Base64 / 공유 링크 모두 파싱 가능), 구독 트래픽과 만료일 표시
- 2단계 측정: 먼저 모든 노드의 지연을 동시 측정(중앙값)한 뒤, 지연이 낮은 노드만 다운로드 속도 측정. 전체 약 1~2분 소요
- 느린 노드 조기 중단, 타임아웃/저속 상태 구분. 잘못된 노드는 설정 프리플라이트로 자동 제거
- 구독 URL 마스킹 표시, 측정 코어 무작위 인증, 임시 설정은 측정 후 삭제
- 설정 기억, 시작 시 이전 결과 불러와 이번 결과와 비교, 우클릭으로 단일 노드 복사
- 결과 Markdown + CSV 내보내기(최근 20개 자동 보관)

## 사용법

Windows + PowerShell 5.1이 필요합니다. mihomo 코어의 이름을 `clash-nodes.exe`로 바꿔 같은 폴더에 두세요(`geoip.dat`, `geosite.dat`도 필요하며 mihomo 릴리스 패키지에서 얻을 수 있습니다).

`nodesCatch.ps1`(또는 자체 런처)을 실행하고 구독 URL 붙여넣기 → 노드 가져오기 → 측정 시작.

## 파일

- `nodesCatch.ps1` — GUI 및 측정 스케줄링
- `nodescatch_core.ps1` — 구독 가져오기/파싱, 설정 생성 등 핵심 로직
- `test_parse.ps1` — 파서 회귀 테스트(익명화 샘플)
- `flags/` — 국기 아이콘

## 주의

구독 URL은 계정 자격 증명과 같습니다. 스크린샷을 공유하거나 `nodeConfig.json`, 구독 캐시, 측정 결과를 저장소에 커밋하지 마세요(이미 `.gitignore`에서 제외됨).
