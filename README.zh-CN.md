[English](README.md) | 中文 | [日本語](README.ja.md) | [한국어](README.ko.md)

# Termux Linux 指南 — 无需 Root，在 Android 上运行 Linux

[![在三星 Galaxy A15 上实测](https://img.shields.io/badge/tested%20on-Galaxy%20A15%20(SM--A155N)-3DDC84?logo=android&logoColor=white)](#测试环境)
[![无需 Root](https://img.shields.io/badge/root-not%20required-brightgreen)](#测试环境)
[![Ubuntu 24.04 LTS](https://img.shields.io/badge/Ubuntu-24.04%20LTS-E95420?logo=ubuntu&logoColor=white)](#第-3-步--安装并启动-ubuntu-2404)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

一份完整、对新手友好、**复制即可执行**的指南：用 **Termux + proot-distro** 在 Android 手机上装出一个真正的 Linux 用户空间——无需 Root、无需刷机、也不需要电脑。

这里每一条命令都在一台运行 **Android 17（One UI 9）** 的 **三星 Galaxy A15** 上实际跑过。主线流程安装 **Ubuntu 24.04 LTS（ARM64）**，另外还介绍 Debian、Arch Linux ARM 和 Kali NetHunter（无 Root 版）。

> 实测时间：2026 年 12 月 · Termux 0.118.x · proot-distro 5.x · Ubuntu 24.04 LTS（arm64）

---

## 目录

- [测试环境](#测试环境)
- [工作原理](#工作原理)
- [第 1 步 — 正确安装 Termux](#第-1-步--正确安装-termux)
- [第 2 步 — 更新 Termux 并安装 proot-distro](#第-2-步--更新-termux-并安装-proot-distro)
- [第 3 步 — 安装并启动 Ubuntu 24.04](#第-3-步--安装并启动-ubuntu-2404)
- [第 4 步 — 可选：桌面环境（Termux:X11 + XFCE4）](#第-4-步--可选桌面环境termuxx11--xfce4)
- [第 5 步 — 其他常用发行版](#第-5-步--其他常用发行版)
- [第 6 步 — 常见问题与技巧（Android 12–17）](#第-6-步--常见问题与技巧android-1217)
- [辅助脚本](#辅助脚本)
- [许可证](#许可证)

---

## 测试环境

| 项目 | 详情 |
|---|---|
| 设备 | 三星 Galaxy A15（SM-A155N） |
| 处理器 | MediaTek Helio G99（2× Cortex-A76 + 6× Cortex-A55） |
| 内存 | 6 GB |
| 存储 | 128 GB |
| Android | Android 17 · One UI 9 |
| Root | **未 Root** — 官方固件，未解锁 Bootloader |
| Termux | 0.118.x，来自 F-Droid / GitHub Releases（**不是** Play 商店版） |
| 容器 | proot-distro 5.x · Ubuntu 24.04 LTS（Noble Numbat），arm64 |
| Ubuntu 内 | glibc 2.39，内核字符串 `6.17.0-PRoot-Distro`，`neofetch` 正常运行 |

> [!IMPORTANT]
> **2026 年末提醒：** proot-distro **5.x**（2026 年 5 月发布的 Python 重写版）改为直接从 **Docker/OCI 镜像** 拉取系统，不再自行分发 rootfs 压缩包。所以本指南固定写 **`ubuntu:24.04`**，而不是只写 `ubuntu`——不带标签的 `ubuntu` 会拉取 `latest`，而在 2026 年 12 月它是一个非 LTS 的开发版（27.04），proot-distro 维护者提醒这类新版本可能与 proot 不兼容。

---

## 工作原理

```
Android（无 Root）
└── Termux 应用  ← Android 上的终端 + Linux 用户空间（pkg、bash、proot…）
    └── proot-distro  ← 下载 Linux 镜像，并用 proot 进入其中
        └── Ubuntu 24.04（arm64）  ← 真正的 apt、glibc、bash、编译器、XFCE……
              └── Termux:X11  ← 可选的 X 服务器，把 Linux 桌面显示在 App 里
```

- **proot** 通过 `ptrace` 在用户空间模拟 `chroot` 和 `root`（uid 0）。它完全不碰 Android 的 `/system`，不会把手机弄坏。
- **proot-distro** 负责管理容器（安装 / 登录 / 列表 / 备份 / 删除），并把那一长串 `proot` 命令包装好。短别名是 `pd`。
- 因为这是 proot 而不是真正的虚拟机，所以**没有 systemd**，也不能加载内核模块，没有真正的 root——所有无 Root 方案都是这样。
- 一切都待在 Termux 里。卸载 Termux，它们就全部消失。

---

## 第 1 步 — 正确安装 Termux

> [!WARNING]
> **千万不要从 Google Play 安装 Termux。** Play 商店版是一个已弃用的实验性分支，代码停留在很旧的版本（大致相当于 v0.108）：缺少多年的漏洞与安全修复，权限被削减，功能不全，而且 Play 还可能尝试“更新”你在 F-Droid 安装的版本并失败。Termux 团队只推荐 **F-Droid** 和 **GitHub Releases** 两个来源。

**只选一个**来源，并且所有 Termux 相关 App 都从同一个来源安装（不同来源签名密钥不同，无法混装）：

- **F-Droid**（大多数用户推荐）：<https://f-droid.org/en/packages/com.termux/> —— 直接下载 APK，或在 F-Droid 客户端里添加 `https://f-droid.org/repo` 后安装 `Termux`。
- **GitHub Releases**（更新最快，arm64-v8a APK 更小）：<https://github.com/termux/termux-app/releases> —— 选 `termux-app_v0.118.x+apt-android-7-github-debug_arm64-v8a.apk`。（按 Termux 团队的说明，GitHub 版 APK 使用社区公开的测试密钥签名；F-Droid 版由 F-Droid 自行签名构建。）

如果手机上已经装了旧版 Play 商店 Termux：先把 Termux **以及**所有 Termux 插件 App 全部卸载，再从 F-Droid 或 GitHub 安装。

**可选的桌面组件（第 4 步会用到）：** 安装 **Termux:X11** App：
<https://github.com/termux/termux-x11/releases/tag/nightly> → 下载 `termux-x11-default-release.apk` 并安装。配合 F-Droid/GitHub 版 Termux 时选 `default-release`。

手机上的几个小技巧：

- 从终端左侧边缘向内滑（或菜单 **⋮ → Toggle extra keys**，或按硬件键 **音量下 + Q**）可调出额外按键栏：`ESC`、`CTRL`、`ALT`、方向键。按 `Ctrl+C`、用 `nano` 都离不开它。
- 接一个 USB 或蓝牙键盘会舒服很多，但不是必须的。
- 同一来源的可选插件：`Termux:API`（调用手机功能）、`Termux:Widget`。

打开 Termux。首次启动会自动解压 bootstrap（大约一分钟）。看到 `~ $` 提示符就好了。

---

## 第 2 步 — 更新 Termux 并安装 proot-distro

在 Termux 里复制粘贴执行：

```bash
pkg update -y && pkg upgrade -y && pkg install -y proot-distro
```

- 如果 `pkg upgrade` 询问是否替换配置文件（通常是 `Y/I/N/O/D/Z [default=N]`），对每一项直接按 **Enter** 采纳默认值即可。
- 只需要装 `proot-distro` 这一个包，它的依赖（`proot`、`python`、`python-pip` 等）会自动装好。
- 下载太慢？运行 `termux-change-repo` 换成较近的镜像源，再重新执行上面的命令。

确认安装成功：

```bash
proot-distro --version
```

应该会显示 **5.x** 系列的版本号。

---

## 第 3 步 — 安装并启动 Ubuntu 24.04

### 3.1 安装并登录

```bash
proot-distro install ubuntu:24.04
proot-distro login ubuntu
```

- `ubuntu:24.04` 是 Docker Hub 上的官方镜像，固定为本指南验证过的 LTS 版本。容器名为 **`ubuntu`**（取自镜像名去掉标签）。
- 安装只会下载基础镜像层（几十 MB，不是一个 4 GB 的 ISO），Wi-Fi 下几分钟就能完成。
- 首次登录后提示符是容器**内部**的 **`root@localhost:~#`**。这是 proot 模拟的 root：可以随便用 `apt`，但它对 Android 本体没有任何权限。
- 想回到 Termux 随时输入 `exit`（或按 `Ctrl+D`）。以后再进来用 `proot-distro login ubuntu`。

### 3.2 Ubuntu 内的初次设置

```bash
apt update && apt upgrade -y
apt install -y neofetch sudo nano curl git
neofetch
```

> `neofetch` 最后一次更新是 2021 年（上游已归档）。它在 Ubuntu 24.04 上仍可正常使用。如果以后某个 Ubuntu 版本移除了它，改用 `fastfetch`：`apt install -y fastfetch && fastfetch`。

**关于 `debconf: unable to initialize frontend: Dialog` 这行提示：** 这是正常现象，不是错误。精简的 Docker 镜像里没有 `dialog` 程序，所以 `tzdata` 会回退到纯文本的 `Readline` 界面。之后可以用 `apt install -y dialog` 让它不再出现。

### 3.3 `tzdata` 时区设置（你会看到的画面）

首次 `apt upgrade`（或配置 `tzdata`）时，Ubuntu 会分三次提问时区。下面是在 Galaxy A15 上截的真实画面：

<p align="center">
  <img src="assets/tzdata-region.jpg" width="30%" alt="tzdata：Geographic area 提示，列出 1 Africa … 5 Asia … 12 Legacy">
  <img src="assets/tzdata-city-list.jpg" width="30%" alt="tzdata：亚洲城市列表 1–57，以及 [More] 翻页提示">
  <img src="assets/tzdata-seoul.jpg" width="30%" alt="tzdata：城市列表最后一页、[More] 提示，以及最后的 Time zone 提示">
</p>

1. **`Geographic area:`** —— 输入 `5` 回车（Asia 亚洲）。（欧洲是 `8`，美洲是 `2`，非洲是 `1`，大洋洲是 `7`。）
2. **`[More]`** —— 城市列表只是**分页显示**。每出现一个 `[More]` 直接按 **Enter** 翻完整个列表。在 `[More]` 处输入数字只会翻页，不会选中任何东西（第三张截图里在 `[More]` 输入的 `68` 就被忽略了）。按 `q` 可以跳过剩余分页。
3. **`Time zone:`** —— 这时再输入你所在城市的编号并回车。

亚洲（区域 `5`）常见城市编号：

| 城市 | 编号 | 城市 | 编号 |
|---|---|---|---|
| 首尔 | `68` | 上海 | `69` |
| 东京 | `78` | 台北 | `72` |
| 新加坡 | `70` | 香港 | `31` |
| 曼谷 | `12` | 雅加达 | `35` |
| 马尼拉 | `52` | 吉隆坡 | `46` |
| 加尔各答 | `44` | 达卡 | `22` |
| 迪拜 | `24` | 卡拉奇 | `40` |

设置完成后确认一下：

```bash
date
cat /etc/timezone
```

不想交互？直接用命令设好时区：

```bash
ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime
echo "Asia/Shanghai" > /etc/timezone
# 已经装完之后想重新应用：
dpkg-reconfigure -f noninteractive tzdata
```

把 `Asia/Shanghai` 换成你的时区，例如 `Asia/Seoul`、`Asia/Tokyo`、`Asia/Singapore`、`Europe/Berlin`、`America/New_York`。

### 3.4 Galaxy A15 上的实际效果

在 Ubuntu 24.04（ARM64）里运行 `neofetch`——可以看到 Ubuntu 的 logo 和 root 提示符；这是一台未 Root 手机上运行的完整 Ubuntu 用户空间：

<p align="center">
  <img src="assets/ubuntu-neofetch.jpg" width="42%" alt="在 Galaxy A15 的 Termux 中运行 Ubuntu 24.04 ARM64，neofetch 正常显示">
</p>

容器内常用命令：

```bash
lsb_release -a          # Ubuntu 24.04 LTS
uname -m                # aarch64
exit                    # 回到 Termux
```

---

## 第 4 步 — 可选：桌面环境（Termux:X11 + XFCE4）

你可以在手机屏幕上显示一个真正的 Linux 桌面。对于 Galaxy A15 这类 6 GB 内存的设备，**推荐使用 XFCE4**：它比 GNOME、KDE Plasma 轻得多，几秒就能启动，而且不需要 GPU 加速（默认是软件渲染）。

**在 Galaxy A15 上，XFCE4 跑终端、编辑器、文件管理器和轻度应用没有问题；不要指望桌面浏览器很快——见本节末尾的提示。**

### 4.1 在 Termux 里安装 X 服务器

先退出 Ubuntu（`exit`），或者新开一个 Termux 会话。然后：

```bash
pkg install -y x11-repo
pkg update -y
pkg install -y termux-x11-nightly
```

确认第 1 步里的 **Termux:X11** App 已经装好。

### 4.2 在 Ubuntu 里安装 XFCE4

```bash
proot-distro login ubuntu
apt install -y xfce4 xfce4-terminal dbus-x11
exit
```

这一步会下载大约 300–500 MB 的包。遇到配置文件提示直接按 **Enter**。

### 4.3 启动桌面

在 **Termux** 里（不是在 Ubuntu 里）：

```bash
export XDG_RUNTIME_DIR=${TMPDIR}
termux-x11 :0 -ac &
sleep 2
```

1. 打开 **Termux:X11** App（点它的通知，或者点应用图标）。
2. 回到 Termux，用共享的 `/tmp` 在 Ubuntu 里启动桌面：

```bash
proot-distro login ubuntu --shared-tmp -- env DISPLAY=:0 startxfce4
```

- `--shared-tmp` 把 Termux 的临时目录绑定到 Ubuntu 的 `/tmp`，这样 X 服务器的套接字和临时文件才能互通。
- 如果 Termux:X11 里看不到“额外按键”，可以用 App 自带的控制栏来发 Ctrl、Esc。
- 停止：关闭 Termux:X11，然后在 Termux 里按 `Ctrl+C`（或在 XFCE 里 `exit`）。

**启动脚本（可选）。** 把整套流程收进一条命令：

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

### 桌面使用提示

- **声音（可选）：** 在 Termux 里 `pkg install -y pulseaudio`，在 Ubuntu 里 `apt install -y pulseaudio`；启动前在 Termux 执行 `pulseaudio --start`，并在 Ubuntu 里 `export PULSE_SERVER=127.0.0.1`。不需要声音可以跳过。
- **浏览器：** Ubuntu 的 `firefox` 和 `chromium` 包只是 Snap 的壳，而 proot 里用不了 Snap（没有 systemd）。可以在 Ubuntu 里从 Mozilla 官方 APT 仓库安装 `firefox-esr`，或者直接用 Android 浏览器。轻量好用的应用：`xfce4-terminal`、`mousepad`、`thunar`、`geany`。
- **性能：** 同一时间只留一个容器在跑，关掉不用的 App，6 GB 内存的设备别碰 GNOME/KDE。

---

## 第 5 步 — 其他常用发行版

用 proot-distro 5.x 安装方式都一样：从 Docker Hub 拉取镜像并生成一个容器。可以同时装好几个。

### 5.1 Debian 13 “Trixie”（arm64）

```bash
proot-distro install debian:13
proot-distro login debian
```

进入后：

```bash
apt update && apt upgrade -y
apt install -y neofetch sudo nano curl git
```

- `debian:13` 是当前的稳定版（Debian 13 “Trixie”）；想要 “Bookworm” 用 `debian:12`，想要更小的基础镜像用 `debian:13-slim`。
- Debian 镜像经过精简：需要 man 手册和文档的话，在容器里执行 `unminimize`。

### 5.2 Arch Linux ARM

Docker Hub 上官方 `archlinux` 镜像**只有 x86_64**，在手机上要靠 QEMU 模拟，慢得没法用。请改装社区的 **ARM64** 镜像：

```bash
proot-distro search archlinuxarm            # 浏览 Docker Hub 上的 ARM64 镜像
proot-distro install menci/archlinuxarm     # 持续更新的多架构（arm64 + amd64）社区镜像
proot-distro login archlinuxarm
```

进入后：

```bash
pacman -Syu --noconfirm
pacman -S --noconfirm nano curl git
```

- 社区镜像非官方，等于信任镜像维护者，安装前先看看它在 Docker Hub 上的页面。
- `proot-distro install danhunsaker/archlinuxarm` 是另一个社区 ARM 镜像（proot-distro 官方文档示例里用的就是它）。
- Arch 更新后偶尔会出现 proot 相关的小毛病；如果 pacman 提示以 root 运行，记住容器里本来就是设计成 root 的。

### 5.3 Kali NetHunter（无 Root 版）

Kali 官方为未 Root 的 Android 手机提供了一套专用安装器——它是在 Termux 下运行的 **proot** 环境（`kali-arm64`），不是 proot-distro。请以官方文档为准：<https://www.kali.org/docs/nethunter/nethunter-rootless/>

```bash
termux-setup-storage                                  # 允许访问手机存储
pkg install -y wget
wget -O install-nethunter-termux https://offs.ec/2MceZWr
chmod +x install-nethunter-termux
./install-nethunter-termux
```

- 安装器会让你选择镜像版本（`full`、`minimal`、`nano`）。**full** 需要好几 GB（8 GB 以上）；128 GB 的手机建议选 `minimal` 或 `nano`。
- 如果脚本在下载校验文件（“Getting SHA”）时停住，或者刚下载完镜像就退出，说明 Kali 下载服务器的目录结构变了——去 Kali 文档查看最新安装器。（2026.1/2026.2 的镜像布局改动时就出现过这种情况。）
- 日常使用：

```bash
nethunter                # 或者简写：nh          → Kali 命令行
nethunter kex passwd     # 首次使用前设置 KeX（桌面）密码
nethunter kex &          # 启动 Kali 桌面 → 打开 NetHunter KeX App
nethunter kex stop       # 停止桌面
```

**自定义 proot 启动脚本。** 安装器会生成启动器 `$PREFIX/bin/nethunter`（一个以一大段 `proot …` 命令结尾的 bash 脚本）。用 `nano $PREFIX/bin/nethunter` 可以查看或修改其中的挂载项：

<p align="center">
  <img src="assets/nethunter-proot-script.jpg" width="46%" alt="在 nano 中编辑 nethunter 启动脚本，可以看到 proot 命令行：-r kali-arm64 以及 /dev、/proc、$TMPDIR:/tmp、/sdcard、/dev/shm 的绑定挂载">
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

关键选项说明：

| 选项 | 作用 |
|---|---|
| `--link2symlink` | 在 Android 存储上模拟硬链接（很多软件包需要）。 |
| `-0` | 在 Kali 内假装是 uid 0（伪 root）。 |
| `-r kali-arm64` | 把 `kali-arm64` 目录作为根文件系统。 |
| `-b /dev`、`-b /proc` | 让容器能访问 Android 的 `/dev` 和 `/proc`。 |
| `-b $TMPDIR:/tmp` | 把 Termux 可写的临时目录绑定到 Kali 的 `/tmp`——截图里新增的就是这一行；适合需要真实 `/tmp` 的工具。 |
| `-b /sdcard` | 让 Kali 内可以访问手机存储（`/sdcard`，需先执行 `termux-setup-storage`）。 |
| `-b kali-arm64$home:/dev/shm` | 把 Kali 的家目录映射到 `/dev/shm`，给需要共享内存的工具（如数据库、部分框架）一个可写位置。 |

- 在 `nano` 里改完后：按 `Ctrl+O` → Enter 保存，`Ctrl+X` 退出。然后运行 `nethunter`（或 `nh`）。
- **备份 Kali rootfs**（先停掉所有 NetHunter 会话）：

```bash
tar -cJf kali-arm64.tar.xz kali-arm64 && mv kali-arm64.tar.xz storage/downloads
```

> [!CAUTION]
> Kali NetHunter 仅用于**经授权的安全测试和学习**。只测试你自己拥有或获得明确书面授权的网络与设备。

---

## 第 6 步 — 常见问题与技巧（Android 12–17）

### 6.1 `[Process completed (signal 9)]` —— 幽灵进程查杀

Android 12 及以上会静默限制一个 App 能运行的子进程数（**全系统共 32 个**）。一旦做大一点的操作（`apt upgrade`、`proot-distro install`、开 XFCE 桌面），Android 就会用 `SIGKILL` 杀掉 Termux 的子进程——Termux 显示 `[Process completed (signal 9) - press Enter]`。

**Android 14–17（含 One UI 9）：**

1. 开启开发者选项：**设置 → 关于手机 → 软件信息 → 连点“版本号” 7 次**。
2. **设置 → 开发者选项 → “停用子进程限制”**（Disable child process restrictions）→ 打开。
3. 重启手机。

**如果这个开关不生效（部分 Android 17 设备有报告）或你用的是 Android 12/12L/13（没有该开关）：** 用电脑上的 ADB，或者通过**无线调试**在手机上用 ADB 工具（例如 LADB 或基于 Shizuku 的工具）：

```bash
adb shell settings put global settings_enable_monitor_phantom_procs false
adb shell settings get global settings_enable_monitor_phantom_procs   # → 0
```

- Android 14+ 中关闭开发者选项会重新启用该限制；某些系统更新也可能把它重置。
- 这是对**所有 App** 关闭限制，后台耗电会略增——这就是代价。
- Termux 本身在某些版本的通知里也有针对自身的“杀死幽灵进程”处理；但上面的开关/ADB 方式最可靠。

### 6.2 电池优化与后台被杀

- **设置 → 应用程序 → Termux → 电池 → 不受限制。**
- 三星还有 **电池 → 后台使用限制**：确保 Termux **不在**“休眠应用”或“深度休眠应用”里。
- 长时间安装或开 XFCE 之前，在 Termux 里运行：`termux-wake-lock`（申请唤醒锁，让 CPU 保持运行）。用完 `termux-wake-unlock`。
- 把 Termux 留在最近任务列表里，任务没跑完不要把它划掉。

### 6.3 访问手机存储

```bash
termux-setup-storage
```

允许 Android 的权限弹窗。之后在 Termux 里：

- `~/storage/shared` → 内部存储（`/sdcard`）
- `~/storage/downloads` → 下载目录

在 proot-distro 容器里，`/sdcard` 和 `/storage/emulated/0` 默认已经挂载（v5）。要挂载别的目录，登录时绑定：

```bash
proot-distro login ubuntu --bind /sdcard/Download:/mnt/phone
```

### 6.4 `apt` 与 proot 常见报错

| 提示 | 含义 / 处理 |
|---|---|
| `debconf: unable to initialize frontend: Dialog … falling back to frontend: Readline` | 精简镜像里没有 `dialog`，正常现象。忽略，或 `apt install -y dialog`。 |
| `E: Could not get lock /var/lib/dpkg/lock-frontend` | 另一个会话里有 `apt` 在跑。先关掉它，或用 `proot-distro ps` 查看会话、`proot-distro kill` 结束。确认没有进程在跑后：`dpkg --configure -a`。 |
| `sudo: The "no new privileges" flag is set, which prevents sudo from running as root` | 你在 proot 里是**普通用户**。默认登录就是 root（不需要 sudo）；普通用户请用 `su -` 切换。 |
| `Temporary failure resolving 'archive.ubuntu.com'` | DNS 临时故障。在 Ubuntu 内以 root 执行：`echo "nameserver 1.1.1.1" > /etc/resolv.conf`（或 8.8.8.8），然后重试。 |
| `tzdata` 提示反复出现 | 用非交互方式设定：`ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime && echo Asia/Shanghai > /etc/timezone`。 |
| `No space left on device` | 容器内 `apt clean`；Termux 里 `proot-distro clear-cache` 释放镜像下载缓存；`proot-distro list --image` 查看缓存占用。 |
| `command not found: man` | Docker 镜像经过精简。在容器内执行 `unminimize`。 |

### 6.5 6 GB 内存（Galaxy A15）性能建议

- 用 **XFCE4**，别用 GNOME/KDE。只需要终端时就关掉桌面。
- 一次只装一个发行版；`proot-distro list` 查看已有的，`proot-distro remove <名字>` 删除。
- 优先用轻量应用：`xfce4-terminal`、`mousepad`、`thunar`、`htop`、`curl`、`python3`。
- `neofetch` 已归档停更；`fastfetch` 是仍在维护的替代品。

### 6.6 管理容器（proot-distro 5.x）

```bash
proot-distro list                         # 已安装的容器（简写：pd ls）
proot-distro login ubuntu                 # 进入（简写：pd login ubuntu）
proot-distro backup ubuntu --output ubuntu.tar.xz   # 备份容器
proot-distro restore ubuntu.tar.xz        # 恢复
proot-distro reset ubuntu                 # 重装（会删除数据）
proot-distro remove ubuntu                # 删除容器（会删除数据）
proot-distro ps                           # 正在运行的会话
proot-distro kill                         # 停止后台会话
```

> `reset` 和 `remove` 会清空容器里的所有内容。数据重要就先备份。

---

## 辅助脚本

`scripts/setup-ubuntu.sh` 以安全、可重复运行的方式自动完成第 2–3 步：更新 Termux、安装 `proot-distro`、在容器不存在时安装固定版本的 `ubuntu:24.04`，最后打印登录命令。它从不使用 root，也不会删除或重置已有的容器。

```bash
# 在 Termux 里，仓库根目录下（先完成第 1 步）
bash scripts/setup-ubuntu.sh
```

---

## 许可证

[MIT](LICENSE) © 2026 [@9070GRE](https://github.com/9070GRE)

欢迎贡献——如果某条命令失效或者翻译有可以改进的地方，请提 Issue 或 PR。如果这份指南帮到了你，点个 ⭐ 吧。
