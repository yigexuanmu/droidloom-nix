# Builds droidloom-gui ("Droidloom's window", release 68) from the separate
# gui/ Cargo workspace.
#
# The GUI is not part of Droidloom's main Cargo workspace: it depends on
# denialwm/gpui and denialwm/denial-apps at the commits gui/SOURCE_LOCK.json
# names, reached as siblings of this repository (`../../gpui`,
# `../../denial-apps`, and from denial-look-gpui `../../../gpui`). Upstream's
# gui/tool reproduces that layout under ~/.cache/droidloom-gui; here the same
# layout is assembled from two fetchgit derivations pinned to the lock's exact
# revisions, so the build is reproducible and needs no network at build time.
{
  lib,
  stdenv,
  rustPlatform,
  fetchgit,
  runCommand,
  pkg-config,
  patchelf,
  wayland,
  libxkbcommon,
  fontconfig,
  freetype,
  vulkan-loader,
  guiSrc ? ../gui,
  version,
}:
let
  lock = builtins.fromJSON (builtins.readFile "${guiSrc}/SOURCE_LOCK.json");

  denialApps = fetchgit {
    url = lock.denial_apps.repository;
    rev = lock.denial_apps.revision;
    hash = "sha256-k70+F55N+9vZWWpAuhDYx1RahsBNihU9KqHmD0ez6II=";
  };

  gpui = fetchgit {
    url = lock.gpui.repository;
    rev = lock.gpui.revision;
    hash = "sha256-FXIuEAiK/ERKL14Dl0DgzuxEWSr7coZy9gAdV/bJpds=";
  };

  # The three repositories laid out exactly as gui/Cargo.toml expects:
  #   droidloom/gui -> this repository's gui/
  #   denial-apps   -> locked denial-apps checkout
  #   gpui          -> locked gpui checkout
  guiSource = runCommand "droidloom-gui-source-${version}" { } ''
    mkdir -p "$out/droidloom/gui"
    cp -r ${guiSrc}/. "$out/droidloom/gui/"
    cp -r ${denialApps}/. "$out/denial-apps/"
    cp -r ${gpui}/. "$out/gpui/"
    chmod -R u+w "$out"
  '';
in
assert lock.schema_version == 1;
rustPlatform.buildRustPackage {
  pname = "droidloom-gui";
  inherit version;
  src = guiSource;

  cargoRoot = "droidloom/gui";
  cargoLock = {
    lockFile = "${guiSrc}/Cargo.lock";
    outputHashes = {
      "wasm_thread-0.3.3" = "sha256-+lRLCIk0S6Y5ORYjDKsYYHia2FtoSoh+rWkQh7mnPBE=";
      "zed-font-kit-0.14.1-zed" = "sha256-KXygi0olNQi5yM8eaJVykNDtbPMDjT+cWPBF8UrtXR4=";
    };
  };

  nativeBuildInputs = [
    pkg-config
    patchelf
  ];

  buildInputs = [
    # gpui_platform_linux links libwayland-client and libxkbcommon.
    wayland
    libxkbcommon
    # zed-font-kit (font-kit) links fontconfig and freetype on Linux.
    fontconfig
    freetype
    # GPUI's wgpu renderer loads the Vulkan ICD at runtime.
    vulkan-loader
  ];

  # cargoRoot tells cargoSetupHook where Cargo.lock lives, but cargoBuildHook
  # and cargoInstallHook run cargo in the current directory.
  preBuild = ''
    cd droidloom/gui
  '';

  # The GUI's tests exercise a live graphical/GPUI session, as upstream does
  # on real devices rather than in the build sandbox.
  doCheck = false;

  # zed-font-kit (fontconfig), wayland-backend (client_system) and wgpu
  # (Vulkan) dlopen their shared libraries at runtime. fixupPhase's RPATH
  # shrinking only keeps directories for direct DT_NEEDED libraries, so add
  # the dlopen'd ones back; the desktop launcher has no unit environment to
  # set LD_LIBRARY_PATH.
  postFixup = ''
    patchelf --add-rpath "${lib.makeLibraryPath [
      fontconfig
      freetype
      wayland
      libxkbcommon
      vulkan-loader
    ]}" "$out/bin/droidloom-gui"
  '';

  # Files the upstream pacman droidloom-gui package installs beside the binary
  # (gui/packaging/arch/PKGBUILD.in).
  postInstall = ''
    install -Dm644 ${guiSrc}/org.droidloom.Droidloom.desktop \
      "$out/share/applications/org.droidloom.Droidloom.desktop"
    install -Dm644 ${guiSrc}/SOURCE_LOCK.json \
      "$out/share/droidloom-gui/SOURCE_LOCK.json"
  '';

  meta = {
    description = "Droidloom's window: whether Android runs, its apps, and how each runs";
    homepage = "https://github.com/denialwm/droidloom";
    license = lib.licenses.gpl3Plus;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "droidloom-gui";
  };
}
