# Windows에서 NoMachine으로 한영 전환하기

NoMachine은 원격 Mac에 가상 키보드를 만들지 않고 키 이벤트를 직접 넣습니다. 그래서 키보드에 거는 단일 키 매핑(우측 `⌘`·`⌥`·`⌃`)은 원격 입력에 적용되지 않습니다. 이 포크의 **NoMachine 호환 모드**는 그렇게 들어온 키도 한영 키로 받습니다.

두 방법을 함께 켜 둘 수 있습니다. 모두 접속을 받는 Mac의 gksdud에서 설정합니다.

| 방법 | Mac의 gksdud | Windows |
| --- | --- | --- |
| 우측 Alt 등 단일 키 | **원격 → NoMachine 호환 모드**를 켜고 한영 키에 **우측 Option ⌥** 추가. 이 포크만 가능 | 우측 Alt를 직접 누르거나 아래 AutoHotkey 스크립트 사용 |
| `⌃+Space` | 한영 키에 **Ctrl ⌃ + Space ␣** 추가. 공식판도 가능 | [NoMachine Hangul Bridge](https://github.com/WithClawler/nomachine-gksdud)가 한영키를 `Control+Space`로 전송 |

```sh
gksdud set nomachine=on keys=right-option,ctrl-space active=on
```

gksdud를 활성화하면 macOS의 입력 소스 단축키가 `F19`로 바뀝니다. `Control+Space`를 보내는 도구를 쓰고 있었다면 한영 키에 **Ctrl ⌃ + Space ␣**도 함께 넣어야 계속 동작합니다.

## 동작

- NoMachine이 보낸 키만 바꿉니다. Mac에 직접 연결한 키보드와 다른 앱이 보낸 키는 그대로입니다.
- 한영 키로 고른 우측 `⌘`·`⌥`·`⌃`만 해당합니다. 고르지 않은 키와 왼쪽 키는 보조키로 남습니다. 입력 소스 전용 키로 고른 우측 키도 같습니다.
- 고른 키는 원격에서도 전환 전용이 됩니다. 누른 채 다른 키를 치면 보조키 없이 입력됩니다.
- `Caps Lock`은 지원하지 않습니다. NoMachine이 이미 바뀐 잠금 상태로 보냅니다.

## 공식판과의 차이

NoMachine 호환 모드 하나와, 그 기능이 지워지지 않도록 앱 내 공식 업데이트를 끈 것만 다릅니다. 공식 앱을 직접 설치하면 이 옵션이 사라집니다. 이 포크는 ad-hoc 서명이라 다시 빌드해 교체할 때마다 손쉬운 사용(기기 제어) 권한을 다시 허용해야 합니다.

## Windows의 한영키를 우측 Alt로 보내기: AutoHotkey v2

키보드에 따라 한영키가 우측 Alt가 아닌 `VK_HANGUL`로 들어옵니다. NoMachine의 Mac 키 변환표에는 한영키가 없어, 이 경우 Mac에서 전환 키로 쓸 수 없을 것으로 보입니다. [AutoHotkey](https://www.autohotkey.com/) **v2**를 설치하고 아래 내용을 `nomachine-hangul.ahk`로 저장해 실행하세요. **NoMachine 창이 활성화된 동안만** 바꿉니다.

```ahk
#Requires AutoHotkey v2.0
#SingleInstance Force
#UseHook
SetKeyDelay(10, 10)

#HotIf WinActive("ahk_exe nxplayer.bin") || WinActive("ahk_exe nxplayer.exe")
$vk15:: {
    SendEvent("{RAlt down}{RAlt up}")
    KeyWait("vk15")
}
#HotIf
```

눌림을 즉시 한 쌍으로 보내므로 gksdud의 ‘길게 눌러 대소문자 전환’은 이 스크립트로 쓸 수 없습니다. 동작하지 않으면 AutoHotkey의 **Key history**로 실제 코드를, Window Spy로 NoMachine 창의 프로세스 이름을 확인하세요.

## 안 될 때 확인할 순서

1. `gksdud status`에서 `active`와 `accessibility`가 모두 `on`인지 봅니다. 빌드를 교체한 뒤라면 권한을 다시 허용합니다.
2. `gksdud get nomachine keys`로 호환 모드와 한영 키에 우측 키가 들어 있는지 봅니다.
3. NoMachine의 **Ctrl+Alt+0 → Input → Grab the keyboard input**을 켜고, Windows의 키 매핑 도구가 우측 Alt를 가로채지 않는지 봅니다.
4. NoMachine의 Ctrl/Command 교환 옵션을 켰다면 Mac에 도착하는 키가 달라집니다.

## 검증 범위

2026-12-25, macOS 27.2.1, NoMachine 9.11.7에서 확인했습니다.

- NoMachine의 `libnxdimi.dylib`는 우측 `⌘`·`⌥`·`⌃`도 왼쪽 키 코드(55·58·59)로 보내고 좌우는 플래그로만 구분합니다. 실제 접속에서 `nxnode.bin`이 이 코드로 보조키를 보내는 것을 확인했습니다.
- 같은 코드와 플래그를 넣는 시험 도구로 실제 앱의 입력 소스 변화를 확인했습니다. 옵션을 켜면 우측 `⌥`(반복 신호, 0.7초 누르기 포함)·`⌘`·`⌃`가 각각 6회 중 6회 전환했고, 끄면 모두 0회였습니다. 왼쪽 키는 전환하지 않았습니다.
- 이전 포크는 우측 `⌥`를 우측 키 코드(61)로 기다려 실제 NoMachine 입력에는 반응하지 않았습니다. 2026-12-25 오전까지의 시험은 이 잘못된 코드로 한 것입니다.

실제 Windows에서 누른 우측 Alt, 로그인·잠자기 복귀, Intel Mac은 확인하지 않았습니다.

## 참고

- [NoMachine: 서버 측 키 매핑을 거치지 않는 보조키 입력](https://forum.nomachine.com/archive/topic/remap-option-and-command-keys)
- [NoMachine: Ctrl/Command 교환 옵션](https://kb.nomachine.com/AR10W01331)
- [Microsoft: VK_HANGUL 0x15](https://learn.microsoft.com/en-us/windows/win32/inputdev/virtual-key-codes)
