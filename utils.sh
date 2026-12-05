#!/usr/bin/env bash
# =============================================================================
# utils.sh — Global utility functions for initora
# =============================================================================
# Usage: source utils.sh
# =============================================================================

# --- Colors ---
CLR_RESET='\033[0m'
CLR_RED='\033[0;31m'
CLR_GREEN='\033[0;32m'
CLR_YELLOW='\033[1;33m'
CLR_BLUE='\033[0;34m'
CLR_CYAN='\033[0;36m'
CLR_MAGENTA='\033[0;35m'
CLR_ORANGE='\033[38;5;208m'
CLR_BOLD='\033[1m'
CLR_DIM="\e[2m"

# Plain output when NO_COLOR is set (https://no-color.org) or stdout is not a TTY
if [[ -n "${NO_COLOR:-}" || ! -t 1 ]]; then
  CLR_RESET='' CLR_RED='' CLR_GREEN='' CLR_YELLOW='' CLR_BLUE=''
  CLR_CYAN='' CLR_MAGENTA='' CLR_ORANGE='' CLR_BOLD='' CLR_DIM=''
fi

_UTILS_LOADED=true

# =============================================================================
# Logging
# =============================================================================
_LABEL_WIDTH=5

LOG_FILE="${HOME}/.cache/initora/initora.log"
mkdir -p "$(dirname "$LOG_FILE")"

_timestamp() {
  date '+%Y-%m-%d %H:%M:%S'
}

_term_line() {
  local color="$1"; shift
  local icon="$1"; shift
  local label="$1"; shift
  local msg="$*"

  printf "%b%s %-*s %s%b\n" \
    "$color" "$icon" "$_LABEL_WIDTH" "$label" "$msg" "$CLR_RESET"
}

_log_file() {
  local level="$1"; shift
  local msg="$*"

  [[ -z "$LOG_FILE" ]] && return 0

  mkdir -p "$(dirname "$LOG_FILE")" 2>/dev/null || return 0

  printf "[%s] %-5s %s\n" "$(_timestamp)" "$level" "$msg" >> "$LOG_FILE" 2>/dev/null || true
}

# =============================================================================
# Log (técnico)
# =============================================================================

log_info() {
  _log_file "INFO" "$*"
  _term_line "$CLR_DIM" "●" "INFO" "$*"
}

log_success() {
  _log_file "DONE" "$*"
  _term_line "$CLR_GREEN" "✔" "DONE" "$*"
}

log_warn() {
  _log_file "WARN" "$*"
  _term_line "$CLR_ORANGE" "▲" "WARN" "$*"
}

log_error() {
  _log_file "ERROR" "$*"
  _term_line "$CLR_RED" "✖" "ERROR" "$*"
}

log_section() {
  local msg="$*"

  # terminal
  echo ""
  echo -e "${CLR_BOLD}${CLR_BLUE}═════════════════════════════════════════════${CLR_RESET}"
  echo -e "${CLR_BOLD}${CLR_BLUE}  ● ${msg}${CLR_RESET}"
  echo -e "${CLR_BOLD}${CLR_BLUE}═════════════════════════════════════════════${CLR_RESET}"

  # arquivo
  {
    echo ""
    printf "[%s] ==========================================\n" "$(_timestamp)"
    printf "[%s]   %s\n" "$(_timestamp)" "$msg"
    printf "[%s] ==========================================\n" "$(_timestamp)"
  } >> "$LOG_FILE"
}

# =============================================================================
# Progress
# =============================================================================

step() {
  echo ""
  _log_file "STEP" "$*"
  _term_line "$CLR_BOLD$CLR_MAGENTA" "▶" "STEP" "$*"
}

ok() {
  _log_file "OK" "$*"
  _term_line "$CLR_BOLD$CLR_GREEN" "✔" "OK" "$*"
}

skip() {
  _log_file "SKIP" "$*"
  _term_line "$CLR_BOLD$CLR_CYAN" "⏭" "SKIP" "$*"
}

# =============================================================================
# Privilege helpers
# =============================================================================

# Require root — re-executes the current script with sudo if not already root.
# Passes SETUP_USER and SETUP_HOME so the real user identity is preserved.
require_root() {
  if [[ $EUID -ne 0 ]]; then
    log_info "Root access required. Re-running with sudo..."
    exec sudo \
      SETUP_USER="$SETUP_USER" \
      SETUP_HOME="$SETUP_HOME" \
      LOG_FILE="$LOG_FILE" \
      "$0" "$@"
  fi
}

is_root() { [[ $EUID -eq 0 ]]; }

