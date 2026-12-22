[English](README.md) | [中文](README.zh-CN.md) | 日本語 | [한국어](README.ko.md)

# Termux Linux ガイド — Root なしで Android に Linux を入れる

[![Galaxy A15 で実機検証済み](https://img.shields.io/badge/tested%20on-Galaxy%20A15%20(SM--A155N)-3DDC84?logo=android&logoColor=white)](#テスト環境)
[![Root 不要](https://img.shields.io/badge/root-not%20required-brightgreen)](#テスト環境)
[![Ubuntu 24.04 LTS](https://img.shields.io/badge/Ubuntu-24.04%20LTS-E95420?logo=ubuntu&logoColor=white)](#ステップ-3--ubuntu-2404-をインストールして起動する)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

**Termux + proot-distro** を使って Android スマホに本物の Linux ユーザーランドを入れるための、初心者にもやさしい**コピペで動く**完全ガイドです。Root 化もカスタム ROM も PC も不要。

このガイドのコマンドはすべて、**Android 17（One UI 9）** を搭載した **Samsung Galaxy A15** で実際に動かして確認しました。メインの流れは **Ubuntu 24.04 LTS（ARM64）** を入れ、さらに Debian、Arch Linux ARM、Kali NetHunter（Rootless）も紹介します。

> 検証時期：2026 年 12 月 · Termux 0.118.x · proot-distro 5.x · Ubuntu 24.04 LTS（arm64）

---

## 目次

- [テスト環境](#テスト環境)
- [仕組み](#仕組み)
- [ステップ 1 — Termux を正しくインストールする](#ステップ-1--termux-を正しくインストールする)
- [ステップ 2 — Termux を更新して proot-distro をインストール](#ステップ-2--termux-を更新して-proot-distro-をインストール)
- [ステップ 3 — Ubuntu 24.04 をインストールして起動する](#ステップ-3--ubuntu-2404-をインストールして起動する)
- [ステップ 4 — オプション：デスクトップ環境（Termux:X11 + XFCE4）](#ステップ-4--オプションデスクトップ環境termuxx11--xfce4)
- [ステップ 5 — その他の人気ディストリビューション](#ステップ-5--その他の人気ディストリビューション)
- [ステップ 6 — よくあるトラブルと対処（Android 12–17）](#ステップ-6--よくあるトラブルと対処android-1217)
- [ヘルパースクリプト](#ヘルパースクリプト)
- [ライセンス](#ライセンス)

---

## テスト環境

| 項目 | 内容 |
|---|---|
| 端末 | Samsung Galaxy A15（SM-A155N） |
| SoC | MediaTek Helio G99（2× Cortex-A76 + 6× Cortex-A55） |
| RAM | 6 GB |
| ストレージ | 128 GB |
| Android | Android 17 · One UI 9 |
| Root | **Root なし** — 純正ファームウェアのまま、Bootloader も未改造 |
| Termux | 0.118.x（F-Droid / GitHub Releases 版。**Play ストア版ではない**） |
| コンテナ | proot-distro 5.x · Ubuntu 24.04 LTS（Noble Numbat）、arm64 |
| Ubuntu 内 | glibc 2.39、カーネル文字列 `6.17.0-PRoot-Distro`、`neofetch` 動作確認 |

> [!IMPORTANT]
> **2026 年末の注意：** proot-distro **5.x**（2026 年 5 月に公開された Python 書き直し版）は、自作 rootfs の配布をやめて **Docker/OCI イメージ** から直接取得する方式になりました。そのためこのガイドでは `ubuntu` ではなく **`ubuntu:24.04`** と固定します。タグなしの `ubuntu` は `latest`、つまり 2026 年 12 月時点では非 LTS の開発版（27.04）を引いてしまい、proot-distro のメンテナは新しいリリースが proot と非互換を起こす可能性を警告しています。

---

## 仕組み

```
Android（Root なし）
└── Termux アプリ  ← Android 上の端末＋Linux ユーザーランド（pkg、bash、proot…）
    └── proot-distro  ← Linux イメージをダウンロードし、proot で中に入る
        └── Ubuntu 24.04（arm64）  ← 本物の apt、glibc、bash、コンパイラ、XFCE…
              └── Termux:X11  ← オプション。Linux デスクトップをアプリで表示する X サーバー
```

- **proot** は `ptrace` を使って、ユーザー空間だけで `chroot` と `root`（uid 0）を偽装します。Android の `/system` には一切触れないので、端末が壊れることはありません。
- **proot-distro** はコンテナの管理（install / login / list / backup / remove）と、長い `proot` コマンドの組み立てを担当します。短縮エイリアスは `pd` です。
- 実マシンではなく proot なので、**systemd はありません**。カーネルモジュールも読み込めず、本物の root でもありません。Root なしの方法では共通です。
- データはすべて Termux の中です。Termux をアンインストールすればきれいに消えます。

---

## ステップ 1 — Termux を正しくインストールする

> [!WARNING]
> **Google Play の Termux は入れないでください。** Play ストア版は廃止予定の実験的フォークで、コードが古いまま（およそ v0.108 相当）です。長年にわたるバグ・セキュリティ修正が入っておらず、権限も機能も削られており、さらに Play が F-Droid 版を「更新」しようとして失敗することもあります。Termux チームは **F-Droid** と **GitHub Releases** のみを推奨しています。

**どちらか 1 つの配布元**を選び、Termux 系のアプリはすべて同じ配布元に揃えてください（配布元ごとに署名キーが違うため、混在できません）:

- **F-Droid**（大多数の人におすすめ）：<https://f-droid.org/en/packages/com.termux/> — APK を直接ダウンロードするか、F-Droid アプリに `https://f-droid.org/repo` を追加して `Termux` をインストール。
- **GitHub Releases**（更新が早く、arm64-v8a APK は小さめ）：<https://github.com/termux/termux-app/releases> — `termux-app_v0.118.x+apt-android-7-github-debug_arm64-v8a.apk` を選びます。（Termux チームの説明どおり、GitHub 版 APK はコミュニティで共有されたテストキーで署名されています。F-Droid 版は F-Droid がビルド・署名します。）

古い Play ストア版の Termux が入っている場合は、Termux **と**プラグインアプリをすべてアンインストールしてから、F-Droid か GitHub から入れ直してください。

**デスクトップ用の追加アプリ（ステップ 4 で使います）：** **Termux:X11** アプリを nightly リリースから入手します。
<https://github.com/termux/termux-x11/releases/tag/nightly> → `termux-x11-default-release.apk` をダウンロードしてインストール。F-Droid / GitHub 版 Termux には `default-release` を選びます。

スマホで便利な小技：

- 画面左端からスワイプ（またはメニュー **⋮ → Toggle extra keys**、ハードウェアキーの **音量下 + Q**）で追加キー行（`ESC`、`CTRL`、`ALT`、矢印）を表示できます。`Ctrl+C` や `nano` の操作に必要です。
- USB／Bluetooth キーボードがあると格段に楽になりますが、なくても大丈夫です。
- 同じ配布元のオプションアドオン：`Termux:API`（Android 機能を呼び出す）、`Termux:Widget`。

Termux を開くと、初回起動時に bootstrap の展開が走ります（1 分ほど）。`~ $` のプロンプトが出れば完了です。

---

## ステップ 2 — Termux を更新して proot-distro をインストール

Termux に以下をコピペして実行します：

```bash
pkg update -y && pkg upgrade -y && pkg install -y proot-distro
```

- `pkg upgrade` が設定ファイルの置き換えを聞いてきたら（`Y/I/N/O/D/Z [default=N]` など）、各項目で **Enter** を押して既定値のままで進めます。
- 入れるのは `proot-distro` だけで十分です。依存パッケージ（`proot`、`python`、`python-pip` など）は自動で入ります。
- ダウンロードが遅いときは `termux-change-repo` で近いミラーに切り替えてから、もう一度実行してください。

確認：

```bash
proot-distro --version
```

**5.x** 系のバージョンが表示されれば OK です。

---

## ステップ 3 — Ubuntu 24.04 をインストールして起動する

### 3.1 インストールしてログイン

```bash
proot-distro install ubuntu:24.04
proot-distro login ubuntu
```

- `ubuntu:24.04` は Docker Hub の公式イメージを、このガイドで検証した LTS に固定したものです。コンテナ名は **`ubuntu`**（イメージ名からタグを除いた名前）になります。
- ダウンロードするのは基本イメージのレイヤーだけ（数十 MB 程度、4 GB の ISO ではありません）。Wi-Fi なら数分で終わります。
- 初回ログイン後のプロンプトはコンテナ**内部**の **`root@localhost:~#`** です。これは proot の偽 root で、`apt` は自由に使えますが、Android 本体には何の権限もありません。
- Termux に戻るには `exit`（または `Ctrl+D`）。次回以降は `proot-distro login ubuntu` で入れます。

### 3.2 Ubuntu 内での初期設定

```bash
apt update && apt upgrade -y
apt install -y neofetch sudo nano curl git
neofetch
```

> `neofetch` の最終更新は 2021 年（上流はアーカイブ済み）ですが、Ubuntu 24.04 ではそのまま動きます。将来の Ubuntu で消えた場合は `fastfetch` を使ってください：`apt install -y fastfetch && fastfetch`。

**`debconf: unable to initialize frontend: Dialog` という表示について：** これはエラーではなく正常です。最小構成の Docker イメージには `dialog` がないため、`tzdata` がテキストベースの `Readline` 画面にフォールバックしています。気になるなら後で `apt install -y dialog` で消せます。

### 3.3 `tzdata` のタイムゾーン設定（実際の画面）

最初の `apt upgrade`（または `tzdata` の設定）で、Ubuntu は 3 回に分けてタイムゾーンを尋ねてきます。Galaxy A15 で撮った実際のスクリーンショットです：

<p align="center">
  <img src="assets/tzdata-region.jpg" width="30%" alt="tzdata：Geographic area のプロンプト。1 Africa … 5 Asia … 12 Legacy の一覧">
  <img src="assets/tzdata-city-list.jpg" width="30%" alt="tzdata：アジアの都市一覧 1–57 と [More] のページ送りプロンプト">
  <img src="assets/tzdata-seoul.jpg" width="30%" alt="tzdata：都市一覧の最終ページ、[More] プロンプト、最後の Time zone プロンプト">
</p>

1. **`Geographic area:`** — `5` と入力して Enter（Asia＝アジア）。（ヨーロッパは `8`、アメリカは `2`、アフリカは `1`、オーストラリアは `7`。）
2. **`[More]`** — 都市一覧は**ページ送り表示**されているだけです。`[More]` が出るたびに **Enter** を押して最後まで送ります。`[More]` で数字を入力してもページが進むだけで、選択にはなりません（3 枚目のスクリーンショットで `[More]` に打った `68` は無視されています）。`q` を押すと残りのページ送りを飛ばせます。
3. **`Time zone:`** — ここで改めて自分の都市の番号を入力して Enter。

アジア（エリア `5`）の主な都市番号：

| 都市 | 番号 | 都市 | 番号 |
|---|---|---|---|
| ソウル | `68` | 上海 | `69` |
| 東京 | `78` | 台北 | `72` |
| シンガポール | `70` | 香港 | `31` |
| バンコク | `12` | ジャカルタ | `35` |
| マニラ | `52` | クアラルンプール | `46` |
| コルカタ | `44` | ダッカ | `22` |
| ドバイ | `24` | カラチ | `40` |

反映を確認：

```bash
date
cat /etc/timezone
```

対話なしで済ませたい場合は次のとおり：

```bash
ln -sf /usr/share/zoneinfo/Asia/Tokyo /etc/localtime
echo "Asia/Tokyo" > /etc/timezone
# 事後にもう一度反映したい場合：
dpkg-reconfigure -f noninteractive tzdata
```

`Asia/Tokyo` は自分の地域に合わせて変更してください（例：`Asia/Seoul`、`Asia/Shanghai`、`Asia/Singapore`、`Europe/Berlin`、`America/New_York`）。

### 3.4 Galaxy A15 での結果

Ubuntu 24.04（ARM64）内で `neofetch` を実行したところです。Ubuntu のロゴと root プロンプトが表示されており、Root なしのスマホで完全な Ubuntu ユーザーランドが動いていることが分かります：

<p align="center">
  <img src="assets/ubuntu-neofetch.jpg" width="42%" alt="Galaxy A15 の Termux 内で動く Ubuntu 24.04 ARM64 の neofetch">
</p>

コンテナ内でよく使うコマンド：

```bash
lsb_release -a          # Ubuntu 24.04 LTS
uname -m                # aarch64
exit                    # Termux に戻る
```

---

## ステップ 4 — オプション：デスクトップ環境（Termux:X11 + XFCE4）

スマホの画面に本物の Linux デスクトップを表示できます。Galaxy A15 のような 6 GB RAM 端末では **XFCE4 がおすすめ**です。GNOME や KDE Plasma よりずっと軽く、数秒で起動し、GPU アクセラレーションなし（ソフトウェアレンダリング）でも動きます。

**Galaxy A15 では、XFCE4 で端末・エディタ・ファイルマネージャー・軽いアプリは快適に動きます。デスクトップ用ブラウザの速さは期待しないでください（この節の最後のヒントを参照）。**

### 4.1 Termux に X サーバーを入れる

まず Ubuntu を抜けます（`exit`）。新しく Termux を開いても構いません。

```bash
pkg install -y x11-repo
pkg update -y
pkg install -y termux-x11-nightly
```

ステップ 1 で入れた **Termux:X11** アプリがあることを確認してください。

### 4.2 Ubuntu に XFCE4 を入れる

```bash
proot-distro login ubuntu
apt install -y xfce4 xfce4-terminal dbus-x11
exit
```

300〜500 MB ほどのパッケージがダウンロードされます。設定ファイルの質問には **Enter** で答えましょう。

### 4.3 デスクトップを起動

**Termux**（Ubuntu の中ではない）で：

```bash
export XDG_RUNTIME_DIR=${TMPDIR}
termux-x11 :0 -ac &
sleep 2
```

1. **Termux:X11** アプリを開きます（通知をタップするか、アプリアイコンから）。
2. Termux に戻り、`/tmp` を共有して Ubuntu 側でデスクトップを起動します：

```bash
proot-distro login ubuntu --shared-tmp -- env DISPLAY=:0 startxfce4
```

- `--shared-tmp` は Termux の一時ディレクトリを Ubuntu の `/tmp` にバインドするので、X サーバーのソケットや一時ファイルを共有できます。
- Termux:X11 に追加キー行が見当たらない場合は、アプリ側のコントロールで Ctrl や Esc を送れます。
- 終了するには Termux:X11 を閉じ、Termux で `Ctrl+C`（または XFCE 内で `exit`）。

**起動スクリプト（任意）。** 一連の流れを 1 コマンドにまとめられます：

```bash
cat > ~/start-xfce.sh <<'EOF'
#!/data/data/com.termux/files/usr/bin/bash
export XDG_RUNTIME_DIR=${TMPDIR}
termux-x11 :0 -ac >/dev/null 2>&1 &
sleep 2
am start -n com.termux.x11/com.termux.x11.MainActivity >/dev/null 2>&1
exec proot-distro login ubuntu --shared-tmp -- env DISPLAY=:0 startxfce4
EOF
chmod +x ~/start-xfce.sh
~/start-xfce.sh
```

### デスクトップのヒント

- **音声（任意）：** Termux 側で `pkg install -y pulseaudio`、Ubuntu 側で `apt install -y pulseaudio`。起動前に Termux で `pulseaudio --start` を実行し、Ubuntu 側で `export PULSE_SERVER=127.0.0.1`。音が必要なければ省略して構いません。
- **ブラウザ：** Ubuntu の `firefox`／`chromium` パッケージは Snap のラッパーで、Snap は proot では動きません（systemd がないため）。Ubuntu 内で Mozilla 公式の APT リポジトリから `firefox-esr` を入れるか、Android 側のブラウザを使いましょう。軽くて動くもの：`xfce4-terminal`、`mousepad`、`thunar`、`geany`。
- **性能：** コンテナは 1 つだけ動かし、使わないアプリは閉じ、6 GB RAM では GNOME／KDE は避けましょう。

---

## ステップ 5 — その他の人気ディストリビューション

proot-distro 5.x ならどれも同じ手順です。Docker Hub からイメージを落としてコンテナを作るので、複数を並べて持つこともできます。

### 5.1 Debian 13「Trixie」（arm64）

```bash
proot-distro install debian:13
proot-distro login debian
```

中に入ってから：

```bash
apt update && apt upgrade -y
apt install -y neofetch sudo nano curl git
```

- `debian:13` は現行の安定版（Debian 13「Trixie」）。「Bookworm」なら `debian:12`、より小さい基本イメージなら `debian:13-slim` です。
- Debian イメージは最小構成なので、man ページやドキュメントが欲しければコンテナ内で `unminimize` を実行します。

### 5.2 Arch Linux ARM

Docker Hub の公式 `archlinux` イメージは **x86_64 専用**で、スマホでは QEMU エミュレーションになり実用的な速度が出ません。代わりにコミュニティの **ARM64** イメージを入れます：

```bash
proot-distro search archlinuxarm            # Docker Hub で ARM64 イメージを探す
proot-distro install menci/archlinuxarm     # 更新が続く multi-arch（arm64 + amd64）のコミュニティイメージ
proot-distro login archlinuxarm
```

中に入ってから：

```bash
pacman -Syu --noconfirm
pacman -S --noconfirm nano curl git
```

- コミュニティイメージは非公式です。提供者の管理を信頼することになるので、入れる前に Docker Hub のページを確認しましょう。
- `proot-distro install danhunsaker/archlinuxarm` もコミュニティの ARM イメージです（proot-distro 公式ドキュメントの例で使われているもの）。
- Arch は更新後に proot 特有の不具合が出ることがあります。pacman が root 実行について文句を言っても、コンテナ内では仕様上 root なので気にしなくて大丈夫です。

### 5.3 Kali NetHunter（Rootless）

Kali は Root 化していない Android 端末向けに専用のインストーラーを配布しています。Termux 上の **proot** 環境（`kali-arm64`）で、proot-distro は使いません。公式ドキュメントに従ってください：<https://www.kali.org/docs/nethunter/nethunter-rootless/>

```bash
termux-setup-storage                                  # 端末ストレージへのアクセスを許可
pkg install -y wget
wget -O install-nethunter-termux https://offs.ec/2MceZWr
chmod +x install-nethunter-termux
./install-nethunter-termux
```

- インストーラーはイメージの種類（`full`、`minimal`、`nano`）を尋ねます。**full** は数 GB（8 GB 以上）必要なので、128 GB の端末なら `minimal` か `nano` が無難です。
- スクリプトがチェックサム取得（「Getting SHA」）で止まったり、イメージのダウンロード直後に終了したりする場合は、Kali の配布サーバーの構成が変わっています。Kali のドキュメントで最新のインストーラーを確認してください。（2026.1／2026.2 のイメージ構成変更で起きた不具合です。）
- 日常の使い方：

```bash
nethunter                # または：nh           → Kali のコマンドライン
nethunter kex passwd     # 初回だけ KeX（デスクトップ）のパスワードを設定
nethunter kex &          # Kali デスクトップを起動 → NetHunter KeX アプリを開く
nethunter kex stop       # デスクトップを停止
```

**proot 起動スクリプトのカスタマイズ。** インストーラーは起動スクリプト `$PREFIX/bin/nethunter`（最後に大きな `proot …` コマンドがある bash スクリプト）を作ります。`nano $PREFIX/bin/nethunter` で開くと、バインドマウントを確認・変更できます：

<p align="center">
  <img src="assets/nethunter-proot-script.jpg" width="46%" alt="nano で nethunter 起動スクリプトを編集している画面。-r kali-arm64 と /dev、/proc、$TMPDIR:/tmp、/sdcard、/dev/shm のバインドマウントが見える">
</p>

```bash
cmdline="proot \
        --link2symlink \
        -0 \
        -r kali-arm64 \
        -b /dev \
        -b /proc \
        -b $TMPDIR:/tmp \
        -b /sdcard \
        -b kali-arm64$home:/dev/shm \
        -w $home \
        /usr/bin/env -i \
        HOME=$home \
        PATH=/usr/local/sbin:/usr/local/bin:... \
        TERM=$TERM \
        LANG=C.UTF-8 \
        $start"
```

主なオプション：

| オプション | 役割 |
|---|---|
| `--link2symlink` | Android のストレージ上でハードリンクを模擬（多くのパッケージが必要とする）。 |
| `-0` | Kali 内で uid 0（偽の root）として振る舞う。 |
| `-r kali-arm64` | `kali-arm64` ディレクトリをルートファイルシステムにする。 |
| `-b /dev`、`-b /proc` | Android の `/dev` と `/proc` をコンテナ内に見せる。 |
| `-b $TMPDIR:/tmp` | Termux の書き込み可能な一時ディレクトリを Kali の `/tmp` にバインド。スクリーンショットで追加されている行で、本物の `/tmp` を必要とするツールに便利。 |
| `-b /sdcard` | 端末ストレージ（`/sdcard`、`termux-setup-storage` 実行後）を Kali 内で使えるようにする。 |
| `-b kali-arm64$home:/dev/shm` | Kali のホームディレクトリを `/dev/shm` に割り当て、共有メモリを必要とするツール（データベースや一部フレームワーク）に書き込み先を用意する。 |

- `nano` で編集したら `Ctrl+O` → Enter で保存、`Ctrl+X` で終了。その後 `nethunter`（または `nh`）を実行します。
- **Kali の rootfs をバックアップ**（先に NetHunter のセッションをすべて停止）：

```bash
tar -cJf kali-arm64.tar.xz kali-arm64 && mv kali-arm64.tar.xz storage/downloads
```

> [!CAUTION]
> Kali NetHunter は**許可されたセキュリティテストと学習のみ**に使ってください。自分が所有している、または明確な書面の許可を得たネットワークと端末だけをテストしましょう。

---

## ステップ 6 — よくあるトラブルと対処（Android 12–17）

### 6.1 `[Process completed (signal 9)]` — ファントムプロセスキラー

Android 12 以降は、アプリが起動できる子プロセス数を静かに制限しています（**端末全体で 32 個**）。重めの処理（`apt upgrade`、`proot-distro install`、XFCE セッションなど）をすると Android が Termux の子プロセスを `SIGKILL` で殺し、Termux に `[Process completed (signal 9) - press Enter]` と表示されます。

**Android 14–17（One UI 9 を含む）：**

1. 開発者向けオプションを有効にする：**設定 → 端末情報 → ソフトウェア情報 → 「ビルド番号」を 7 回タップ**。
2. **設定 → 開発者向けオプション → 「子プロセスの制限を無効にする」**（Disable child process restrictions）をオン。
3. 再起動。

**この切り替えが効かない場合（一部の Android 17 端末で報告あり）や Android 12／12L／13（切り替えがない）：** PC の ADB、または**ワイヤレスデバッグ**経由で端末上の ADB アプリ（LADB、Shizuku 系ツールなど）を使います：

```bash
adb shell settings put global settings_enable_monitor_phantom_procs false
adb shell settings get global settings_enable_monitor_phantom_procs   # → 0
```

- Android 14 以降では開発者向けオプションをオフに戻すと制限が再び有効になります。システム更新でリセットされることもあります。
- これは**端末内のすべてのアプリ**で制限を外すので、バッテリーの消費はやや増えます。そのトレードオフは理解しておきましょう。
- Termux 自体にも一部ビルドで通知から Termux だけのファントムプロセス対策を行う操作がありますが、上記の切り替え／ADB が確実です。

### 6.2 バッテリー最適化とバックグラウンド終了

- **設定 → アプリ → Termux → バッテリー → 制限なし。**
- Samsung には **バッテリー → バックグラウンド使用の制限** もあります。Termux が「スリープ状態のアプリ」「深くスリープ状態のアプリ」に**入っていない**ことを確認してください。
- 長いインストールや XFCE の前に、Termux で `termux-wake-lock` を実行して CPU を起こしたままにします。終わったら `termux-wake-unlock`。
- Termux は最近使ったアプリ一覧に残しておき、処理中はスワイプして閉じないようにしましょう。

### 6.3 端末ストレージへのアクセス

```bash
termux-setup-storage
```

Android の権限ダイアログで許可します。Termux 内では：

- `~/storage/shared` → 内部ストレージ（`/sdcard`）
- `~/storage/downloads` → ダウンロードフォルダ

proot-distro のコンテナ内では、`/sdcard` と `/storage/emulated/0` は（v5 では）**最初から**マウントされています。別のフォルダを追加するにはログイン時にバインドします：

```bash
proot-distro login ubuntu --bind /sdcard/Download:/mnt/phone
```

### 6.4 `apt` や proot のエラーメッセージ

| 表示 | 意味／対処 |
|---|---|
| `debconf: unable to initialize frontend: Dialog … falling back to frontend: Readline` | 最小イメージに `dialog` がないだけの正常動作。無視するか `apt install -y dialog`。 |
| `E: Could not get lock /var/lib/dpkg/lock-frontend` | 別のセッションで `apt` が動いています。閉じるか、`proot-distro ps` で確認して `proot-distro kill` で止めます。何も動いていなければ `dpkg --configure -a`。 |
| `sudo: The "no new privileges" flag is set, which prevents sudo from running as root` | proot 内で**一般ユーザー**としてログインしています。既定のログインは root（sudo 不要）です。一般ユーザーなら `su -` で切り替えます。 |
| `Temporary failure resolving 'archive.ubuntu.com'` | DNS の一時的な失敗。Ubuntu 内で root として `echo "nameserver 1.1.1.1" > /etc/resolv.conf`（または 8.8.8.8）して再実行。 |
| `tzdata` の質問が何度も出る | 非対話で設定：`ln -sf /usr/share/zoneinfo/Asia/Tokyo /etc/localtime && echo Asia/Tokyo > /etc/timezone`。 |
| `No space left on device` | コンテナ内で `apt clean`、Termux で `proot-distro clear-cache` を実行してイメージキャッシュを解放。`proot-distro list --image` で使用量を確認。 |
| `command not found: man` | Docker イメージは最小構成です。コンテナ内で `unminimize` を実行。 |

### 6.5 6 GB RAM（Galaxy A15）での性能のコツ

- **XFCE4** を使い、GNOME／KDE は避けましょう。端末だけ使うときはデスクトップを閉じます。
- ディストリビューションは 1 つずつ。`proot-distro list` で確認し、`proot-distro remove <名前>` で削除します。
- 軽いアプリ中心に：`xfce4-terminal`、`mousepad`、`thunar`、`htop`、`curl`、`python3`。
- `neofetch` はアーカイブ済みでメンテナンスされていません。代わりに `fastfetch` を使いましょう。

### 6.6 コンテナの管理（proot-distro 5.x）

```bash
proot-distro list                         # インストール済みコンテナ（短縮：pd ls）
proot-distro login ubuntu                 # ログイン（短縮：pd login ubuntu）
proot-distro backup ubuntu --output ubuntu.tar.xz   # コンテナをバックアップ
proot-distro restore ubuntu.tar.xz        # 復元
proot-distro reset ubuntu                 # 再インストール（データは消えます）
proot-distro remove ubuntu                # コンテナを削除（データは消えます）
proot-distro ps                           # 実行中のセッション一覧
proot-distro kill                         # バックグラウンドのセッションを停止
```

> `reset` と `remove` はコンテナ内のすべてを消します。大事なデータがあれば先にバックアップを。

---

## ヘルパースクリプト

`scripts/setup-ubuntu.sh` はステップ 2〜3 を安全かつ何度でも実行できる形で自動化します。Termux を更新し、`proot-distro` を入れ、コンテナがまだ無ければ固定版の `ubuntu:24.04` をインストールし、最後にログインコマンドを表示します。root は使わず、既存のコンテナを削除・リセットすることもありません。

```bash
# Termux で、リポジトリのルートから（ステップ 1 の後）
bash scripts/setup-ubuntu.sh
```

---

## ライセンス

[MIT](LICENSE) © 2026 [@9070GRE](https://github.com/9070GRE)

コマンドが動かなくなった場合や、翻訳の改善があれば Issue／PR を歓迎します。このガイドが役に立ったら ⭐ をいただけると嬉しいです。
