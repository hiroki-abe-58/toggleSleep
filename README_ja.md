# ToggleSleep

[English](README.md) | **日本語** | [简体中文](README_zh.md) | [한국어](README_ko.md)

MacBook を閉じてもスリープさせない設定と、通常どおりスリープさせる設定を、Dock のクリック1回で切り替えます。

`sudo pmset -a disablesleep 1` / `0` をパスワード入力なしで切り替え、現在の状態を Dock アイコンの色で表示します。

| アイコン | 状態 | 意味 |
| :---: | --- | --- |
| <img src="icon/icon-nosleep-on.png" width="48" alt="緑"> | ON | スリープ無効。蓋を閉じても起きたまま（`disablesleep 1`） |
| <img src="icon/icon-nosleep-off.png" width="48" alt="グレー"> | OFF | 通常のスリープ動作（`disablesleep 0`） |
| <img src="icon/icon-nosleep-pending.png" width="48" alt="黄"> | 処理中 | 設定を変更しています |
| <img src="icon/icon-nosleep-error.png" width="48" alt="赤"> | エラー | 設定を読み取れない、または変更できない。理由はアラートで表示 |

## なぜ必要か

`caffeinate` などはアイドルスリープを防げますが、蓋を閉じるとやはりスリープします。
`pmset disablesleep 1` ならそれも止められますが `sudo` が必要で、毎回パスワードを打つことになります。
ToggleSleep はこの2つのコマンドだけを許可する sudoers ルールを入れます。それ以外は一切許可しません（[セキュリティ](#セキュリティ)を参照）。

## 動作環境

- macOS 12 Monterey 以降（Apple Silicon / Intel）
- Xcode Command Line Tools: `xcode-select --install`
- 管理者アカウント（sudoers ルールのインストール時に1回だけ使用）

## インストール

```sh
git clone https://github.com/hiroki-abe-58/toggleSleep.git
cd toggleSleep
./scripts/install.sh
```

スクリプトが行うこと:

1. ソースから `ToggleSleep.app` をビルド（`scripts/build.sh`）
2. `/Applications` にコピー
3. `visudo` で検証したうえで、自分のユーザー専用の `/etc/sudoers.d/togglesleep` をインストール
4. パスワードなしでルールが効くことを確認

その後 `/Applications/ToggleSleep.app` を開き、Dock アイコンの右クリックメニューから **オプション > Dock に追加** を選びます。

## 使い方

- **Dock アイコンをクリック**するとトグルします。アプリの起動時もトグルします。
- **Dock アイコンを右クリック**すると現在の状態を文字で確認できます。
- アプリは起動したままにしてください。10秒ごとにアイコンを更新するので、ターミナルの `pmset` など外部での変更も反映されます。アプリを終了している間のアイコンは常にグレーで、状態を表しません。
- アプリを終了しても設定は**変わりません**。

### ログイン時に起動する

**システム設定 > 一般 > ログイン項目** に ToggleSleep を追加します。ログイン時に状態を変えず、表示だけにしたい場合:

```sh
defaults write io.github.hiroki-abe-58.ToggleSleep ToggleOnLaunch -bool false
```

## アンインストール

```sh
./scripts/uninstall.sh
```

`disablesleep 0`（通常のスリープ）に戻してから、sudoers ルール・アプリ・設定を削除します。

## セキュリティ

`sudo` をパスワードなしにするのは、定義上「穴を開ける」行為です。なので、その穴の大きさを正確に書いておきます。

**インストールされるもの**（`/etc/sudoers.d/togglesleep`、所有者 `root:wheel`、モード `0440`）:

```
<あなたのユーザー> ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
```

**許可されること・されないこと**

- 許可されるのは自分のユーザーだけ、この2つのコマンドラインそのものだけです。ルールに引数まで書いてあるため、sudo は引数の完全一致を要求します。`pmset -a sleep 0` や引数の追加、ほかのコマンドは従来どおりパスワードを求められます。
- `/usr/bin/pmset` は SIP で保護された読み取り専用のシステムボリュームにあり、SIP が有効な限り root でも置き換えられません。
- `NOPASSWD` のコマンドを実行しても sudo のタイムスタンプは作られません。これを足がかりに、ほかの `sudo` コマンドをパスワードなしで実行することはできません。
- アプリ自体は特権を持ちません。固定引数で `/usr/bin/sudo -n` を呼ぶだけで、シェルを経由せず、パスワードを尋ねも保存もせず、ネットワークにも接続しません。

上記は macOS 15 / sudo 1.9.13 で確認済みです。詳細は [SECURITY.md](SECURITY.md)（英語）を参照してください。

**残るリスク**

自分のユーザー権限で動くプログラム（マルウェアを含む）が、パスワードなしでスリープの無効化・有効化をできるようになります。得られるのはそれだけで、root シェルやファイルへのアクセスは得られません。影響は可用性とハードウェアに関するものです:

- スリープしない Mac を閉じたままバッグに入れると、**過熱**やバッテリー切れの原因になります。しまう前にアイコンがグレーであることを確認してください。
- 起きたままの Mac はネットワークにつながり続けます。ディスプレイがオフになったらすぐにパスワードを要求する設定にしてください（**システム設定 > ロック画面**）。

共有 Mac や管理対象の Mac でこのトレードオフを受け入れられない場合は、インストールしないでください。

## 仕組み

| 操作 | コマンド |
| --- | --- |
| 状態の読み取り | `/usr/bin/pmset -g`（`SleepDisabled` の行。root 不要） |
| ON にする | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 1` |
| OFF にする | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 0` |

ソース: [`Sources/`](Sources)（Swift、AppKit、依存ライブラリなし）。
インストールせずビルドだけするなら `./scripts/build.sh` で `build/ToggleSleep.app` ができます。

## ライセンス

[MIT](LICENSE)
