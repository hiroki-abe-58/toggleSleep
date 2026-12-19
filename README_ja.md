# ToggleSleep

[![CI](https://github.com/hiroki-abe-58/toggleSleep/actions/workflows/ci.yml/badge.svg)](https://github.com/hiroki-abe-58/toggleSleep/actions/workflows/ci.yml)

[English](README.md) | **日本語** | [简体中文](README_zh.md) | [한국어](README_ko.md)

MacBook を閉じてもスリープさせない設定と、通常どおりスリープさせる設定を、Dock のクリック1回で切り替えます。

`sudo pmset -a disablesleep 1` / `0` をパスワード入力なしで切り替え、現在の状態を Dock アイコンの色で表示します。

| アイコン | 状態 | 意味 |
| :---: | --- | --- |
| <img src="icon/icon-nosleep-on.png" width="48" alt="緑"> | ON | スリープ無効。蓋を閉じても起きたまま（`disablesleep 1`） |
| <img src="icon/icon-nosleep-off.png" width="48" alt="グレー"> | OFF | 通常のスリープ動作（`disablesleep 0`） |
| <img src="icon/icon-nosleep-pending.png" width="48" alt="黄"> | 処理中 | 設定を変更しています |
| <img src="icon/icon-nosleep-error.png" width="48" alt="赤"> | エラー | 設定を読み取れない、または変更できない。理由はアラートで表示 |

タイマーの動作中は、アイコンのバッジに残り時間が「時間:分」で表示されます。

## なぜ必要か

`caffeinate` などはアイドルスリープを防げますが、蓋を閉じるとやはりスリープします。
`pmset disablesleep 1` ならそれも止められますが `sudo` が必要で、毎回パスワードを打つことになります。
ToggleSleep はこの2つのコマンドだけを許可する sudoers ルールを入れます。それ以外は一切許可しません（[セキュリティ](#セキュリティ)を参照）。

スリープしない Mac は、バッグの中で熱くなり続ける Mac でもあります。そこで ToggleSleep は、指定時間の経過・バッテリー残量の低下・本体の高温をきっかけに、自分で OFF に戻せます（[安全装置](#安全装置)を参照）。

## 動作環境

- macOS 12 Monterey 以降（Apple Silicon / Intel）
- ビルドに Swift 6: Xcode 16 以降、またはその Command Line Tools だけでも可（`xcode-select --install`）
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
4. `togglesleep` コマンドを `/usr/local/bin` にリンク
5. パスワードなしでルールが効くことを確認

その後 `/Applications/ToggleSleep.app` を開き、Dock アイコンの右クリックメニューから **オプション > Dock に追加** を選びます。

更新するときは、pull してからもう一度 `./scripts/install.sh` を実行します。

## 使い方

- **Dock アイコンをクリック**するとトグルします。アプリの起動時もトグルします。
- **Dock アイコンを右クリック**すると、現在の状態と[メニュー](#dock-メニュー)が出ます。
- アプリは起動したままにしてください。10秒ごとに設定を読み直すので、ターミナルの `pmset` や `togglesleep` コマンドなど外部での変更も反映されます。タイマーと安全装置が働くのもこのタイミングです。アプリを終了している間のアイコンは常にグレーで、設定を見張るものもありません。
- アプリを終了しても設定は**変わりません**。

### Dock メニュー

| 項目 | 動作 |
| --- | --- |
| **ON にする** / **OFF にする** | 状態を明示的に指定します。アイコンのクリックは「今の状態の反対」にします。 |
| **時間を指定して ON** | 30分〜8時間。時間が来たら自動で OFF に戻ります。 |
| **バッテリー残量低下で OFF** | しない、または 10% / 20%（初期値）/ 30% / 50%。 |
| **高温時に OFF** | 初期値は有効。 |
| **起動時にトグル** | アプリ起動時にトグルするか（初期値）、状態を表示するだけにするか。 |
| **ログイン時に起動** | macOS 13 以降。 |
| **ToggleSleep について** | バージョンを表示します。 |

アプリの表示は、システムの言語に合わせて英語・日本語・簡体字中国語・韓国語になります。

### 安全装置

スリープ防止が ON の間、次のいずれかで ToggleSleep が自動的に OFF に戻します。

- **時間を指定して ON** や `togglesleep on --for` で設定したタイマーが終了した
- バッテリー駆動中に残量が下限（初期値 20%）まで下がった
- macOS が本体の高温を報告した（thermal state が "serious" または "critical"）

OFF にしたことは通知で知らせます。Dock メニューにも、次に ON にするまで「いつ・なぜ」が表示され続けます。バッテリーや高温の条件が続いている間は、ON にしようとしても理由を示して拒否します。

知っておくべきこと:

- 安全装置が働くのは ToggleSleep.app の起動中だけです。確認は10秒ごとです。
- 動作中のタイマーは設定（preferences）に保存されるので、アプリを再起動しても引き継がれます。ただし **起動時にトグル** を外していない限り、起動はトグルになる点に注意してください。
- 長時間の重い処理では、本体が高温の安全装置にかかるほど熱くなることがあります。蓋を閉じていれば、処理の途中で Mac がスリープします。処理の継続を優先したい場合は **高温時に OFF** のチェックを外してください。

### コマンドライン

```sh
togglesleep status              # "on" / "on until 15:30" / "off"
togglesleep on                  # 「ON にする」と同じ
togglesleep on --for 1h30m      # タイマー付き: 45m, 2h, 1h30m, 90s
togglesleep off
togglesleep toggle
togglesleep run -- python train.py   # コマンドの実行中だけ ON、終わったら元の状態に戻す
```

- `run` は実行したコマンドの終了ステータスで終了します。Ctrl-C はコマンドに届き、コマンドが止まったあとで元の状態に戻します。
- `on` / `toggle` / `run` は、ToggleSleep.app が起動していなければバックグラウンドで起動します。タイマーと安全装置を実行するのがアプリだからです。アプリを起動できない場合、`on --for` は実行を拒否します。
- 安全装置はここでも有効です。すぐ OFF に戻される状況では、`on` は理由を表示して失敗します。

### ログイン時に起動する

Dock メニューの **ログイン時に起動** にチェックを入れます。起動時は既定でトグルするので、ログイン時に状態を表示するだけにしたい場合は **起動時にトグル** のチェックも外してください。

macOS 12 では、代わりに **システム環境設定 > ユーザとグループ > ログイン項目** に ToggleSleep を追加します。

## アンインストール

```sh
./scripts/uninstall.sh
```

`disablesleep 0`（通常のスリープ）に戻してから、sudoers ルール・`togglesleep` のリンク・アプリ・設定を削除します。**ログイン時に起動** を有効にしていた場合は、**システム設定 > 一般 > ログイン項目** からも ToggleSleep を削除してください。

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
- アプリと `togglesleep` コマンド自体は特権を持ちません。固定引数で `/usr/bin/sudo -n` を呼ぶだけで、シェルを経由せず、パスワードを尋ねも保存もせず、ネットワークにも接続しません。
- タイマー・安全装置・コマンドラインは、すべてこの同じ2つのコマンドだけで動きます。

上記は macOS 15 / sudo 1.9.13 で確認済みです。詳細は [SECURITY.md](SECURITY.md)（英語）を参照してください。

**残るリスク**

自分のユーザー権限で動くプログラム（マルウェアを含む）が、パスワードなしでスリープの無効化・有効化をできるようになります。得られるのはそれだけで、root シェルやファイルへのアクセスは得られません。影響は可用性とハードウェアに関するものです:

- スリープしない Mac を閉じたままバッグに入れると、**過熱**やバッテリー切れの原因になります。しまう前にアイコンがグレーであることを確認してください。安全装置はこのリスクを減らしますが、あくまで保険であって保証ではありません。アプリが起動している必要があり、自分のユーザー権限で動くプログラムなら設定を変えられます。
- 起きたままの Mac はネットワークにつながり続けます。ディスプレイがオフになったらすぐにパスワードを要求する設定にしてください（**システム設定 > ロック画面**）。

共有 Mac や管理対象の Mac でこのトレードオフを受け入れられない場合は、インストールしないでください。

## FAQ

**アイコンが赤い／アラートに "a password is required" と出る**
sudoers ルールが無いか、このバージョンと一致していません。もう一度 `./scripts/install.sh` を実行してください。最後にルールの動作確認まで行います。

**勝手に OFF になった**
Dock アイコンを右クリックすると、メニューに「いつ・なぜ」が表示されています。下限の設定も同じメニューにあります。

**通知が出なかった**
**システム設定 > 通知** で ToggleSleep の通知を許可してください。理由は Dock メニューにも表示されます。

**ディスプレイも点いたままになる？**
なりません。`disablesleep` が起こしたままにするのはシステムです。ディスプレイは通常の設定どおり、また蓋を閉じたときに消灯します。

**`togglesleep: command not found`**
もう一度 `./scripts/install.sh` を実行し（このコマンドは 1.1.0 で追加）、`/usr/local/bin` が `PATH` に入っているか確認してください。

**ビルド済みのアプリはダウンロードできる？**
できません。実行するものを自分で読めるように、ソースからビルドしてください。

## 仕組み

| 操作 | コマンド |
| --- | --- |
| 状態の読み取り | `/usr/bin/pmset -g`（`SleepDisabled` の行。root 不要） |
| ON にする | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 1` |
| OFF にする | `/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 0` |

設定と動作中のタイマーはアプリの preferences（`defaults read io.github.hiroki-abe-58.ToggleSleep`）にあり、アプリとコマンドはこれを通じて共有します。

ソース: [`Sources/`](Sources)（Swift、AppKit、依存ライブラリなし）。

```sh
./scripts/test.sh     # 単体テストを実行
./scripts/build.sh    # インストールせず build/ToggleSleep.app をビルド
```

構成とガイドラインは [CONTRIBUTING.md](CONTRIBUTING.md)（英語）、変更履歴は [CHANGELOG.md](CHANGELOG.md)（英語）を参照してください。

## ライセンス

[MIT](LICENSE)
