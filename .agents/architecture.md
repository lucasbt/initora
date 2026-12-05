# Architecture

## Overview

initora has two entry points:

1. `bootstrap.sh` — installs the toolkit for the current user.
2. `initora` — runs modules, applies migrations, and self-updates.

Modules are plain Bash files sourced into the `initora` process. They share
the same shell, helpers, configuration, and logging functions.

## Bootstrap flow

`bootstrap.sh` runs as the regular user (not root):

1. Checks/install dependencies: `git`, `curl`, `gum`, `bash-completion`.
2. Detects whether it was started from a local clone. If yes, that clone is
   used; otherwise the repository is cloned to `~/.local/share/initora`.
3. Creates `~/.local/bin/initora` as a symlink to the installation.
4. Copies `initora-default.config` to `~/.config/initora/initora.config`
   (never overwrites an existing config).
5. Installs Bash completion to
   `~/.local/share/bash-completion/completions/initora`.
6. Creates a GNOME `.desktop` entry that launches `initora` inside Ptyxis.
7. Runs `initora migrate` (skipped when installing from a clone outside the
   canonical path).

> The `initora` CLI resolves its code from
> `${SETUP_HOME}/.local/share/initora` (the canonical install path). For
> development, keep the working clone at that path or run module files
> directly with `bash modules/NN-name.sh`.

## CLI flow (`initora`)

1. `set -Eeuo pipefail` and an `ERR` trap that prints module, line, command,
   and stack trace to both the terminal and the log.
2. `_detect_user` resolves the real user from `SETUP_USER`, `SUDO_USER`,
   `logname`, or the current user, and sets `SETUP_HOME`.
3. `HOME` is exported as `SETUP_HOME`; canonical paths are derived:
   - `SCRIPT_DIR=~/.local/share/initora`
   - `CONFIG_DIR=~/.config/initora`
   - `CACHE_DIR=~/.cache/initora`
4. `utils.sh`, `initora-default.config`, and the user config (when present) are
   sourced. `LOG_FILE` starts as `/dev/null`.
5. Modules are discovered from `modules/NN-name.sh`; the description comes from
   the `# modules/NN-name.sh -- Description` header line.
6. `main` shows help for `-h`/`--help` after any command, then dispatches:
   - no args → interactive menu (`gum`, or Bash `select`); requires a terminal
   - `install` / `-i`, and `-ia` (= `install --all`)
   - `list`, `doctor`, `update`, `migrate`, `config`, `log`, `uninstall`
   - `help` / `-h` / `--help`, `version` / `-V` / `--version`
7. Modules are executed by the function `module_NN_name`.

### Module selection

- Module IDs are a number (`20`), name (`dev-tools`), or full name
  (`20-dev-tools`), given positionally or with `-m`/`--module`.
- Several modules are separated by spaces. All are resolved before any runs, then
  deduplicated and run in numeric order. `-m 20,30` is a usage error.
- `install` without targets or flags asks for confirmation; `--all` and `--yes`
  skip it, and one of them is required without a terminal.
- Exit codes: `0` success, `1` failure, `2` usage error.

## Package helpers

`is_rpm_installed` accepts a package name or a local `.rpm` file. For a file it
checks the exact version, so `dnf_install <file>` applies upgrades. `dnf_install`
calls DNF only for what is missing; `dnf_remove` removes only what is installed.
Virtual provides are not matched by name and are left for DNF to resolve.

## Logging and errors

`utils.sh` provides `log_info`, `log_success`, `log_warn`, `log_error`,
`log_section`, `step`, `ok`, and `skip`. Messages go to the terminal (colors are
off without a TTY or with `NO_COLOR`) and to `$LOG_FILE`.

`_begin_action` (used by `install`, the menu, `update`, and `migrate`) creates the user config if missing, marks the cache for cleanup, and
calls `_start_log`, which writes `$CACHE_DIR/logs/<timestamp>-<command>-<pid>.log`,
points `$CACHE_DIR/initora.log` at it, and keeps the 10 newest files.