# Runs a command with sudo only when not already root.
# Usage: run_as_root <command> [args...]
run_as_root() {
  if is_root; then
    "$@"
  else
    sudo "$@"
  fi
}

# Runs a command as SETUP_USER with their HOME and ~/.local/bin in PATH. Plain
# `sudo -u` resets PATH, so user-level installers report ~/.local/bin as missing
# and some of them edit .bashrc to add it again.
# Usage: run_as_setup_user <command> [args...]
run_as_setup_user() {
  local user="${SETUP_USER:-$USER}"
  local user_home="${SETUP_HOME:-$HOME}"
  sudo -u "$user" env HOME="$user_home" PATH="${user_home}/.local/bin:${PATH}" "$@"
}

# =============================================================================
# Checks
# =============================================================================

# Check whether a package is installed. Accepts a package name or a local .rpm
# file; for a file, that exact version must be installed.
is_rpm_installed() {
  local target="$1"

  if [[ "$target" == *.rpm && -f "$target" ]]; then
    target=$(rpm -qp --queryformat '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}' \
      "$target" 2>/dev/null) || return 1
  fi

  [[ -n "$target" ]] && rpm -q "$target" &>/dev/null
}

# Check whether a Flatpak app or runtime (such as a GTK theme) is installed
is_flatpak_installed() {
  flatpak list --columns=application 2>/dev/null | grep -qx "$1"
}

# Check whether a binary is available in PATH
has_cmd() {
  command -v "$1" &>/dev/null
}

# Check whether a systemd unit is enabled
is_service_enabled() {
  systemctl is-enabled "$1" &>/dev/null
}

# Check whether a systemd unit is active (running)
is_service_active() {
  systemctl is-active "$1" &>/dev/null
}

# =============================================================================
# DNF helpers
# =============================================================================

