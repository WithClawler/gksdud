# Tasks

## 1. Official compatibility

- [x] 1.1 공식 v2.0.1과 최신 main을 확인하고 NoMachine 보조키 매핑과 유니버설 컨트롤의 차이를 소스 근거로 문서화한다.
- [x] 1.2 공식 v2.0.1을 병합하고 원격 입력·포크 업데이트 보호·설정 보존 회귀를 자체 테스트로 확인한다.
- [x] 1.3 README·원격 안내에 새 기반 버전과 공식 기능 비교, 빌드·검증 결과를 반영한다.

## 2. Installation and verification

- [x] 2.1 Universal 빌드·서명 검증·전체 자체 테스트와 원격/일반/앱 정보 화면 렌더를 통과한다.
- [ ] 2.2 백업 후 앱을 교체하고 실제 실행 경로·2.0.1 버전·CLI·기존 설정·접근성 및 앱 화면을 확인한다.
- [x] 2.3 OpenSpec strict validation과 diff 검토 후 검증한 변경을 commit하고 현재 origin/main으로 push한다. 구현은 `8940d6e`로 반영됐다.

## Workflow follow-up

- 설치와 요청된 전달을 마치면 change를 archive하고 동기화된 명세를 검증한다.
- Windows NoMachine E2E는 실제 Windows 세션을 조작한 증거가 없으면 검증 완료로 보고하지 않는다.
