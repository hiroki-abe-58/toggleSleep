# ToggleSleep

[English](README.md) | [日本語](README_ja.md) | **简体中文** | [한국어](README_ko.md)

在程序坞（Dock）上点击一下，即可在「合盖也不休眠」和「正常休眠」之间切换 MacBook。

ToggleSleep 无需输入密码即可切换 `sudo pmset -a disablesleep 1` / `0`，并通过 Dock 图标的颜色显示当前状态。

| 图标 | 状态 | 含义 |
| :---: | --- | --- |
| <img src="icon/icon-nosleep-on.png" width="48" alt="绿色"> | ON | 已禁用休眠，合上盖子也保持唤醒（`disablesleep 1`） |
| <img src="icon/icon-nosleep-off.png" width="48" alt="灰色"> | OFF | 正常休眠（`disablesleep 0`） |
| <img src="icon/icon-nosleep-pending.png" width="48" alt="黄色"> | 处理中 | 正在更改设置 |
| <img src="icon/icon-nosleep-error.png" width="48" alt="红色"> | 错误 | 无法读取或更改设置，原因会以提示框显示 |

## 为什么需要它

`caffeinate` 等工具可以阻止空闲休眠，但合上盖子后 Mac 仍会休眠。
`pmset disablesleep 1` 可以阻止这一点，但需要 `sudo`，每次都得输入密码。
ToggleSleep 会安装一条 sudoers 规则，只允许这两条命令，其他一概不允许（参见[安全性](#安全性)）。

## 系统要求

- macOS 12 Monterey 或更高版本（Apple Silicon 或 Intel）
- Xcode Command Line Tools：`xcode-select --install`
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
4. 确认该规则无需密码即可生效

然后打开 `/Applications/ToggleSleep.app`，在其 Dock 图标的右键菜单中选择 **选项 > 在程序坞中保留**。

## 使用方法

- **点击 Dock 图标**即可切换。启动应用时也会切换一次。
- **右键点击 Dock 图标**可查看当前状态的文字说明。
- 请保持应用运行。它每 10 秒刷新一次图标，因此在其他地方做出的更改（例如在终端运行 `pmset`）也会显示出来。应用未运行时图标始终为灰色，不代表实际状态。
- 退出应用**不会**改变设置。

### 登录时启动

在 **系统设置 > 通用 > 登录项** 中添加 ToggleSleep。如果希望登录时不改变状态、只显示状态：

```sh
defaults write io.github.hiroki-abe-58.ToggleSleep ToggleOnLaunch -bool false
```

## 卸载

```sh
./scripts/uninstall.sh
```

该脚本会先恢复 `disablesleep 0`（正常休眠），再删除 sudoers 规则、应用及其偏好设置。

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
- 应用本身没有任何特权。它只以固定参数调用 `/usr/bin/sudo -n`，不经过 shell，从不询问或保存密码，也不访问网络。

以上特性已在 macOS 15 / sudo 1.9.13 上验证，详见 [SECURITY.md](SECURITY.md)（英文）。

**剩余风险**

任何以你的用户身份运行的程序（包括恶意软件）都可以无需密码地禁用或启用休眠。除此之外它得不到任何东西：没有 root shell，也无法访问文件。影响仅限于可用性和硬件：

- 不休眠的 Mac 合盖放进包里可能会**过热**并耗尽电池。收起之前请确认图标是灰色的。
- 保持唤醒的 Mac 会一直连接网络。请设置为显示器关闭后立即要求输入密码（**系统设置 > 锁定屏幕**）。

如果在共享或受管理的 Mac 上无法接受这种权衡，请不要安装。

## 工作原理

| 操作 | 命令 |
| --- | --- |
| 读取状态 | `/usr/bin/pmset -g`（`SleepDisabled` 一行，无需 root） |
| 开启 | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 1` |
| 关闭 | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 0` |

源码：[`Sources/`](Sources)（Swift、AppKit，无第三方依赖）。
只构建不安装：运行 `./scripts/build.sh`，会生成 `build/ToggleSleep.app`。

## 许可证

[MIT](LICENSE)
