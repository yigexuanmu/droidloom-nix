# NixOS integration for Droidloom.
#
# This module reproduces, declaratively, everything the upstream pacman
# installation and its root helper (droidloom-package-helper) do at first
# start:
#
#   - /etc/droidloom/cell.json        generated from packaging/cell-spec-*.json
#                                     with all /usr/lib/droidloom paths
#                                     rewritten into the Nix store
#   - /etc/droidloom/runtime.env      presenter/GPU-server environment
#   - /etc/polkit-1/rules.d/49-droidloom.rules  authorizes the desktop user
#                                     to start/stop droidloomd.service
#   - Android data directories under /var/lib/droidloom with the exact
#     ownership and modes the supervisor validates (host_storage::check_parent
#     requires root-owned ancestors without group/other write bits, and
#     host_storage::validate requires direct data/ and metadata/ directories)
#   - the desktop integration files the host package lays out for the pacman
#     runtime package: the org.droidloom.confirm-credential and
#     org.droidloom.setup polkit actions, the Denial widget-provider entry,
#     and the "Android" XDG desktop directory and applications menu (linked
#     into the system profile by /share/polkit-1 and pathsToLink below)
#   - the droidloomd system service and the user session units from
#     packaging/systemd, with ExecStart paths pointing into the store
#   - the `droidloom-install-apk.desktop` entry from packaging/arch and its
#     MIME registration, so an .apk installs with a double-click (release 63)
#   - `droidloom-gui` ("Droidloom's window", release 68) and its desktop
#     launcher, built from the separate gui/ workspace
#   - /usr/bin compat symlinks for the paths the binaries hardcode at
#     compile time (no source modification; see usrBinCompat)
#
# On purpose this module does NOT create /usr/share/droidloom/package.json
# (the pacman-ownership marker). Its absence makes droidloomctl run in
# "source installation" mode: droidloomctl start skips the helper entirely
# and talks to the systemd units directly, which is the correct behavior on
# a declarative system.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.droidloom;

  # The Droidloom binaries (from this flake, or the overlay, or set explicitly).
  droidloom = cfg.package;
  # The activated Android tree (base partitions + vendor partition + components).
  bundle = cfg.imagePackage;
  # The DMA-BUF system heap kernel module for NVIDIA GPUs, built against the
  # configured kernel (upstream packaging/nixos/dma-heap.nix). Lazy: only
  # evaluated when cfg.dmaHeap is true.
  dmaHeap = config.boot.kernelPackages.callPackage ../packaging/nixos/dma-heap.nix { };

  user = config.users.users.${cfg.user};
  uidStr = toString user.uid;

  # Android's writable state lives directly on the host filesystem below this
  # directory (data/ and metadata/ are bind mounted into the cell).
  dataDir = if cfg.dataDir != null then toString cfg.dataDir else "/var/lib/droidloom/users/${uidStr}/data";

  # The privileged daemon and the session commands must find the external
  # tools they invoke by bare name (netns/veth setup, nft rules, storage
  # migration, backups, adb).
  daemonPath = with pkgs; [
    iproute2
    nftables
    iptables
    util-linux
    e2fsprogs
    rsync
    coreutils
    gnutar
    zstd
    android-tools
    systemd
    # The supervisor's development mode loads modules for the cell.
    kmod
  ];

  # Cell specification template for the x86_64 desktop profile. The aarch64
  # template only differs in architecture-specific library overrides and the
  # development sample user; both schemas are validated by CellSpec
  # (deny_unknown_fields) at runtime, and the x86_64 one is the shape the
  # official pacman package ships as cell-template.json.
  cellTemplate = builtins.fromJSON (
    builtins.readFile ../packaging/cell-spec-x86_64-u1000.json
  );

  # The supervisor resolves these mount sources at cell construction time.
  # The template ships the upstream FHS layout (/usr/lib/droidloom/...); on
  # NixOS those files live in the store, so every template path is rewritten
  # to its bundle location. Only the three prefixes below appear in the
  # template.
  bundleCurrent = "${bundle}/usr/lib/droidloom/current";
  bundleStorage = "${bundle}/usr/lib/droidloom/storage";
  bundleImages = "${bundle}/usr/lib/droidloom/images";
  rewritePath = path: builtins.replaceStrings
    [
      "/usr/lib/droidloom/current"
      "/usr/lib/droidloom/storage"
      "/var/lib/droidloom/images/current"
    ]
    [ bundleCurrent bundleStorage bundleImages ]
    path;

  # runtime.env, byte-for-byte what droidloom-package-helper's environment()
  # writes (release 75 dropped the DROIDLOOM_HOST_PEER_* variables when
  # isolated_root arrived and the presenter no longer compares peer IDs):
  # the single DRM render node exposed to Android, plus the GPU-server
  # settings when forwarding is selected.
  runtimeEnv = lib.concatStringsSep "\n" (
    [
      "DROIDLOOM_RENDER_NODE=${cfg.renderNode}"
    ]
    ++ lib.optionals (cfg.graphicsBackend == "forwarding") [
      "DROIDLOOM_GPU=${cfg.gpu}"
      # droidloom-gpu-server dlopens libvulkan.so.1. Upstream installs the
      # loader into /usr/lib, which systemd user units always search; NixOS
      # has no /usr/lib, so point the loader at the nixpkgs Vulkan loader,
      # which scans /run/opengl-driver for the vendor ICD.
      "LD_LIBRARY_PATH=${lib.makeLibraryPath [ pkgs.vulkan-loader ]}"
    ]
  ) + "\n";

  # The polkit rule droidloom-package-helper would write: the desktop user may
  # start and stop droidloomd.service (the user unit's ExecStartPre/ExecStopPost).
  polkitRule = ''
    // Generated for Droidloom's configured desktop user.
    polkit.addRule(function(action, subject) {
      if (action.id === "org.freedesktop.systemd1.manage-units" && subject.user === ${builtins.toJSON cfg.user} && action.lookup("unit") === "droidloomd.service" && (action.lookup("verb") === "start" || action.lookup("verb") === "stop")) return polkit.Result.YES;
    });
  '';

  # The generated cell specification. Order matters: the template is patched
  # with machine values, user overrides are merged in, and only then are the
  # packaged paths rewritten into the store (so overrides that reference the
  # documented /usr/lib/droidloom layout keep working).
  cellSpec =
    let
      machine = {
        host_uid = user.uid;
        data_dir = dataDir;
        runtime_dir = "/run/droidloom/cells/u${uidStr}";
        denial_socket = "/run/user/${uidStr}/droidloom/native-bridge.sock";
        render_node = cfg.renderNode;
        # The pacman template empties this list; folder sharing is expressed
        # through share_user_folders and per-user overrides.
        shared_storage_directories = [ ];
      };
      graphics = lib.optionalAttrs (cfg.graphicsBackend != "drm") {
        graphics_backend = cfg.graphicsBackend;
      };
      forwarding = lib.optionalAttrs (cfg.gpu != null) {
        gpu = cfg.gpu;
      };
      # CellSpec has one add-on path field (gapps_dir); the supervisor infers
      # the variant (GApps or microG) from the add-on's manifest.json.
      addon = if cfg.gapps != null then cfg.gapps else cfg.microg;
      addonSpec = lib.optionalAttrs (addon != null) {
        gapps_dir = toString addon;
      };
      choices = {
        isolated_root = cfg.isolatedRoot;
        host_contacts = cfg.hostContacts;
      };
      merged = lib.recursiveUpdate
        (cellTemplate // machine // graphics // forwarding // addonSpec // choices)
        cfg.cellSpec;

      rewriteOverride = override: override // { source = rewritePath override.source; };
    in
    merged
    // {
      image_dir = rewritePath merged.image_dir;
      vendor_image = rewritePath merged.vendor_image;
      android_init = lib.mapNullable rewritePath (merged.android_init or null);
      android_file_overrides = map rewriteOverride (merged.android_file_overrides or [ ]);
      android_runtime_directories = map rewriteOverride (merged.android_runtime_directories or [ ]);
    };

  # Release 63 opens APK files with a double-click: the pacman package installs
  # packaging/arch/droidloom-install-apk.desktop (tools/droidloom-update/
  # src/package.rs) and the desktop resolves
  # application/vnd.android.package-archive to that entry. NixOS has no such
  # package, so the module ships the same file from `environment.systemPackages`
  # and names it the default handler for the type. NoDisplay=true keeps it out
  # of launchers; the entry only exists to be the file's opener.
  installApkEntry = pkgs.runCommand "droidloom-install-apk" { } ''
    install -Dm644 ${../packaging/arch/droidloom-install-apk.desktop} \
      "$out/share/applications/droidloom-install-apk.desktop"
  '';

  # Symlinks under /usr/bin for the absolute paths the compiled binaries
  # reference. Each entry cites the referencing code. These are created
  # through tmpfiles (declarative); the Droidloom source is not modified.
  #
  # Everything else Droidloom runs is invoked by bare name and resolved from
  # the daemon's PATH (daemonPath) or from the user units' PATH below.
  usrBinCompatRules = [
    # runtime/droidloom-supervisor/src/adb.rs starts the user's ADB server as
    # `/usr/bin/env -i PATH=/usr/bin:/bin:/run/current-system/sw/bin ... adb
    # start-server` through systemd-run, and the ADB bridge itself is looked
    # up in that same fixed PATH. Both programs are found there, never in the
    # daemon's PATH, so both need a link.
    "L+ /usr/bin/env - - - - ${pkgs.coreutils}/bin/env"
    "L+ /usr/bin/adb - - - - ${pkgs.android-tools}/bin/adb"
    # runtime/droidloom-applications/src/lib.rs writes XDG desktop entries
    # whose Exec and TryExec call /usr/bin/droidloomctl (the pacman package
    # installs the binary there). Launchers that honor TryExec (fuzzel) hide
    # every Droidloom entry while the link is missing, and the ones that do
    # not (noctalia) fail to launch.
    "L+ /usr/bin/droidloomctl - - - - ${droidloom}/bin/droidloomctl"
  ];

  userSessionUnits = {
    # The presenter: one Wayland window per Android task. Mirrors
    # packaging/arch/droidloom.service (the variant the pacman package
    # installs) with store paths and without the pacman-only helper call.
    droidloom = {
      description = "Droidloom Android application runtime";
      documentation = [ "https://github.com/denialwm/droidloom" ];
      partOf = [ "graphical-session.target" ];
      # A rebuild must not restart the presenter under a running cell (the
      # Android session goes with it). Upstream's NixOS module does the same:
      # an update applies at Droidloom's next start.
      restartIfChanged = false;
      after = [
        # Release 60 orders the presenter after the session target instead of
        # graphical-session-pre.target, so a late session (a compositor that
        # starts after the target) still gets Droidloom's sockets first.
        "graphical-session.target"
        "droidloom-audio.socket"
        "droidloom-gpu.socket"
        "droidloom-devices.socket"
      ];
      wants = [
        "droidloom-applications.service"
        "droidloom-recovery.service"
      ];
      # Release 65: Android holds each endpoint's socket file, bound in at
      # start. A restarted socket unit makes a new file Android never sees, so
      # the presenter requires its socket units and a socket restart restarts
      # the cell with it (upstream #114).
      requires = [
        "droidloom-audio.socket"
        "droidloom-gpu.socket"
        "droidloom-devices.socket"
      ];
      wantedBy = lib.optionals cfg.autoStart [ "graphical-session.target" ];
      unitConfig = {
        ConditionPathExists = "/etc/droidloom/cell.json";
        # Android's windows need a Wayland compositor (upstream packaging/
        # systemd/user/droidloom.service).
        ConditionEnvironment = "!XDG_SESSION_TYPE=x11";
      };
      environment = {
        # Bare-name calls from droidloomctl (`systemctl`, and `timeout`/
        # `nsenter` on its diagnostics paths) must resolve here as well: the
        # unit runs `droidloomctl start --cell` as ExecStartPost.
        # mkForce: nixos-unstable sets a default environment.PATH on user
        # services (nixos/modules/system/boot/systemd/user.nix); a plain
        # definition conflicts with it at the same priority.
        PATH = lib.mkForce (
          lib.makeBinPath [
            pkgs.coreutils
            pkgs.util-linux
            pkgs.systemd
          ]
          + ":/run/current-system/sw/bin"
        );
      };
      serviceConfig = {
        Type = "notify";
        NotifyAccess = "main";
        Environment = [ "DROIDLOOM_MODE=desktop" ];
        EnvironmentFile = [
          "/etc/droidloom/runtime.env"
          "-%t/droidloom/session.env"
        ];
        ExecStartPre = "/run/current-system/sw/bin/systemctl start droidloomd.service";
        ExecStart = "${droidloom}/bin/droidloom-wayland";
        ExecStartPost = "${droidloom}/bin/droidloomctl start --cell";
        ExecStopPost = [
          # The daemon owns cell teardown: stopping it drains the cell, so no
          # separate `droidloomctl stop --cell` round trip (upstream unit
          # comment: "signal it directly so busy RPCs can cancel").
          "/run/current-system/sw/bin/systemctl stop droidloomd.service"
        ];
        Restart = "on-failure";
        RestartSec = 1;
        TimeoutStartSec = 150;
        TimeoutStopSec = 150;
      };
    };

    droidloom-applications = {
      description = "Droidloom native application catalog and theme";
      partOf = [ "droidloom.service" ];
      after = [ "droidloom.service" ];
      unitConfig.ConditionPathExists = "/etc/droidloom/cell.json";
      environment = {
        # Release 62 gives host links to Android: the catalog writes the
        # launchers that answer mailto:/https: and then renews the folder's
        # handler cache by invoking `update-desktop-database`
        # (runtime/droidloom-applications/src/lib.rs, refresh_link_handlers).
        # That tool is desktop-file-utils; without it on PATH the entries are
        # written but never registered, and the notice on stderr is the only
        # symptom. mkForce for the same reason as the presenter unit below: a
        # plain definition conflicts with nixos-unstable's default
        # environment.PATH on user services.
        PATH = lib.mkForce (
          lib.makeBinPath [
            pkgs.desktop-file-utils
            pkgs.coreutils
          ]
          + ":/run/current-system/sw/bin"
        );
      };
      serviceConfig = {
        ExecStart = "${droidloom}/bin/droidloom-applications";
        Restart = "on-failure";
        RestartSec = 2;
      };
    };

    droidloom-recovery = {
      description = "Droidloom Android cell crash recovery";
      bindsTo = [ "droidloom.service" ];
      partOf = [ "droidloom.service" ];
      after = [ "droidloom.service" ];
      unitConfig = {
        ConditionPathExists = "/etc/droidloom/cell.json";
        StartLimitIntervalSec = 300;
        StartLimitBurst = 5;
      };
      serviceConfig = {
        ExecStartPre = "/run/current-system/sw/bin/systemctl start droidloomd.service";
        ExecStart = "${droidloom}/bin/droidloomctl supervise --cell";
        Restart = "on-failure";
        RestartSec = "5s";
        TimeoutStartSec = 150;
        TimeoutStopSec = 10;
      };
    };

    droidloom-audio = {
      description = "Droidloom host audio broker";
      wants = [ "pipewire.socket" ];
      after = [ "pipewire.socket" ];
      partOf = [ "droidloom.service" ];
      requires = [ "droidloom-audio.socket" ];
      serviceConfig = {
        ExecStart = "${droidloom}/bin/droidloom-audio --socket %t/droidloom/audio.sock";
        EnvironmentFile = "-%h/.config/droidloom/audio.env";
        Restart = "on-failure";
        RestartSec = 1;
        NoNewPrivileges = true;
        RestrictSUIDSGID = true;
        # Filesystem namespacing in a user unit implicitly creates a user
        # namespace that hides Android's audioserver UID from SO_PEERCRED;
        # this cross-UID endpoint must keep the host user namespace, so no
        # Private* sandboxing is applied here (upstream unit comment).
      };
    };

    droidloom-gpu = {
      description = "Droidloom GPU server: Android Vulkan on the host driver";
      partOf = [ "droidloom.service" ];
      requires = [ "droidloom-gpu.socket" ];
      serviceConfig = {
        EnvironmentFile = "/etc/droidloom/runtime.env";
        # Release 65 (#113): NVIDIA's driver creates its device files on first
        # use through setuid nvidia-modprobe, which NoNewPrivileges stops.
        # "+" runs this one preparation step without it, so a fresh boot needs
        # nothing else to have touched the GPU; the server keeps
        # NoNewPrivileges.
        ExecStartPre = "+${droidloom}/bin/droidloom-gpu-server --prepare-devices";
        ExecStart = "${droidloom}/bin/droidloom-gpu-server";
        Restart = "on-failure";
        RestartSec = 1;
        NoNewPrivileges = true;
        RestrictSUIDSGID = true;
      };
    };

    droidloom-devices = {
      description = "Droidloom host haptics, camera, fingerprint, location, brightness and contacts broker";
      partOf = [ "droidloom.service" ];
      requires = [ "droidloom-devices.socket" ];
      serviceConfig = {
        ExecStart = "${droidloom}/bin/droidloom-devices";
        Restart = "on-failure";
        RestartSec = 1;
        NoNewPrivileges = true;
        RestrictSUIDSGID = true;
      };
    };
  };

  userSessionSockets = {
    droidloom-audio = {
      description = "Droidloom private Android audio and media volume endpoints";
      partOf = [ "droidloom.service" ];
      socketConfig = {
        ListenSequentialPacket = [
          "%t/droidloom/audio.sock"
          "%t/droidloom/volume.sock"
        ];
        SocketMode = "0666";
        DirectoryMode = "0700";
        RemoveOnStop = true;
      };
    };

    droidloom-gpu = {
      description = "Droidloom private Android GPU forwarding endpoint";
      partOf = [ "droidloom.service" ];
      listenStreams = [ "%t/droidloom/gpu.sock" ];
      socketConfig = {
        SocketMode = "0666";
        DirectoryMode = "0700";
        RemoveOnStop = true;
      };
    };

    droidloom-devices = {
      description = "Droidloom private Android haptics, camera, fingerprint, credential, location, brightness and contacts endpoints";
      partOf = [ "droidloom.service" ];
      socketConfig = {
        ListenSequentialPacket = [
          "%t/droidloom/haptics.sock"
          "%t/droidloom/camera.sock"
          "%t/droidloom/fingerprint.sock"
          "%t/droidloom/credential.sock"
          "%t/droidloom/location.sock"
          "%t/droidloom/brightness.sock"
          # Release 75: bound into Android only when host_contacts is on.
          "%t/droidloom/contacts.sock"
        ];
        SocketMode = "0666";
        DirectoryMode = "0700";
        RemoveOnStop = true;
      };
    };
  };
