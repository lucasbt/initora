# Known issues and resolved findings

This file records the modernization review findings and their current status.

## Resolved findings

### 1. CLI documentation did not match the implementation

**Status:** resolved.

- `initora -ia` is now a real alias for `--all` (full installation).
- Comma-separated module IDs (`-m 20,30`) were never implemented and are no
  longer documented. The CLI rejects them as `Module not found`.
- Help text, README, and Bash completion include `-ia`. Several modules are
  separated by spaces (see finding 14).

### 2. Bootstrap local-clone detection

**Status:** intentional, documented.

`bootstrap.sh` keeps the local-clone detection: when run from a clone that
contains `initora`, it uses that clone instead of re-cloning. The canonical
installation path remains `~/.local/share/initora`.

Caveat: the `initora` CLI always resolves modules from
`${SETUP_HOME}/.local/share/initora`. If you run `bootstrap.sh` from a clone
outside that path, the `~/.local/bin/initora` symlink points at the clone but
the CLI will still look for modules in the canonical path. For development,
keep the clone at `~/.local/share/initora` or run module files directly with
`bash modules/NN-name.sh`.

### 3. `gum` availability

**Status:** resolved.

`gum` is available in the Fedora repositories, so `bootstrap.sh` continues to
install it as a normal dependency. The Bash `select` fallback remains for
systems without `gum`.

### 4. `gpgcheck=False`

**Status:** intentional.

The project uses third-party repositories that are not consistently signed.
`gpgcheck=False` is kept deliberately. Revisit only with an explicit security
decision and a migration plan.

### 5. IntelliJ IDEA installation

**Status:** resolved.

The IntelliJ download/install block was removed from `modules/20-dev-tools.sh`.
Existing IntelliJ installations are left in place; initora no longer manages
or updates them.

### 6. VS Code Podman socket and architecture

(The VS Code part was replaced by finding 19.)

**Status:** resolved.

- `DOCKER_HOST` now uses the detected UID:
  `unix:///run/user/<uid>/podman/podman.sock`.
- The project targets `x86_64` only. `kubectl` and AWS CLI downloads remain
  amd64 assets, and `initora` warns when `uname -m` is not `x86_64`.

### 7. Cleanup was too aggressive

**Status:** resolved.

- `cleanup()` no longer runs `chown -R` over the home directory.
- `cleanup()` no longer runs `dnf autoremove`.
- It removes only non-log files under `$CACHE_DIR` and stops the sudo
  keepalive.
- `initora update` now calls `initialize_sudo` before applying migrations.

### 8. LocalSearch was disabled

**Status:** resolved.

`modules/30-desktop.sh` now enables LocalSearch by resetting the Tracker3
`Miner.Files` keys to upstream defaults. Set `LOCALSEARCH_ENABLE_FILES=false`
to disable indexing.

### 9. Rootless Podman configuration

**Status:** resolved.

- Uses the detected user (`$user`) rather than `$USER`.
- Sets `XDG_RUNTIME_DIR` when calling `systemctl --user`.
- Uses `loginctl enable-linger "$user"`.
- Removed `fuse-overlayfs` and the custom
  `~/.config/containers/storage.conf`; native overlay is used.
- Migration `0003` removes the old initora-generated storage override.

### 10. README drift

**Status:** resolved.

- Removed GitHub Copilot CLI and IntelliJ IDEA from the feature and module
  descriptions.
- Fixed wallpaper asset extensions from `.jpg` to `.png`.
- Updated Nerd Fonts to the five fonts actually downloaded. IBM Plex Mono uses
  the Nerd Fonts release asset `IBMPlexMono.zip` (the family is also known as
  Blex Mono).

### 11. DNF5 compatibility

**Status:** resolved.

Removed from `[main]`:

- `deltarpm` (removed from DNF5)
- `metadata_expire=never` (valid but undesirable)
- `color=always` (not a global `[main]` option in DNF5)

Kept `fastestmirror=True` after confirming it is a valid DNF5 option.

### 12. CI and branch validation

**Status:** resolved.

- Added `.github/workflows/ci.yml` with:
  - `bash -n` syntax checks
  - ShellCheck (`-S warning`)
  - actionlint
  - Fedora container smoke test (`--help`, `list`, comma rejection)
- `validate-branch.yml` now accepts `minor/` and `documentation/`.
- Workflow scripts pass PR branch names through environment variables instead
  of interpolating untrusted expressions directly into shell commands.

