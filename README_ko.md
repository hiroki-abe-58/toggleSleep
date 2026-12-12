# ToggleSleep

[English](README.md) | [日本語](README_ja.md) | [简体中文](README_zh.md) | **한국어**

Dock을 한 번 클릭해서 MacBook을 "덮개를 닫아도 잠자기 안 함"과 "평소처럼 잠자기" 사이에서 전환합니다.

ToggleSleep은 비밀번호 입력 없이 `sudo pmset -a disablesleep 1` / `0`을 전환하고, 현재 상태를 Dock 아이콘 색으로 보여줍니다.

| 아이콘 | 상태 | 의미 |
| :---: | --- | --- |
| <img src="icon/icon-nosleep-on.png" width="48" alt="초록"> | ON | 잠자기 비활성화. 덮개를 닫아도 깨어 있음 (`disablesleep 1`) |
| <img src="icon/icon-nosleep-off.png" width="48" alt="회색"> | OFF | 일반 잠자기 동작 (`disablesleep 0`) |
| <img src="icon/icon-nosleep-pending.png" width="48" alt="노랑"> | 처리 중 | 설정을 변경하는 중 |
| <img src="icon/icon-nosleep-error.png" width="48" alt="빨강"> | 오류 | 설정을 읽거나 변경할 수 없음. 이유는 알림으로 표시 |

## 왜 필요한가

`caffeinate` 같은 도구는 유휴 잠자기를 막아 주지만, 덮개를 닫으면 Mac은 여전히 잠자기에 들어갑니다.
`pmset disablesleep 1`은 이것까지 막아 주지만 `sudo`가 필요해서 매번 비밀번호를 입력해야 합니다.
ToggleSleep은 이 두 명령만 허용하고 그 외에는 아무것도 허용하지 않는 sudoers 규칙을 설치합니다([보안](#보안) 참고).

## 요구 사항

- macOS 12 Monterey 이상 (Apple Silicon 또는 Intel)
- Xcode Command Line Tools: `xcode-select --install`
- 관리자 계정 (sudoers 규칙 설치 시 한 번만 사용)

## 설치

```sh
git clone https://github.com/hiroki-abe-58/toggleSleep.git
cd toggleSleep
./scripts/install.sh
```

스크립트가 하는 일:

1. 소스에서 `ToggleSleep.app`을 빌드 (`scripts/build.sh`)
2. `/Applications`에 복사
3. `visudo`로 검증한 뒤, 현재 사용자 전용 `/etc/sudoers.d/togglesleep`을 설치
4. 비밀번호 없이 규칙이 동작하는지 확인

그런 다음 `/Applications/ToggleSleep.app`을 열고, Dock 아이콘의 오른쪽 클릭 메뉴에서 **옵션 > Dock에 유지**를 선택하세요.

## 사용법

- **Dock 아이콘을 클릭**하면 전환됩니다. 앱을 실행할 때도 전환됩니다.
- **Dock 아이콘을 오른쪽 클릭**하면 현재 상태를 텍스트로 확인할 수 있습니다.
- 앱은 계속 실행해 두세요. 10초마다 아이콘을 갱신하므로 터미널의 `pmset` 등 외부에서 바꾼 내용도 반영됩니다. 앱이 실행 중이 아닐 때 아이콘은 항상 회색이며 상태를 나타내지 않습니다.
- 앱을 종료해도 설정은 **바뀌지 않습니다**.

### 로그인 시 실행

**시스템 설정 > 일반 > 로그인 항목**에 ToggleSleep을 추가하세요. 로그인할 때 상태를 바꾸지 않고 표시만 하려면:

```sh
defaults write io.github.hiroki-abe-58.ToggleSleep ToggleOnLaunch -bool false
```

## 제거

```sh
./scripts/uninstall.sh
```

먼저 `disablesleep 0`(일반 잠자기)으로 되돌린 다음, sudoers 규칙과 앱, 환경설정을 삭제합니다.

## 보안

`sudo`를 비밀번호 없이 쓰게 하는 것은 그 자체로 구멍을 내는 일입니다. 그래서 그 구멍의 크기를 정확히 적어 둡니다.

**설치되는 것** (`/etc/sudoers.d/togglesleep`, 소유자 `root:wheel`, 모드 `0440`):

```
<사용자 이름> ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
```

**허용되는 것과 허용되지 않는 것**

- 오직 현재 사용자만, 오직 이 두 명령줄 그대로만 허용됩니다. 규칙에 인수까지 적혀 있으므로 sudo는 인수가 정확히 일치할 것을 요구합니다. `pmset -a sleep 0`, 인수 추가, 다른 명령은 여전히 비밀번호를 요구합니다.
- `/usr/bin/pmset`은 SIP로 보호되는 읽기 전용 시스템 볼륨에 있어서, SIP가 켜져 있는 한 root라도 교체할 수 없습니다.
- `NOPASSWD` 명령을 실행해도 sudo 타임스탬프가 생성되지 않으므로, 이를 발판으로 이후 다른 `sudo` 명령을 비밀번호 없이 실행할 수 없습니다.
- 앱 자체에는 아무 권한이 없습니다. 고정된 인수로 `/usr/bin/sudo -n`을 호출할 뿐이며, 셸을 거치지 않고, 비밀번호를 묻거나 저장하지 않으며, 네트워크에 접속하지 않습니다.

위 내용은 macOS 15 / sudo 1.9.13에서 확인했습니다. 자세한 내용은 [SECURITY.md](SECURITY.md)(영어)를 참고하세요.

**남는 위험**

현재 사용자 권한으로 실행되는 모든 프로그램(악성 코드 포함)이 비밀번호 없이 잠자기를 끄거나 켤 수 있게 됩니다. 얻는 것은 그것뿐이며 root 셸이나 파일 접근 권한은 얻지 못합니다. 영향은 가용성과 하드웨어에 한정됩니다:

- 잠자기하지 않는 Mac을 덮개를 닫은 채 가방에 넣으면 **과열**되고 배터리가 소모될 수 있습니다. 넣기 전에 아이콘이 회색인지 확인하세요.
- 깨어 있는 Mac은 계속 네트워크에 연결되어 있습니다. 디스플레이가 꺼지면 즉시 비밀번호를 요구하도록 설정하세요 (**시스템 설정 > 잠금 화면**).

공유 Mac이나 관리 대상 Mac에서 이 절충을 받아들일 수 없다면 설치하지 마세요.

## 동작 방식

| 동작 | 명령 |
| --- | --- |
| 상태 읽기 | `/usr/bin/pmset -g` (`SleepDisabled` 줄, root 불필요) |
| 켜기 | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 1` |
| 끄기 | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 0` |

소스: [`Sources/`](Sources) (Swift, AppKit, 외부 의존성 없음).
설치하지 않고 빌드만 하려면 `./scripts/build.sh`를 실행하면 `build/ToggleSleep.app`이 만들어집니다.

## 라이선스

[MIT](LICENSE)
