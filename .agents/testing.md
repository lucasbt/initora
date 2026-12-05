# Testing and validation

## Automated CI

`.github/workflows/ci.yml` runs on every pull request, on pushes to `main`,
and on manual dispatch.

### `shellcheck` job (Ubuntu)

- `bash -n` for every `*.sh`, `*.bash`, and the `initora` executable.
- `shellcheck -x -S warning` over the same files.

Run locally:

```bash
bash -n bootstrap.sh initora utils.sh modules/*.sh migrations/*.sh
shellcheck -x -S warning bootstrap.sh initora utils.sh modules/*.sh migrations/*.sh completions/*.bash
```

### `actionlint` job

Validates every workflow under `.github/workflows/`.

```bash
actionlint .github/workflows/*.yml
```

### `fedora-smoke` job

Runs in a `fedora:latest` container as a non-root user:

- copies the repository to `~/.local/share/initora`
- checks `--help`, `--version`, per-command help, and `list`
- verifies exit code `2` for unknown commands, removed shortcuts, unknown or
  comma-separated modules, and `install`/`uninstall` without confirmation
- verifies that read-only commands keep the existing log
- runs `initora migrate` on the clean user: no `sudo`, `.bashrc` unchanged, every
  migration recorded, and a second run reports none pending

This job intentionally does not execute modules, because they install
packages and modify the system.

## Local validation

### Installing the linters

`shellcheck` and `actionlint` must be on `PATH` before opening a PR.

```bash
# ShellCheck is in the Fedora repositories
sudo dnf install ShellCheck

# actionlint is not: download the release binary without sudo
v=$(gh api repos/rhysd/actionlint/releases/latest --jq .tag_name)
gh release download "$v" -R rhysd/actionlint -D /tmp/actionlint \
  -p "actionlint_${v#v}_linux_amd64.tar.gz" -p "actionlint_${v#v}_checksums.txt"
(cd /tmp/actionlint && grep linux_amd64.tar.gz ./*checksums.txt | sha256sum -c - \
  && tar -xzf ./*linux_amd64.tar.gz actionlint \
  && install -m 0755 actionlint ~/.local/bin/actionlint)
```

Without `sudo`, the ShellCheck release binary can be installed to
`~/.local/bin` the same way (it publishes no checksum file).

### Before every pull request

Run the static checks below on the branch and report the result in the PR
description. CI repeats them, but a failure found locally costs no extra bump
or approval round.

### Static checks

```bash
bash -n bootstrap.sh initora utils.sh modules/*.sh migrations/*.sh
shellcheck -x -S warning bootstrap.sh initora utils.sh modules/*.sh migrations/*.sh completions/*.bash
actionlint .github/workflows/*.yml

# Legacy runtime managers must be gone from executable code/config
! grep -RniE '_install_(sdkman|nvm|rust|golang|starship)|INSTALL_STARSHIP' \
  modules/ initora-default.config
```

### CLI behavior

```bash
# Help and per-command help
initora --help
initora help install

# Read-only checks
initora list
initora doctor
initora log --list

# In a terminal each log line is colored by level; piped output and NO_COLOR
# must contain no escape sequences
initora log 1 | grep -c $'\x1b' || true     # expect 0

# Usage errors must fail with exit 2 before any sudo/module execution
initora install -m 20,30; echo "exit=$?"
initora install </dev/null; echo "exit=$?"

# Full install (destructive; use a VM)
initora -ia
```

To exercise the CLI without touching the machine, copy the repository to
`<tmp>/.local/share/initora`, set `SETUP_USER="$USER"` and `SETUP_HOME=<tmp>`,
replace the modules with fake ones, and put a stub `sudo` first in `PATH`.

### Shell completion

```bash
source completions/initora-completion.bash
initora <TAB>
initora install <TAB>
initora log --<TAB>
```

### Project page

