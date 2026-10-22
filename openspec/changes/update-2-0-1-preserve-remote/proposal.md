# Proposal

## Why

설치된 1.3.2 원격 입력 포크를 공식 안정판 2.0.1 기반으로 갱신한다. 사용자가 선택한 NoMachine 한영키와 설정을 보존하고 공식 기능과의 중복을 먼저 확인한다.

## What Changes

- 공식 v2.0.1 소스와 CLI·입력 소스·유니버설 컨트롤 개선을 반영한다.
- 공식판과 최신 main에도 없는 NoMachine 세션 이벤트 매핑·일시 진단만 포크 기능으로 유지한다.
- 새 일시정지·세션 잠금 동작과 원격 키 해제를 연결하고 공식 앱 자동 덮어쓰기를 계속 차단한다.
- Universal 빌드와 회귀 검증 후 기존 앱·설정 백업을 보존하여 설치하고 실제 버전·설정을 재조회한다.

## Capabilities

### New Capabilities

- `remote-session-input`: HID 없는 원격 입력, 설정 보존, 공식판 병합 후 안전한 일시정지 및 포크 업데이트 보호.

### Modified Capabilities

없음.

## Impact

Swift 앱·빌드·회귀 테스트·원격 설정 화면과 안내 문서. 현재 main branch를 유지한다. Apple 서명 공식 ZIP은 비교용이며 설치할 포크는 기존과 같은 ad-hoc 서명이다. Windows 실제 NoMachine 연결 검증은 로컬 검증과 구분한다.
