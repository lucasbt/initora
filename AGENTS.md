# AGENTS.md

Guidance for AI agents and contributors working on **initora**, a modular Fedora
Workstation bootstrap toolkit.

## Project scope

- Target: Fedora Workstation 40+ (developed against Fedora 44), `x86_64` only.
- Tested on: Intel Gen12+ (Tiger Lake / 11th gen+), AMD RDNA 1+ (RX 5000+), NVIDIA Turing+ (RTX 20+).
- Minimum: 16 GiB RAM, NVMe SSD, x86_64.
- Note: Intel iGPU VA-API (iHD) requires Gen12+; older Intel GPUs work without hardware video acceleration.
- The project is a Bash toolkit, not an application framework. Keep changes
  small, explicit, and consistent with the existing module style.

## Repository map

```text
bootstrap.sh              # Installer: deps, clone, symlink, config, completion, .desktop
initora                   # CLI: module discovery/execution, migrations, self-update
initora-default.config    # Default configuration (copied to ~/.config/initora/)
utils.sh                  # Logging, DNF/Flatpak/GSettings helpers, download helpers
version                   # Version file (bumped automatically by CI)
modules/00-system.sh      # DNF, repos, multimedia, GPU/VA-API, base packages
modules/10-packages.sh    # RPM/Flatpak bulk installs and vendor apps
modules/20-dev-tools.sh   # Runtimes, containers, editors, cloud, AI CLIs (Antigravity, OpenCode, Claude Code)
modules/30-desktop.sh     # GNOME settings, Ptyxis, LocalSearch, fonts, wallpapers
modules/40-optimizations.sh # sysctl and journald limits
data/                     # Package and GSettings lists
migrations/               # One-shot upgrades applied by `initora update`
completions/              # Bash completion
assets/                   # Logos, icons, wallpapers (see .agents/architecture.md)
.github/workflows/        # CI, branch validation, version bump, release
.agents/                  # Detailed contributor/agent documentation
```