The page on `gh-pages` has no CI. Follow the checks in
[`pages.md`](pages.md#validation).

## Fedora VM checklist

Use a disposable Fedora Workstation VM or spare machine. Take a snapshot
before running.

1. **Fresh install**
   ```bash
   bash bootstrap.sh
   initora --help
   initora list
   ```
2. **Full run**
   ```bash
   initora -ia
   ```
   Verify:
   - no unexpected `chown` of the home directory
   - no `dnf autoremove` during cleanup
   - `~/.cache/initora` contains only `logs/` and `*.log` after success
   - journald limits: `systemctl show systemd-journald -p SystemMaxUse`
   - sysctl: `sysctl vm.swappiness fs.inotify.max_user_watches`
3. **Idempotency**
   ```bash
   initora -ia
   ```
   The second run should skip most work and must not fail.
4. **Migrations**
   ```bash
   initora doctor      # right after bootstrap: no pending migrations
   initora migrate
   ```
   `bootstrap.sh` applies them and records the IDs in
   `~/.config/initora/migrations_applied`; `migrate` should report none pending.
5. **Legacy cleanup (migration 0003)**
   - create an initora-style `/etc/udev/rules.d/60-ioschedulers.conf`
   - create `~/.config/containers/storage.conf` with the old
     `fuse-overlayfs` content
   - remove the migration ID from `migrations_applied` if present, then run
     `initora migrate`
   - confirm both were removed and user-authored files were untouched
6. **Legacy runtimes (migration 0004)**
   - add the old `# SDKMAN`, `# NVM`, `# Golang`, `# Rust / Cargo`, and
     `# Starship` blocks to `~/.bashrc`
   - remove the migration ID from `migrations_applied` if present, then run
     `initora migrate`
   - confirm only those blocks were removed, user lines were preserved, and the
     `mise` block was added when `~/.local/bin/mise` already exists
7. **Runtime toolchain**
   ```bash
   java -version        # newest Java LTS resolved by mise
   node --version       # newest Node.js LTS resolved by mise
   corepack --version
   oh-my-posh --version
   grep -A1 'initora: oh-my-posh' ~/.bashrc
   ```
8. **Mobile development**
   ```bash
   id -nG "$USER" | tr ' ' '\n' | grep -E '^(libvirt|kvm)$'
   systemctl is-active libvirtd
   studio --version 2>/dev/null || true
   flutter --version
   echo "$ANDROID_HOME"
   ```
   Before the Android Studio wizard runs, `flutter doctor` reports the Android
   toolchain as missing; `flutter doctor --android-licenses` is manual.
9. **Podman**
   ```bash
   systemctl --user status podman.socket
   podman info | grep -i overlay
   ```
   The storage driver should be `overlay` without `fuse-overlayfs`.
10. **Graphics**
    ```bash
    vainfo
    nvidia-smi          # hybrid NVIDIA machines
    glxinfo -B
    ```
11. **LocalSearch**
    ```bash
    gsettings get org.freedesktop.Tracker3.Miner.Files index-single-directories
    gsettings get org.freedesktop.Tracker3.Miner.Files crawling-interval
    ```
12. **Fonts**
    ```bash
    fc-list | grep -iE 'Hack|Meslo|Source Code Pro|Ubuntu Mono|IBM Plex Mono'
    fc-list | grep -i 'JetBrains Mono'
    ```
13. **VS Code**
    - without `settings.json`, module 20 creates it with the mise JDK under
      `java.configuration.runtimes`; with one, it stays unchanged
    - after a new login, VS Code opened from the menu finds Java, Node and Go
    - in a Git repository, saving formats only the modified lines
    - `code --list-extensions` includes `data/vscode-extensions.list`
14. **Claude Code**
    ```bash
    claude --version
    claude doctor
    ```
15. **Uninstall**
    ```bash
    initora uninstall
    ```
    Confirm binary, config, cache, and installation directory are removed.

## What CI cannot catch

- RPM/Flatpak availability changes in Fedora repositories.
- Vendor installer/API changes (Antigravity, OpenCode, Claude Code, Obsidian,
  Bitwarden, Insomnia, Bruno, DBeaver, Draw.io, Typora).
- NVIDIA/Secure Boot firmware prompts.
- GNOME/DBus behavior that depends on a real desktop session.
- Hardware-specific VA-API results.

Validate those in a VM or on the target laptop before tagging a release.
