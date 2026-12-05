# Modules

Modules live in `modules/NN-name.sh`, define `module_NN_name()`, and are
sourced by `initora`. They run in numeric order during a full installation.

| Module | Purpose |
| :--- | :--- |
| `00-system` | DNF, repositories, multimedia, GPU/Vulkan drivers, base packages, directories |
| `10-packages` | Vendor apps, RPM list, Flathub, Flatpak list |
| `20-dev-tools` | mise runtimes, mobile toolchain, containers, editors, cloud/AI tools |
| `30-desktop` | GNOME, Ptyxis, LocalSearch, Nerd Fonts, Microsoft fonts, wallpapers |
| `40-optimizations` | sysctl and journald limits |

## 00-system

- Configures `/etc/dnf/dnf.conf` with DNF5-compatible options:
  `gpgcheck=False`, `skip_if_unavailable=True`, `best=True`,
  `installonly_limit=2`, `max_parallel_downloads`, `fastestmirror=True`,
  `defaultyes=True`, `install_weak_deps=False`,
  `clean_requirements_on_remove=True`, `keepcache`.
- Removes the PyCharm COPR and RPM Fusion Steam repos. It intentionally keeps
  `rpmfusion-nonfree-nvidia-driver`.
- Adds RPM Fusion Free/Non-Free and the tainted release packages.
- Upgrades the system, removes orphaned packages, warns when a reboot is needed,
  then optionally updates firmware with `fwupdmgr`.
- Installs the common renderer stack (`mesa-vulkan-drivers`, `vulkan-loader`,
  `mesa-libGLU`, libglvnd libraries) before GPU detection.
- Detects GPUs by PCI vendor ID (`lspci -nn`) and installs the matching VA-API
  stack:
  - Intel Gen12+ → `intel-media-driver` (iHD)
  - AMD RDNA 1+ → `mesa-va-drivers-freeworld`, and `mesa-vdpau-drivers` where it
    still exists
  - NVIDIA Turing+ → `akmod-nvidia`, `xorg-x11-drv-nvidia-cuda`, `kernel-devel`,
    `acpid`, and optionally `nvidia-vaapi-driver`; warns about module/reboot
    status. With Secure Boot, runs `kmodgenca -a` (only when there is no key)
    before the driver install and prints the enrollment steps until the key is
    enrolled.
- Replaces `ffmpeg-free` with full `ffmpeg`, installs GStreamer/codec packages,
  and prints `vainfo` output when available.
- Installs base packages including `pciutils` and `switcheroo-control`.

## 10-packages

- Google Chrome stable from the Fedora/Google repository and Firefox from the
  Fedora RPM repository.
- Obsidian AppImage with `.desktop` integration and x86_64 asset selection.
- Bitwarden GUI (AppImage) and CLI (`bw`).
- Adds the Microsoft VS Code repository.
- Installs every package in `data/rpm-pkgs.list` (including Firefox and
  `fuse-libs`).
- Removes the duplicate Fedora Flatpak remote, configures Flathub, and installs
  every `remote app_id` entry in `data/flatpak-pkgs.list` (including Gearlever).
- Refreshes the font cache.

## 20-dev-tools

- **Build dependencies:** compilers and development headers, including
  `ninja-build`, `gtk3-devel`, and `egl-utils` for Flutter Linux desktop builds.
- **Runtimes:** `mise` manages Java and Node.js (both `lts`), Python, Go, Rust,
  Maven, and Gradle. Node setup also runs
  `corepack enable` (installing `corepack` first on Node 25+), downloads pnpm and
  yarn, and installs global
  npm tools. The activation block in `.bashrc` is managed idempotently.
- **Containers:** rootless Podman, `podman-compose`, `podman-docker`, Buildah,
  Skopeo, a `docker=podman` shell alias, and a user `podman.socket`. VS Code is
  pointed at the `podman` client.
  No `fuse-overlayfs` or custom `storage.conf` is written.
- **Editors:** Zed and VS Code. `settings.json` is copied from
  `data/vscode-settings.json` only when missing (never overwritten), adding the
  mise JDK (`installs/java/global`) to `java.configuration.runtimes`. Format on
  save uses `modifications`; the only other save action organizes Java imports. The
  template mutes accessibility sounds and turns screen-reader support off, by
  maintainer preference. Missing extensions
  from `data/vscode-extensions.list` are installed; a failure only warns.
  IntelliJ IDEA and Pulsar are not installed.
