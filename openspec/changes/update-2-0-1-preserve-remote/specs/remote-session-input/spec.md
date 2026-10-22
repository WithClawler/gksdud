# Spec Delta

## Purpose

HID 키보드로 노출되지 않는 원격 세션에서도 사용자가 선택한 한영키를 사용할 수 있게 한다. 공식판 업데이트 이후에도 원격 입력 설정과 단축키 소유권, 일시정지 및 개인정보 보호 동작을 유지한다.

## ADDED Requirements

### Requirement: Session keys without HID

The app SHALL 사용자가 원격 입력을 켠 경우에만 선택한 우측 보조키 또는 F13–F20을 내부 전환 키로 전달하고, 다른 보조키를 포함한 단축키와 중복 이벤트는 보존하거나 억제한다.

#### Scenario: No HID keyboard
- **WHEN** HID 장치가 없는 세션에서 활성화된 원격 우측 Option을 누르고 뗀다
- **THEN** 하나의 전환과 대응하는 키 해제가 발생한다.

#### Scenario: Pause and resume
- **WHEN** 원격 키를 누른 채 일시정지하거나 세션을 벗어난다
- **THEN** 소유한 키를 해제하고 일시정지·세션 이탈 중에는 새 원격 키를 처리하지 않는다.

### Requirement: Preserve fork settings and update protection

The app SHALL 공식 2.0.1 기능을 제공하면서 저장된 활성화·전환 키·원격 입력 설정을 유지하고, 원격 기능을 제거하는 공식 앱 자동 업데이트를 차단한다.

#### Scenario: Existing user configuration
- **WHEN** 1.3.2 포크를 2.0.1 포크로 교체한다
- **THEN** 저장된 활성화 상태, 우측 Option·F19 선택, 원격 입력 옵션이 유지되고 앱 버전은 2.0.1로 표시된다.

#### Scenario: Source build update UI
- **WHEN** 소스 빌드에서 앱 정보 탭과 메뉴를 연다
- **THEN** 원격 입력 포크 안내가 보이고 공식 자동 업데이트 확인·설치는 실행되지 않는다.

### Requirement: Transient input diagnostics

The app SHALL 원격 설정 창에서 요청한 15초 동안만 키 코드·이벤트 종류·플래그를 표시하며 입력 문자나 영구 키 로그를 수집하지 않는다.

#### Scenario: Diagnostic interval ends
- **WHEN** 15초 수신 확인이 끝난다
- **THEN** 마지막 이벤트 안내와 종료 표시가 남고 새 이벤트의 진단 표시를 갱신하지 않는다.