The project page lives on the separate `gh-pages` branch (see
[Project page](#project-page)).

## Common commands

```bash
# Install / refresh the local installation
bash bootstrap.sh

# Full setup (all modules) — short form
initora -ia

# Full setup (explicit form; plain `initora install` asks for confirmation)
initora install --all

# One or more modules by number or name
initora install 20
initora install system dev-tools

# Inspect and maintain
initora list
initora doctor
initora update
initora migrate
initora config
initora log
initora help <command>

# Validation
bash -n bootstrap.sh initora utils.sh modules/*.sh migrations/*.sh
shellcheck -x -S warning bootstrap.sh initora utils.sh modules/*.sh migrations/*.sh completions/*.bash
actionlint .github/workflows/*.yml
```

`initora -ia` is the supported short form for a full installation. Several
modules are separated by spaces; comma-separated lists such as `-m 20,30` are
**not** supported.

### CLI conventions

- Exit codes: `0` success, `1` failure, `2` usage error (`_usage_error`).
- Validate every argument before the banner, logs, or `sudo`.
- Read-only commands (`help`, `version`, `list`, `doctor`, `log`) must not create
  the user config, write logs, or purge the cache. Actions call `_begin_action`.
- Never prompt without a terminal; require an explicit flag instead.
- A new command or option updates `_cmd_help`, the completion script, the README
  "Usage & CLI" section, the CI smoke test, and the project page.

## Engineering rules

1. **Bash strict mode.** Entry points use `set -Eeuo pipefail`. Preserve it.
2. **Idempotency.** Every module must be safe to re-run. Detect existing state
   and `skip` instead of reinstalling or overwriting user files.
3. **Use the helpers.** Prefer `run_as_root`, `dnf_install`, `dnf_remove`,
   `cached_download`, `ask_yes_no`, `has_cmd`, `is_rpm_installed`, and the
   `log_*`/`step`/`ok`/`skip` functions over ad-hoc shell.
4. **Terminal-only authentication.** Run privileged operations (system Flatpak,
   `fwupdmgr`, `loginctl`, system units) through `run_as_root`. Letting them ask
   polkit opens a password dialog on the desktop.
5. **User context.** Never assume UID 1000 or a fixed home directory. Use
   `SETUP_USER`, `SETUP_HOME`, and `id -u "$user"` when a UID is required.
6. **Do not disable system services.** Older versions disabled ABRT,
   ModemManager, GNOME Remote Desktop, `NetworkManager-wait-online`, and DNF
   makecache units. That block was removed intentionally; do not reintroduce it.
   GNOME Software update checks are disabled through `gsettings` only.
7. **Do not chown the home directory.** `cleanup()` only removes cache files
   and stops the sudo keepalive. Never run `chown -R` over `$HOME` and never
   run `dnf autoremove` as part of cleanup.
8. **DNF5 compatibility.** Use options supported by DNF5. Do not add
   `deltarpm`, `color=always`, or `metadata_expire=never` to `[main]`.
   `fastestmirror` is valid in DNF5.
9. **`gpgcheck=False` is intentional.** It is required for some third-party
   repositories used by this project. Do not change it without an explicit
   decision and a migration.
10. **Keep the NVIDIA RPM Fusion repo.** `rpmfusion-nonfree-nvidia-driver` is
   required for hybrid NVIDIA laptops and must not be added to the unwanted
   repository list.
11. **Fonts.** JetBrains Mono, Fira Code, and Cascadia Code come from RPM
    packages. Only fonts without an RPM equivalent are downloaded by the
    Nerd Fonts installer: Hack, Meslo, Source Code Pro, Ubuntu Mono, and
    IBM Plex Mono (Blex Mono; release asset `IBMPlexMono.zip`).
12. **Migrations.** State lives in `~/.config/initora/migrations_applied`.
    Migration functions are named `migration_NNNN_description()`. Only add a
    migration when an existing installation needs a one-time fix. `bootstrap.sh`
    runs every pending migration, including on clean systems, so each one must
    check the system state first, change nothing (and request no `sudo`) when
    there is nothing to fix, match only initora-generated content, and return
    non-zero when a change fails.
13. **Versioning.** Never edit `version` manually in a feature PR. The
    `Bump Version on PR` workflow bumps it based on the branch prefix.
    Documentation and CI branches (`docs/`, `documentation/`, `ci/`) do not bump
    or release.
14. **Language runtimes.** Use `mise` for Java, Node.js, Python, Go, and Rust.
    Do not reintroduce SDKMAN, NVM, rustup, or manual `/usr/local/go`
    installations. Oh My Posh is the default shell prompt; do not reintroduce
    Starship.

## Project page

<https://lucasbt.github.io/initora/> is served from the root of the `gh-pages`
branch: a single static EN/PT page (`index.html`, `styles.css`, `i18n.js`,
`assets/`) that covers features, requirements, installation, modules, installed apps, CLI,
configuration, safety, and contributing.

- A change that alters something the page states (module behavior, installed
  tools or their source, commands, switches, defaults, requirements) also updates
  the page, in a separate pull request into `gh-pages`.
- The code is the source of truth; the page describes only what it does.
- Read `.agents/pages.md` before editing: section sources, translation rules,
  validation, and publishing.

## Change workflow (mandatory)

Every change, including documentation, follows this flow. Never commit directly
to `main`.

1. **Branch.** Reuse the current branch only if it is still open (not merged or
   deleted on the remote) and the change belongs to it. Otherwise create a new
   one from an up-to-date `origin/main`.
2. **Name.** Use a semantic prefix accepted by `Validate Branch Name`
   (`feature/`, `fix/`, `chore/`, `ci/`, `docs/`, `major/`, ...). The prefix decides
   the version bump; see `CONTRIBUTING.md`.
3. **Commit.** Run the safety checklist below and write Conventional Commits
   messages (`feat:`, `fix:`, `docs:`, `chore:`). Before opening the PR, run
   `bash -n`, `shellcheck`, and `actionlint` on the branch (see
   `.agents/testing.md`) and state the result in the PR description. Do not
   leave this to CI; if a tool is missing, install it first.
4. **Pull request.** Push the branch and open a PR into `main`, unless one is
   already open for it. The PR runs CI and is the only way to promote changes to
   `main` and trigger the release pipeline.

**Page changes** are the exception to steps 1 and 4: branch from
`origin/gh-pages` and open the PR into `gh-pages`. Merging it publishes the site.

The work is not finished until the PR exists, including the page PR when the
change calls for one.

## Safety checklist before committing

- [ ] `bash -n` passes for every changed shell file.
- [ ] `shellcheck -x -S warning` passes (full command under Common commands).
- [ ] `actionlint` passes. Run both linters on every branch before the PR, even
      for documentation-only changes; they are fast.
- [ ] New config variables have defaults in `initora-default.config` and are
      documented in `.agents/configuration.md`.
- [ ] New packages exist in Fedora/RPM Fusion or are installed by a vendor
      installer; avoid duplicate sources (RPM + Nerd Fonts, for example).
- [ ] No secrets, tokens, or machine-specific paths were added.
- [ ] Existing user configuration is not overwritten.
- [ ] The project page is still accurate, or a `gh-pages` PR updates it.

## Related documentation

- `.agents/architecture.md` — execution flow, user detection, migrations.
- `.agents/modules.md` — what each module installs and configures.
- `.agents/configuration.md` — configuration variables and data lists.
- `.agents/performance.md` — tuning decisions and rationale.
- `.agents/known-issues.md` — resolved findings and current caveats.
- `.agents/testing.md` — CI jobs and local validation.
- `.agents/pages.md` — project page scope, rules, and publishing.