- **Cloud/API:** AWS CLI v2, kubectl (amd64), Bruno (latest x86_64 RPM from GitHub releases), Insomnia.
  kubectl is the latest stable release from `dl.k8s.io`, verified by SHA-256 and
  updated on re-runs when `/usr/local/bin/kubectl` is outdated.
- **GUI tools:** DBeaver, Draw.io, Typora.
- **Mobile:** KVM/libvirt (`qemu-kvm`, `virt-manager`, user groups, `libvirtd`),
  Android Studio (latest stable archive scraped from the official page), Flutter
  stable SDK, Android SDK `PATH` variables, and a conditional NVIDIA emulator alias.
- **AI tools:** Antigravity CLI, OpenCode CLI, and Claude Code CLI, plus OpenCode
  Desktop and Antigravity IDE/Desktop with versions resolved dynamically from
  official pages. Claude Code uses the official native installer
  (`~/.local/bin/claude`), runs `claude update` on re-runs, skips when `claude`
  comes from another source, and requires a manual login.
- **Shell:** Oh My Posh with the `pure` theme exported to a local config file.
  Starship is no longer installed.

## 30-desktop

- Applies `data/gnome-settings.list` (theme, fonts, Night Light, workspaces,
  power, touchpad, Nautilus, privacy, Ptyxis, GNOME Software update checks).
- Installs the `FLATPAK_GTK3_THEME` runtime and sets a `GTK_THEME` override on
  each Flatpak app whose files link GTK3 but not GTK4 or libadwaita. Themed apps
  are recorded in `~/.config/initora/flatpak_gtk3_themed`; the override is
  removed once a recorded app stops matching, unless its value was changed.
- Installs the extensions in `data/gnome-extensions.list` and appends the newly
  installed ones to `org.gnome.shell enabled-extensions`.
- Appends GNOME Software to the disabled search providers
  (`GNOME_SOFTWARE_SEARCH=false`).
- Creates `/etc/firefox/policies/policies.json` (start page `about:home`) only
  when missing (`FIREFOX_RESET_HOMEPAGE`).
- Adds custom keybindings: `Super+T` for Ptyxis and `Super+Print` for Gradia.
- Configures the default Ptyxis profile (palette, scrollback, opacity) and the
  terminal font: by default it follows the system monospace font
  (`use-system-font`).
- **LocalSearch:** enabled by default by resetting Tracker3 Miner.Files keys to
  upstream defaults. Set `LOCALSEARCH_ENABLE_FILES=false` to disable indexing.
- Installs Nerd Fonts that are not packaged as RPMs:
  - Hack
  - Meslo
  - Source Code Pro
  - Ubuntu Mono
  - IBM Plex Mono (Blex Mono; release asset `IBMPlexMono.zip`)
- JetBrains Mono, Fira Code, and Cascadia Code come from RPM packages and are
  not downloaded again.
- Installs Microsoft core fonts via the `msttcore-fonts-installer` RPM
  (`INSTALL_MICROSOFT_FONTS`).
- Optionally downloads the wallpaper collection (`INSTALL_WALLPAPERS`).
- Does **not** disable ABRT, ModemManager, GNOME Remote Desktop,
  `NetworkManager-wait-online`, or DNF makecache units.

## 40-optimizations

- Writes `/etc/sysctl.d/99-initora.conf` with:
  - `vm.swappiness`
  - `net.core.somaxconn`
  - `net.ipv4.tcp_fastopen`
  - `net.ipv4.tcp_max_syn_backlog`
  - `net.core.netdev_max_backlog`
  - `fs.inotify.max_user_watches`
  - `fs.inotify.max_user_instances`
- Writes `/etc/systemd/journald.conf.d/99-initora.conf` with
  `SystemMaxUse=1G`, `SystemMaxFiles=10`, and `Compress=yes`.
- Does **not** set I/O scheduler udev rules, dirty-page ratios,
  `vfs_cache_pressure`, `fs.file-max`, or force `fstrim`. Those were removed
  as unnecessary on modern Fedora/NVMe systems.