# Install RPM packages, skipping those already present
dnf_install() {
  local to_install=() present=0
  for pkg in "$@"; do
    if ! is_rpm_installed "$pkg"; then
      to_install+=("$pkg")
    else
      present=$((present + 1))
    fi
  done
  # One summary line: package lists can hold well over a hundred names
  if [[ $present -gt 0 ]]; then
    log_info "Already installed: ${present} of $# package(s)"
  fi
  if [[ ${#to_install[@]} -gt 0 ]]; then
    log_info "Installing RPMs: ${to_install[*]}"
    run_as_root dnf install -y --skip-broken --allowerasing --skip-unavailable "${to_install[@]}"
  fi
}

# Remove RPM packages, skipping those not installed
dnf_remove() {
  local to_remove=()
  for pkg in "$@"; do
    if is_rpm_installed "$pkg"; then
      to_remove+=("$pkg")
    fi
  done
  if [[ ${#to_remove[@]} -gt 0 ]]; then
    log_info "Removing packages: ${to_remove[*]}"
    run_as_root dnf remove -y "${to_remove[@]}"
  fi
}

# Enable a COPR repository if not already enabled
dnf_copr_enable() {
  local repo="$1"
  if ! dnf copr list --enabled 2>/dev/null | grep -q "$repo"; then
    log_info "Enabling COPR: $repo"
    run_as_root dnf copr enable -y "$repo"
  else
    log_info "COPR already enabled: $repo"
  fi
}

# Add a DNF repository from a repofile URL if not already present
dnf_repo_add() {
  local repo_id="$1"
  local repo_url="$2"
  if ! dnf repolist --enabled 2>/dev/null | grep -q "^${repo_id}"; then
    log_info "Adding DNF repository: $repo_id"
    run_as_root dnf config-manager addrepo --from-repofile="$repo_url"
  else
    log_info "Repository already present: $repo_id"
  fi
}

# =============================================================================
# Flatpak helpers
# =============================================================================

# Install a Flatpak app system-wide if not already installed. Runs through sudo:
# as a regular user, Flatpak asks for the password in a desktop (polkit) dialog.
flatpak_install() {
  local remote="${1}"
  local app="${2}"
  if ! is_flatpak_installed "$app"; then
    log_info "Installing Flatpak: $app"
    run_as_root flatpak install --system -y --noninteractive "$remote" "$app"
  else
    log_info "Flatpak already installed: $app"
  fi
}

# =============================================================================
# GSettings helper
# Usage: gs_set "schema" "key" "value"
# =============================================================================
gs_set() {
  local schema="$1"
  local key="$2"
  local value="$3"
  local user="${SETUP_USER:-$USER}"

  local user_id
  user_id=$(id -u "$user")

  sudo -u "$user" \
    XDG_RUNTIME_DIR="/run/user/$user_id" \
    DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$user_id/bus" \
    gsettings set "$schema" "$key" "$value" 2>/dev/null

  if [[ $? -eq 0 ]]; then
    log_success "gsettings: [$schema] $key = $value"
  else
    log_warn "gsettings failed: [$schema] $key = $value"
  fi
}

# Appends an item to a GSettings string list, keeping the existing entries.
# Does nothing when the item is already there.
# Usage: gs_list_add <schema> <key> <item>
gs_list_add() {
  local schema="$1" key="$2" item="$3"
  local user="${SETUP_USER:-$USER}"
  local user_id current updated

  user_id=$(id -u "$user") || return 1

  local session=(sudo -u "$user"
    XDG_RUNTIME_DIR="/run/user/$user_id"
    DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$user_id/bus")

  # A failed read must not be treated as an empty list: it would be overwritten
  if ! current=$("${session[@]}" gsettings get "$schema" "$key" 2>/dev/null); then
    log_warn "gsettings failed: could not read [$schema] $key"
    return 1
  fi

  [[ "$current" == *"'${item}'"* ]] && return 0

  case "$current" in
    "@as []"|"[]") updated="['${item}']" ;;
    \[*\])         updated="${current%]}, '${item}']" ;;
    *)
      log_warn "gsettings: [$schema] $key is not a list: $current"
      return 1
      ;;
  esac

  if ! "${session[@]}" gsettings set "$schema" "$key" "$updated" 2>/dev/null; then
    log_warn "gsettings failed: [$schema] $key += $item"
    return 1
  fi

  log_success "gsettings: [$schema] $key += $item"
}

# Apply all entries from gnome-settings.list.
# File format: schema key value
# Values support ${VAR} references from initora-default.config (expanded via envsubst).
apply_gnome_settings_file() {
  local settings_file="$1"
  local user="${SETUP_USER:-$USER}"

  [[ ! -f "$settings_file" ]] && {
    log_error "Settings file not found: $settings_file"
    return 1
  }

  log_info "Applying GNOME settings from: $settings_file"

  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ "$line" =~ ^[[:space:]]*$ ]] && continue
    [[ "$line" =~ ^[[:space:]]*# ]] && continue

    # Expande variáveis mas preserva aspas
    expanded=$(eval "echo \"$line\"")

    # Divide apenas nos DOIS primeiros campos
    schema="${expanded%% *}"
    rest="${expanded#"$schema "}"
    key="${rest%% *}"
    value="${rest#"$key "}"

    [[ -z "$schema" || -z "$key" || -z "$value" ]] && continue

    gs_set "$schema" "$key" "$value"

  done < "$settings_file"
}

# =============================================================================
# sysctl helper
# =============================================================================

sysctl_set() {
  local key="$1"
  local value="$2"
  local conf_file="${3:-/etc/sysctl.d/99-initora.conf}"
  sed -i "/^${key}/d" "$conf_file" 2>/dev/null || true
  echo "${key} = ${value}" >> "$conf_file"
  sysctl -w "${key}=${value}" &>/dev/null || true
  log_success "sysctl: $key = $value"
}

# =============================================================================
# File helpers
# =============================================================================

# Ensure a line exists in a file (idempotent)
ensure_line() {
  local line="$1"
  local file="$2"
  grep -qxF "$line" "$file" 2>/dev/null || echo "$line" >> "$file"
}

# Replace a managed block in the target user's .bashrc.
# Usage: set_user_bashrc_block <marker> <content> [bashrc]
# An empty content removes the block. User-owned lines are preserved.
set_user_bashrc_block() {
    local marker="$1"
    local content="${2:-}"
    local bashrc="${3:-${SETUP_HOME:-$HOME}/.bashrc}"
    local user="${SETUP_USER:-$USER}"
    local tmp uid gid rc

    tmp=$(mktemp) || return 1

    if [[ -f "$bashrc" ]]; then
        awk -v start="# >>> initora: ${marker}" \
            -v end="# <<< initora: ${marker}" '
            $0 == start { skipping = 1; next }
            skipping && $0 == end { skipping = 0; next }
            !skipping { print }
        ' "$bashrc" > "$tmp" || true
    fi

    if [[ -n "$content" ]]; then
        {
            printf '# >>> initora: %s\n' "$marker"
            printf '%s\n' "$content"
            printf '# <<< initora: %s\n' "$marker"
        } >> "$tmp"
    fi

    uid=$(id -u "$user") || { rm -f "$tmp"; return 1; }
    gid=$(id -gn "$user") || { rm -f "$tmp"; return 1; }

    run_as_root install -o "$uid" -g "$gid" -m 0644 "$tmp" "$bashrc"
    rc=$?
    rm -f "$tmp"
    return "$rc"
}

# Prints the icon path of an Antigravity tarball installation. The IDE ships a
# PNG; the desktop app keeps its icon inside app.asar, so it is extracted into
# the install directory.
# Usage: antigravity_icon <install_dir>
antigravity_icon() {
  local install_dir="$1"
  local png="${install_dir}/resources/app/resources/linux/code.png"
  local asar="${install_dir}/resources/app.asar"
  local icon="${install_dir}/initora-icon.png"

  if [[ -f "$png" ]]; then
    printf '%s\n' "$png"
    return 0
  fi

  [[ -f "$asar" ]] || return 1
  has_cmd jq || dnf_install jq >&2 || return 1

  # asar layout: header size at byte 4, JSON length at byte 12, JSON at byte 16;
  # file offsets are relative to the end of the header (byte 8 + header size)
  local header_size json_len entry offset size tmp
  header_size=$(od -An -tu4 -j4 -N4 "$asar" | tr -d ' ') || return 1
  json_len=$(od -An -tu4 -j12 -N4 "$asar" | tr -d ' ') || return 1
  entry=$(dd if="$asar" iflag=skip_bytes,count_bytes skip=16 count="$json_len" status=none |
    jq -er '.files["icon.png"] | "\(.offset) \(.size)"') || return 1
  read -r offset size <<< "$entry"

  tmp=$(mktemp) || return 1
  if ! dd if="$asar" of="$tmp" iflag=skip_bytes,count_bytes \
      skip="$((8 + header_size + offset))" count="$size" status=none ||
    [[ "$(head -c 4 "$tmp" | tail -c 3)" != "PNG" ]] ||
    ! run_as_root install -m 0644 "$tmp" "$icon"; then
    rm -f "$tmp"
    return 1
  fi

  rm -f "$tmp"
  printf '%s\n' "$icon"
}

# Create a timestamped backup of a file
backup_file() {
  local file="$1"

  [[ -f "$file" ]] || return 0

  sudo cp "$file" "$file.bak.$(date +%Y%m%d%H%M%S)"
}

cached_download() {
    local url="$1"
    local output="$2"

    if [ ! -f "$output" ]; then
        log_info "Downloading $(basename "$output")"
        # -f: an HTTP error must fail instead of saving the error page
        if ! curl -fL "$url" -o "${output}.part"; then
            rm -f "${output}.part"
            return 1
        fi
        mv "${output}.part" "$output"
    else
        log_info "Using cached $(basename "$output")"
    fi
}

# -----------------------------------------------------------------------------
# ask_yes_no "Question?" "default"
# default: "y" | "n" (optional, defaults to "n" if omitted)
# Returns 0 (true) for yes, 1 (false) for no
# If stdin is not a terminal (non-interactive), returns the default silently
# -----------------------------------------------------------------------------
ask_yes_no() {
    local question="$1"
    local default="${2:-n}"
    local prompt answer

    # Definir prompt visual baseado no default
    if [[ "${default,,}" == "y" ]]; then
        prompt="[Y/n]"
    else
        prompt="[y/N]"
    fi

    # Modo não-interativo (pipe, CI, script sem TTY) — aplica o default silenciosamente
    if [[ ! -t 0 ]]; then
        log_warn "$question $prompt → non-interactive, defaulting to: $default"
        [[ "${default,,}" == "y" ]] && return 0 || return 1
    fi

    # Timeout de 30s — se não responder, aplica o default
    while true; do
        echo -en "\n${CLR_YELLOW}?${CLR_RESET} $question $prompt " >&2
        if ! read -r -t 30 answer; then
            echo >&2
            log_warn "No response after 30s — defaulting to: $default"
            [[ "${default,,}" == "y" ]] && return 0 || return 1
        fi

        # Enter sem digitar nada = aceitar default
        if [[ -z "$answer" ]]; then
            answer="$default"
        fi

        case "${answer,,}" in
            y|yes) return 0 ;;
            n|no)  return 1 ;;
            *)
                echo -e "${CLR_YELLOW}  Please answer y or n.${CLR_RESET}" >&2
                ;;
        esac
    done
}

get_installed_version() {
    local pkg="$1"
    local version

    version=$(rpm -q --qf '%{VERSION}\n' "$pkg" 2>/dev/null) || return 1

    printf '%s\n' "$version" | head -n1
}

version_ge() {
    local current="$1"
    local target="$2"

    [[ -z "$current" || -z "$target" ]] && return 1

    [[ "$(printf '%s\n%s\n' "$current" "$target" | sort -V | tail -n1)" == "$current" ]]
}