### 13. Runtime managers and prompt consolidated

**Status:** resolved.

- SDKMAN, NVM, rustup, manual `/usr/local/go`, and Starship were removed from
  module 20.
- `mise` now manages Java, Node.js, Python, Go, Rust, Maven, and Gradle.
- Oh My Posh is the default prompt with the `pure` theme.
- Migration `0004` removes only initora-generated activation blocks from
  `.bashrc`; `~/.sdkman`, `~/.nvm`, `~/.cargo`, and `/usr/local/go` are left in
  place and simply stop being activated.

### 14. CLI usability review

**Status:** resolved.

- Every invocation truncated the log, so `initora log` was empty. Actions now
  write one file per run and read-only commands write none.
- `initora install` without arguments asks for confirmation.
- Sudo keepalive is started once per run instead of once per module.
- `uninstall` also removes Bash completion and the GNOME menu entry.
- Removed the top-level `--all`, `--module`, and `--list` forms.
- Added `doctor`, `version`, per-command help, multi-module install, and log
  history. Migration `0005` refreshes the installed completion.

### 15. Outdated kubectl source

**Status:** resolved.

The legacy `storage.googleapis.com/kubernetes-release` bucket still answered, but
served `v1.31.0` as stable. Module 20 now uses `dl.k8s.io`, verifies the
checksum, and updates an outdated `/usr/local/bin/kubectl`.

### 16. Pending migrations after a clean install

**Status:** resolved.

`bootstrap.sh` never recorded migrations, so a new installation reported all of
them as pending. It now runs `initora migrate`. Migrations `0003` and `0004` only
act (and use `sudo`) when they find leftovers, and `0004` requires the generated
line after each legacy header.

`bootstrap.sh` also stopped reinstalling `bash-completion` on every run: it has no
command of its own, so the dependency check now asks `rpm` too.

### 17. AMD GPU detected on every machine

**Status:** resolved.

The `AMD|ATI` match also hit "comp**ati**ble" in `VGA compatible controller`.
GPU vendors are now matched by PCI ID (`8086`, `1002`, `10de`). The AMD branch
installs `mesa-va-drivers-freeworld`, since `mesa-va-drivers` is no longer a
separate package on current Fedora releases.

### 19. VS Code settings overwritten on every run

**Status:** resolved.

Module 20 rewrote `settings.json` and carried deprecated and invalid keys. The file now comes from a template and is created
only when missing; extensions come from a list. Files generated by older versions
are left as they are.

### 20. Desktop password dialogs during setup

**Status:** resolved.

Flatpak, `fwupdmgr`, and `loginctl` ran as the regular user, so polkit asked for
the password in a GNOME window. They now run through `sudo`, and `fwupdmgr` uses
`--no-reboot-check`.

### 21. corepack missing on Node 25+

**Status:** resolved.

Node 25 and later no longer ship `corepack`, so module 20 failed to enable it.
It is now installed with npm when missing. VS Code CLI deprecation warnings are
silenced during extension installation.

### 22. Alerts after a real module 20 run

**Status:** resolved.

- Installers run with `sudo -u` saw a reset `PATH`: Claude Code warned that
  `~/.local/bin` was missing and the Antigravity installer added it to `.bashrc`
  again. They now use `run_as_setup_user`.
- Empty Android SDK placeholder directories made Flutter report a broken SDK.
  They are no longer created, and migration `0006` removes empty ones.
- `egl-utils` is installed for `flutter doctor`, and pnpm/yarn are downloaded
  during setup so corepack does not prompt on first use.

### 23. Blank Antigravity menu icons

**Status:** resolved.

The generated launchers used the executable as `Icon`, so GNOME showed blank
entries. The IDE now uses its bundled `code.png`, and the desktop app icon is
extracted from `app.asar` to `initora-icon.png`. Migration `0007` fixes existing
launchers.

### 24. Secure Boot key missing before the NVIDIA build

**Status:** resolved.

Module 00 only printed the `mokutil --import` command, without making sure the
akmods key existed. It now generates the key before installing `akmod-nvidia`.

### 25. Flatpak themes reinstalled on every run

**Status:** resolved.

`is_flatpak_installed` listed apps only, so runtimes such as GTK themes were
never detected. It now lists everything installed.

