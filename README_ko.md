# ToggleSleep

[![CI](https://github.com/hiroki-abe-58/toggleSleep/actions/workflows/ci.yml/badge.svg)](https://github.com/hiroki-abe-58/toggleSleep/actions/workflows/ci.yml)

[English](README.md) | [日本語](README_ja.md) | [简体中文](README_zh.md) | **한국어**

Dock을 한 번 클릭해서 MacBook을 "덮개를 닫아도 잠자기 안 함"과 "평소처럼 잠자기" 사이에서 전환합니다.

ToggleSleep은 비밀번호 입력 없이 `sudo pmset -a disablesleep 1` / `0`을 전환하고, 현재 상태를 Dock 아이콘 색으로 보여줍니다.

| 아이콘 | 상태 | 의미 |
| :---: | --- | --- |
| <img src="icon/icon-nosleep-on.png" width="48" alt="초록"> | ON | 잠자기 비활성화. 덮개를 닫아도 깨어 있음 (`disablesleep 1`) |
| <img src="icon/icon-nosleep-off.png" width="48" alt="회색"> | OFF | 일반 잠자기 동작 (`disablesleep 0`) |
| <img src="icon/icon-nosleep-pending.png" width="48" alt="노랑"> | 처리 중 | 설정을 변경하는 중 |
| <img src="icon/icon-nosleep-error.png" width="48" alt="빨강"> | 오류 | 설정을 읽거나 변경할 수 없음. 이유는 알림으로 표시 |

타이머가 동작하는 동안에는 아이콘의 배지에 남은 시간이 "시간:분"으로 표시됩니다.

## 왜 필요한가

`caffeinate` 같은 도구는 유휴 잠자기를 막아 주지만, 덮개를 닫으면 Mac은 여전히 잠자기에 들어갑니다.
`pmset disablesleep 1`은 이것까지 막아 주지만 `sudo`가 필요해서 매번 비밀번호를 입력해야 합니다.
ToggleSleep은 이 두 명령만 허용하고 그 외에는 아무것도 허용하지 않는 sudoers 규칙을 설치합니다([보안](#보안) 참고).

잠들지 않는 Mac은 가방 안에서 계속 뜨거워지는 Mac이기도 합니다. 그래서 ToggleSleep은 정해 둔 시간이 지났을 때, 배터리가 부족할 때, 본체가 과열되었을 때 스스로 OFF로 되돌릴 수 있습니다([안전장치](#안전장치) 참고).

## 요구 사항

- macOS 12 Monterey 이상 (Apple Silicon 또는 Intel)
- 빌드에 Swift 6 필요: Xcode 16 이상, 또는 그 Command Line Tools만 있어도 됨 (`xcode-select --install`)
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
4. `togglesleep` 명령을 `/usr/local/bin`에 링크
5. 비밀번호 없이 규칙이 동작하는지 확인

그런 다음 `/Applications/ToggleSleep.app`을 열고, Dock 아이콘의 오른쪽 클릭 메뉴에서 **옵션 > Dock에 유지**를 선택하세요.

업데이트할 때는 pull한 뒤 `./scripts/install.sh`를 다시 실행하세요.

## 사용법

- **Dock 아이콘을 클릭**하면 전환됩니다. 앱을 실행할 때도 전환됩니다.
- **Dock 아이콘을 오른쪽 클릭**하면 현재 상태와 [메뉴](#dock-메뉴)가 나타납니다.
- 앱은 계속 실행해 두세요. 10초마다 설정을 다시 읽으므로 터미널의 `pmset`이나 `togglesleep` 명령 등 외부에서 바꾼 내용도 반영됩니다. 타이머와 안전장치가 동작하는 것도 이 시점입니다. 앱이 실행 중이 아닐 때 아이콘은 항상 회색이며, 설정을 지켜보는 것도 없습니다.
- 앱을 종료해도 설정은 **바뀌지 않습니다**.

### Dock 메뉴

| 항목 | 동작 |
| --- | --- |
| **켜기** / **끄기** | 상태를 명시적으로 지정합니다. 아이콘 클릭은 현재 상태의 반대로 바꿉니다. |
| **시간을 정해 켜기** | 30분~8시간. 시간이 되면 자동으로 꺼집니다. |
| **배터리 부족 시 끄기** | 안 함, 또는 10% / 20%(기본값) / 30% / 50%. |
| **과열 시 끄기** | 기본값은 켜짐. |
| **실행 시 전환** | 앱을 실행할 때 전환할지(기본값), 상태만 표시할지. |
| **로그인 시 실행** | macOS 13 이상. |
| **ToggleSleep에 관하여** | 버전을 표시합니다. |

앱은 시스템 언어에 따라 영어, 일본어, 중국어 간체, 한국어로 표시됩니다.

### 안전장치

잠자기 방지가 ON인 동안 다음 중 하나가 일어나면 ToggleSleep이 자동으로 끕니다.

- **시간을 정해 켜기** 또는 `togglesleep on --for`로 설정한 타이머가 끝났을 때
- 배터리로 동작 중이고 잔량이 하한(기본값 20%)까지 내려갔을 때
- macOS가 본체 과열을 보고했을 때 (thermal state가 "serious" 또는 "critical")

껐다는 사실은 알림으로 알려 주며, 다시 켤 때까지 Dock 메뉴에도 언제, 왜 껐는지가 계속 표시됩니다. 배터리나 과열 조건이 이어지는 동안에는 켜려고 해도 이유를 보여 주며 거부합니다.

알아 둘 점:

- 안전장치는 ToggleSleep.app이 실행 중일 때만 동작합니다. 10초마다 확인합니다.
- 동작 중인 타이머는 환경설정에 저장되므로 앱을 다시 실행해도 이어집니다. 다만 **실행 시 전환**을 해제하지 않았다면 앱 실행 자체가 전환이라는 점에 유의하세요.
- 오래 걸리는 무거운 작업은 과열 안전장치가 작동할 만큼 본체를 뜨겁게 만들 수 있습니다. 덮개가 닫혀 있으면 작업 도중에 Mac이 잠자기에 들어갑니다. 작업을 계속하는 쪽을 원한다면 **과열 시 끄기**를 해제하세요.

### 명령줄

```sh
togglesleep status              # "on", "on until 15:30" 또는 "off"
togglesleep on                  # "켜기"와 동일
togglesleep on --for 1h30m      # 타이머 지정: 45m, 2h, 1h30m, 90s
togglesleep off
togglesleep toggle
togglesleep run -- python train.py   # 명령이 실행되는 동안만 ON, 끝나면 이전 상태로 복원
```

- `run`은 실행한 명령의 종료 상태로 종료합니다. Ctrl-C는 명령에 전달되고, 명령이 멈춘 뒤 이전 상태로 복원합니다.
- `on`, `toggle`, `run`은 ToggleSleep.app이 실행 중이 아니면 백그라운드로 실행합니다. 타이머와 안전장치를 수행하는 것이 앱이기 때문입니다. 앱을 실행할 수 없으면 `on --for`는 실행을 거부합니다.
- 안전장치는 여기에도 적용됩니다. 켜자마자 다시 꺼질 상황이면 `on`은 이유를 표시하고 실패합니다.

### 로그인 시 실행

Dock 메뉴에서 **로그인 시 실행**을 체크하세요. 앱 실행은 기본적으로 전환하므로, 로그인할 때 현재 상태만 표시하려면 **실행 시 전환**도 해제하세요.

macOS 12에서는 대신 **시스템 환경설정 > 사용자 및 그룹 > 로그인 항목**에 ToggleSleep을 추가하세요.

## 제거

```sh
./scripts/uninstall.sh
```

먼저 `disablesleep 0`(일반 잠자기)으로 되돌린 다음, sudoers 규칙, `togglesleep` 링크, 앱, 환경설정을 삭제합니다. **로그인 시 실행**을 켜 두었다면 **시스템 설정 > 일반 > 로그인 항목**에서도 ToggleSleep을 제거하세요.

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
- 앱과 `togglesleep` 명령 자체에는 아무 권한이 없습니다. 고정된 인수로 `/usr/bin/sudo -n`을 호출할 뿐이며, 셸을 거치지 않고, 비밀번호를 묻거나 저장하지 않으며, 네트워크에 접속하지 않습니다.
- 타이머, 안전장치, 명령줄은 모두 이 동일한 두 명령만으로 동작합니다.

위 내용은 macOS 15 / sudo 1.9.13에서 확인했습니다. 자세한 내용은 [SECURITY.md](SECURITY.md)(영어)를 참고하세요.

**남는 위험**

현재 사용자 권한으로 실행되는 모든 프로그램(악성 코드 포함)이 비밀번호 없이 잠자기를 끄거나 켤 수 있게 됩니다. 얻는 것은 그것뿐이며 root 셸이나 파일 접근 권한은 얻지 못합니다. 영향은 가용성과 하드웨어에 한정됩니다:

- 잠자기하지 않는 Mac을 덮개를 닫은 채 가방에 넣으면 **과열**되고 배터리가 소모될 수 있습니다. 넣기 전에 아이콘이 회색인지 확인하세요. 안전장치는 이 위험을 줄여 주지만 보험일 뿐 보장은 아닙니다. 앱이 실행 중이어야 하고, 현재 사용자 권한으로 실행되는 프로그램이라면 설정을 바꿀 수 있습니다.
- 깨어 있는 Mac은 계속 네트워크에 연결되어 있습니다. 디스플레이가 꺼지면 즉시 비밀번호를 요구하도록 설정하세요 (**시스템 설정 > 잠금 화면**).

공유 Mac이나 관리 대상 Mac에서 이 절충을 받아들일 수 없다면 설치하지 마세요.

## FAQ

**아이콘이 빨간색이거나, 알림에 "a password is required"라고 표시됩니다**
sudoers 규칙이 없거나 현재 버전과 일치하지 않습니다. `./scripts/install.sh`를 다시 실행하세요. 마지막에 규칙이 동작하는지 테스트합니다.

**저절로 꺼졌습니다**
Dock 아이콘을 오른쪽 클릭하면 메뉴에 언제, 왜 꺼졌는지 표시됩니다. 하한 설정도 같은 메뉴에 있습니다.

**알림이 나타나지 않았습니다**
**시스템 설정 > 알림**에서 ToggleSleep의 알림을 허용하세요. 이유는 어느 쪽이든 Dock 메뉴에 표시됩니다.

**디스플레이도 계속 켜져 있나요?**
아니요. `disablesleep`이 깨어 있게 하는 것은 시스템입니다. 디스플레이는 원래 설정대로, 그리고 덮개를 닫으면 꺼집니다.

**`togglesleep: command not found`**
`./scripts/install.sh`를 다시 실행하고(이 명령은 1.1.0에서 추가됨), `/usr/local/bin`이 `PATH`에 있는지 확인하세요.

**빌드된 앱을 내려받을 수 있나요?**
아니요. 무엇을 실행하는지 직접 읽을 수 있도록 소스에서 빌드하세요.

## 동작 방식

| 동작 | 명령 |
| --- | --- |
| 상태 읽기 | `/usr/bin/pmset -g` (`SleepDisabled` 줄, root 불필요) |
| 켜기 | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 1` |
| 끄기 | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 0` |

설정과 동작 중인 타이머는 앱의 환경설정(`defaults read io.github.hiroki-abe-58.ToggleSleep`)에 있으며, 앱과 명령은 이를 통해 공유합니다.

소스: [`Sources/`](Sources) (Swift, AppKit, 외부 의존성 없음).

```sh
./scripts/test.sh     # 단위 테스트 실행
./scripts/build.sh    # 설치하지 않고 build/ToggleSleep.app 빌드
```

구조와 가이드라인은 [CONTRIBUTING.md](CONTRIBUTING.md)(영어), 변경 내역은 [CHANGELOG.md](CHANGELOG.md)(영어)를 참고하세요.

## 라이선스

[MIT](LICENSE)
