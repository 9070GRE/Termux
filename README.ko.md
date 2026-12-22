[English](README.md) | [中文](README.zh-CN.md) | [日本語](README.ja.md) | 한국어

# Termux Linux 가이드 — Root 없이 Android에 Linux 설치하기

[![Galaxy A15 실기 테스트](https://img.shields.io/badge/tested%20on-Galaxy%20A15%20(SM--A155N)-3DDC84?logo=android&logoColor=white)](#테스트-환경)
[![Root 불필요](https://img.shields.io/badge/root-not%20required-brightgreen)](#테스트-환경)
[![Ubuntu 24.04 LTS](https://img.shields.io/badge/Ubuntu-24.04%20LTS-E95420?logo=ubuntu&logoColor=white)](#3단계--ubuntu-2404-설치-및-실행)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

**Termux + proot-distro**로 Android 스마트폰에 진짜 Linux 사용자 환경을 설치하는 완전하고 초보자 친화적인 **복사-붙여넣기** 가이드입니다. Root, 커스텀 ROM, PC 모두 필요 없습니다.

이 문서의 모든 명령은 **Android 17(One UI 9)** 을 쓰는 **삼성 Galaxy A15** 에서 실제로 실행해 확인했습니다. 기본 경로는 **Ubuntu 24.04 LTS(ARM64)** 이며, Debian, Arch Linux ARM, Kali NetHunter(루트리스)도 다룹니다.

> 테스트 시점: 2026년 12월 · Termux 0.118.x · proot-distro 5.x · Ubuntu 24.04 LTS(arm64)

---

## 목차

- [테스트 환경](#테스트-환경)
- [작동 원리](#작동-원리)
- [1단계 — Termux 올바르게 설치하기](#1단계--termux-올바르게-설치하기)
- [2단계 — Termux 업데이트 및 proot-distro 설치](#2단계--termux-업데이트-및-proot-distro-설치)
- [3단계 — Ubuntu 24.04 설치 및 실행](#3단계--ubuntu-2404-설치-및-실행)
- [4단계 — 선택: 데스크톱 GUI (Termux:X11 + XFCE4)](#4단계--선택-데스크톱-gui-termuxx11--xfce4)
- [5단계 — 다른 인기 배포판](#5단계--다른-인기-배포판)
- [6단계 — 자주 생기는 문제와 팁 (Android 12–17)](#6단계--자주-생기는-문제와-팁-android-1217)
- [도우미 스크립트](#도우미-스크립트)
- [라이선스](#라이선스)

---

## 테스트 환경

| 항목 | 내용 |
|---|---|
| 기기 | Samsung Galaxy A15 (SM-A155N) |
| SoC | MediaTek Helio G99 (Cortex-A76 2개 + Cortex-A55 6개) |
| RAM | 6 GB |
| 저장공간 | 128 GB |
| Android | Android 17 · One UI 9 |
| Root | **Root 없음** — 순정 펌웨어, 부트로더 그대로 |
| Termux | 0.118.x, F-Droid / GitHub Releases 버전 (**Play 스토어 버전 아님**) |
| 컨테이너 | proot-distro 5.x · Ubuntu 24.04 LTS(Noble Numbat), arm64 |
| Ubuntu 내부 | glibc 2.39, 커널 문자열 `6.17.0-PRoot-Distro`, `neofetch` 정상 실행 |

> [!IMPORTANT]
> **2026년 말 기준 참고:** proot-distro **5.x**(2026년 5월 공개된 Python 재작성 버전)부터 자체 rootfs 배포를 중단하고 **Docker/OCI 이미지**를 바로 받아옵니다. 그래서 이 가이드는 `ubuntu` 대신 **`ubuntu:24.04`** 로 버전을 고정합니다. 태그 없는 `ubuntu`는 `latest`, 즉 2026년 12월 기준 비 LTS 개발판(27.04)을 받아오는데, proot-distro 관리자는 이런 최신 버전이 proot와 호환 문제를 일으킬 수 있다고 경고합니다.

---

## 작동 원리

```
Android (Root 없음)
└── Termux 앱  ← Android용 터미널 + Linux 사용자 환경 (pkg, bash, proot…)
    └── proot-distro  ← Linux 이미지를 내려받고 proot으로 진입
        └── Ubuntu 24.04 (arm64)  ← 진짜 apt, glibc, bash, 컴파일러, XFCE…
              └── Termux:X11  ← 선택: Linux 데스크톱을 앱으로 보여주는 X 서버
```

- **proot**은 `ptrace`로 사용자 공간에서만 `chroot`와 `root`(uid 0)를 흉내 냅니다. Android의 `/system`을 건드리지 않으므로 폰이 망가질 일이 없습니다.
- **proot-distro**는 컨테이너 관리(install / login / list / backup / remove)와 긴 `proot` 명령 조립을 대신 해 줍니다. 짧은 별칭은 `pd`입니다.
- 실제 VM이 아니라 proot이므로 **systemd가 없고**, 커널 모듈도 못 올리며, 진짜 root도 아닙니다. 루트 없는 방식은 모두 이렇습니다.
- 모든 데이터는 Termux 안에 있습니다. Termux를 삭제하면 함께 사라집니다.

---

## 1단계 — Termux 올바르게 설치하기

> [!WARNING]
> **Google Play에서 Termux를 설치하지 마세요.** Play 스토어 버전은 사실상 폐기된 실험적 포크로, 코드가 아주 오래됐습니다(v0.108 수준). 수년간의 버그·보안 수정이 빠져 있고 권한과 기능도 줄어 있으며, Play가 F-Droid 버전을 "업데이트"하려다 실패하기도 합니다. Termux 팀은 **F-Droid**와 **GitHub Releases**만 권장합니다.

**둘 중 하나의 배포처**를 골라 Termux 관련 앱을 모두 같은 곳에서 설치하세요(배포처마다 서명 키가 달라 섞어 설치할 수 없습니다):

- **F-Droid**(대부분의 사용자에게 권장): <https://f-droid.org/en/packages/com.termux/> — APK를 바로 받거나, F-Droid 앱에 `https://f-droid.org/repo`를 추가하고 `Termux`를 설치합니다.
- **GitHub Releases**(업데이트가 빠르고 arm64-v8a APK가 더 작음): <https://github.com/termux/termux-app/releases> — `termux-app_v0.118.x+apt-android-7-github-debug_arm64-v8a.apk`를 고릅니다. (Termux 팀 설명대로 GitHub APK는 커뮤니티에 공유된 테스트 키로 서명됩니다. F-Droid 빌드는 F-Droid가 직접 빌드·서명합니다.)

예전 Play 스토어 Termux가 이미 있다면 Termux **와** 플러그인 앱을 모두 삭제한 뒤 F-Droid나 GitHub에서 다시 설치하세요.

**데스크톱용 추가 앱(4단계에서 필요):** nightly 릴리스에서 **Termux:X11** 앱을 받으세요.
<https://github.com/termux/termux-x11/releases/tag/nightly> → `termux-x11-default-release.apk` 다운로드 후 설치. F-Droid/GitHub Termux에는 `default-release`를 씁니다.

스마트폰에서 유용한 팁:

- 화면 왼쪽 가장자리에서 안으로 밀거나 메뉴 **⋮ → Toggle extra keys**, 또는 하드웨어 **볼륨 아래 + Q** 로 추가 키 줄(`ESC`, `CTRL`, `ALT`, 화살표)을 띄울 수 있습니다. `Ctrl+C`나 `nano` 사용에 꼭 필요합니다.
- USB/블루투스 키보드가 있으면 훨씬 편하지만 필수는 아닙니다.
- 같은 배포처의 선택 추가 앱: `Termux:API`(Android 기능 호출), `Termux:Widget`.

Termux를 여세요. 첫 실행 때 bootstrap을 푸는데 1분쯤 걸립니다. `~ $` 프롬프트가 보이면 됩니다.

---

## 2단계 — Termux 업데이트 및 proot-distro 설치

Termux에 아래를 복사해 붙여 넣으세요:

```bash
pkg update -y && pkg upgrade -y && pkg install -y proot-distro
```

- `pkg upgrade`가 설정 파일을 바꿀지 묻는 경우(`Y/I/N/O/D/Z [default=N]` 등) 각 항목에서 **Enter**를 눌러 기본값으로 넘어가세요.
- 필요한 건 `proot-distro` 하나뿐입니다. 의존성(`proot`, `python`, `python-pip` 등)은 자동으로 설치됩니다.
- 다운로드가 느리면 `termux-change-repo`로 가까운 미러를 고른 뒤 다시 실행하세요.

확인:

```bash
proot-distro --version
```

**5.x** 계열 버전이 보이면 성공입니다.

---

## 3단계 — Ubuntu 24.04 설치 및 실행

### 3.1 설치하고 로그인하기

```bash
proot-distro install ubuntu:24.04
proot-distro login ubuntu
```

- `ubuntu:24.04`는 Docker Hub의 공식 이미지를 이 가이드에서 검증한 LTS로 고정한 것입니다. 컨테이너 이름은 이미지 이름에서 태그를 뺀 **`ubuntu`**가 됩니다.
- 기본 이미지 레이어만 받으므로(수십 MB, 4 GB ISO가 아님) Wi-Fi에서 몇 분이면 끝납니다.
- 처음 로그인하면 컨테이너 **안**의 **`root@localhost:~#`** 프롬프트가 나옵니다. proot의 가짜 root라서 `apt`는 마음대로 쓸 수 있지만 Android 본체에는 아무 권한이 없습니다.
- Termux로 돌아가려면 `exit`(또는 `Ctrl+D`). 다시 들어갈 때는 `proot-distro login ubuntu`.

### 3.2 Ubuntu 내부 첫 설정

```bash
apt update && apt upgrade -y
apt install -y neofetch sudo nano curl git
neofetch
```

> `neofetch`는 2021년이 마지막 업데이트(업스트림 아카이브됨)지만 Ubuntu 24.04에서는 잘 동작합니다. 나중에 Ubuntu에서 빠지면 `fastfetch`를 쓰세요: `apt install -y fastfetch && fastfetch`.

**`debconf: unable to initialize frontend: Dialog` 메시지:** 오류가 아니라 정상입니다. 최소 구성 Docker 이미지에는 `dialog`가 없어서 `tzdata`가 텍스트 기반 `Readline` 화면으로 넘어가는 것입니다. 나중에 `apt install -y dialog`로 없앨 수 있습니다.

### 3.3 `tzdata` 시간대 설정 (실제 화면)

첫 `apt upgrade`(또는 `tzdata` 설정) 때 Ubuntu는 세 번에 걸쳐 시간대를 묻습니다. Galaxy A15에서 찍은 실제 스크린샷입니다:

<p align="center">
  <img src="assets/tzdata-region.jpg" width="30%" alt="tzdata: Geographic area 프롬프트, 1 Africa … 5 Asia … 12 Legacy 목록">
  <img src="assets/tzdata-city-list.jpg" width="30%" alt="tzdata: 아시아 도시 목록 1–57과 [More] 페이지 넘김 프롬프트">
  <img src="assets/tzdata-seoul.jpg" width="30%" alt="tzdata: 도시 목록 마지막 페이지, [More] 프롬프트, 마지막 Time zone 프롬프트">
</p>

1. **`Geographic area:`** — `5`를 입력하고 Enter(Asia). (유럽은 `8`, 미국은 `2`, 아프리카는 `1`, 호주는 `7`.)
2. **`[More]`** — 도시 목록은 그냥 **페이지로 나뉘어** 표시될 뿐입니다. `[More]`가 나올 때마다 **Enter**를 눌러 끝까지 넘기세요. `[More]`에서 숫자를 입력해도 페이지만 넘어갈 뿐 선택되지 않습니다(세 번째 스크린샷에서 `[More]`에 쓴 `68`은 무시됩니다). `q`를 누르면 남은 페이지 넘김을 건너뜁니다.
3. **`Time zone:`** — 이제 자신의 도시 번호를 입력하고 Enter.

아시아(지역 `5`) 주요 도시 번호:

| 도시 | 번호 | 도시 | 번호 |
|---|---|---|---|
| 서울 | `68` | 상하이 | `69` |
| 도쿄 | `78` | 타이베이 | `72` |
| 싱가포르 | `70` | 홍콩 | `31` |
| 방콕 | `12` | 자카르타 | `35` |
| 마닐라 | `52` | 쿠알라룸푸르 | `46` |
| 콜카타 | `44` | 다카 | `22` |
| 두바이 | `24` | 카라치 | `40` |

반영 확인:

```bash
date
cat /etc/timezone
```

대화형 입력 없이 한 번에 설정하려면:

```bash
ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime
echo "Asia/Seoul" > /etc/timezone
# 이미 설치한 뒤 다시 적용할 때:
dpkg-reconfigure -f noninteractive tzdata
```

`Asia/Seoul`을 자기 시간대로 바꾸세요. 예: `Asia/Shanghai`, `Asia/Tokyo`, `Asia/Singapore`, `Europe/Berlin`, `America/New_York`.

### 3.4 Galaxy A15에서의 결과

Ubuntu 24.04(ARM64) 안에서 `neofetch`를 실행한 모습입니다. Ubuntu 로고와 root 프롬프트가 보이고, 루트 없는 폰에서 완전한 Ubuntu 사용자 환경이 돌아가는 것을 확인할 수 있습니다:

<p align="center">
  <img src="assets/ubuntu-neofetch.jpg" width="42%" alt="Galaxy A15의 Termux 안에서 실행 중인 Ubuntu 24.04 ARM64의 neofetch">
</p>

컨테이너 안에서 자주 쓰는 명령:

```bash
lsb_release -a          # Ubuntu 24.04 LTS
uname -m                # aarch64
exit                    # Termux로 돌아가기
```

---

## 4단계 — 선택: 데스크톱 GUI (Termux:X11 + XFCE4)

폰 화면에 진짜 Linux 데스크톱을 띄울 수 있습니다. Galaxy A15 같은 6 GB RAM 기기에는 **XFCE4를 권장**합니다. GNOME이나 KDE Plasma보다 훨씬 가볍고 몇 초면 뜨며, GPU 가속 없이(소프트웨어 렌더링)도 돌아갑니다.

**Galaxy A15에서는 XFCE4로 터미널, 편집기, 파일 관리자, 가벼운 앱까지는 충분합니다. 데스크톱 브라우저 속도는 기대하지 마세요(이 절 끝의 팁 참고).**

### 4.1 Termux에 X 서버 설치

먼저 Ubuntu에서 나옵니다(`exit`). 새 Termux 세션을 열어도 됩니다.

```bash
pkg install -y x11-repo
pkg update -y
pkg install -y termux-x11-nightly
```

1단계에서 받은 **Termux:X11** 앱이 설치돼 있는지 확인하세요.

### 4.2 Ubuntu에 XFCE4 설치

```bash
proot-distro login ubuntu
apt install -y xfce4 xfce4-terminal dbus-x11
exit
```

300~500 MB 정도의 패키지를 내려받습니다. 설정 파일 질문에는 **Enter**로 넘어가세요.

### 4.3 데스크톱 실행

**Termux**에서(Ubuntu 안이 아님):

```bash
export XDG_RUNTIME_DIR=${TMPDIR}
termux-x11 :0 -ac &
sleep 2
```

1. **Termux:X11** 앱을 엽니다(알림을 탭하거나 앱 아이콘으로).
2. Termux로 돌아와 `/tmp`를 공유한 상태로 Ubuntu에서 데스크톱을 시작합니다:

```bash
proot-distro login ubuntu --shared-tmp -- env DISPLAY=:0 startxfce4
```

- `--shared-tmp`는 Termux의 임시 디렉터리를 Ubuntu의 `/tmp`에 바인딩해 X 서버 소켓과 임시 파일을 공유하게 합니다.
- Termux:X11에 추가 키 줄이 없으면 앱 자체 컨트롤로 Ctrl, Esc를 보내면 됩니다.
- 끝내려면 Termux:X11을 닫고 Termux에서 `Ctrl+C`(또는 XFCE 안에서 `exit`).

**실행 스크립트(선택).** 전체 과정을 한 명령으로 묶어 둡니다:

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

### 데스크톱 팁

- **소리(선택):** Termux에서 `pkg install -y pulseaudio`, Ubuntu에서 `apt install -y pulseaudio`; 실행 전 Termux에서 `pulseaudio --start`, Ubuntu에서 `export PULSE_SERVER=127.0.0.1`. 소리가 필요 없으면 건너뛰세요.
- **브라우저:** Ubuntu의 `firefox`/`chromium` 패키지는 Snap 껍데기라 proot에서 Snap이 동작하지 않습니다(systemd 없음). Ubuntu 안에 Mozilla 공식 APT 저장소로 `firefox-esr`을 설치하거나 Android 브라우저를 쓰세요. 가볍게 잘 도는 앱: `xfce4-terminal`, `mousepad`, `thunar`, `geany`.
- **성능:** 컨테이너는 하나만 띄우고, 안 쓰는 앱은 닫고, 6 GB RAM에서는 GNOME/KDE를 피하세요.

---

## 5단계 — 다른 인기 배포판

proot-distro 5.x에서는 방법이 모두 같습니다. Docker Hub에서 이미지를 받아 컨테이너를 만들며, 여러 개를 나란히 둘 수 있습니다.

### 5.1 Debian 13 “Trixie” (arm64)

```bash
proot-distro install debian:13
proot-distro login debian
```

안에서:

```bash
apt update && apt upgrade -y
apt install -y neofetch sudo nano curl git
```

- `debian:13`은 현재 안정판(Debian 13 “Trixie”)입니다. “Bookworm”은 `debian:12`, 더 작은 기본 이미지는 `debian:13-slim`을 쓰세요.
- Debian 이미지는 최소 구성이라 man 페이지와 문서가 필요하면 컨테이너 안에서 `unminimize`를 실행하세요.

### 5.2 Arch Linux ARM

Docker Hub의 공식 `archlinux` 이미지는 **x86_64 전용**이라 폰에서는 느린 QEMU 에뮬레이션이 됩니다. 대신 커뮤니티 **ARM64** 이미지를 설치하세요:

```bash
proot-distro search archlinuxarm            # Docker Hub에서 ARM64 이미지 찾아보기
proot-distro install menci/archlinuxarm     # 계속 업데이트되는 멀티아키텍처(arm64 + amd64) 커뮤니티 이미지
proot-distro login archlinuxarm
```

안에서:

```bash
pacman -Syu --noconfirm
pacman -S --noconfirm nano curl git
```

- 커뮤니티 이미지는 비공식이라 이미지 관리자를 신뢰해야 합니다. 설치 전에 Docker Hub 페이지를 확인하세요.
- `proot-distro install danhunsaker/archlinuxarm`도 커뮤니티 ARM 이미지입니다(proot-distro 공식 문서 예제에 쓰인 이미지).
- Arch는 업데이트 후 proot 관련 잔버그가 나올 수 있습니다. pacman이 root 실행을 문제 삼아도 컨테이너 안에서는 원래 root로 설계됐으니 넘어가면 됩니다.

### 5.3 Kali NetHunter (루트리스)

Kali는 루트 없는 Android 기기용 전용 설치 프로그램을 배포합니다. Termux 아래의 **proot** 환경(`kali-arm64`)이고 proot-distro를 쓰지 않습니다. 공식 문서를 따르세요: <https://www.kali.org/docs/nethunter/nethunter-rootless/>

```bash
termux-setup-storage                                  # 폰 저장공간 접근 허용
pkg install -y wget
wget -O install-nethunter-termux https://offs.ec/2MceZWr
chmod +x install-nethunter-termux
./install-nethunter-termux
```

- 설치 프로그램이 이미지 종류(`full`, `minimal`, `nano`)를 묻습니다. **full**은 몇 GB(8 GB 이상)가 필요하므로 128 GB 기기라면 `minimal`이나 `nano`가 적당합니다.
- 스크립트가 체크섬 받는 곳(“Getting SHA”)에서 멈추거나 이미지 다운로드 직후 종료되면 Kali 배포 서버 구조가 바뀐 것입니다. Kali 문서에서 최신 설치 프로그램을 확인하세요. (2026.1/2026.2 이미지 구조 변경 때 이런 일이 있었습니다.)
- 일상 사용:

```bash
nethunter                # 또는: nh            → Kali 명령줄 셸
nethunter kex passwd     # 처음 한 번 KeX(데스크톱) 비밀번호 설정
nethunter kex &          # Kali 데스크톱 시작 → NetHunter KeX 앱 열기
nethunter kex stop       # 데스크톱 중지
```

**proot 실행 스크립트 수정하기.** 설치 프로그램은 시작 스크립트 `$PREFIX/bin/nethunter`(마지막에 큰 `proot …` 명령이 있는 bash 스크립트)를 만듭니다. `nano $PREFIX/bin/nethunter`로 열어 바인드 마운트를 확인하거나 바꿀 수 있습니다:

<p align="center">
  <img src="assets/nethunter-proot-script.jpg" width="46%" alt="nano로 nethunter 실행 스크립트를 편집하는 화면. -r kali-arm64와 /dev, /proc, $TMPDIR:/tmp, /sdcard, /dev/shm 바인드 마운트가 보임">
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

주요 옵션:

| 옵션 | 역할 |
|---|---|
| `--link2symlink` | Android 저장공간에서 하드 링크를 흉내 냄(많은 패키지가 필요로 함). |
| `-0` | Kali 안에서 uid 0(가짜 root)으로 동작. |
| `-r kali-arm64` | `kali-arm64` 디렉터리를 루트 파일시스템으로 사용. |
| `-b /dev`, `-b /proc` | Android의 `/dev`, `/proc`을 컨테이너 안에 노출. |
| `-b $TMPDIR:/tmp` | Termux의 쓰기 가능한 임시 디렉터리를 Kali의 `/tmp`에 바인딩. 스크린샷에서 추가된 줄이며, 진짜 `/tmp`가 필요한 도구에 유용함. |
| `-b /sdcard` | 폰 저장공간(`/sdcard`, `termux-setup-storage` 후)을 Kali 안에서 사용. |
| `-b kali-arm64$home:/dev/shm` | Kali 홈 디렉터리를 `/dev/shm`에 매핑해 공유 메모리가 필요한 도구(데이터베이스, 일부 프레임워크)에 쓰기 공간 제공. |

- `nano`에서 편집한 뒤 `Ctrl+O` → Enter로 저장, `Ctrl+X`로 종료. 그다음 `nethunter`(또는 `nh`)를 실행합니다.
- **Kali rootfs 백업**(먼저 NetHunter 세션을 모두 중지):

```bash
tar -cJf kali-arm64.tar.xz kali-arm64 && mv kali-arm64.tar.xz storage/downloads
```

> [!CAUTION]
> Kali NetHunter는 **허가된 보안 테스트와 학습 용도로만** 쓰세요. 본인이 소유했거나 명확한 서면 허가를 받은 네트워크와 기기만 테스트해야 합니다.

---

## 6단계 — 자주 생기는 문제와 팁 (Android 12–17)

### 6.1 `[Process completed (signal 9)]` — 팬텀 프로세스 킬러

Android 12 이상은 앱이 띄울 수 있는 자식 프로세스 수를 조용히 제한합니다(**시스템 전체 32개**). 무거운 작업(`apt upgrade`, `proot-distro install`, XFCE 세션 등)을 하면 Android가 Termux 자식 프로세스를 `SIGKILL`로 죽이고, Termux에 `[Process completed (signal 9) - press Enter]`가 뜹니다.

**Android 14–17(One UI 9 포함):**

1. 개발자 옵션 켜기: **설정 → 휴대전화 정보 → 소프트웨어 정보 → “빌드 번호” 7번 탭**.
2. **설정 → 개발자 옵션 → “자식 프로세스 제한 사용 안 함”**(Disable child process restrictions) 켜기.
3. 재부팅.

**토글이 안 먹히거나(일부 Android 17 기기에서 보고됨) Android 12/12L/13(토글 없음)이라면:** PC의 ADB, 또는 **무선 디버깅**을 통한 기기 내 ADB 앱(LADB, Shizuku 기반 도구 등)을 씁니다:

```bash
adb shell settings put global settings_enable_monitor_phantom_procs false
adb shell settings get global settings_enable_monitor_phantom_procs   # → 0
```

- Android 14 이상에서는 개발자 옵션을 끄면 제한이 다시 켜집니다. 시스템 업데이트로 초기화될 수도 있습니다.
- 이 설정은 폰의 **모든 앱**에 적용되므로 백그라운드 배터리 소모가 조금 늘어납니다. 그게 대가입니다.
- Termux 자체에도 일부 빌드에서 Termux만 대상으로 하는 알림 동작이 있지만, 위 토글/ADB 방식이 확실합니다.

### 6.2 배터리 최적화와 백그라운드 종료

- **설정 → 애플리케이션 → Termux → 배터리 → 제한 없음.**
- 삼성은 **배터리 → 백그라운드 사용 제한**도 있습니다. Termux가 “잠자기 앱”이나 “절전 앱”에 **들어가 있지 않은지** 확인하세요.
- 긴 설치나 XFCE 실행 전에는 Termux에서 `termux-wake-lock`을 실행해 CPU가 잠들지 않게 하세요. 끝나면 `termux-wake-unlock`.
- Termux를 최근 앱 목록에 남겨 두고, 작업 중에 스와이프로 닫지 마세요.

### 6.3 폰 저장공간 접근

```bash
termux-setup-storage
```

Android 권한 창에서 허용하세요. Termux 안에서:

- `~/storage/shared` → 내부 저장공간(`/sdcard`)
- `~/storage/downloads` → 다운로드 폴더

proot-distro 컨테이너 안에는 `/sdcard`와 `/storage/emulated/0`이 (v5 기준) **기본으로** 마운트됩니다. 다른 폴더를 추가하려면 로그인할 때 바인딩하세요:

```bash
proot-distro login ubuntu --bind /sdcard/Download:/mnt/phone
```

### 6.4 `apt` 및 proot 오류 메시지

| 메시지 | 의미 / 해결 |
|---|---|
| `debconf: unable to initialize frontend: Dialog … falling back to frontend: Readline` | 최소 이미지에 `dialog`가 없어서 나는 정상 동작. 무시하거나 `apt install -y dialog`. |
| `E: Could not get lock /var/lib/dpkg/lock-frontend` | 다른 세션에서 `apt`가 돌고 있습니다. 닫거나, `proot-distro ps`로 확인해 `proot-distro kill`로 중지하세요. 아무것도 안 돌면 `dpkg --configure -a`. |
| `sudo: The "no new privileges" flag is set, which prevents sudo from running as root` | proot 안에서 **일반 사용자**로 로그인한 상태입니다. 기본 로그인은 root(sudo 불필요)이고, 일반 사용자라면 `su -`로 전환하세요. |
| `Temporary failure resolving 'archive.ubuntu.com'` | DNS 일시 오류. Ubuntu 안에서 root로 `echo "nameserver 1.1.1.1" > /etc/resolv.conf`(또는 8.8.8.8) 후 다시 시도. |
| `tzdata` 질문이 계속 나옴 | 비대화형으로 설정: `ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime && echo Asia/Seoul > /etc/timezone`. |
| `No space left on device` | 컨테이너 안에서 `apt clean`, Termux에서 `proot-distro clear-cache`로 이미지 캐시 확보. `proot-distro list --image`로 사용량 확인. |
| `command not found: man` | Docker 이미지는 최소 구성입니다. 컨테이너 안에서 `unminimize` 실행. |

### 6.5 6 GB RAM(Galaxy A15) 성능 팁

- **XFCE4**를 쓰고 GNOME/KDE는 피하세요. 터미널만 쓸 때는 데스크톱을 닫으세요.
- 배포판은 하나씩만. `proot-distro list`로 확인하고 `proot-distro remove <이름>`으로 삭제하세요.
- 가벼운 앱 위주로: `xfce4-terminal`, `mousepad`, `thunar`, `htop`, `curl`, `python3`.
- `neofetch`는 아카이브되어 유지보수가 중단됐습니다. `fastfetch`를 쓰세요.

### 6.6 컨테이너 관리 (proot-distro 5.x)

```bash
proot-distro list                         # 설치된 컨테이너(짧게: pd ls)
proot-distro login ubuntu                 # 로그인(짧게: pd login ubuntu)
proot-distro backup ubuntu --output ubuntu.tar.xz   # 컨테이너 백업
proot-distro restore ubuntu.tar.xz        # 복원
proot-distro reset ubuntu                 # 처음부터 재설치(데이터 삭제)
proot-distro remove ubuntu                # 컨테이너 삭제(데이터 삭제)
proot-distro ps                           # 실행 중인 세션 목록
proot-distro kill                         # 백그라운드 세션 중지
```

> `reset`과 `remove`는 컨테이너 안의 모든 것을 지웁니다. 중요한 데이터가 있으면 먼저 백업하세요.

---

## 도우미 스크립트

`scripts/setup-ubuntu.sh`는 2~3단계를 안전하고 반복 실행 가능한 형태로 자동화합니다. Termux를 업데이트하고 `proot-distro`를 설치하며, 컨테이너가 없을 때만 고정 버전 `ubuntu:24.04`를 설치하고 마지막에 로그인 명령을 출력합니다. root를 쓰지 않고 기존 컨테이너를 삭제하거나 초기화하지도 않습니다.

```bash
# Termux에서, 저장소 루트 기준으로 (1단계 완료 후)
bash scripts/setup-ubuntu.sh
```

---

## 라이선스

[MIT](LICENSE) © 2026 [@9070GRE](https://github.com/9070GRE)

명령이 더 이상 동작하지 않거나 번역을 개선할 부분이 있으면 Issue나 PR을 남겨 주세요. 도움이 됐다면 ⭐ 한 번 눌러 주시면 좋습니다.