### 26. Broken vendor download link aborted module 20

**Status:** resolved.

The Antigravity page advertised an IDE URL that returned 404, and
`cached_download` saved the HTML error page as the tarball. It now uses
`curl -f` into a `.part` file, so an HTTP error leaves nothing behind. A failed
Antigravity app logs a warning and the other app and the rest of the module
continue; rerun `initora install dev-tools` to retry.

### 27. Noisy re-runs of the AI CLI installers

**Status:** resolved.

- The Antigravity installer exits as soon as it finds `agy`, so `curl | bash`
  printed `curl: Failed writing body`. The module now skips the installer when
  `agy` exists; the CLI updates itself.
- `opencode upgrade --check` is not a valid flag and printed the help text. The
  module now runs `opencode upgrade` alone and warns if it fails.

### 28. Ptyxis did not follow the system font

**Status:** resolved.

`PTYXIS_USE_SYSTEM_FONT` had no effect: the module wrote `font-name` to the
profile schema, which has no such key (the error was hidden), and never set
`use-system-font`, which lives in the global `org.gnome.Ptyxis` schema. It now
writes both keys there. Existing installations get the fix by rerunning
`initora install desktop`.

## Current caveats

- **GTK3 Flatpak detection.** It reads linked libraries, so apps that load GTK3
  only at runtime (Python, for example) are not detected. Set their override
  with `flatpak override`.
- **GNOME extensions.** They load after the next login. An extension whose
  package was already installed is not enabled automatically.

- **VS Code format on save.** Only modified lines are formatted. Go, Rust, and
  files without source control are not formatted on save.
- **VS Code project JDK.** The runtime `name` (`JavaSE-<major>`) is written once;
  after a new Java major, edit it. The path follows mise automatically.
- **No full integration test.** CI does not run modules, because they install
  packages and modify the system. Validate modules in a Fedora VM or spare
  machine before release.
- **Secure Boot + NVIDIA.** The NVIDIA kernel module requires MOK enrollment.
  initora prints the command but cannot complete the firmware prompt.
- **x86_64 only.** ARM64 Fedora is not supported by the vendor downloads
  (kubectl, AWS CLI, some AppImages).
- **Android SDK setup is manual.** Run `studio`, complete the wizard, add the
  command-line tools, then `flutter doctor --android-licenses`; initora does not
  install the SDK or accept licenses.
- **Claude Code is CLI only.** Claude Desktop officially supports only
  Debian-based Linux distributions, so initora does not install it. Run `claude`
  to log in after installation.
- **KVM groups require a reboot.** Lingering keeps user services running across
  a logout, so they keep the old groups.
- **Dynamic vendor pages.** Android Studio and Antigravity downloads are scraped
  from official pages. If a vendor changes its HTML or advertises a dead link,
  the installer logs an error or warning instead of falling back to a pinned
  version.
- **User config is not migrated.** If a user config still contains obsolete
  variables (for example `ENABLE_SSD_TRIM` or `LOCALSEARCH_DISABLE_*`), they
  are simply ignored. Remove them manually with `initora config`.
- **Local clone path.** See finding 2 above.
- **`gpgcheck=False`.** See finding 4 above.
- **Module functions share one shell.** Avoid generic function names that could
  collide across modules; prefix private helpers with `_` and a module-specific
  name when in doubt.
- **Release workflow and branch deletion.** `release.yml` runs on
  `pull_request` `closed`. The `Bump Version on PR` commit must not contain
  `[skip ci]`, and the source branch should be kept until the `Automated
  Release` run finishes; deleting it at once may drop the run. If a release is
  missing, create it by hand with `gh release create` at the bump commit.
- **Two PRs merged back to back.** Both branches bump from the same `main`, so
  they carry the same version. The first one creates the release; for the
  second, `release.yml` logs a warning and skips instead of failing on the
  existing tag. Merge one PR, wait for its release, and let the other re-bump
  to get a separate release.
- **Bump commit and workflow approval.** A bump pushed by `github-actions[bot]`
  re-triggers the PR workflows as `action_required`, waiting for a maintainer to
  approve. `bump-pr-version.yml` pushes with the `RELEASE_BOT_TOKEN` secret (a
  fine-grained PAT with `Contents: Read and write` on this repository) to avoid
  that. If the secret is missing or expired, it falls back to `GITHUB_TOKEN` and
  the approval prompt returns.
