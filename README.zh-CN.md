# Droidloom

[English](README.md) · **简体中文（当前）**

**Android 应用，Linux 做主。**

Droidloom 把 Android 17 应用放进真正的 Wayland 窗口，和你的 Linux 应用并排
摆放。把游戏平铺到一边，把截图粘贴进 WhatsApp，打开刚存到“下载”里的文件，用
桌面自己的键盘、通知、音频和指纹识别。Android 跑在你的 Linux 内核上，没有虚
拟机，也没有模拟器，并且遵守桌面的规矩。

AMD、Intel 和 **NVIDIA** 上都有 GPU 加速。x86_64 上能跑 ARM64 游戏，因为**内置
了 Teto**。在桌面 PC 上 Android **约一秒**启动，在移动设备上**约五秒**。

<p align="center">
  <img src="assets/screenshots/desktop-teto.webp" alt="Brawl Stars、Neverness to Everness 与 Clash of Clans 在 x86_64 Linux 桌面上各自的窗口中运行" width="720">
  <br>
  <em>在 x86_64 桌面上运行的 Brawl Stars、Neverness to Everness 与 Clash of
  Clans。三者都是 ARM64 构建，由 Teto 翻译执行。</em>
</p>

目前以**早期预览**形式提供：x86_64 上的 Arch Linux、Ubuntu、Debian、Fedora 与
NixOS，以及 aarch64 上的 Arch Linux ARM。**[立即安装](#安装预览版)** ·
**[最新版本](https://github.com/denialwm/droidloom/releases/latest)**

## NVIDIA 也可以。

Android 的 Vulkan 通过 [GPU 转发](docs/gpu-forwarding.md)跑在宿主机的 NVIDIA 驱
动上，OpenGL ES 3.2 走同一条路径上的 ANGLE。Android 的纹理格式和视频缓冲区由
Droidloom 处理，渲染由你的 GPU 完成。x86_64 上检测到 NVIDIA 显卡时，安装过程会
自动启用转发。AMD 和 Intel 由 Mesa 原生渲染。

不止一块 GPU？`droidloomctl gpu` 会列出来并让你选。

## 启动快，直接干活。

Android 在桌面 PC 上**约一秒**、在移动设备上**约五秒**启动，Snapdragon 8 Elite
Gen 5 上最快可达**1.5 秒**。首次启动会久一些，因为 Android 要准备数据并校验镜
像。

Droidloom 把 Android 自己的用户态——ART、Binder、Zygote 和 system_server——跑在
你的 Linux 内核上，装进独立命名空间。应用在 `htop` 里就是普通进程。用
`droidloomctl start` 启动运行时，然后从桌面启动应用。

## 懂规矩的窗口。

每个 Android 任务都有自己的 Android 显示，尺寸就是它那个 Wayland 窗口的尺寸。
合成器看到的是应用真实的边界并负责窗口装饰：平铺、吸附、缩放、跨工作区移动都
可以。Android 会按新尺寸重新布局应用，输入事件发往该应用自己的显示。

桌面模式打开手机大小的窗口，并记住每个应用的大小；移动模式铺满屏幕。可以按应用
选择，密度跟随窗口所在的输出。

<p align="center">
  <img src="assets/screenshots/whatsapp.png" alt="WhatsApp 通过 Droidloom 运行在一个独立的 Linux 桌面窗口中，下方终端里能看到它的 Android 进程" width="640">
</p>

## 整条链路都是你的系统。

- **你的启动器。** Android 应用带着自己的名称和图标出现，安装或卸载时同步更新。
- **你的剪贴板。** 文本、链接、HTML、图片和复制进去的文件在 Android 与 Linux 应用
  之间双向流动，前提是接收方支持该格式。
- **你的通知。** Android 通知走桌面的通知服务：点击和操作按钮会打开应用，在桌面
  上清除通知，Android 里的也随之消失。
- **你的文件。** Android 的“下载”“图片”“文档”“音乐”“影片”就是你的 Linux 文件
  夹，自动共享。在 Linux 上保存的文件会出现在 Android 的相册和文件选择器里。
- **你的键盘。** 文本输入框通过 `zwp_text_input_v3` 使用合成器的输入法，Android
  从不自己绘制键盘。
- **你的音频。** 声音走 PipeWire，音量由宿主的混音器控制。麦克风在你允许之前保
  持关闭。
- **你的指纹。** Android 的生物识别请求使用你已经在宿主 `fprintd` 里录入的手指。
  在 Denial 上，合成器会像锁屏时那样点亮并标记传感器。
- **你的锁屏。** Android 通过 logind 跟随宿主会话的锁定状态，把要求设备已解锁的
  Keystore 密钥一并锁定。
- **你的摄像头与振动。** 在运行 Phonewave 的手机上，Android 应用通过它的相机服务
  `braun` 使用手机摄像头拍照和预览，并通过振动服务 `hapticd` 振动。
- **你的工具。** `droidloomctl logs` 和 `droidloomctl crashes` 不需要 sudo，启动
  过程中也能用。`droidloomctl backup` 把 Android 的全部存储备份成一个文件。

## ARM 游戏，桌面 GPU。

x86_64 镜像内置 [Teto](https://github.com/denialwm/teto)——一个基于 Android
Berberis 的开源 ARM64 翻译器。只提供 ARM 版本的应用和游戏可以直接在桌面 PC 上
运行，翻译器已装好。Android 的框架和图形驱动保持原生，ARM64 的应用代码交给
Teto。在 aarch64 上，应用原生运行。

开发过程中验证跑过的应用包括 WhatsApp、Telegram、Discord、Firefox、TikTok、
Google Play、明日方舟、明日方舟：终末地、Brawl Stars、Clash of Clans 和
Neverness to Everness。安装时加一个参数即可获得 Google Play：
`sh install.sh --gapps`。

## 帧更快，做无用功更少。

- **共享缓冲区，显式同步。** 应用缓冲区以 DMA-BUF 形式直达 Wayland，配合
  `linux-drm-syncobj` fence。合成器读完一块缓冲区后才把它还给 Android。
- **该省的那次渲染就省掉。** 在 Denial 上，符合条件的图层直接交给合成器，跳过
  SurfaceFlinger 的中间合成；不支持的场景仍走常规合成路径。NVIDIA 转发在显存里
  渲染，再把完成后的窗口画面复制到共享缓冲区。
- **跟着合成器的时钟画。** 在 Denial 上，帧授权告诉 Android 何时为下一次刷新绘
  制。空闲应用不再请求帧，最小化的应用停止绘制。
- **把 CPU 时间花在对的地方。** Android 的帧提示会在绘制时抬高 CPU 性能下限；后
  台任务在宿主暴露了能效核时使用能效核。
- **硬件控制权留在 Linux。** Android 只拿到自己渲染后端所需的图形设备，显示器与
  物理输入设备仍由宿主掌控。详见[架构文档](docs/architecture.md)。

这些是 Droidloom 存在的部分理由。与 Waydroid 的对比——包括双方共有的特性以及
Waydroid 更胜一筹的地方——见
**[为什么不用 Waydroid？](https://denialwm.org/droidloom.html#waydroid)**。

## 任意 Wayland 合成器。

Droidloom 只需要标准协议：`xdg-shell` 和 `linux-dmabuf` v4。合成器提供
`linux-drm-syncobj` 时，帧携带显式同步 fence；不提供时，fence 随 DMA-BUF 一起
走。已在 Hyprland 和 [Denial](https://github.com/denialwm/denial) 上测试。

合成器还可以通过可选的、与具体产品无关的协议提供更多能力。Denial 实现了下列协
议，任何合成器也都能实现：

- **边距** (`denial_insets_v1`)：合成器上报状态栏和导航区域，应用通过普通的
  `WindowInsets` 绕开它们布局，和手机上一样。
- **帧时间线** (`denial_frame_timeline_v1`)：每一帧都带着锁存期限被授权，因此
  Android 针对合成器真正要显示的那一次刷新来渲染，而不是自己计时。
- **屏幕键盘** (`denial_text_input_panel_v1`)：Android 的显示/隐藏键盘请求直接
  驱动合成器的屏幕键盘。

协议契约见 [docs/contracts](docs/contracts)。

<p align="center">
  <img src="assets/screenshots/pad-endfield.webp" alt="在运行 Denial 的 OnePlus Pad 4 上，明日方舟：终末地与明日方舟平铺在 htop 旁边" width="720">
  <br>
  <em>在运行 Denial 的 OnePlus Pad 4 上，明日方舟：终末地与明日方舟平铺在 htop
  旁边。htop 把游戏列为普通 Linux 进程。</em>
</p>

## 安装预览版

按照**[分步安装指南](docs/INSTALL.md)**操作，其中包含首次设置和
**[安装 APK](docs/INSTALL.md#5-install-an-apk)**。

在 Arch Linux、Ubuntu、Debian、Fedora 或 Arch Linux ARM 上（[NixOS 使用
flake](docs/INSTALL.md#nixos)）：

```console
curl -fLO https://denialwm.github.io/droidloom/install.sh
less install.sh
sh install.sh --gapps
droidloomctl start
```

1. `sh install.sh --gapps` 会把 Droidloom 仓库加入你的包管理器，并安装带 Google
   应用（Play 商店、Play 服务与 Google Services Framework）的 Droidloom。去掉
   `--gapps` 则只装 Droidloom。它会请求管理员权限，并保留包管理器自己的确认流程
   ——在 Arch 上那就是一次完整系统升级。Ubuntu、Debian、Fedora 的仓库已签名；Arch
   的包目前是 HTTPS 传输的未签名包，这一策略仅限 Droidloom 仓库。更新（包括
   Google 应用）随日常系统更新一起到来。
2. 已经安装但没有 Google 应用？安装 `droidloom-gapps` 软件包即可。如果 Android
   还没启动过，它们会自动生效；否则需要全新的 Android 存储
   （[怎么做](docs/INSTALL.md#google-apps)）。
3. 在你日常的 Wayland 桌面终端里运行 `droidloomctl start`。首次启动会请求管理员
   认证，用来创建 Android 数据、运行时配置和系统服务授权。如果认证提示不可用，
   指南里给出了显式的设置命令。
4. 试试 `droidloomctl launch com.android.settings`，然后用
   `droidloomctl install /path/to/application.apk` 安装你的 APK。

首次启动之后，Droidloom 会随你的会话一起启动。启动应用不会拉起一个已经停止的
运行时。

## NixOS（Nix Flake）

本仓库是上游 Droidloom 源码树，外加 `flake.nix` 和 `nix/` 下的 Nix flake。
Droidloom 的源码**未被修改**，所有 NixOS 适配都放在 flake 里（生成的配置、
tmpfiles、systemd 单元、APK 文件关联和兼容软链接）。

### 哪些从源码构建，哪些不是

| 部分 | 提供方式 | 原因 |
| --- | --- | --- |
| 宿主二进制（`droidloomd`、`droidloomctl`、Wayland presenter、应用目录、音频/GPU/设备 broker、doctor 以及全部开发工具） | **从源码构建**（`nix/host-package.nix`，完整的 45 crate Cargo workspace，`Cargo.lock` 锁定）。软件包同时安装 pacman runtime 包携带的桌面集成文件：两个 polkit action（`org.droidloom.confirm-credential`、`org.droidloom.setup`）、Denial widget-provider 条目、“Android”桌面目录与 applications 菜单 | 普通 Rust 代码，Nix 可以可复现地构建 |
| Android 系统分区（`system.img`、`system_ext.img`、`product.img`） | **锁定预构建**的发布包（`nix/prebuilt-packages.nix`） | 上游本身也把它们当作锁定的 AOSP CI 产物使用（`android/manifest/source-lock*.json`）；重建 vendor 分区需要一次锁定版本的 AOSP 17 Soong 构建（227 个稀疏项目、自有工具链、约 120 GiB 磁盘、数小时构建） |
| Android 组件（打过补丁的 SurfaceFlinger、Composer、各 HAL、SystemUI、输入法、native bridge） | **锁定预构建**（在发布版 image 包内，构建时校验） | 与上一条相同的流水线 |
| Android 数据 | **不打包** —— 运行时在宿主文件系统的 `/var/lib/droidloom` 下创建 | 上游设计如此：没有可写磁盘镜像 |
| Droidloom 自己的窗口（`droidloom-gui`，release 68） | **从源码构建**（`nix/gui-package.nix`，独立的 `gui/` workspace，从 `gui/SOURCE_LOCK.json` 锁定的提交拉取 `denial-apps` 与 `gpui`）。安装 `droidloom-gui`、`org.droidloom.Droidloom.desktop` 和 `SOURCE_LOCK.json` | Nix 复现 `gui/tool` 的相邻检出布局，git 依赖由 `gui/Cargo.lock` 锁定，构建时无需网络 |
| 可选服务附加包（`droidloom-gapps`、`droidloom-microg`） | **锁定预构建**（`pkgs.droidloom-gapps` / `pkgs.droidloom-microg`）；从上游发布包中提取附加目录 | 来自锁定 LiteGapps / microG 发布的不透明 vendor 分区镜像；上游以自带版本的软件包形式发布 |
| DMA-BUF system heap（`droidloom-dma-heap`） | **从源码构建**，针对 `boot.kernelPackages`（`packaging/nixos/dma-heap.nix`，来自上游 NixOS 模块） | NVIDIA GPU 需要 NixOS 内核缺少的 system heap；上游正是为此提供了内核模块源码 |

每个产物都有哈希锁定：

- `nix/droidloom-packages.json` 里的 pacman 发布包（用
  `nix/update-prebuilt-hashes.sh` 重新生成），六个组件（`runtime`、`image`、
  `base`、`gui`、`gapps`、`microg`）各自固定在使用 Droidloom 当前为它发布的版本
  上——image 和 runtime 跟随发布版本，base 分区则停留在它最后一次重建的版本
  （Droidloom 并不会每次发布都重新打包它们，上游自己的 NixOS 打包也是这样锁定的），
  附加包则使用各自的上游版本，
- 三个 base 分区在构建时按 Droidloom 在 `base.json` 清单里公布的哈希再次校验，
- 上游源码树由本仓库的 git 历史锁定。

### 快速开始

把本 flake 作为 input 加入，启用 overlay，并配置模块：

```nix
# flake.nix
{
  inputs.droidloom-nix.url = "github:yigexuanmu/droidloom-nix";

  outputs = { self, nixpkgs, droidloom-nix }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        {
          nixpkgs.overlays = [ droidloom-nix.overlays.default ];
        }
        droidloom-nix.nixosModules.default
        ({ lib, ... }: {
          services.droidloom = {
            enable = true;
            user = "alice";           # 必须显式指定 uid（见下文）
            # graphicsBackend = "forwarding";
            # gpu = "0000:04:00.0";   # NVIDIA GPU 转发
          };
        })
      ];
    };
  };
}
```

然后：

```console
$ nixos-rebuild switch --flake .#myhost
$ droidloomctl start          # 以桌面用户身份运行，无需 sudo
$ droidloomctl launch com.android.settings
```

`droidloomctl start` 执行与上游相同的会话编排：写入
`%t/droidloom/session.env`，把会话环境导入用户管理器，并启动
`droidloom.service`。用户单元通过 polkit 启动 `droidloomd.service`（只授权给配
置中指定的用户），presenter 向 systemd 报告就绪，presenter 就绪后才启动 cell。

### 模块选项

| 选项 | 默认值 | 说明 |
| --- | --- | --- |
| `services.droidloom.enable` | `false` | 启用运行时、单元和配置 |
| `services.droidloom.package` | `pkgs.droidloom` | 宿主软件包（来自本 flake 的 overlay，也可显式指定） |
| `services.droidloom.imagePackage` | `pkgs.droidloom-android` | 激活后的 Android 树（base 分区 + vendor 分区 + 组件） |
| `services.droidloom.guiPackage` | `pkgs.droidloom-gui` | Droidloom 自己的窗口（`droidloom-gui`）及其桌面启动器 |
| `services.droidloom.user` | — | 拥有该 cell 的桌面用户。**必须显式设置 `uid`**（NixOS 只在激活阶段分配自动 UID，而 cell 规格在求值阶段就把 UID 写进去了） |
| `services.droidloom.dataDir` | `/var/lib/droidloom/users/<uid>/data` | 存放 Android 直接使用的 `data/` 和 `metadata/` 的宿主目录 |
| `services.droidloom.renderNode` | `/dev/dri/renderD128` | 暴露给 Android 的唯一 DRM render node |
| `services.droidloom.graphicsBackend` | `"drm"` | `drm`、`drm_dma_heap`、`kgsl_dma_heap` 或 `forwarding`（NVIDIA） |
| `services.droidloom.gpu` | `null` | 被转发 GPU 的 PCI 地址；`forwarding` 时必填 |
| `services.droidloom.gapps` | `null` | Google 应用附加树——设为 `pkgs.droidloom-gapps` 以使用锁定的发布附加包，或传入上游 `droidloom-gapps` 工具生成的目录。只能加入从未启动过 Android 数据的 cell；与 `microg` 互斥 |
| `services.droidloom.microg` | `null` | microG 附加树——设为 `pkgs.droidloom-microg` 以使用锁定的发布附加包，或传入 `droidloom-gapps build-microg` 生成的目录。与 `gapps` 互斥，同样要求全新的 Android 数据 |
| `services.droidloom.dmaHeap` | 选中 NVIDIA 驱动时为 `true` | 为 NVIDIA GPU 确保 `/dev/dma_heap/system` 已加载：优先加载内核自带的 `system_heap` 模块，不可用时再 insmod 针对 `boot.kernelPackages` 从 `packaging/nixos/dma-heap.nix` 构建的模块；开启时 `boot.kernelModules` 不再请求内核内置的 `system_heap` |
| `services.droidloom.isolatedRoot` | `false` | 让 Android 的 root 成为宿主上的普通用户（release 75 的 `isolated_root`）。需要 Linux 6.9+ 且内核支持 BPF fs 委派，数据文件系统需支持 idmapped mount |
| `services.droidloom.hostContacts` | `false` | 让 Android 使用宿主的 vCard 联系人（release 75 的 `host_contacts`），从 `$XDG_DATA_HOME/contacts` 或 `$HOME/.local/share/contacts` 读取 |
| `services.droidloom.autoStart` | `false` | 把会话链接进 `graphical-session.target` |
| `services.droidloom.enableUsrBinCompat` | `true` | 创建 `/usr/bin` 兼容软链接（见下） |
| `services.droidloom.cellSpec` | `{ }` | 额外合并进生成的 `cell.json` 的属性（由 `CellSpec` 校验，未知字段会被拒绝） |

模块会断言 `security.polkit.enable` 已开启、配置的用户存在且有显式 UID、
`gpu` 与 `graphicsBackend` 相互匹配，且 `gapps` 与 `microg` 不能同时设置。用户
不在 `video` 组时给出警告（presenter 直接打开 render node）。

### NixOS 适配的工作原理

#### 生成的配置

`/etc/droidloom/cell.json` 在求值阶段由上游模板
`packaging/cell-spec-x86_64-u1000.json`（即上游打包流水线发布的
`cell-template.json`）生成，其中：

- `host_uid`、`data_dir`、`runtime_dir`、`denial_socket` 取自模块配置，
- 所有打包路径被重写进 store：`/usr/lib/droidloom/current` 与
  `/usr/lib/droidloom/storage` 指向 image 包的目录树，`image_dir`/`vendor_image`
  指向合并后的镜像目录。重写在合并 `cellSpec` 之后进行，所以按模板风格写的覆盖值
  依然有效，
- `isolated_root` 与 `host_contacts` 取自模块选项（与上游一样默认均为
  `false`），配置附加包时还会设置 `gapps_dir`。模板中
  `android_file_overrides` 的条目带有 `only_with: "host_contacts"`，因此只有
  启用 `hostContacts` 时才会挂载打包的 ContactsProvider.apk。

`/etc/droidloom/runtime.env` 携带 render node，内容与上游 root helper 写的
完全一致。release 75 随着 `isolated_root` 的引入移除了
`DROIDLOOM_HOST_PEER_PID/UID/GID`，presenter 不再比对对端身份。
`graphicsBackend` 为 `forwarding` 时会额外导出 `DROIDLOOM_GPU` 供 GPU server
使用。

`/etc/polkit-1/rules.d/49-droidloom.rules` 只授权配置中的桌面用户启停
`droidloomd.service`（供用户单元的 `ExecStartPre`/`ExecStopPost` 使用）。

宿主软件包还像 pacman runtime 包一样安装其余桌面集成文件：

- `share/polkit-1/actions/org.droidloom.confirm-credential.policy`（release 74）：
  当 Android 要求确认设备凭证、而桌面没有 Denial 的 sheet 时，supervisor 以
  root 身份请求的 polkit action `org.droidloom.confirm-credential`。缺少它时请求
  会失败，Android 保持锁定；有了它，会话里的 polkit agent 会要求用户输入自己的
  密码。纯 wlroots 合成器若没运行 polkit agent 就不会弹框——请自行运行一个（例
  如 `polkit_gnome`），或从 Denial 打开 Droidloom。
- `share/polkit-1/actions/org.droidloom.setup.policy`：setup 任务的 polkit
  action，其中 `org.freedesktop.policykit.exec.path` 被改写成 store 里的
  `droidloom-package-helper`。
- `share/denial/widget-providers/droidloom/provider.json`（release 68）：Denial
  widget-provider 条目。其中的 `exec` 会被改写成 store 里的
  `droidloom-wayland`（pacman 包指向 `/usr/bin`）。模块设置
  `environment.pathsToLink = [ "/share/denial" ]`，让它出现在
  `/run/current-system/sw/share/denial/widget-providers/`。
- `share/desktop-directories/droidloom.directory` 与
  `etc/xdg/menus/applications-merged/droidloom.menu`：“Android”桌面分类以及把
  Droidloom 的 Android 应用归到该分类下的 XDG 菜单。模块把菜单安装到
  `/etc/xdg/menus/applications-merged/`，并把 `/share/desktop-directories` 链接进
  系统 profile。

模块**有意不**创建 `/usr/share/droidloom/package.json`（pacman 安装标记）。它的
缺失让 `droidloomctl` 进入上游的“源码安装”模式：完全跳过 pacman helper，直接驱
动 systemd 单元。

#### systemd 单元

系统服务 `droidloomd.service` 和用户会话单元对应 `packaging/systemd/`，路径换成
store 路径，包括：

- `droidloomd` 上的 `Delegate = "memory pids"` 与 `DelegateSubgroup =
  "supervisor"` —— NixOS 默认会把自己的统计程序挂到单元的 cgroup 上，这会让
  Android netd 的 BPF attach 失败；上游单元注释专门说明了这一点，模块保留该委派，
- 音频与媒体音量、GPU 转发、设备 broker 的套接字激活用户端点（`audio.sock`、
  `volume.sock`、`gpu.sock`、`haptics.sock`、`camera.sock`、`fingerprint.sock`、
  `credential.sock`、`location.sock`、`brightness.sock`、`contacts.sock`
  （release 75；仅在启用 `hostContacts` 时绑定进 Android）），
- presenter 单元上的 `ConditionEnvironment = "!XDG_SESSION_TYPE=x11"` 和
  `After = graphical-session.target`，与上游自 release 60 起一致，
- presenter 单元上的 `Requires = droidloom-audio.socket droidloom-gpu.socket
  droidloom-devices.socket`（release 65）：Android 在启动时绑定并持有各端点
  的套接字文件，套接字单元重启时 cell 随之重启，避免 Android 留在失效的套接字上，
- GPU server 单元上的 `ExecStartPre = "+…/droidloom-gpu-server
  --prepare-devices"`（release 65）：`+` 让 NVIDIA 驱动能在不受
  `NoNewPrivileges` 限制的情况下创建一次设备文件，使转发在全新启动时即可工作，
- 带 5 分钟熔断的崩溃恢复单元，
- `droidloomd` 与 presenter 上的 `restartIfChanged = false`，与上游 NixOS 模块
  一致：`nixos-rebuild switch` 不能拆掉正在运行的 Android 会话。更新会在
  Droidloom 停止并重新启动时生效。

守护进程不随开机启动（上游默认），由用户会话按需拉起。模块同时以
`lib.mkDefault true` 启用 `services.pipewire`，与上游 NixOS 模块一致：音频
broker 依赖 PipeWire，而默认值不会覆盖你的显式选择。

#### Android 存储

`systemd.tmpfiles.rules` 按 supervisor 校验的确切属主与权限创建存储布局：祖先目录
归 root 且不带组/其他用户的写位（`/var/lib/droidloom`、`users/` 和
`users/<uid>` 均为 0755，与上游 helper 的创建方式一致），`data_dir` 本身私有
（0700，root），其下的 `data/` 与 `metadata/` 是直接的 0755 目录（Android 的系
统服务必须先能穿过 `/metadata`，之后才由 init 调整其下的权限）。`users/<uid>`
可被穿越，这样以桌面用户身份运行的 presenter 才能读到守护进程写在那里的
`keep-running-v1.json`（root 所有，0644），即“隐藏时保持运行”设置（release 68）。

#### `/usr/bin` 兼容软链接

Droidloom 的二进制把个别 `/usr/bin` 路径当作编译期常量引用。NixOS 的 `/usr/bin`
是空的，因此模块用声明式软链接补上（开关为 `enableUsrBinCompat`；`nix/module.nix`
里每条都标注了引用它的源码文件）：

| 路径 | 由谁提供 | 被谁引用 |
| --- | --- | --- |
| `/usr/bin/env` | coreutils | ADB 桥：ADB server 模板 `env -i PATH=… adb start-server` |
| `/usr/bin/adb` | android-tools | ADB 桥：从上面那个固定 `PATH` 解析，而不是守护进程的 PATH |
| `/usr/bin/droidloomctl` | 宿主软件包 | `droidloom-applications` 写出的 XDG 桌面项的 `Exec`/`TryExec` |

Droidloom 运行的其它程序（`systemctl`、`systemd-run`、`timeout`、`nsenter`、
`ip`、`mount` 等）都以裸名字调用，从守护进程或用户单元拿到的 PATH 里解析，因此
不需要 `/usr/bin` 条目。

模块有意不提供 `/usr/bin/droidloom-update`：`droidloomctl update` 通过 pacman 更
新系统内容，而系统内容归 Nix store 所有。

#### 守护进程 PATH 上的外部工具

`droidloomd.service` 把 `iproute2`、`nftables`、`iptables`、`util-linux`、
`e2fsprogs`、`rsync`、`coreutils`、`gnutar`、`zstd`、`android-tools`、`systemd`
和 `kmod` 加入 PATH，供 supervisor 里的裸名字调用使用（netns/veth 设置、nft 规
则、存储迁移、备份、开发模式下的模块加载）。用户单元拿到的是 `coreutils`、
`util-linux`、`systemd` 以及系统 profile，这正是 `droidloomctl` 及其诊断路径所需
要的。

### 首次运行与日常使用

```console
$ droidloomctl start        # 只有第一次启动会弹出 polkit 认证
$ droidloomctl applications # Android 导出到桌面的 XDG 启动器
$ droidloomctl install app.apk
$ droidloomctl launch com.example.app
$ droidloomctl status | logs | crashes | dpi | window-mode | backup | stop
```

开机自启可以用 `services.droidloom.autoStart = true;`，或上游的
`systemctl --user enable droidloom.service`。

### 与 Arch 软件包的差异

- **更新走 Nix，不走 pacman。** 把本仓库前进到新的上游发布版本，运行
  `nix/update-prebuilt-hashes.sh` 重新锁定发布包，提交，然后
  `nixos-rebuild switch`。请先停止 Droidloom（`droidloomctl stop`）：pacman 的
  pre-transaction hook 会做同样的检查，但这里没有 hook 替你执行。
- `droidloomctl gpu`、`isolation`、`contacts`（release 75）会提示需要已安装的
  pacman 软件包（它们通过 helper 改写 root 所有的配置）；请改为在模块配置中设置
  `services.droidloom.graphicsBackend`/`gpu`、`isolatedRoot` 和 `hostContacts`
  后重新构建。与 helper 不同，模块在 `isolatedRoot = true` 时不会预先检查内核和
  数据文件系统；若宿主不支持，supervisor 会报出原因。
- `droidloomctl update` 有意保持无效：系统内容归 Nix store 所有。
- `droidloomctl reset-data`（release 68）会以“reset-data needs the installed
  package”拒绝执行：它交给 pacman helper 处理，而这里没有 helper。要在全新存储
  上重来，请修改模块配置里的 `dataDir`（或停止 Droidloom 后删除私有的
  `data_dir` 目录）。
- root helper（`droidloom-package-helper`）在此环境不可达：它的入口
  `/usr/lib/droidloom/droidloom-package-helper` 不存在（没有 pacman 包来安装
  它），而模块本身已经以声明式方式完成了 helper 的工作，因此
  `droidloomctl start` 从不调用它。
- `droidloom-gui`（“Droidloom 的窗口”，release 68）已在此打包（`nix/gui-package.nix`）
  并通过 `services.droidloom.guiPackage` 安装：它与 upstream 发布的窗口是同一个前
  端，从 `gui/` workspace 针对 `gui/SOURCE_LOCK.json` 锁定的 gpui 与 denial-apps
  提交构建。与 pacman 安装一样，当系统安装了 braun 来提供摄像头时，Webcams 开关会
  隐藏（这里没有 braun，因此开关可用）。
- 可选 Google 应用 / microG 附加包分别作为 `pkgs.droidloom-gapps` 和
  `pkgs.droidloom-microg` 提供（来自本 flake 的 overlay）。在 cell 首次启动前设置
  `services.droidloom.gapps = pkgs.droidloom-gapps;`（或 `.microg`）即可；二者都会
  替换 Android 的服务附加分区镜像，且互斥。
- 在 NVIDIA GPU 上，`services.droidloom.dmaHeap`（选中 NVIDIA 视频驱动时默认开启）
  会在 Droidloom 启动前确保 `/dev/dma_heap/system` 存在：优先加载内核自带的
  `system_heap` 模块（例如 `CONFIG_DMABUF_HEAPS_SYSTEM=m` 的 cachyos 内核），不可用
  时再 insmod 针对当前内核构建的上游 DMA-BUF system heap 模块；`dmaHeap` 关闭时则由
  `boot.kernelModules` 直接请求 `system_heap`。

### 更新预构建包的锁定

```console
$ ./nix/update-prebuilt-hashes.sh            # 当前已发布的版本
$ ./nix/update-prebuilt-hashes.sh --verify   # 另外下载并校验每个包
```

脚本读取 Droidloom 按架构发布的 pacman 仓库数据库
（`droidloom/{arch}/droidloom.db`），其中记录了每个组件的版本与 SHA-256，并从公
布的 `base.json` 复制各分区哈希。当 `packaging/arch/version.json` 与已发布的
runtime 不一致时它会给出警告，所以在把本树前进到新发布版本之后运行它。检查
`nix/droidloom-packages.json` 的差异，然后重新构建。

### Nix 开发

```console
$ nix develop          # Rust 工具链 + 构建期原生依赖
$ nix build .#droidloom
$ nix build .#droidloom-gui
$ nix build .#droidloom-android
$ nix build .#droidloom-gapps .#droidloom-microg
$ nix build .#droidloom-dma-heap
$ nix flake check
```

不构建整个系统、只查看生成的配置：

```console
$ nix eval --raw '.#nixosConfigurations.test.config.environment.etc."droidloom/cell.json".text'
```

构建期原生依赖一览：

- `pkg-config` + `pipewire` —— `droidloom-audio` 的构建脚本针对
  `libpipewire-0.3` 编译一个小型 PipeWire 客户端；自 release 68 起
  `droidloom-devices` 的构建脚本也针对同一份头文件编译摄像头 PipeWire C 适配层
- `glslang` —— `droidloom-gpu-server` 的构建脚本编译 ETC2/ASTC compute shader
- `mesa` —— presenter 需要的 libgbm（`gbm` crate 默认的 `import-wayland`
  feature 还需要 `wayland-server.pc`，所以也要 `wayland`）
- `libglvnd` —— `droidloom-dmabuf-probe` 的 EGL/GLESv2

`drm-ffi`/`drm-sys` 与 Wayland 客户端栈在这里都是纯 Rust，因此不需要 libdrm 或
libwayland 的头文件。

### Nix 侧的已知限制

- 适用上游预览版的语义：cell 不带 user namespace 运行，因此 Android 的 UID 就是
  宿主 UID（这也是 `AID_SYSTEM` 为 1000 的原因），Droidloom 的威胁模型并不宣称
  虚拟机级别的隔离。
- 每台主机一个桌面用户（上游 pacman 安装同样是单用户）。
- 完整的 Android 镜像目前无法在 Nix 沙箱内构建；见上文“哪些从源码构建，哪些不
  是”。

## 使用 Droidloom

```console
droidloomctl start                      # 或：droidloomctl start --mode mobile
droidloomctl applications
droidloomctl install ~/Downloads/app.apk
droidloomctl launch com.android.settings
droidloomctl window-mode windowed --width 900 --height 1200 --package org.mozilla.firefox
droidloomctl dpi 160
droidloomctl logs com.whatsapp -n 500
droidloomctl crashes
droidloomctl backup ~/android-backup.tar.zst
droidloomctl stop
```

`install` 会更新已安装的应用并保留其数据。`backup` 把 Android 的全部存储写成一
个文件，`sudo droidloomctl restore FILE` 把它还原
（[详情](docs/INSTALL.md#back-up-and-restore-android)）。窗口、剪贴板、通知和诊
断的桌面集成见[桌面集成文档](docs/desktop-integration.md)。

## 自己构建

**[构建指南](docs/BUILDING.md)** 涵盖前置条件、磁盘空间需求和软件包校验。一条
Rust 命令即可构建修改过的 Android 组件、宿主二进制和两个 pacman 包，无需宿主
sudo：

```console
cargo run --locked -j 1 -p droidloom-package -- build
```

加上 `--architecture aarch64 --sysroot PATH` 就能在同一台 x86_64 机器上交叉构建
aarch64 软件包。

## 开发

- [文档](docs/README.md)：架构、桌面集成与协议契约。
- [工具](tools/README.md)：打包工具、源码更新器和专用辅助工具。
- `runtime/`：supervisor、CLI、应用目录和安装支持。
- `graphics/`：Wayland presenter、输入、Composer 与私有宿主传输。
- `android/`：Android 组件、补丁与锁定的上游输入。
- `protocol/`：私有的 Android 到宿主线协议。
- `packaging/`：pacman 元数据、服务单元与生命周期集成。

运行 `cargo check --locked --workspace -j 1` 检查宿主 Rust 代码，它不会构建
Android 也不会安装任何东西。生成的源码、镜像和软件包都不纳入 Git。

Droidloom 的原始代码为 **GPL-3.0-or-later**。见 [LICENSE](LICENSE)、
[GPLv3 全文](LICENSES/GPL-3.0-or-later.txt) 与
[第三方许可](THIRD_PARTY.md)。本仓库新增的打包文件（`flake.nix`、`nix/`、
`.github/`）采用相同许可；Android base 分区自带 Android 授权条款，记录在上游软件
包的声明文件中。