The `ERR` trap in `initora` prints a stack trace and exits with the failing
command's status. Modules should return non-zero on unrecoverable errors.

## Sudo handling

`initialize_sudo` validates sudo and starts one background keepalive loop per
run; later calls return immediately.
`cleanup` stops that loop on exit. `run_as_root` executes directly when
already root, otherwise via `sudo`. `initora update` calls `initialize_sudo`
before applying migrations because migrations may need root.

User-level installers run through `run_as_setup_user`, which keeps the user's
`HOME` and `PATH` (plain `sudo -u` would reset `PATH`).

All privileged operations go through `run_as_root`, so authentication happens
only in the terminal; commands left to polkit would open a desktop dialog.

## Cleanup

After a successful action, `cleanup()` deletes everything in `$CACHE_DIR` except
`logs/` and `*.log`. Read-only commands leave the cache alone. It does not touch
the home directory, does not change ownership, and does not run `dnf autoremove`.

## Migrations

Migrations live in `migrations/NNNN-description.sh` and define
`migration_NNNN_description()`. Applied IDs are stored one per line in
`~/.config/initora/migrations_applied`, outside the Git working tree so that
`initora update` (`git reset --hard` + `git clean -fd`) cannot erase them.

Migrations run from `bootstrap.sh`, `initora migrate`, and `initora update`.
Because they also run on clean systems and reinstalls, each one decides from the
system state: it acts only on initora-generated leftovers and requests `sudo`
only when it has something to change.

`initora update`:

1. Detects local changes and asks before discarding them.
2. Pulls or resets to `origin/main`.
3. Restores executable bits.
4. Runs all pending migrations.
5. Refreshes the installed Bash completion.
6. Prints the version and the changelog between revisions.

## Completion and desktop integration

- `completions/initora-completion.bash` completes commands, their options, and
  module names resolved from `initora list` (which keeps number and `NN-name` as
  its first two columns).
- `bootstrap.sh` and migration `0001` create the `.desktop` entry.
- `bootstrap.sh` and migration `0002` install Bash completion.

## Image assets

| File in `assets/` | Used by | Content |
| :--- | :--- | :--- |
| `initora.png` (1024 px) | GNOME menu entry (`bootstrap.sh`, migration `0001`) | Stacked logo |
| `initora_logo_stacked.png` (1024 px) | Top of the README | Stacked logo |
| `initora_icon_512.png` (512 px) | Not referenced on `main` | Stacked logo |
| `initora_icon_16.png`, `initora_icon_32.png` | Not referenced on `main` | Symbol only; the wordmark is unreadable at these sizes |
| `wallpaper.png` | `data/gnome-settings.list` | Desktop and lock screen background |
| `favicon.ico`, `initora_logo_{lilac,mono,neon,subtle}.png`, `wallpaper-alt.png` | Not referenced on `main` | Earlier artwork and alternatives |

- The stacked logo is the symbol above the `initora` wordmark (Sora 700, "ora"
  in a `#a78bfa` to `#ec4899` gradient) on a black rounded card with a violet
  halo and transparent corners. Its source file is not in the repository.
- The plain symbol, without card or wordmark, is
  `assets/initora_icon_512.png` on the `gh-pages` branch.
- `initora.png` keeps its name and path: installed menu entries point to it.
- The `gh-pages` branch has its own copies; changing an image here does not
  change the site.

## CI and release automation

- `.github/workflows/ci.yml` runs ShellCheck, `bash -n`, actionlint, and a
  Fedora container smoke test.
- `.github/workflows/validate-branch.yml` enforces branch prefixes.
- `.github/workflows/bump-pr-version.yml` bumps `version` on PRs.
- `.github/workflows/release.yml` creates the tag and GitHub Release after a
  merge. Documentation and CI branches (`docs/`, `documentation/`, `ci/`) skip
  both the bump and the release.