in
{
  options.services.droidloom = {
    enable = lib.mkEnableOption "Droidloom, Android applications in native Wayland windows";

    package = lib.mkOption {
      type = lib.types.package;
      description = ''
        The Droidloom host package (droidloomd, droidloomctl, the Wayland
        presenter, and the rest of the host binaries).
      '';
      default = pkgs.droidloom or (throw "services.droidloom: set services.droidloom.package explicitly, or enable the overlay from this flake (overlays.default)");
      defaultText = lib.literalExpression "pkgs.droidloom";
    };

    imagePackage = lib.mkOption {
      type = lib.types.package;
      description = ''
        The activated Android tree (base partitions, vendor partition, and
        Android components) that the supervisor mounts into the cell.
      '';
      default = pkgs.droidloom-android or (throw "services.droidloom: set services.droidloom.imagePackage explicitly, or enable the overlay from this flake (overlays.default)");
      defaultText = lib.literalExpression "pkgs.droidloom-android";
    };

    guiPackage = lib.mkOption {
      type = lib.types.package;
      description = ''
        Droidloom's window (`droidloom-gui`), built from the separate gui/
        Cargo workspace. It talks to /run/droidloom/control.sock and calls
        `droidloomctl` by bare name, so it needs no further configuration.
      '';
      default = pkgs.droidloom-gui or (throw "services.droidloom: set services.droidloom.guiPackage explicitly, or enable the overlay from this flake (overlays.default)");
      defaultText = lib.literalExpression "pkgs.droidloom-gui";
    };

    user = lib.mkOption {
      type = lib.types.str;
      description = ''
        The desktop user who owns the Android cell and runs the Wayland
        presenter. Android writes its data under
        /var/lib/droidloom/users/&#60;uid&#62; with root-owned private parents.
      '';
      example = "alice";
    };

    dataDir = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = ''
        The host directory holding Android's direct data/ and metadata/
        directories. The default is /var/lib/droidloom/users/&#60;uid&#62;/data.
        A custom value must sit below root-owned ancestors that are not
        group- or world-writable (validated by the supervisor at start).
      '';
    };

    renderNode = lib.mkOption {
      type = lib.types.path;
      default = "/dev/dri/renderD128";
      description = ''
        The DRM render node Android renders on. It is the only DRM device
        exposed to the cell.
      '';
    };

    graphicsBackend = lib.mkOption {
      type = lib.types.enum [
        "drm"
        "drm_dma_heap"
        "kgsl_dma_heap"
        "forwarding"
      ];
      default = "drm";
      description = ''
        Graphics pairing for the cell: `drm` for native Mesa rendering on
        AMD/Intel/Adreno/Mali, `drm_dma_heap` for linear system DMA-heap
        images, `kgsl_dma_heap` for Turnip/Zink on KGSL hosts, `forwarding`
        for GPUs without an Android driver (NVIDIA) through
        droidloom-gpu-server. Setting `forwarding` requires `gpu`.
      '';
    };

    gpu = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        The GPU Android renders on, as a PCI address (for example
        "0000:04:00.0"); "auto" is resolved at setup time by the upstream
        helper and is not available here, so state the PCI address. Only
        meaningful with graphicsBackend = "forwarding"; it also exports
        DROIDLOOM_GPU to the GPU server.
      '';
      example = "0000:04:00.0";
    };

    gapps = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = null;
      description = ''
        Optional Google apps add-on (a directory containing manifest.json
        and images/). `pkgs.droidloom-gapps` from this flake's overlay is the
        pinned upstream release add-on; a tree produced by the upstream
        droidloom-gapps tool also works. Google apps can only join a cell
        whose Android data has never booted, so enable this before the first
        start. Mutually exclusive with `microg`.
      '';
    };

    microg = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = null;
      description = ''
        Optional microG add-on (a directory containing manifest.json and
        images/). `pkgs.droidloom-microg` from this flake's overlay is the
        pinned upstream release add-on; a tree produced by the upstream
        `droidloom-gapps build-microg` tool also works. Mutually exclusive
        with `gapps`, and like Google apps it can only join a cell whose
        Android data has never booted.
      '';
    };

    dmaHeap = lib.mkOption {
      type = lib.types.bool;
      default = lib.elem "nvidia" config.services.xserver.videoDrivers;
      defaultText = lib.literalExpression "lib.elem \"nvidia\" config.services.xserver.videoDrivers";
      description = ''
        Build and load the DMA-BUF system heap kernel module that NVIDIA
        GPUs need to share buffers with Android (upstream
        packaging/nixos/dma-heap.nix, built against boot.kernelPackages).
        Enabled by default when the NVIDIA video driver is selected, as in
        upstream's NixOS module. When enabled, `boot.kernelModules` does not
        request the in-tree `system_heap` module instead.
      '';
    };

    isolatedRoot = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Make Android's root an ordinary user of the host (release 75's
        `isolated_root` in cell.json): a user namespace owns the cell's
        namespaces, and the host performs only the privileged operations
        the kernel grants to its own root. Requires a kernel with BPF
        filesystem delegation (Linux 6.9 or newer) and a data filesystem
        supporting idmapped mounts (ext4, f2fs, btrfs, xfs, erofs, tmpfs);
        Android refuses to start otherwise. Off by default, as upstream.
      '';
    };

    hostContacts = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Give Android the host's vCard contacts (release 75's
        `host_contacts` in cell.json): mounts the packaged
        ContactsProvider.apk and binds the contacts broker socket into the
        cell. The broker reads vCard files from the desktop user's
        `$XDG_DATA_HOME/contacts` (or `$HOME/.local/share/contacts`).
        Off by default, as upstream.
      '';
    };

    autoStart = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Link the user session units into graphical-session.target so the
        presenter starts with the graphical session. When disabled (the
        upstream default), start Droidloom with `droidloomctl start`.
      '';
    };

    enableUsrBinCompat = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Create /usr/bin symlinks for the absolute paths Droidloom's binaries
        reference at compile time (timeout, nsenter, adb, ...). The source is
        not modified; without these, droidloomctl's install/logs/crashes and
        the ADB bridge would fail on NixOS where /usr/bin is otherwise empty.
      '';
    };

    cellSpec = lib.mkOption {
      type = lib.types.attrs;
      default = { };
      description = ''
        Extra attributes merged into the generated /etc/droidloom/cell.json
        (validated by CellSpec, which rejects unknown fields). Overrides win
        over everything else. The generated paths for the packaged files
        (/usr/lib/droidloom/current, /usr/lib/droidloom/storage,
        /usr/lib/droidloom/images) are rewritten into the store after the
        merge, so template-style values keep working.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    # Expose droidloomctl (and the rest of the host binaries) on the
    # interactive PATH; the systemd units reference the store path
    # directly and would work without this, but the documented
    # `droidloomctl start` workflow would not.
    environment.systemPackages = [
      cfg.package
      cfg.guiPackage
      installApkEntry
    ];

    # The host package ships the Denial widget-provider entry under
    # share/denial (release 68); link it into the system profile's share so
    # Denial's widget picker finds it next to the other providers. polkit's
    # /share/polkit-1 is linked by the polkit module itself.
    environment.pathsToLink = [
      "/share/denial"
      "/share/desktop-directories"
    ];

    # Double-clicking an .apk installs it, as on the pacman installation. The
    # key is a per-mime default so a configuration that prefers another APK
    # handler still merges its own value over this one.
    xdg.mime.defaultApplications."application/vnd.android.package-archive" =
      lib.mkDefault "droidloom-install-apk.desktop";

    # The audio broker speaks PipeWire; upstream's NixOS module enables the
    # service as well. mkDefault keeps an explicit choice (including
    # disabling it) intact.
    services.pipewire.enable = lib.mkDefault true;

    # The dma-heap backends allocate media buffers from the system DMA
    # heap (/dev/dma_heap/system). The heap device only appears once the
    # system_heap module is loaded (kernels commonly build it as a module
    # and nothing autoloads it), and the cell opens the device as the
    # desktop user, so load it at boot and make it group-accessible.
    boot.kernelModules = lib.mkIf
      (!cfg.dmaHeap && lib.elem cfg.graphicsBackend [ "drm_dma_heap" "kgsl_dma_heap" "forwarding" ])
      [ "system_heap" ];
    services.udev.extraRules =
      ''
        # Android's images and the APKs it extracts are loop devices; without
        # this every file manager lists each of them as a drive (upstream
        # packaging/arch/70-droidloom.rules).
        SUBSYSTEM=="block", KERNEL=="loop*", ATTR{loop/backing_file}=="*/lib/droidloom/*|*.apex", ENV{UDISKS_IGNORE}="1"
      ''
      + lib.optionalString
        (cfg.dmaHeap || lib.elem cfg.graphicsBackend [ "drm_dma_heap" "kgsl_dma_heap" "forwarding" ])
        ''
          SUBSYSTEM=="dma_heap", KERNEL=="system", MODE="0660", GROUP="video"
        '';

    # The NixOS kernel may leave out the DMA-BUF system heap NVIDIA GPUs need.
    # Prefer the kernel's own system_heap module when it is available (for
    # example cachyos kernels with CONFIG_DMABUF_HEAPS_SYSTEM=m), since it is
    # signed and matched to the booted kernel; otherwise fall back to insmod'ing
    # the module built from upstream's dma-heap.nix. Load it before droidloomd
    # starts, as upstream's packaging/nixos/module.nix does.
    systemd.services.droidloom-dma-heap = lib.mkIf cfg.dmaHeap {
      description = "Buffers NVIDIA GPUs share with Android";
      wantedBy = [ "droidloomd.service" ];
      before = [ "droidloomd.service" ];
      unitConfig.ConditionPathExists = "!/dev/dma_heap/system";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.writeShellScript "droidloom-dma-heap.sh" ''
          set -e
          if ${pkgs.kmod}/bin/modprobe -n -v system_heap >/dev/null 2>&1; then
            exec ${pkgs.kmod}/bin/modprobe system_heap
          fi
          exec ${pkgs.kmod}/bin/insmod ${dmaHeap}/droidloom_dma_heap.ko
        ''}";
      };
    };

    assertions = [
      {
        assertion = builtins.hasAttr cfg.user config.users.users;
        message = "services.droidloom.user '${cfg.user}' does not exist.";
      }
      {
        # The cell specification embeds the desktop user's UID and is
        # generated at evaluation time; NixOS only assigns UIDs to
        # auto-allocated users during activation, so an explicit UID is
        # required.
        assertion = (config.users.users.${cfg.user}.uid or null) != null;
        message = "services.droidloom: set an explicit uid for user '${cfg.user}' (auto-allocated UIDs are not known at evaluation time and the cell specification embeds the UID).";
      }
      {
        assertion = config.security.polkit.enable;
        message = "services.droidloom needs security.polkit.enable: the user session starts droidloomd.service through polkit.";
      }
      {
        assertion = (cfg.gpu != null) == (cfg.graphicsBackend == "forwarding");
        message = "services.droidloom: graphicsBackend 'forwarding' requires gpu (a PCI address), and gpu requires graphicsBackend 'forwarding'.";
      }
      {
        assertion = !(cfg.gapps != null && cfg.microg != null);
        message = "services.droidloom: gapps and microg are mutually exclusive (both replace Android's service add-on partition images).";
      }
      {
        assertion =
          let
            range = cellTemplate.subordinate_uids;
          in
          user.uid < range.start || user.uid >= range.start + range.count;
        message = "services.droidloom: the desktop user's UID falls inside the subordinate UID range mapped to Android IDs (CellSpec rejects the overlap).";
      }
    ];

    warnings = lib.optional (
      !builtins.elem "video" (user.extraGroups or [ ])
    ) "services.droidloom: user '${cfg.user}' is not in the 'video' group; the Wayland presenter may not be able to open ${cfg.renderNode}."
    ++ lib.optional (!cfg.enableUsrBinCompat) "services.droidloom: enableUsrBinCompat is disabled; the ADB bridge (which looks up `env` and `adb` under /usr/bin) and the desktop entries (which call /usr/bin/droidloomctl) will not work.";

    environment.etc = {
      "droidloom/cell.json" = {
        text = builtins.toJSON cellSpec;
        mode = "0644";
      };
      "droidloom/runtime.env" = {
        text = runtimeEnv;
        mode = "0644";
      };
      "polkit-1/rules.d/49-droidloom.rules" = {
        text = polkitRule;
        mode = "0644";
      };
      # The XDG menu that groups Droidloom's Android apps under the "Android"
      # desktop directory (packaging/arch/droidloom.menu); NixOS builds /etc/xdg
      # itself, so a package's etc/ tree is not linked into it automatically.
      "xdg/menus/applications-merged/droidloom.menu" = {
        source = "${droidloom}/etc/xdg/menus/applications-merged/droidloom.menu";
        mode = "0644";
      };
    };

    # Android storage layout, matching host_storage::prepare and the
    # upstream helper's root_directory calls exactly: root-owned ancestors
    # without group/other write bits, and 0755 for the user's directory so
    # the presenter (running as that user) can read the root-owned 0644
    # keep-running-v1.json the daemon writes there (release 68). The
    # data_dir itself stays private (0700, root), while data/ and metadata/
    # are 0755: Android's system services must traverse /metadata before
    # init adjusts anything below it.
    systemd.tmpfiles.rules = [
      "d /var/lib/droidloom 0755 root root - -"
      "d /var/lib/droidloom/users 0755 root root - -"
      "d /var/lib/droidloom/users/${uidStr} 0755 root root - -"
      # 'z' also resets the mode on existing installations: 'd' only applies
      # it when creating the directory, and earlier revisions made this one
      # 0700, which hid keep-running-v1.json from the presenter.
      "z /var/lib/droidloom/users/${uidStr} 0755 root root - -"
      "d ${dataDir} 0700 root root - -"
      "d ${dataDir}/data 0755 root root - -"
      "d ${dataDir}/metadata 0755 root root - -"
      "d /run/droidloom/cells 0755 root root - -"
    ] ++ lib.optionals cfg.enableUsrBinCompat ([ "d /usr/bin 0755 root root - -" ] ++ usrBinCompatRules);

    # The privileged cell lifecycle daemon. Not enabled at boot (upstream
    # default): the user session starts it on demand through polkit.
    systemd.services.droidloomd = {
      description = "Droidloom Android cell lifecycle daemon";
      documentation = [ "https://github.com/denialwm/droidloom" ];
      after = [ "network.target" ];
      wantedBy = lib.mkDefault [ ];
      path = daemonPath;
      # An update applies at Droidloom's next start: restarting the daemon
      # tears down the cell and every Android application with it (upstream's
      # NixOS module sets the same).
      restartIfChanged = false;
      serviceConfig = {
        Type = "simple";
        ExecStart = "${droidloom}/bin/droidloomd --supervisor ${droidloom}/bin/droidloom-supervisor";
        TimeoutStopSec = "20s";
        KillMode = "mixed";
        # A kernel OOM kill of one Android process is Android's to handle;
        # the default (stop) would tear down the whole cell and every
        # Droidloom window with it.
        OOMPolicy = "continue";
        # The cell's cgroup root is the group droidloomd runs in, and
        # Android's netd attaches its BPF programs there. NixOS puts its own
        # accounting programs on the unit's group by default, which makes
        # those attaches fail, so droidloomd runs in an empty subgroup of
        # its own. Only the controllers the cell already had are delegated.
        Delegate = "memory pids";
        DelegateSubgroup = "supervisor";
        Restart = "on-failure";
        RestartSec = "1s";
        RuntimeDirectory = "droidloom";
        RuntimeDirectoryMode = "0755";
      };
    };

    systemd.user.services = userSessionUnits;
    systemd.user.sockets = userSessionSockets;
  };
}
