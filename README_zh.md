# ToggleSleep

[![CI](https://github.com/hiroki-abe-58/toggleSleep/actions/workflows/ci.yml/badge.svg)](https://github.com/hiroki-abe-58/toggleSleep/actions/workflows/ci.yml)

[English](README.md) | [日本語](README_ja.md) | **简体中文** | [한국어](README_ko.md)

在程序坞（Dock）上点击一下，即可在「合盖也不休眠」和「正常休眠」之间切换 MacBook。

ToggleSleep 无需输入密码即可切换 `sudo pmset -a disablesleep 1` / `0`，并通过 Dock 图标的颜色显示当前状态。

| 图标 | 状态 | 含义 |
| :---: | --- | --- |
| <img src="icon/icon-nosleep-on.png" width="48" alt="绿色"> | ON | 已禁用休眠，合上盖子也保持唤醒（`disablesleep 1`） |
| <img src="icon/icon-nosleep-off.png" width="48" alt="灰色"> | OFF | 正常休眠（`disablesleep 0`） |
| <img src="icon/icon-nosleep-pending.png" width="48" alt="黄色"> | 处理中 | 正在更改设置 |
| <img src="icon/icon-nosleep-error.png" width="48" alt="红色"> | 错误 | 无法读取或更改设置，原因会以提示框显示 |

定时器运行期间，图标上的角标会以「小时:分钟」显示剩余时间。

## 为什么需要它

`caffeinate` 等工具可以阻止空闲休眠，但合上盖子后 Mac 仍会休眠。
`pmset disablesleep 1` 可以阻止这一点，但需要 `sudo`，每次都得输入密码。
ToggleSleep 会安装一条 sudoers 规则，只允许这两条命令，其他一概不允许（参见[安全性](#安全性)）。

不休眠的 Mac，也是会在包里持续发热的 Mac。因此 ToggleSleep 可以自行恢复为 OFF：到达设定时间、电量不足或机身过热时（参见[安全保护](#安全保护)）。

## 系统要求

- macOS 12 Monterey 或更高版本（Apple Silicon 或 Intel）
- 构建需要 Swift 6：Xcode 16 或更高版本，或仅安装其 Command Line Tools（`xcode-select --install`）
- 管理员账户（仅在安装 sudoers 规则时使用一次）

## 安装

```sh
git clone https://github.com/hiroki-abe-58/toggleSleep.git
cd toggleSleep
./scripts/install.sh
```

该脚本会：

1. 从源码构建 `ToggleSleep.app`（`scripts/build.sh`）
2. 将其复制到 `/Applications`
3. 用 `visudo` 校验后，安装仅对当前用户生效的 `/etc/sudoers.d/togglesleep`
4. 将 `togglesleep` 命令链接到 `/usr/local/bin`
5. 确认该规则无需密码即可生效

然后打开 `/Applications/ToggleSleep.app`，在其 Dock 图标的右键菜单中选择 **选项 > 在程序坞中保留**。

更新时，先 pull，再运行一次 `./scripts/install.sh`。

## 使用方法

- **点击 Dock 图标**即可切换。启动应用时也会切换一次。
- **右键点击 Dock 图标**可查看当前状态和[菜单](#dock-菜单)。
- 请保持应用运行。它每 10 秒重新读取一次设置，因此在其他地方做出的更改（例如在终端运行 `pmset` 或 `togglesleep` 命令）也会显示出来。定时器和安全保护也在这个时机生效。应用未运行时图标始终为灰色，也没有任何东西在看管这项设置。
- 退出应用**不会**改变设置。

### Dock 菜单

| 菜单项 | 作用 |
| --- | --- |
| **开启** / **关闭** | 明确指定状态。点击图标则是切换为与当前相反的状态。 |
| **限时开启** | 30 分钟至 8 小时，到时自动关闭。 |
| **电量不足时关闭** | 永不，或 10% / 20%（默认）/ 30% / 50%。 |
| **过热时关闭** | 默认开启。 |
| **启动时切换** | 启动应用时是切换（默认），还是只显示状态。 |
| **登录时启动** | 需要 macOS 13 或更高版本。 |
| **关于 ToggleSleep** | 显示版本。 |

应用界面会跟随系统语言显示为英语、日语、简体中文或韩语。

### 安全保护

在防止休眠处于 ON 期间，出现以下任一情况时，ToggleSleep 会自动将其关闭：

- 通过 **限时开启** 或 `togglesleep on --for` 设置的定时器到时
- 使用电池供电且电量降到下限（默认 20%）
- macOS 报告机身过热（thermal state 为 "serious" 或 "critical"）

关闭时会发出通知；在你再次开启之前，Dock 菜单也会一直显示关闭的时间和原因。只要电量或过热的条件仍然成立，开启操作就会被拒绝并说明原因。

需要了解的几点：

- 安全保护只在 ToggleSleep.app 运行期间有效，每 10 秒检查一次。
- 运行中的定时器保存在偏好设置中，因此重新启动应用后仍然有效。但请注意，除非取消勾选 **启动时切换**，否则启动应用本身就会切换状态。
- 长时间的高负载任务可能让机身热到触发过热保护；如果盖子是合上的，Mac 会在任务进行中休眠。如果你更希望任务继续，请取消勾选 **过热时关闭**。

### 命令行

```sh
togglesleep status              # "on"、"on until 15:30" 或 "off"
togglesleep on                  # 等同于「开启」
togglesleep on --for 1h30m      # 带定时器：45m、2h、1h30m、90s
togglesleep off
togglesleep toggle
togglesleep run -- python train.py   # 命令运行期间保持 ON，结束后恢复原来的状态
```

- `run` 以所运行命令的退出状态退出。Ctrl-C 会传给该命令，待其停止后再恢复原来的状态。
- 如果 ToggleSleep.app 没有运行，`on`、`toggle` 和 `run` 会在后台启动它，因为定时器和安全保护是由应用执行的。无法启动应用时，`on --for` 会拒绝执行。
- 安全保护在这里同样有效：如果开启后会被立刻关闭，`on` 会失败并说明原因。

### 登录时启动

在 Dock 菜单中勾选 **登录时启动**。启动默认会切换状态，因此如果希望登录时只显示当前状态，请同时取消勾选 **启动时切换**。

在 macOS 12 上，请改为在 **系统偏好设置 > 用户与群组 > 登录项** 中添加 ToggleSleep。

## 卸载

```sh
./scripts/uninstall.sh
```

该脚本会先恢复 `disablesleep 0`（正常休眠），再删除 sudoers 规则、`togglesleep` 链接、应用及其偏好设置。如果曾启用 **登录时启动**，还请在 **系统设置 > 通用 > 登录项** 中移除 ToggleSleep。

## 安全性

让 `sudo` 免密码，本质上就是开了一个口子。下面准确说明这个口子有多大。

**安装的内容**（`/etc/sudoers.d/togglesleep`，所有者 `root:wheel`，权限 `0440`）：

```
<你的用户名> ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
```

**允许什么，不允许什么**

- 仅限你的用户，仅限这两条完整的命令行。由于规则中写明了参数，sudo 要求参数完全一致：`pmset -a sleep 0`、追加参数或任何其他命令仍然需要密码。
- `/usr/bin/pmset` 位于受 SIP 保护的只读系统卷上，只要 SIP 处于启用状态，即使是 root 也无法替换它。
- 执行 `NOPASSWD` 命令不会产生 sudo 时间戳，因此无法借此在之后免密码执行其他 `sudo` 命令。
- 应用和 `togglesleep` 命令本身没有任何特权。它们只以固定参数调用 `/usr/bin/sudo -n`，不经过 shell，从不询问或保存密码，也不访问网络。
- 定时器、安全保护和命令行全都只使用这同样的两条命令。

以上特性已在 macOS 15 / sudo 1.9.13 上验证，详见 [SECURITY.md](SECURITY.md)（英文）。

**剩余风险**

任何以你的用户身份运行的程序（包括恶意软件）都可以无需密码地禁用或启用休眠。除此之外它得不到任何东西：没有 root shell，也无法访问文件。影响仅限于可用性和硬件：

- 不休眠的 Mac 合盖放进包里可能会**过热**并耗尽电池。收起之前请确认图标是灰色的。安全保护可以降低这一风险，但它只是一道保险而非保证：它需要应用处于运行状态，而且任何以你的用户身份运行的程序都能更改这些设置。
- 保持唤醒的 Mac 会一直连接网络。请设置为显示器关闭后立即要求输入密码（**系统设置 > 锁定屏幕**）。

如果在共享或受管理的 Mac 上无法接受这种权衡，请不要安装。

## 常见问题

**图标是红色的，或提示框显示 "a password is required"**
sudoers 规则不存在，或与当前版本不一致。请重新运行 `./scripts/install.sh`，它会在最后测试该规则。

**它自己关闭了**
右键点击 Dock 图标，菜单中会显示关闭的时间和原因。下限也在同一个菜单中设置。

**没有出现通知**
请在 **系统设置 > 通知** 中允许 ToggleSleep 发送通知。无论如何，原因都会显示在 Dock 菜单中。

**显示器也会一直亮着吗？**
不会。`disablesleep` 保持唤醒的是系统；显示器仍会按原有设置熄灭，合上盖子时也会熄灭。

**`togglesleep: command not found`**
请重新运行 `./scripts/install.sh`（该命令是 1.1.0 新增的），并确认 `/usr/local/bin` 在你的 `PATH` 中。

**可以下载预构建的应用吗？**
不可以。请从源码构建，这样你可以读到自己运行的是什么。

## 工作原理

| 操作 | 命令 |
| --- | --- |
| 读取状态 | `/usr/bin/pmset -g`（`SleepDisabled` 一行，无需 root） |
| 开启 | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 1` |
| 关闭 | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 0` |

各项设置和运行中的定时器保存在应用的偏好设置中（`defaults read io.github.hiroki-abe-58.ToggleSleep`），应用和命令通过它共享这些信息。

源码：[`Sources/`](Sources)（Swift、AppKit，无第三方依赖）。

```sh
./scripts/test.sh     # 运行单元测试
./scripts/build.sh    # 只构建 build/ToggleSleep.app，不安装
```

项目结构和贡献指南见 [CONTRIBUTING.md](CONTRIBUTING.md)（英文），变更记录见 [CHANGELOG.md](CHANGELOG.md)（英文）。

## 许可证

[MIT](LICENSE)
