<div align="center">
   <img align="center" alt="Initora Logo" src="assets/initora_logo_stacked.png" width="40%"/>	
	<p align="center">
     <br />
		<b>Automated setup • Performance tuned • Ready-to-code</b>
     <br />
   </p>
   <p align="center">
   <a href="https://fedoraproject.org/"><img src="https://img.shields.io/badge/Fedora-40+-blue?logo=fedora&logoColor=white" alt="Fedora"></a>
   <a href="https://www.gnu.org/software/bash/"><img src="https://img.shields.io/badge/Shell-Bash-4EAA25?logo=gnu-bash&logoColor=white" alt="Shell: Bash"></a>
   <a href="https://opensource.org/licenses/MIT"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT"></a>
</p>
   <h1></h1>
</div>

#### Fedora Workstation Bootstrap for Developers

**Project page:** <https://lucasbt.github.io/initora/>

**Initora** is a high-end, modular, and idempotent bootstrap toolkit designed to transform a fresh Fedora Workstation installation into a professional development powerhouse. It automates everything while respecting your system and existing configurations.

## ✨ Key Features

- **🎯 Modular Architecture:** 5 independent modules for granular control. Run specific modules or re-run safely anytime—fully idempotent. [See details below](#-modular-architecture)

- **🚀 Performance-First:** DNF parallelization (10 concurrent downloads), kernel `sysctl` tuning for development workloads, and a bounded systemd journal.

- **💻 Polyglot Toolchain:** One `mise` installation manages Java and Node.js
  (latest LTS), plus Python, Go, Rust, Maven, and Gradle.

- **🤖 AI-Ready:** Built-in support for Antigravity CLI/Desktop, OpenCode CLI/Desktop, and Claude Code CLI.

- **🎨 Visual Excellence:** Dark mode GNOME, 5 Nerd Fonts, Microsoft fonts, custom Ptyxis terminal, and an optional wallpaper collection.

- **📦 App Ecosystem:** VSCode, Zed, Podman, AWS CLI, kubectl, DBeaver, Bruno, Insomnia, Obsidian, Bitwarden, Draw.io, Typora, Chrome, Firefox, Android Studio, Flutter, KVM/virt-manager, and more.

- **🖥️ Hybrid Graphics:** Detects Intel, AMD, and NVIDIA GPUs; installs the correct VA-API drivers and the NVIDIA driver from RPM Fusion on hybrid laptops.

- **🛠 Idempotency:** Safely re-run any module. Detects existing states, skips redundant operations, and updates outdated software.

- **🖥️ Desktop Integration:** Appears in GNOME applications menu. Launch from Activities → "Initora".

- **⌨️ Shell Autocomplete:** Bash tab-completion for all commands, flags, and module names — no need to memorize module numbers.

## 🚀 Quick Start

**IMPORTANT:** Install `git` if not already present *(ships with Fedora Workstation)*

```bash
sudo dnf install -y git
```

### 1. One-liner Installation
The easiest way to provision your system is by running the bootstrap script directly from the repository:

```bash
curl -fsSL https://raw.githubusercontent.com/lucasbt/initora/main/bootstrap.sh | bash
```

### 2. Manual Setup
If you want to inspect the code before running:

```bash
git clone https://github.com/lucasbt/initora ~/.local/share/initora
cd ~/.local/share/initora
bash bootstrap.sh
```

> `bootstrap.sh` automatically installs bash tab-completion for `initora` (see [Shell Autocomplete](#-shell-autocomplete)). Open a new terminal after the first install to enable it.


## 🛠 Usage & CLI

```text
initora [command] [options]
```

Run `initora` without arguments for the interactive menu, or use a command
directly in the terminal and in scripts.

| Command | What it does | Changes the system? |
| :--- | :--- | :---: |
| [`initora`](#interactive-menu) | Interactive module menu | Yes, after selection |
| [`initora install [module...]`](#install) | Run setup modules | Yes |
| [`initora list`](#list) | List modules | No |
| [`initora doctor`](#doctor) | Check the local installation | No |
| [`initora update`](#update) | Self-update and apply migrations | Yes |
| [`initora migrate`](#migrate) | Apply pending migrations only | If needed |
| [`initora config`](#config) | Edit your configuration | Config file only |
| [`initora log [N]`](#log) | View execution logs | No |
| [`initora uninstall`](#uninstall) | Remove initora | Yes |
| [`initora help [command]`](#help-and-version) | Show help | No |
| [`initora version`](#help-and-version) | Show the version | No |

### First steps

```bash
initora doctor              # 1. Is the installation healthy?
initora config              # 2. Adjust toggles (what gets installed)
initora list                # 3. See the modules
initora install system      # 4. Run one module...
initora -ia                 #    ...or the full setup
initora log                 # 5. Review what happened
```

### Interactive menu

```bash
initora
```

Lists every module with its description. With `gum`, use **space** to select one
or more entries, **enter** to confirm, and **esc** to cancel. Selected modules
run in numeric order; choosing `all` runs everything. Without `gum`, a numbered
Bash menu accepts one choice. Cancelling changes nothing. The menu needs a
terminal: in a script or pipe, `initora` prints the help and exits with code `2`.

### install

```text
initora install [options] [module...]
```

| Option | Effect |
| :--- | :--- |
| `-a`, `--all` | Run all modules without asking |
| `-m`, `--module <id>` | Module to run; may be repeated |
| `-y`, `--yes` | Answer yes to the full-installation confirmation |

A module can be given by number (`30`), name (`desktop`), or full name
(`30-desktop`):

| Number | Name | Contents |
| :--- | :--- | :--- |
| `00` | `system` | DNF, repositories, multimedia, drivers |
| `10` | `packages` | Applications (RPM, Flatpak, vendor) |
| `20` | `dev-tools` | Runtimes, containers, editors, AI tools |
| `30` | `desktop` | GNOME, terminal, fonts |
| `40` | `optimizations` | Kernel and journal tuning |

```bash
initora install                      # Shows the modules and asks before running all
initora install --all                # Full setup, no questions
initora -ia                          # Short form of the line above
initora install 20                   # Development tools only
initora install system desktop       # Two modules, separated by spaces
initora install -m 20 -m 40          # The same idea using flags
initora -i dev-tools                 # -i is short for install
```

How it behaves:

- **Validated first.** All module names are checked before anything runs or
  `sudo` is requested.
- **Order.** Modules run in numeric order and only once, however you type them.
- **Separators.** Use spaces. Comma lists such as `20,30` are rejected.
- **Confirmation.** Only `initora install` with no module and no option asks
  first (the default answer is *no*). Without a terminal, pass `--all` or `--yes`.
- **Re-runs are safe.** Modules skip what is already in place.

### list

```bash
initora list
```

Prints the number, name, and description of each module in `modules/`.

### doctor

```bash
initora doctor
```

A read-only health check that needs neither `sudo` nor network. It covers the
Fedora version and architecture, the installation repository, the `initora` link
and `PATH`, the user config, Bash completion, the GNOME menu entry, dependencies
(`git`, `curl`, and the recommended `jq`, `gum`, `less`), and pending migrations.
Each warning says how to fix it when initora can. It exits `1` only on errors, so
it works in scripts:

```bash
initora doctor && initora -ia
```

### update

```bash
initora update
```

Pulls the latest version, runs pending [migrations](#-migration-system) (asking
for `sudo`), refreshes Bash completion, and shows the new commits. Your config is
never overwritten. If the installation directory has local changes, you are asked
before they are discarded; without a terminal the update aborts and keeps them.

### migrate

```bash
initora migrate
```

Applies pending [migrations](#-migration-system) without updating the code. Use
it when `initora doctor` reports pending migrations, for example after one failed.
`sudo` is requested only if a migration finds something that needs it.
`bootstrap.sh` and `initora update` already run migrations for you.

### config

```bash
initora config
EDITOR="code --wait" initora config
```

Opens `~/.config/initora/initora.config`, creating it from the defaults if
needed. The editor is `$VISUAL`, then `$EDITOR`, then `nano` or `vi`. Example
overrides:

```bash
INSTALL_ANDROID_STUDIO=false
MISE_NODE_VERSION=22
```

### log

```text
initora log [N] [-f|--follow]
initora log -l|--list
```

| Argument | Effect |
| :--- | :--- |
| `N` | Open the N-th most recent log (`1`, the latest, is the default) |
| `-l`, `--list` | List the available logs with date and command |
| `-f`, `--follow` | Follow the log while it is written |

```bash
initora log                  # Latest run, opened in less (/ searches, q quits)
initora log --list           # Which runs are stored?
initora log 2                # The run before the latest
initora log --follow         # Watch a running installation from another terminal
initora log | grep ERROR     # Plain output when piped
```

In a terminal each line is colored by its level, with the same colors as the
installer output (`ERROR` red, `WARN` orange, `STEP` magenta, `OK`/`DONE` green,
`SKIP` cyan, `INFO` dim). Piped output and `NO_COLOR` stay plain.

### uninstall

```bash
initora uninstall            # Asks for confirmation
initora uninstall --yes      # No questions (required without a terminal)
```

Removes the `initora` command, Bash completion, GNOME menu entry, configuration,
cache, logs, and installation directory. It does **not** revert installed
packages or system changes.

### help and version

```bash
initora help                 # Command overview (also -h, --help)
initora help install         # Details for one command
initora log --help           # Same, from the command itself
initora version              # Also -V, --version
```

### Exit codes and output

| Code | Meaning |
| :---: | :--- |
| `0` | Success (including a confirmation you declined) |
| `1` | A module or operation failed |
| `2` | Usage error: unknown command, option, or module, or a missing confirmation |

Colors are disabled when output is not a terminal or when `NO_COLOR` is set:

```bash
NO_COLOR=1 initora doctor
```

> **Upgrading from an earlier version:** the undocumented top-level forms
> `initora --all`, `initora --module`, and `initora --list` were removed. Use
> `initora -ia`, `initora install -m <id>`, and `initora list`. `initora install`
> without arguments now asks for confirmation.

## ⌨️ Shell Autocomplete

Initora ships with a bash completion script that suggests:

- **Commands:** `install`, `list`, `doctor`, `update`, `migrate`, `config`, `log`, `uninstall`, `help`, `version`, and the shortcuts
- **Options** of `install`, `log`, and `uninstall`
- **Module names** for `install` (positional or after `-m`/`--module`), resolved dynamically from `initora list`
- **Command names** after `initora help`

```bash
initora install -m <TAB>
# system  packages  dev-tools  desktop  optimizations
```

**Installation:**
- **New installs:** handled automatically by `bootstrap.sh` — the script is copied to `~/.local/share/bash-completion/completions/initora`.
- **Existing installs:** installed and refreshed by `initora update`.

In both cases, open a new terminal (or `source ~/.local/share/bash-completion/completions/initora`) to activate it in your current session.

> Requires the `bash-completion` package for the completions directory to be sourced automatically. Most Fedora Workstation installs have it by default; if not, install it with `sudo dnf install bash-completion`.

## 📂 Structure of current repo

```text
.
├── AGENTS.md               # Guide for AI agents working on this repo
├── .agents/                # Architecture, maintenance, and project page docs
├── bootstrap.sh            # Main entry point for installation
├── initora                 # CLI entry point for module management
├── initora-default.config  # Default configuration variables
├── utils.sh               # Shared helper functions
├── version                # Project version
├── completions/           # Shell autocomplete scripts
│   └── initora-completion.bash
├── data/                  # Data lists for automated installation
│   ├── flatpak-pkgs.list  # List of Flatpak applications
│   ├── gnome-extensions.list # GNOME extensions (RPM and UUID)
│   ├── gnome-settings.list # GSettings configuration list
│   ├── rpm-pkgs.list      # List of DNF/RPM packages
│   ├── vscode-extensions.list # VS Code extensions
│   └── vscode-settings.json   # VS Code settings template
├── migrations/            # One-shot migration scripts
│   ├── 0001-desktop-entry.sh
│   ├── 0002-bash-completion.sh
│   ├── 0003-modern-hardware-cleanup.sh
│   ├── 0004-mise-runtimes.sh
│   ├── 0005-refresh-completion.sh
│   └── 0006-android-sdk-placeholders.sh
├── modules/               # Modular setup scripts
│   ├── 00-system.sh
│   └── ...
└── assets/                # Images and resources
    ├── initora.png
    ├── initora_logo_stacked.png
    └── wallpaper*.png
```

## 📂 Modular Architecture

Initora is built on a series of specialized scripts located in the `modules/` directory. Each module is **independent and idempotent**, meaning you can run them individually or re-run them safely without side effects.

### [00] System Base ([`00-system.sh`](modules/00-system.sh))
*Core system setup, repository management, and multimedia support.*

**What it does:**
- **DNF Configuration:** Enables parallel package downloads (up to 10 concurrent), activates `fastestmirror` for faster resolution, and sets `defaultyes=True` for unattended installs. Configuration uses DNF5-compatible options only.
- **Repository Management:** Installs RPM Fusion (Free/Non-Free) for multimedia and restricted codecs; removes unwanted repos (PyCharm COPR and Steam). The NVIDIA RPM Fusion repository is kept enabled for hybrid graphics.
- **Multimedia Stack:** Installs comprehensive codec support:
  - **Video codecs:** H.264, H.265, OpenH264 (for Firefox)
  - **Audio codecs:** FLAC, FAAC, AAC, MP3 (LAME)
  - **Hardware acceleration:** Detects the installed GPU and installs the matching VA-API driver:
    - Intel Gen12+ → `intel-media-driver` (iHD)
    - AMD RDNA 1+ → `mesa-va-drivers-freeworld` (RPM Fusion), plus `mesa-vdpau-drivers` on releases that still ship it
    - NVIDIA Turing+ → `akmod-nvidia`, `xorg-x11-drv-nvidia-cuda`, `kernel-devel`, and `nvidia-vaapi-driver`
  - **Renderers:** Mesa Vulkan, `vulkan-loader`, `mesa-libGLU`, and libglvnd libraries
  - **Tools:** VLC, FFmpeg (full version from RPM Fusion), GStreamer plugins (base, good, bad, ugly)
- **System Update:** Performs full `dnf upgrade`, removes orphaned packages, warns when a reboot is needed, and optionally updates firmware (via `fwupdmgr`).
- **Base Packages:** Installs essentials: Git, curl, wget, GnuPG, Flatpak, fontconfig, FZF, GNOME Keyring, PCI utilities, `switcheroo-control`, and OpenSSL.
- **Directory Setup:** Creates project-specific directories (`~/.local/share/initora`, `~/.config/initora`, `~/.cache/initora`, `~/.local/bin`, `~/.local/opt`).

> **Secure Boot + NVIDIA:** when Secure Boot is enabled, initora generates the akmods signing key (if missing) before installing the driver. Enroll it yourself (`sudo mokutil --import /etc/pki/akmods/certs/public_key.der`), reboot, and choose "Enroll MOK" before the NVIDIA driver can load.

---

### [10] Packages ([`10-packages.sh`](modules/10-packages.sh))
*Application installation (native and sandboxed) with repository integration.*

**What it does:**
- **Google Chrome:** Installs Chrome stable from the official Google repository for automatic updates.
- **Firefox:** Installed as the native RPM from the Fedora repositories.
- **Obsidian:** Downloads the latest AppImage from GitHub, creates a system launcher (`.desktop` entry), and adds to GNOME applications menu.
- **Bitwarden:** Installs both:
  - **GUI** (AppImage) — Full-featured password manager with system integration
  - **CLI** (`bw`) — Command-line tool for scripting and automation
- **VSCode:** Adds the official Microsoft repository and installs VSCode for system-wide updates.
- **Bulk RPM Installation:** Reads `data/rpm-pkgs.list` and installs all packages in batch (20+ categories including development, productivity, graphics, office).
- **Flathub Setup:** Configures Flatpak, removes the duplicate Fedora Flatpak remote, and adds Flathub for sandboxed applications.
- **Bulk Flatpak Installation:** Reads `data/flatpak-pkgs.list` and installs Flatpak apps (LocalSend, Gradia, Amberol, Extension Manager, Gear Lever, Parabolic, Apostrophe, and Buffer).
- **Font Cache Update:** Refreshes the system font cache after installation.

---

### [20] Dev Tools ([`20-dev-tools.sh`](modules/20-dev-tools.sh))
*The heart of the developer workstation—runtimes, toolchains, containers, and editors.*

**What it does:**

**Runtimes & Language Managers:**
- **mise:** Single version manager for Java and Node.js (latest LTS, resolved dynamically),
  Python, Go, Rust, Maven, and Gradle. Activation is added idempotently to `.bashrc`.
- **Node tooling:** `corepack enable` (installing `corepack` first on Node 25+) plus global `npm`, `typescript`, `ts-node`,
  `prettier`, and `eslint`.

**AI & Developer Tools:**
- **Antigravity CLI:** Google's AI tool (successor to Gemini CLI) with automatic installer.
- **Antigravity IDE/Desktop:** Latest Linux x64 tarballs discovered dynamically from the official download page.
- **Claude Code CLI:** Anthropic's coding agent, installed with the official native installer.
- **OpenCode CLI:** AI tool for code generation and analysis.
- **OpenCode Desktop:** Latest x86_64 RPM resolved dynamically through the official redirect.

**Container & Cloud Infrastructure:**
- **Podman:** Rootless configuration with a user socket for IDE integration, Docker aliases, and native overlay storage (no `fuse-overlayfs`).
- **Podman Desktop:** GUI client for container management, installed from the latest GitHub release tarball.
- **AWS CLI v2:** Latest AWS command-line tools for infrastructure management.
- **kubectl:** Latest stable release from `dl.k8s.io`, checksum-verified and updated on re-runs.
- **REST Clients:** Bruno and Insomnia (latest RPMs from GitHub releases) for API testing.

**Databases & Documentation:**
- **DBeaver Community:** Universal database manager (latest RPM from GitHub releases).
- **Draw.io:** Diagramming tool (latest RPM from GitHub releases).
- **Typora:** Markdown editor with real-time preview (official portable tarball).

**Mobile Development:**
- **KVM/libvirt:** `qemu-kvm`, `libvirt`, `virt-manager`, group setup, and `libvirtd`.
- **Android Studio:** Latest stable Linux x64 archive from the official download page plus SDK environment variables.
- **Flutter:** Stable SDK clone with PATH setup.
- **Finishing the Android SDK (manual, once):** run `studio` and complete the setup wizard (it installs the SDK in `~/Android/Sdk`), add **Android SDK Command-line Tools** under *SDK Manager → SDK Tools*, then accept the licenses with `flutter doctor --android-licenses`. Until then `flutter doctor` reports the Android toolchain as missing.
- **NVIDIA emulator alias:** Added only when an NVIDIA GPU is detected.

**Terminals & Shells:**
- **Oh My Posh:** Default prompt with the `pure` theme exported to a local config file.

**Editors:**
- **Visual Studio Code:**
  - `settings.json` created from [`data/vscode-settings.json`](data/vscode-settings.json) **only when you don't have one**: GitHub Dark Default theme, JetBrains Mono, per-language formatters, 2-space web files, and Podman for containers. To get the template again, remove your `~/.config/Code/User/settings.json` and re-run the module.
  - When mise has a JDK, the new file also points `java.configuration.runtimes` at `~/.local/share/mise/installs/java/global`, which survives Java upgrades. If the major version changes, update the `name` (`JavaSE-<major>`) in your file. Other runtimes reach VS Code through the `mise activate` block in `.bashrc`; reboot after the first run.
  - **Format on save touches only modified lines** (based on Git), so existing code is not reformatted. Files without source control are not formatted, and Go and Rust are not formatted on save because their formatters don't support ranges. Use `Shift+Alt+F` to format a whole file. Java imports are organized on explicit save (`Ctrl+S`); other organize-imports actions, Java cleanups, and ESLint fixes are manual.
  - To format whole files in one project, add `"editor.formatOnSaveMode": "file"` to its `.vscode/settings.json`.
  - Accessibility sounds are muted and screen-reader support is off. If you need them, remove `accessibility.signals.sounds.volume` and `editor.accessibilitySupport` from your file.
  - Extensions from [`data/vscode-extensions.list`](data/vscode-extensions.list) (GitHub, Claude Code, OpenCode, Java/Spring, Rust, Go, ESLint, Prettier, Angular, Tailwind, containers). Disable with `INSTALL_VSCODE_EXTENSIONS=false`.
- **Zed:** Modern code editor (install via official script).

---

### [30] Desktop ([`30-desktop.sh`](modules/30-desktop.sh))
*GNOME customization, accessibility, and visual polish.*

**What it does:**

**GNOME Settings:**
- **Theme & Appearance:** Enables dark mode, sets custom GTK/icon themes from configuration.
- **GTK3 Flatpak Theme:** Applies `adw-gtk3-dark` only to Flatpak apps that still use GTK3, through a per-app `GTK_THEME` override (existing overrides are kept). When an app set by initora stops using GTK3, the next run removes that override. Re-run the module after installing new ones. Change or disable with `FLATPAK_GTK3_THEME`.
- **Night Light:** Enables blue-light reduction on a schedule (6:00 PM – 8:00 AM by default).
- **Workspace Management:** Configures fixed 3 workspaces (not dynamic), with keyboard shortcuts for fast navigation (`Super+1/2/3`).
- **Text Scaling:** Applies user-defined text scale for accessibility.
- **Window Buttons:** Custom button layout (`appmenu:minimize,maximize,close`).
- **Sleep Timeouts:** Configures AC power (7200s / 2 hours) and battery (1800s / 30 minutes) sleep timeouts for balanced performance and battery life.

**Extensions, Search, and Firefox:**
- **GNOME Extensions:** Installs the Fedora RPMs in [`data/gnome-extensions.list`](data/gnome-extensions.list) (AppIndicator, Caffeine, Blur My Shell, Just Perfection, User Themes) and enables the newly installed ones; log out and back in to load them. Disable with `INSTALL_GNOME_EXTENSIONS=false`.
- **Overview Search:** Removes GNOME Software from the search results. Keep it with `GNOME_SOFTWARE_SEARCH=true`.
- **Firefox Start Page:** Replaces the Fedora start page with `about:home` through `/etc/firefox/policies/policies.json`, only when that file does not exist. Disable with `FIREFOX_RESET_HOMEPAGE=false`.

**Terminal Customization:**
- **Ptyxis Profile:** Deep configuration including:
  - Color palette (Tomorrow Night Bright — professional, eye-friendly; customizable)
  - Font (follows the system monospace font by default; set `PTYXIS_USE_SYSTEM_FONT=false` and `PTYXIS_FONT_NAME` for a custom one)
  - Scrollback history (10,000 lines)
  - Bold-is-bright and login-shell settings
- **Custom Keybindings:**
  - `Super+T` — Open Ptyxis terminal
  - `Super+Print` — Screenshot with annotation (via Gradia Flatpak)
- **Sudo Feedback:** Enables visual feedback when typing `sudo` password (asterisks).

**System Optimization:**
- **LocalSearch:** File indexing is enabled by default (upstream settings), so GNOME search finds files and documents. Set `LOCALSEARCH_ENABLE_FILES=false` to disable it.
- **GNOME Software:** Automatic update checks and downloads are disabled via `gsettings`, without masking system services.

**Visual Assets:**
- **Nerd Fonts:** Downloads and installs 5 monospace Nerd Fonts not already provided by RPM packages:
  - Hack, Meslo, Source Code Pro, Ubuntu Mono, and IBM Plex Mono (Blex Mono)
  - JetBrains Mono, Fira Code, and Cascadia Code come from Fedora RPM packages (`jetbrains-mono-fonts-all`, `fira-code-fonts`, `cascadia-code-fonts`)
  - Nerd Fonts add icon glyphs for terminal and editor use
- **Microsoft Core Fonts:** Arial, Times New Roman, Courier New, etc. (via RPM installer). Disable with `INSTALL_MICROSOFT_FONTS=false`.
- **Wallpaper Collection:** When enabled, offers to download a collection from GitHub. It asks first, and the default answer is no.

---

### [40] Optimizations ([`40-optimizations.sh`](modules/40-optimizations.sh))
*Low-level system and hardware tuning for performance and battery life.*

**What it does:**

**Kernel Parameters (sysctl):**
- **Swap Management:** Sets `swappiness=10` to prefer RAM over ZRAM compression, reducing latency.
- **inotify Limits:** Increases `max_user_watches` to 524,288 — essential for editors and build tools monitoring large projects.
- **Network (Container Workloads):** Increases TCP backlog and enables TCP fast open for containers and Kubernetes.

**Maintenance:**
- **Journal Management:** Limits `systemd-journald` to 1 GB and 10 files to prevent unbounded log growth (`/var/log/journal/`).

> I/O scheduler udev rules, forced `fstrim`, dirty-page ratios, `vfs_cache_pressure`, and `fs.file-max` tuning from older versions were removed. Modern Fedora kernels and `fstrim.timer` already handle these correctly, and the old overrides added risk without measurable benefit.

---

## 🔄 How Modules Are Executed

When you run `initora install`, `initora -ia`, or select modules interactively:

1. Each module is sourced dynamically from `modules/NN-name.sh`
2. The module function (e.g., `module_20_dev_tools`) is executed
3. Logging is performed in real time to a new file in `~/.cache/initora/logs/`
4. If a module fails, execution stops and the error is logged with a stack trace
5. Modules are **fully idempotent** — re-running them detects existing state and skips redundant operations

## ⚙️ Customization

### Alter User Config
Settings are managed in `~/.config/initora/initora.config`. This file allows you to override any default variable found in [`initora-default.config`](initora-default.config). Use the CLI to edit:
```bash
initora config
```

### Add RPM Package
To add new DNF packages, append them to [`data/rpm-pkgs.list`](data/rpm-pkgs.list). Each line should contain a single package name.

### Add Flatpak Package
To add new Flatpak applications, append them to [`data/flatpak-pkgs.list`](data/flatpak-pkgs.list).

**Format:** `remote app_id` (e.g., `flathub org.mozilla.firefox`)

### GNOME Extensions
Add Fedora extension packages to [`data/gnome-extensions.list`](data/gnome-extensions.list).

**Format:** `package uuid` (e.g., `gnome-shell-extension-dash-to-dock dash-to-dock@micxgx.gmail.com`)

### GNOME Settings
Custom GNOME settings can be added to [`data/gnome-settings.list`](data/gnome-settings.list).

**Format:** `schema key value` (e.g., `org.gnome.desktop.interface clock-show-date true`)

### Add New Module
Initora's engine is designed for easy extension. To add a new module, create a script in the `modules/` directory following the naming convention `NN-name.sh`.

**Minimal example:**
```bash
#!/usr/bin/env bash
module_50_extras() {
  log_section "Module: Extras"
  # your code here
  log_success "Module 50-extras completed."
}
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  source "${SCRIPT_DIR}/utils.sh"
  source "${SCRIPT_DIR}/initora-default.config"
  [[ -f "${SETUP_HOME}/.config/initora/initora.config" ]] && \
    source "${SETUP_HOME}/.config/initora/initora.config"
  module_50_extras
fi
```

## 🔄 Migration System

Initora uses migrations to apply one-time fixes between versions. Migrations are stored in the `migrations/` directory and are applied automatically by `bootstrap.sh` and `initora update` (or manually with `initora migrate`). This allows for seamless feature updates without requiring a full reinstall.

Each migration inspects the system and changes only what an older version left
behind. On a clean installation they find nothing to fix and are simply recorded
as applied; on a reinstall they still clean up old leftovers.

**Current migrations:**
- `0001-desktop-entry.sh` — Adds GNOME application menu integration for existing installations.
- `0002-bash-completion.sh` — Installs bash tab-completion for existing installations (see [Shell Autocomplete](#-shell-autocomplete)).
- `0003-modern-hardware-cleanup.sh` — Removes legacy I/O scheduler udev rules, the `fuse-overlayfs` Podman storage override, and obsolete sysctl keys from older hardware tuning.
- `0004-mise-runtimes.sh` — Removes the old initora-generated SDKMAN, NVM, Go, Rust, and Starship blocks from `.bashrc`.
- `0005-refresh-completion.sh` — Refreshes Bash completion for the revised CLI.
- `0006-android-sdk-placeholders.sh` — Removes the empty Android SDK directories created by older versions.

## 🔍 Logs & Troubleshooting

Every `install`, `update`, and `migrate` run writes its own log. Read-only
commands never touch them. The last 10 are kept:

```text
~/.cache/initora/logs/20261129-143000-install-12345.log
~/.cache/initora/initora.log          # symlink to the latest log
```

Use [`initora log`](#log) to read them. `initora uninstall` removes them.

### Debugging Errors
Start with `initora doctor`. If a module fails, the error handler prints a stack
trace to the terminal and the log. To search for errors:
```bash
grep "ERROR" ~/.cache/initora/initora.log
```

## 🤝 Contributing

Contributions are what make the open-source community an amazing place to learn, inspire, and create. Please refer to our [`CONTRIBUTING.md`](CONTRIBUTING.md) for detailed guidelines on:

- Branch naming conventions (e.g., `feature/`, `fix/`, `release/`)
- Automated versioning and release workflow
- Pull request process

**Quick start:**
1. Fork the Project.
2. Create your Feature Branch (`git checkout -b feature/AmazingFeature`).
3. Commit your Changes (`git commit -m 'Add some AmazingFeature'`).
4. Push to the Branch (`git push origin feature/AmazingFeature`).
5. Open a Pull Request.

## 🔐 Security & Best Practices
- **Root Safety:** Scripts use `sudo` surgically only when necessary.
- **Backup:** Important system files (like `dnf.conf`) are backed up before modification.
- **Non-Intrusive:** Initora respects existing configurations where possible and focuses on adding value rather than forcing changes.

## 📜 License
Distributed under the MIT License. See [`LICENSE`](LICENSE) for more information.

---

*Maintained by [lucasbt](https://github.com/lucasbt) • Built for the Fedora Community*