# Droidloom

**English (current)** · [简体中文](README.zh-CN.md)

**Android apps, with Linux in charge.**

Droidloom puts Android 17 apps in real Wayland windows, right next to your Linux
apps. Tile a game. Paste a screenshot into WhatsApp. Open the file you just saved
in Downloads. Use your desktop's keyboard, notifications, audio and fingerprint
reader. Android runs on your Linux kernel, with no virtual machine and no
emulator, and follows your desktop's rules.

GPU acceleration on AMD, Intel and **NVIDIA**. ARM64 games on x86_64 with **Teto
built in**. Android boots in **about a second on a desktop PC** and **about five
seconds on mobile**.

<p align="center">
  <img src="assets/screenshots/desktop-teto.webp" alt="Brawl Stars, Neverness to Everness and Clash of Clans in their own windows on an x86_64 Linux desktop" width="720">
  <br>
  <em>Brawl Stars, Neverness to Everness and Clash of Clans on an x86_64 desktop.
  All three are ARM64 builds, translated by Teto.</em>
</p>

Available as an **early preview** for Arch Linux, Ubuntu, Debian, Fedora, openSUSE
and NixOS on x86_64, and Arch Linux ARM on aarch64. **[Install it](#install-the-preview)** ·
**[Latest release](https://github.com/denialwm/droidloom/releases/latest)**

## Linux runs the system. Android runs apps.

Droidloom is for the Android apps you still need. Everything else is your Linux
system's job, and we keep moving more of it there.

- **The host decides.** Windows, files, sound, cameras, notifications and the
  lock screen follow your Linux system. Android asks; it does not own them.
- **Calls, messages and contacts belong to the host.** They have to work when
  Android is stopped. Droidloom leaves out Android's own phone, messages,
  contacts, calendar, clock, camera and gallery apps, and can give Android apps
  [the host's contacts](docs/desktop-integration.md#contacts).
- **If a program runs on Linux, run it on Linux.** File sharing, phone links and
  sync work better on the host, which is on your network. Android sits behind it
  and takes no connections from outside.
- **Google is optional, and not recommended.** Google apps are a separate
  package, and nothing in Droidloom needs them.
- **Android's system side gets smaller.** Where the host can do a job, it takes
  that job over, until Android keeps only what apps need to run.

So we decline requests to give Android a job the host already does. An app that
does not work, or does not fit in with your desktop, is what we want to hear
about.

Droidloom does not take pull requests. [Contributing](CONTRIBUTING.md) says why,
and how to help.

## Yes, NVIDIA too.

Android's Vulkan runs on your host's NVIDIA driver through
[GPU forwarding](docs/gpu-forwarding.md). OpenGL ES 3.2 runs through ANGLE on
the same path. Droidloom handles Android's texture formats and video buffers;
your GPU does the rendering. Setup enables forwarding automatically on x86_64
when it finds an NVIDIA card. AMD and Intel render natively with Mesa.

Have more than one GPU? `droidloomctl gpu` lists them and lets you choose.

## Boot fast. Get on with it.

Android boots in **about a second on a desktop PC** and **about five seconds on
mobile devices**, with starts as low as **1.5 seconds on Snapdragon 8 Elite
Gen 5**. The first start takes longer while Android prepares its data and
verifies images.

Droidloom runs Android's own userspace—ART, Binder, Zygote and system_server—on
your Linux kernel, in its own namespaces. Apps show up in `htop` as ordinary
processes. Start the runtime with `droidloomctl start`, then launch apps from
your desktop.

## Windows that know how to behave.

Every Android task gets its own Android display, sized to its own Wayland
window. Your compositor sees the app's actual bounds and owns its decorations.
Tile it, snap it, resize it, move it between workspaces. Android lays the app
out at the new size, and input goes to that app's display.

Desktop mode opens phone-sized windows and remembers each app's size. Mobile
mode fills the screen. Choose per app; density follows the output the window
is on.

<p align="center">
  <img src="assets/screenshots/whatsapp.png" alt="WhatsApp running in a separate Linux desktop window through Droidloom, with its Android process visible in the terminal below" width="640">
</p>

## Your system. All the way through.

- **Your launcher.** Android apps appear with their names and icons, updated
  as you install and remove them.
- **Your clipboard.** Text, links, HTML, images and copied files move both ways
  between Android and Linux apps, where the receiving app supports the format.
- **Your notifications.** Android notifications use the desktop notification
  service. Clicks and actions open the app; dismissing one on the desktop
  clears it in Android.
- **Your files.** Android's Download, Pictures, Documents, Music and Movies
  are your Linux folders, shared automatically. Files saved on Linux appear
  in Android's gallery and file pickers.
- **Your keyboard.** Text fields use the compositor's input method through
  `zwp_text_input_v3`. Android never draws a keyboard of its own, and Android
  keyboard apps are not supported: one you select in Android stays invisible.
  Restarting Droidloom selects the host's keyboard again.
- **Your audio.** Sound goes through PipeWire, with loudness controlled by the
  host mixer. The microphone stays off until you allow it.
- **Your fingerprints.** Android biometric requests use fingers already
  enrolled with the host's `fprintd`. On Denial, the compositor lights and marks
  the sensor as it does on the lock screen.
- **Your lock screen.** Android follows the host session's lock state through
  logind, locking Keystore keys that require an unlocked device.
- **Your cameras and haptics.** On phones running Phonewave, Android apps take
  photos and previews with the phone's cameras through its camera service,
  `braun`, and vibrate through its haptics service, `hapticd`. Elsewhere,
  Android apps can use your webcams through the desktop's Camera portal and
  PipeWire, on any compositor, once you turn on **Webcams** in Droidloom's
  window (off by default); a webcam plugged in while Droidloom runs shows up
  in Android, and one unplugged goes away.
- **Your tools.** `droidloomctl logs` and `droidloomctl crashes` work without
  sudo, even during boot. Back up all Android storage to one file with
  `droidloomctl backup`.

## ARM games. Desktop GPU.

The x86_64 image ships [Teto](https://github.com/denialwm/teto), an open-source
ARM64 translator based on Android's Berberis. ARM-only apps and games can run
on your desktop PC with the translator already installed. Android's framework
and graphics drivers stay native; Teto handles the ARM64 app code. On aarch64,
apps run natively.

Apps run during development include WhatsApp, Telegram, Discord, Firefox,
TikTok, Google Play, Arknights, Arknights: Endfield, Brawl Stars, Clash of Clans
and Neverness to Everness. Google Play comes with one flag at install:
`sh install.sh --gapps`.

## Fast frames. Less wasted work.

- **Shared buffers, explicit sync.** App buffers reach Wayland as DMA-BUFs,
  with `linux-drm-syncobj` fences. Android gets a buffer back after the
  compositor has finished reading it.
- **Skip a render where it counts.** On Denial, eligible layers go straight
  to the compositor, skipping SurfaceFlinger's intermediate composition.
  Unsupported scenes keep the normal composition path. NVIDIA forwarding
  renders in VRAM and copies finished window frames into shared buffers.
- **Draw on the compositor's clock.** On Denial, frame grants tell Android
  when to draw for the next refresh. Idle apps stop requesting frames, and
  minimized apps stop drawing.
- **Spend CPU time on the right work.** Android's frame hints raise CPU
  performance floors while drawing; background work uses efficiency cores
  where the host exposes them.
- **Keep hardware ownership on Linux.** Android gets the graphics devices
  its rendering backend needs. The host keeps control of the display and
  physical input devices. See the [architecture](docs/architecture.md) for
  the details.

These are some of the reasons Droidloom exists. For the comparison with
Waydroid, including shared features and where Waydroid is ahead, see
**[Why not Waydroid?](https://denialwm.org/droidloom.html#waydroid)**.

## Any Wayland compositor.

Droidloom needs only standard protocols: `xdg-shell` and `linux-dmabuf` v4.
Where the compositor offers `linux-drm-syncobj`, frames carry explicit sync
fences; where it does not, the fences ride on the DMA-BUFs themselves. It has
been tested on Hyprland and [Denial](https://github.com/denialwm/denial).

A compositor can do more through optional, product-neutral protocols.
Denial implements the following, and any compositor can:

- **Insets** (`denial_insets_v1`): the compositor reports its status bar and
  navigation areas, and apps lay out around them through ordinary
  `WindowInsets`, as on a phone.
- **Frame timeline** (`denial_frame_timeline_v1`): each frame is granted with a
  latch deadline, so Android renders for the exact refresh the compositor will
  show instead of running its own timer.
- **On-screen keyboard** (`denial_text_input_panel_v1`): Android's show and
  hide keyboard requests drive the compositor's on-screen keyboard.

Their contracts are in [docs/contracts](docs/contracts).

<p align="center">
  <img src="assets/screenshots/pad-endfield.webp" alt="Arknights: Endfield and Arknights tiled next to htop on a OnePlus Pad 4 running Denial" width="720">
  <br>
  <em>Arknights: Endfield and Arknights next to htop on a OnePlus Pad 4 running
  Denial. htop lists the game as an ordinary Linux process.</em>
</p>

## Install the preview

Follow the **[step-by-step installation guide](docs/INSTALL.md)**, including
first-time setup and **[installing APKs](docs/INSTALL.md#5-install-an-apk)**.

On Arch Linux, Ubuntu, Debian, Fedora, openSUSE or Arch Linux ARM ([NixOS has a
flake](docs/INSTALL.md#nixos)):

```console
curl -fLO https://denialwm.github.io/droidloom/install.sh
less install.sh
sh install.sh --gapps
droidloomctl start
```

1. `sh install.sh --gapps` adds Droidloom's repository to your package manager
   and installs Droidloom with Google apps: Play Store, Play services and Google
   Services Framework. Leave out `--gapps` for Droidloom alone. It asks for
   administrator access and keeps your package manager's confirmation; on Arch
   that is a full system upgrade. The repositories for Arch, Ubuntu, Debian,
   Fedora and openSUSE are signed with the same key. Updates, Google apps included, arrive
   with your normal system updates.
2. Already installed without Google apps? Install the `droidloom-gapps` package.
   They turn on by themselves if Android has never started yet; otherwise
   they need fresh Android storage
   ([how](docs/INSTALL.md#google-apps)).
3. From your normal Wayland desktop terminal, run `droidloomctl start`. First start
   requests administrator authentication to create Android data, runtime
   configuration and the system-service permission. The guide includes an explicit
   setup command if the authentication prompt is unavailable.
4. Try `droidloomctl launch com.android.settings`, then install your APKs with
   `droidloomctl install /path/to/application.apk`.

After that first start, Droidloom starts with your session. Launching an app does
not start a stopped runtime.

## Nix Flake

This is the upstream Droidloom source tree plus a Nix flake in `flake.nix` and
`nix/`. The Droidloom sources are **not modified**; every NixOS adaptation
lives in the flake (generated configuration, tmpfiles, systemd units, the APK
file association, and compat symlinks).

### What is built from source, and what is not

| Part | How it is provided | Why |
| --- | --- | --- |
| Host binaries (`droidloomd`, `droidloomctl`, the Wayland presenter, the application catalog, the audio/GPU/device brokers, the doctor, and all developer tools) | **Built from source** (`nix/host-package.nix`, the full 45-crate Cargo workspace, `Cargo.lock` pinned). The package also installs the desktop integration files the pacman runtime package ships: both polkit actions (`org.droidloom.confirm-credential`, `org.droidloom.setup`), the Denial widget-provider entry, the "Android" desktop directory and the applications menu | Ordinary Rust; Nix builds it reproducibly |
| Android system partitions (`system.img`, `system_ext.img`, `product.img`) | **Pinned prebuilt** release packages (`nix/prebuilt-packages.nix`) | Upstream itself consumes these as pinned AOSP CI artifacts (`android/manifest/source-lock*.json`), and rebuilding the vendor partition requires a pinned AOSP 17 Soong build (227 sparse projects, its own toolchains, ~120 GiB disk, multi-hour builds) |
| Android components (patched SurfaceFlinger, Composer, HALs, SystemUI, IME, native bridge) | **Pinned prebuilt** (inside the release image package, verified at build time) | Same pipeline as above |
| Android data | **Not packaged** — created on the host filesystem under `/var/lib/droidloom` at runtime | Upstream design: no writable disk images |
| Droidloom's window (`droidloom-gui`, release 68) | **Built from source** (`nix/gui-package.nix`, the separate `gui/` workspace, with `denial-apps` and `gpui` fetched at the commits `gui/SOURCE_LOCK.json` pins). Installs `droidloom-gui`, `org.droidloom.Droidloom.desktop`, and `SOURCE_LOCK.json` | Nix reproduces the sibling-checkout layout `gui/tool` builds in, from `gui/Cargo.lock` pinned git dependencies; no network is needed during the build |
| Optional service add-ons (`droidloom-gapps`, `droidloom-microg`) | **Pinned prebuilt** (`pkgs.droidloom-gapps` / `pkgs.droidloom-microg`); the add-on directory is extracted from upstream's release package | Opaque vendor partition images built from pinned LiteGapps / microG releases; upstream publishes them as packages with their own versions |
| DMA-BUF system heap (`droidloom-dma-heap`) | **Built from source** against `boot.kernelPackages` (`packaging/nixos/dma-heap.nix`, upstream's NixOS module) | NVIDIA GPUs need the system heap the NixOS kernel leaves out; upstream ships the kernel module source for exactly this case |

Every artifact is hash-pinned:

- the pacman release packages in `nix/droidloom-packages.json` (regenerate
  with `nix/update-prebuilt-hashes.sh`), each of the six components
  (`runtime`, `image`, `base`, `gui`, `gapps`, `microg`) at the version
  Droidloom currently publishes for it — the image and runtime follow the
  release, the base partitions stay at their last rebuild (Droidloom does
  not republish them with every release, and upstream's own NixOS packaging
  pins them the same way), and the add-ons carry their own upstream versions,
- the three base partitions are re-verified inside the build against the
  hashes Droidloom publishes in its `base.json` manifest,
- the upstream source tree is pinned by this repository's git history.

### Quick start

Add this flake as an input, enable its overlay, and configure the module:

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
            user = "alice";           # explicit uid required (see below)
            # graphicsBackend = "forwarding";
            # gpu = "0000:04:00.0";   # NVIDIA GPU forwarding
          };
        })
      ];
    };
  };
}
```

Then:

```console
$ nixos-rebuild switch --flake .#myhost
$ droidloomctl start          # as the desktop user, without sudo
$ droidloomctl launch com.android.settings
```

`droidloomctl start` performs the same session orchestration as upstream:
it writes `%t/droidloom/session.env`, imports the session environment into
the user manager, and starts `droidloom.service`. The user unit starts
`droidloomd.service` through polkit (authorized for the configured user
only), the presenter reports readiness to systemd, and the cell is started
once the presenter is live.

### Module options

| Option | Default | Description |
| --- | --- | --- |
| `services.droidloom.enable` | `false` | Enable the runtime, units, and configuration |
| `services.droidloom.package` | `pkgs.droidloom` | Host package (from this flake's overlay, or set explicitly) |
| `services.droidloom.imagePackage` | `pkgs.droidloom-android` | Activated Android tree (base partitions + vendor partition + components) |
| `services.droidloom.guiPackage` | `pkgs.droidloom-gui` | Droidloom's window (`droidloom-gui`) and its desktop launcher |
| `services.droidloom.user` | — | Desktop user who owns the cell. **Must have an explicit `uid`** (NixOS assigns auto-allocated UIDs only during activation, but the cell specification embeds the UID at evaluation time) |
| `services.droidloom.dataDir` | `/var/lib/droidloom/users/<uid>/data` | Host directory with Android's direct `data/` and `metadata/` |
| `services.droidloom.renderNode` | `/dev/dri/renderD128` | The only DRM render node exposed to Android |
| `services.droidloom.graphicsBackend` | `"drm"` | `drm`, `drm_dma_heap`, `kgsl_dma_heap`, or `forwarding` (NVIDIA) |
| `services.droidloom.gpu` | `null` | PCI address of the forwarded GPU; required for `forwarding` |
| `services.droidloom.gapps` | `null` | Google apps add-on tree — set to `pkgs.droidloom-gapps` for the pinned release add-on, or use a tree from the upstream `droidloom-gapps` tool. May only join a cell whose Android data has never booted; mutually exclusive with `microg` |
| `services.droidloom.microg` | `null` | microG add-on tree — set to `pkgs.droidloom-microg` for the pinned release add-on, or use `droidloom-gapps build-microg`. Mutually exclusive with `gapps`; also requires fresh Android data |
| `services.droidloom.dmaHeap` | `true` when the NVIDIA driver is selected | Ensure the DMA-BUF system heap (`/dev/dma_heap/system`) is loaded for NVIDIA GPUs: load the kernel's own `system_heap` module when available, otherwise insmod the module built from `packaging/nixos/dma-heap.nix` against `boot.kernelPackages`; when enabled, `boot.kernelModules` does not request the in-tree `system_heap` |
| `services.droidloom.isolatedRoot` | `false` | Make Android's root an ordinary host user (`isolated_root` in `cell.json`, release 75). Needs Linux 6.9+ with BPF fs delegation and an idmapped-mount-capable data filesystem |
| `services.droidloom.hostContacts` | `false` | Give Android the host's vCard contacts (`host_contacts` in `cell.json`, release 75), read from `$XDG_DATA_HOME/contacts` or `$HOME/.local/share/contacts` |
| `services.droidloom.autoStart` | `false` | Link the session into `graphical-session.target` |
| `services.droidloom.enableUsrBinCompat` | `true` | Create the `/usr/bin` compat symlinks (see below) |
| `services.droidloom.cellSpec` | `{ }` | Extra attributes merged into the generated `cell.json` (validated by `CellSpec`, unknown fields rejected) |

The module asserts that `security.polkit.enable` is on, that the configured
user exists with an explicit UID, that `gpu`/`graphicsBackend` agree, and that
`gapps`/`microg` are not both set. It warns when the user is not in the `video`
group (the presenter opens the render node directly).

### How the NixOS adaptation works

#### Generated configuration

`/etc/droidloom/cell.json` is generated at evaluation time from the upstream
template `packaging/cell-spec-x86_64-u1000.json` (the same file the upstream
packaging pipeline ships as `cell-template.json`), with:

- `host_uid`, `data_dir`, `runtime_dir`, `denial_socket` set from the module
  configuration,
- every packaged path rewritten into the store: `/usr/lib/droidloom/current`
  and `/usr/lib/droidloom/storage` point into the image package's tree, and
  `image_dir`/`vendor_image` point into the merged image directory. The
  rewrite runs after `cellSpec` is merged, so overrides written in template
  style keep working,
- `isolated_root` and `host_contacts` set from the module options (both
  default to `false`, as upstream), alongside `gapps_dir` when an add-on is
  configured. The template's `android_file_overrides` entries carry
  `only_with: "host_contacts"`, so the packaged ContactsProvider.apk is
  mounted only when `hostContacts` is enabled.

`/etc/droidloom/runtime.env` carries the render node, exactly as the upstream
root helper writes it. Release 75 removed `DROIDLOOM_HOST_PEER_PID/UID/GID`
when `isolated_root` arrived; the presenter no longer compares peer IDs.
When `graphicsBackend` is `forwarding`, `DROIDLOOM_GPU` is exported for the
GPU server.

`/etc/polkit-1/rules.d/49-droidloom.rules` authorizes only the configured
desktop user to start and stop `droidloomd.service` (used by the user
unit's `ExecStartPre`/`ExecStopPost`).

The host package installs the rest of the pacman runtime package's desktop
integration files:

- `share/polkit-1/actions/org.droidloom.confirm-credential.policy` (release
  74): the polkit action `org.droidloom.confirm-credential` the supervisor
  asks for, as root, when Android wants the device credential confirmed and
  the desktop has no Denial sheet. When it is missing, the request fails and
  Android keeps the lock; with it, the session's polkit agent asks for the
  user's own password. On a bare wlroots compositor without a polkit agent
  no dialog appears — run one (for example `polkit_gnome`) or open Droidloom
  from Denial.
- `share/polkit-1/actions/org.droidloom.setup.policy`: the polkit action for
  setup tasks, with its `org.freedesktop.policykit.exec.path` rewritten to the
  store's `droidloom-package-helper`.
- `share/denial/widget-providers/droidloom/provider.json` (release 68): the
  Denial widget-provider entry. Its `exec` is rewritten to the store's
  `droidloom-wayland` (the pacman package points it at `/usr/bin`). The
  module adds `environment.pathsToLink = [ "/share/denial" ]` so it lands in
  `/run/current-system/sw/share/denial/widget-providers/`.
- `share/desktop-directories/droidloom.directory` and
  `etc/xdg/menus/applications-merged/droidloom.menu`: the "Android" desktop
  category and the XDG menu grouping Droidloom's Android apps under it. The
  module installs the menu into `/etc/xdg/menus/applications-merged/` and links
  `/share/desktop-directories` into the system profile.

On purpose, the module does **not** create `/usr/share/droidloom/package.json`
(the pacman-ownership marker). Its absence puts `droidloomctl` into the
upstream "source installation" mode: it skips the pacman helper entirely and
drives the systemd units directly.

#### systemd units

The system service `droidloomd.service` and the user session units mirror
`packaging/systemd/` with store paths, including:

- `Delegate = "memory pids"` and `DelegateSubgroup = "supervisor"` on
  `droidloomd` — NixOS attaches its own accounting programs to the unit's
  cgroup by default, which breaks Android's netd BPF attaches; the upstream
  unit comment calls this out, and the module keeps the delegation,
- socket-activated user endpoints for audio and media volume, GPU
  forwarding, and the device broker (`audio.sock`, `volume.sock`,
  `gpu.sock`, `haptics.sock`, `camera.sock`, `fingerprint.sock`,
  `credential.sock`, `location.sock`, `brightness.sock`, `contacts.sock`
  (release 75; bound into Android only when `hostContacts` is enabled)),
- `ConditionEnvironment = "!XDG_SESSION_TYPE=x11"` and
  `After = graphical-session.target` on the presenter unit, as upstream
  ships them since release 60,
- `Requires = droidloom-audio.socket droidloom-gpu.socket
  droidloom-devices.socket` on the presenter unit (release 65): Android
  holds each socket file bound in at start, so restarting a socket unit
  restarts the cell with it instead of leaving Android on a dead socket,
- `ExecStartPre = "+…/droidloom-gpu-server --prepare-devices"` on the GPU
  server unit (release 65): the `+` lets NVIDIA's driver create its device
  files once without `NoNewPrivileges`, so forwarding works on a fresh boot,
- the crash-recovery unit with its 5-minute circuit breaker,
- `restartIfChanged = false` on `droidloomd` and the presenter, as upstream's
  NixOS module sets it: a `nixos-rebuild switch` must not tear down a running
  Android session. An update applies when Droidloom is stopped and started
  again.

The daemon is not enabled at boot (upstream default); the user session
starts it on demand. The module also enables `services.pipewire` with
`lib.mkDefault true`, as upstream's NixOS module does: the audio broker
speaks PipeWire, and the default keeps an explicit choice intact.

#### Android storage

`systemd.tmpfiles.rules` creates the storage layout with the exact
ownership and modes the supervisor validates: root-owned ancestors with no
group/other write bits (`/var/lib/droidloom`, `users/`, and `users/<uid>`
at 0755, as the upstream helper creates them), the `data_dir` itself private
(0700, root), and its direct `data/` and `metadata/` directories at 0755
(Android's system services must traverse `/metadata` before init adjusts
anything below it). `users/<uid>` is traversable so the presenter, running
as the desktop user, can read the root-owned 0644 `keep-running-v1.json`
the daemon writes there for the "keep running when hidden" setting (release
68).

#### `/usr/bin` compatibility symlinks

The Droidloom binaries reference a few paths under `/usr/bin` as compile-time
constants. NixOS leaves `/usr/bin` empty, so the module creates declarative
symlinks (toggle with `enableUsrBinCompat`; every entry cites the
referencing source file in `nix/module.nix`):

| Path | Provided by | Referenced by |
| --- | --- | --- |
| `/usr/bin/env` | coreutils | ADB bridge: the ADB server template `env -i PATH=… adb start-server` |
| `/usr/bin/adb` | android-tools | ADB bridge: resolved from that fixed `PATH`, not from the daemon's |
| `/usr/bin/droidloomctl` | host package | `Exec`/`TryExec` of the XDG desktop entries `droidloom-applications` writes |

Everything else Droidloom runs (`systemctl`, `systemd-run`, `timeout`,
`nsenter`, `ip`, `mount`, …) is invoked by bare name and resolved from the
PATH the daemon or the user unit is given, so it needs no `/usr/bin` entry.

On purpose there is no `/usr/bin/droidloom-update`: `droidloomctl update`
ships system content through pacman, which the Nix store owns.

#### External tools on the daemon's PATH

`droidloomd.service` adds `iproute2`, `nftables`, `iptables`, `util-linux`,
`e2fsprogs`, `rsync`, `coreutils`, `gnutar`, `zstd`, `android-tools`,
`systemd`, and `kmod` to its PATH for the bare-name invocations in the
supervisor (netns/veth setup, nft rules, storage migration, backups, module
loading in development mode). The user units get `coreutils`, `util-linux`,
`systemd`, and the system profile, which is what `droidloomctl` and its
diagnostics paths call.

### First run and usage

```console
$ droidloomctl start        # polkit prompt on the very first start only
$ droidloomctl applications # XDG launchers exported from Android
$ droidloomctl install app.apk
$ droidloomctl launch com.example.app
$ droidloomctl status | logs | crashes | dpi | window-mode | backup | stop
```

Enable autostart by either `services.droidloom.autoStart = true;` or the
upstream `systemctl --user enable droidloom.service`.

### Differences from the Arch packages

- **Updates happen through Nix**, not pacman. Fast-forward this repository
  to the new upstream release, run `nix/update-prebuilt-hashes.sh` to re-pin
  the published packages, commit, and `nixos-rebuild switch`. Stop Droidloom
  first (`droidloomctl stop`): the pacman pre-transaction hook does the same
  check, but there is no hook to run it for you.
- `droidloomctl gpu`, `isolation`, and `contacts` (release 75) report that
  they need the installed pacman package, because they rewrite root-owned
  configuration through the helper. Set
  `services.droidloom.graphicsBackend`/`gpu`, `isolatedRoot`, and
  `hostContacts` in the module configuration and rebuild instead. Unlike
  the helper, the module does not pre-check the kernel and data filesystem
  when `isolatedRoot = true`; the supervisor reports the reason if the host
  cannot support it.
- `droidloomctl update` is intentionally inert: system content is owned by
  the Nix store.
- `droidloomctl reset-data` (release 68) refuses with "reset-data needs the
  installed package": it delegates to the pacman helper, which is not
  reachable here. Move `dataDir` in the module configuration (or delete the
  private `data_dir` directory after stopping Droidloom) to start on fresh
  storage.
- The root helper (`droidloom-package-helper`) is not reachable: its entry
  point `/usr/lib/droidloom/droidloom-package-helper` does not exist here
  (there is no pacman package to install it), and the module performs the
  helper's work declaratively anyway, so `droidloomctl start` never invokes
  it.
- `droidloom-gui` ("Droidloom's window", release 68) is packaged here
  (`nix/gui-package.nix`) and installed as `services.droidloom.guiPackage`:
  it is the same front end upstream ships, built from the `gui/` workspace
  against the gpui and denial-apps commits `gui/SOURCE_LOCK.json` pins. As on
  the pacman installation, its Webcams switch is hidden when braun serves the
  cameras (not installed here, so the switch is available).
- Optional Google apps / microG add-ons are available as `pkgs.droidloom-gapps`
  and `pkgs.droidloom-microg` (from this flake's overlay). Set
  `services.droidloom.gapps = pkgs.droidloom-gapps;` (or `.microg`) before the
  cell's first start; both replace Android's service add-on images and are
  mutually exclusive.
- On NVIDIA GPUs, `services.droidloom.dmaHeap` (on by default with the NVIDIA
  video driver) makes sure `/dev/dma_heap/system` exists before Droidloom
  starts: it loads the kernel's own `system_heap` module when available (for
  example cachyos kernels with `CONFIG_DMABUF_HEAPS_SYSTEM=m`), and otherwise
  insmods upstream's DMA-BUF system heap module built against the configured
  kernel. When `dmaHeap` is off, `boot.kernelModules` requests `system_heap`
  directly.

### Updating the prebuilt package pins

```console
$ ./nix/update-prebuilt-hashes.sh            # current published versions
$ ./nix/update-prebuilt-hashes.sh --verify   # also download and hash each package
```

The script reads the pacman repository database Droidloom publishes per
architecture (`droidloom/{arch}/droidloom.db`), which names the version and
SHA-256 of every component, and copies the per-partition hashes from the
published `base.json`. It warns when `packaging/arch/version.json` and the
published runtime disagree, so run it after fast-forwarding this tree to a
new release. Review the diff of `nix/droidloom-packages.json`, then rebuild.

### Nix development

```console
$ nix develop          # Rust toolchain + the build-time native dependencies
$ nix build .#droidloom
$ nix build .#droidloom-gui
$ nix build .#droidloom-android
$ nix build .#droidloom-gapps .#droidloom-microg
$ nix build .#droidloom-dma-heap
$ nix flake check
```

Inspection of the generated configuration without building a system:

```console
$ nix eval --raw '.#nixosConfigurations.test.config.environment.etc."droidloom/cell.json".text'
```

Build-time native dependencies, for reference:

- `pkg-config` + `pipewire` — `droidloom-audio`'s build script compiles a
  small PipeWire client against `libpipewire-0.3`, and since release 68
  `droidloom-devices`' build script compiles the webcam PipeWire C adapter
  against the same headers
- `glslang` — `droidloom-gpu-server`'s build script compiles the ETC2/ASTC
  compute shaders
- `mesa` — libgbm for the presenter (the `gbm` crate's default
  `import-wayland` feature also needs `wayland-server.pc`, hence `wayland`)
- `libglvnd` — EGL/GLESv2 for `droidloom-dmabuf-probe`

`drm-ffi`/`drm-sys` and the Wayland client stack are pure Rust here; no
libdrm or libwayland headers are needed for them.

### Nix limitations

- Upstream preview semantics apply: the cell runs without a user namespace,
  so Android UIDs are host UIDs (that is why `AID_SYSTEM` is 1000), and
  the Droidloom threat model does not claim VM-grade isolation.
- One desktop user per host (the upstream pacman setup is single-user too).
- The full Android image cannot yet be built inside the Nix sandbox; see
  "What is built from source" above.

## Use Droidloom

```console
droidloomctl start                      # or: droidloomctl start --mode mobile
droidloomctl applications
droidloomctl install ~/Downloads/app.apk
droidloomctl launch com.android.settings
droidloomctl window-mode windowed --width 900 --height 1200 --package org.mozilla.firefox
droidloomctl dpi 160
droidloomctl renderer opengl            # automatic, opengl or vulkan
droidloomctl logs com.whatsapp -n 500
droidloomctl crashes
droidloomctl google-id                  # when the Play Store says "not certified"
droidloomctl backup ~/android-backup.tar.zst
droidloomctl stop
```

`install` updates an app that is already installed and keeps its data.
`renderer` chooses how apps draw. Automatic uses Vulkan where the GPU meets its
requirements; OpenGL helps an app that draws wrong under Vulkan. Apps take it
when they next start. `backup` writes all of Android's storage to one file, and `sudo droidloomctl
restore FILE` puts it back ([details](docs/INSTALL.md#back-up-and-restore-android)). See
[desktop integration](docs/desktop-integration.md) for windows, clipboard,
notifications and diagnostics.

## Build it yourself

The **[build guide](docs/BUILDING.md)** covers prerequisites, disk space and package
checks. One Rust command builds the modified Android components, host binaries
and both pacman packages, without host sudo:

```console
cargo run --locked -j 1 -p droidloom-package -- build
```

Add `--architecture aarch64 --sysroot PATH` to cross-build the aarch64 packages
on the same x86_64 machine.

## Development

- [Documentation](docs/README.md): architecture, desktop integration and contracts.
- [Tools](tools/README.md): package builder, source updater and specialist helpers.
- `runtime/`: supervisor, CLI, application catalog and installation support.
- `graphics/`: Wayland presenter, input, Composer and private host transport.
- `android/`: Android components, patches and pinned upstream inputs.
- `protocol/`: the private Android-to-host wire protocol.
- `packaging/`: pacman metadata, service units and lifecycle integration.
- [`gui/`](gui/README.md): Droidloom's own window, an optional build of its own
  on GPUI; Droidloom's build never reads it.

Run `cargo check --locked --workspace -j 1` to check host Rust code. This does not
build Android or install anything. Generated sources, images and packages are
not tracked in Git.

Droidloom's original code is **GPL-3.0-or-later**. See [LICENSE](LICENSE),
[the complete GPLv3 text](LICENSES/GPL-3.0-or-later.txt) and
[third-party licenses](THIRD_PARTY.md). The packaging files added by the Nix
flake (`flake.nix`, `nix/`, `.github/`) follow the same license; the Android
base partitions carry their own Android licensing, documented in the upstream
packages' notices.
