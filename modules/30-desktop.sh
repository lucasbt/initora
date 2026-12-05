#!/usr/bin/env bash
# =============================================================================
# modules/30-desktop.sh -- GNOME Desktop Customization and Accessibility
#
# Tasks:
#   - System Settings: Night Light, dark theme, text scaling, and window buttons.
#   - Productivity: Fixed workspaces and custom keybindings.
#   - Terminal: Deep Ptyxis terminal profile configuration (fonts, colors, shell).
#   - Search: LocalSearch file indexing (enabled by default).
#   - Assets: Installs Nerd Fonts, Microsoft fonts, and curated wallpaper collections.
#   - GNOME Extensions: Installs and enables data/gnome-extensions.list.
#   - Flatpak: Applies adw-gtk3 to the apps that still use GTK3.
#   - GNOME Software: Removes it from the overview search.
#   - Firefox: Replaces the Fedora start page through a system policy.
# =============================================================================

MODULE_NAME="30-desktop"

# -----------------------------------------------------------------------------
# Helper: run command as user with proper GNOME DBus session
# -----------------------------------------------------------------------------
_run_as_user() {
    local user="$1"
    shift

    local uid
    uid=$(id -u "$user")

    sudo -u "$user" \
        XDG_RUNTIME_DIR="/run/user/$uid" \
        DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
        "$@"
}

# Font list
# Fonts already provided by RPM packages are not duplicated here:
#   JetBrains Mono -> jetbrains-mono-fonts-all
#   Fira Code      -> fira-code-fonts
#   Cascadia Code  -> cascadia-code-fonts
FONTS=(
  "Hack"
  "Meslo"
  "SourceCodePro"
  "UbuntuMono"
  "IBMPlexMono"    # Blex Mono / IBM Plex Mono (Nerd Fonts asset name)
)

module_30_desktop() {
  log_section "Module: GNOME Desktop and Accessibility"

  _apply_gnome_settings
  _configure_flatpak_gtk3_theme
  _install_gnome_extensions
  _configure_software_search
  _configure_firefox_homepage
  _configure_ptyxis_profile
  _configure_localsearch
  _install_wallpapers
  _install_fonts
  _install_microsoft_fonts

  log_success "Module $MODULE_NAME completed."
}

# -----------------------------------------------------------------------------
# Only extensions installed by this run are enabled, so that one the user turned
# off stays off.
_install_gnome_extensions() {
  step "Installing GNOME extensions"

  if [[ "${INSTALL_GNOME_EXTENSIONS:-true}" != "true" ]]; then
    skip "GNOME extensions disabled in config"
    return 0
  fi

  local list_file="${SCRIPT_DIR}/data/gnome-extensions.list"
  if [[ ! -f "$list_file" ]]; then
    log_warn "Extension list not found: ${list_file}"
    return 0
  fi

  local pkg uuid rest
  local packages=() new_packages=()
  local -A uuids=()
  while read -r pkg uuid rest || [[ -n "$pkg" ]]; do
    [[ -z "$pkg" || "$pkg" == \#* || -z "$uuid" ]] && continue
    packages+=("$pkg")
    uuids["$pkg"]="$uuid"
    is_rpm_installed "$pkg" || new_packages+=("$pkg")
  done < "$list_file"

  if [[ ${#packages[@]} -eq 0 ]]; then
    log_warn "No extensions listed in ${list_file}"
    return 0
  fi

  dnf_install "${packages[@]}"

  if [[ ${#new_packages[@]} -eq 0 ]]; then
    skip "No new extensions to enable (manage them in the Extensions app)"
    return 0
  fi

  # The running shell does not see new extensions yet, so `gnome-extensions
  # enable` would fail; the setting takes effect at the next login.
  local enabled=0
  for pkg in "${new_packages[@]}"; do
    if ! is_rpm_installed "$pkg"; then
      log_warn "Extension package not installed: ${pkg}"
    elif gs_list_add org.gnome.shell enabled-extensions "${uuids[$pkg]}"; then
      enabled=$((enabled + 1))
    else
      log_warn "Enable it later: gnome-extensions enable ${uuids[$pkg]}"
    fi
  done

  ok "GNOME extensions enabled: ${enabled} (log out and back in to load them)"
}

# -----------------------------------------------------------------------------
_configure_software_search() {
  [[ "${GNOME_SOFTWARE_SEARCH:-false}" == "false" ]] || return 0

  step "Removing GNOME Software from the overview search"
  if gs_list_add org.gnome.desktop.search-providers disabled org.gnome.Software.desktop; then
    ok "GNOME Software search provider disabled"
  fi
}

# -----------------------------------------------------------------------------
# A policy survives Firefox updates, unlike deleting the Fedora preferences file
# shipped by the package. The homepage stays editable in Firefox.
_configure_firefox_homepage() {
  [[ "${FIREFOX_RESET_HOMEPAGE:-true}" == "true" ]] || return 0

  step "Setting the Firefox start page"

  local policy_file="/etc/firefox/policies/policies.json"
  if [[ -e "$policy_file" ]]; then
    skip "Firefox policies already present: ${policy_file}"
    return 0
  fi

  run_as_root mkdir -p "$(dirname "$policy_file")"
  run_as_root tee "$policy_file" > /dev/null << 'POLICYEOF'
{
  "policies": {
    "Homepage": {
      "URL": "about:home",
      "Locked": false
    },
    "Preferences": {
      "browser.newtabpage.pinned": {
        "Value": "[]",
        "Status": "default"
      }
    }
  }
}
POLICYEOF
  run_as_root chmod 0644 "$policy_file"

  ok "Firefox start page set to about:home"
}

# -----------------------------------------------------------------------------
# An app counts as GTK3 when its files link GTK3 and neither GTK4 nor
# libadwaita: GTK_THEME would break the look of the latter.
_flatpak_uses_gtk3() {
  local location
  location=$(flatpak info --show-location "$1" 2>/dev/null) || return 1

  grep -rqsa 'libgtk-3\.so' "${location}/files" || return 1
  ! grep -rqsa -e 'libgtk-4\.so' -e 'libadwaita-1\.so' "${location}/files"
}

# -----------------------------------------------------------------------------
# Apps themed by initora, one "app theme" per line. Only these may be reverted.
_flatpak_gtk3_state_file() {
  printf '%s\n' "${CONFIG_DIR:-${SETUP_HOME:-$HOME}/.config/initora}/flatpak_gtk3_themed"
}

# -----------------------------------------------------------------------------
# GTK_THEME would break an app that moved away from GTK3, so the override set by
# initora is removed. One that was changed since then belongs to the user.
_revert_flatpak_gtk3_theme() {
  local state_file
  state_file=$(_flatpak_gtk3_state_file)
  [[ -s "$state_file" ]] || return 0

  local apps
  apps=$(flatpak list --app --columns=application 2>/dev/null) || return 0

  local app theme overrides
  local keep=()
  while read -r app theme; do
    [[ -n "$app" && -n "$theme" ]] || continue

    # Uninstalled apps stay recorded: their override survives a reinstall
    if ! grep -qxF "$app" <<< "$apps" ||
       ! flatpak info --show-location "$app" &>/dev/null </dev/null ||
       _flatpak_uses_gtk3 "$app" </dev/null ||
       ! overrides=$(flatpak override --system --show "$app" 2>/dev/null </dev/null); then
      keep+=("$app $theme")
    elif ! grep -qxF "GTK_THEME=${theme}" <<< "$overrides"; then
      log_info "GTK_THEME of ${app} was changed; leaving it as is"
    elif run_as_root flatpak override --system --unset-env=GTK_THEME "$app" </dev/null; then
      log_info "${app} no longer uses GTK3: ${theme} removed"
    else
      log_warn "Could not remove the theme from ${app}"
      keep+=("$app $theme")
    fi
  done < "$state_file"

  : > "$state_file"
  [[ ${#keep[@]} -eq 0 ]] || printf '%s\n' "${keep[@]}" > "$state_file"
}

# -----------------------------------------------------------------------------
_configure_flatpak_gtk3_theme() {
  local theme="${FLATPAK_GTK3_THEME-adw-gtk3-dark}"

  step "Theming GTK3 Flatpak apps"

  if ! has_cmd flatpak; then
    skip "Flatpak unavailable"
    return 0
  fi

  # Runs even with the theme disabled: a leftover override breaks GTK4 apps
  _revert_flatpak_gtk3_theme

  if [[ -z "$theme" || "${ENABLE_FLATHUB:-true}" != "true" ]]; then
    skip "GTK3 Flatpak theme disabled"
    return 0
  fi

  if ! flatpak_install flathub "org.gtk.Gtk3theme.${theme}"; then
    log_warn "Could not install the Flatpak theme: ${theme}"
    return 0
  fi

  local state_file
  state_file=$(_flatpak_gtk3_state_file)
  mkdir -p "$(dirname "$state_file")"

  local apps app themed=0
  apps=$(flatpak list --app --columns=application 2>/dev/null) || apps=""

  while read -r app; do
    [[ -n "$app" ]] && _flatpak_uses_gtk3 "$app" || continue

    # An existing GTK_THEME override, system or user, is kept
    if { flatpak override --system --show "$app"
         run_as_setup_user flatpak override --user --show "$app"
       } 2>/dev/null </dev/null | grep '^GTK_THEME=' >/dev/null; then
      log_info "GTK_THEME already set for ${app}"
    elif run_as_root flatpak override --system "--env=GTK_THEME=${theme}" "$app" </dev/null; then
      log_info "${theme} applied to ${app}"
      sed -i "/^${app//./\\.} /d" "$state_file" 2>/dev/null || true
      printf '%s %s\n' "$app" "$theme" >> "$state_file"
      themed=$((themed + 1))
    else
      log_warn "Could not set the theme for ${app}"
    fi
  done <<< "$apps"

  ok "GTK3 Flatpak apps themed: ${themed}"
}

# -----------------------------------------------------------------------------
_apply_gnome_settings() {
  step "Applying GNOME settings"

  local settings_file="${SCRIPT_DIR}/data/gnome-settings.list"
  if [[ ! -f "$settings_file" ]]; then
    log_error "gnome-settings.list not found: $settings_file"
    return 1
  fi

  apply_gnome_settings_file "$settings_file"

  _configure_custom_keybinding

  ok "GNOME settings applied"
}

# -----------------------------------------------------------------------------
_configure_custom_keybinding(){
    step "Apply custom keybindings..."

    _run_as_user "$SETUP_USER" gsettings set \
      org.gnome.settings-daemon.plugins.media-keys \
      custom-keybindings \
      "['/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/ck0/','/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/ck1/']" || true

    # ck0 — Terminal (Ptyxis)
    _run_as_user "$SETUP_USER" gsettings set \
      org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/ck0/ \
      name "Terminal" || true

    _run_as_user "$SETUP_USER" gsettings set \
      org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/ck0/ \
      command "ptyxis" || true

    _run_as_user "$SETUP_USER" gsettings set \
      org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/ck0/ \
      binding "<Super>t" || true

    # ck1 — Screenshot com annotation via Gradia
    _run_as_user "$SETUP_USER" gsettings set \
      org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/ck1/ \
      name "Gradia Screenshot" || true

    _run_as_user "$SETUP_USER" gsettings set \
      org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/ck1/ \
      command "flatpak run be.alexandervanhee.gradia --screenshot=INTERACTIVE" || true

    _run_as_user "$SETUP_USER" gsettings set \
      org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/ck1/ \
      binding "<Super>Print" || true

    ok "Custom keybindings applied"
}

# -----------------------------------------------------------------------------
_configure_ptyxis_profile() {
  step "Configuring Ptyxis terminal profile"

  local user="${SETUP_USER:-$USER}"

  local profile_uuid
  profile_uuid=$(_run_as_user "$user" dconf read /org/gnome/Ptyxis/default-profile-uuid 2>/dev/null | tr -d "'")

  if [[ -z "$profile_uuid" || "$profile_uuid" == "''" ]]; then
    log_warn "No default Ptyxis profile found. Skipping."
    return 0
  fi

  local profile_path="/org/gnome/Ptyxis/Profiles/${profile_uuid}/"
  local schema="org.gnome.Ptyxis.Profile:${profile_path}"

  _ptyxis_set() {
    local key="$1"
    local value="$2"

    gsettings set "$schema" "$key" "$value" 2>/dev/null || \
    _run_as_user "$user" dconf write "${profile_path}${key}" "$value" 2>/dev/null || true
  }

  _ptyxis_set "palette" "'${PTYXIS_PALETTE:-One Half Black}'"
  _ptyxis_set "scrollback-lines" "${PTYXIS_SCROLLBACK_LINES:-10000}"
  _ptyxis_set "opacity" "${PTYXIS_OPACITY:-1.0}"
  _ptyxis_set "bold-is-bright" "${PTYXIS_BOLD_IS_BRIGHT:-true}"
  _ptyxis_set "login-shell" "${PTYXIS_LOGIN_SHELL:-true}"

  # use-system-font and font-name belong to the global org.gnome.Ptyxis schema;
  # the profile schema has neither key, so _ptyxis_set cannot write them.
  _ptyxis_global_set() {
    gsettings set org.gnome.Ptyxis "$1" "$2" 2>/dev/null || \
    _run_as_user "$user" dconf write "/org/gnome/Ptyxis/$1" "$2" 2>/dev/null || true
  }

  if [[ "${PTYXIS_USE_SYSTEM_FONT:-true}" == "true" ]]; then
    _ptyxis_global_set "use-system-font" "true"
  else
    _ptyxis_global_set "use-system-font" "false"
    _ptyxis_global_set "font-name" "'${PTYXIS_FONT_NAME:-JetBrains Mono 12}'"
  fi

  sudo grep -q '^Defaults[[:space:]]\+pwfeedback' /etc/sudoers || sudo EDITOR='tee -a' visudo <<< 'Defaults pwfeedback' >> /dev/null

  unset -f _ptyxis_set _ptyxis_global_set
  ok "Ptyxis terminal profile configured"
}

# -----------------------------------------------------------------------------
_configure_localsearch() {
    step "Configuring LocalSearch (file indexing)"
    local user="${SETUP_USER:-$USER}"

    if [[ "${LOCALSEARCH_ENABLE_FILES:-true}" == "true" ]]; then
        # Restore upstream defaults so desktop search indexes the home
        # directory again. On modern hardware the background cost is low.
        _run_as_user "$user" gsettings reset \
            org.freedesktop.Tracker3.Miner.Files index-single-directories 2>/dev/null || true
        _run_as_user "$user" gsettings reset \
            org.freedesktop.Tracker3.Miner.Files index-recursive-directories 2>/dev/null || true
        _run_as_user "$user" gsettings reset \
            org.freedesktop.Tracker3.Miner.Files crawling-interval 2>/dev/null || true
        ok "LocalSearch enabled with default indexing"
    else
        _run_as_user "$user" gsettings set \
            org.freedesktop.Tracker3.Miner.Files index-single-directories "[]" 2>/dev/null || true
        _run_as_user "$user" gsettings set \
            org.freedesktop.Tracker3.Miner.Files index-recursive-directories "[]" 2>/dev/null || true
        _run_as_user "$user" gsettings set \
            org.freedesktop.Tracker3.Miner.Files crawling-interval "-2" 2>/dev/null || true
        ok "LocalSearch file indexing disabled"
    fi
}

# -----------------------------------------------------------------------------
_install_wallpapers() {
    step "Installing wallpapers collection"

    [[ "${INSTALL_WALLPAPERS:-false}" == "true" ]] || {
        skip "Wallpaper install disabled in config"
        return
    }

    local collection_dir="${WALLPAPERS_DIR}/collection"
    local archive_url="https://github.com/lucasbt/walls/archive/refs/heads/main.tar.gz"

    if [[ -d "$collection_dir" && -n "$(ls -A "$collection_dir" 2>/dev/null)" ]]; then
        skip "Wallpapers collection already exists"
        return
    fi

    ask_yes_no "The wallpaper download may be very large. Proceed?" "n" || {
        skip "Wallpaper download skipped"
        return
    }

    mkdir -p "$collection_dir"

    log_info "Downloading wallpapers collection..."

    curl -L "$archive_url" --progress-bar | \
        tar -xz \
            --strip-components=2 \
            -C "$collection_dir" \
            walls-main/collection || return 1

    ok "Wallpapers installed to $collection_dir"
}

# -----------------------------------------------------------------------------
_install_fonts() {
    step "Installing Nerd Fonts collection"
    local fonts_nerd_url="https://github.com/ryanoasis/nerd-fonts/releases/latest/download"
    local cache_dir="${CACHE_DIR:-/tmp}"
    mkdir -p "$cache_dir"

    local fonts_dir="${SETUP_HOME:-$HOME}/.local/share/fonts/nerd-fonts"
    mkdir -p "$fonts_dir"

    # Considera instalado se o diretório existir e não estiver vazio
    if [[ -d "$fonts_dir" && -n "$(ls -A "$fonts_dir" 2>/dev/null)" ]]; then
        skip "Nerd Fonts collection already exists"
        return
    fi

    log_info "Download Nerd Fonts..."
    local font zip_file url
    for font in "${FONTS[@]}"; do
        zip_file="${font}.zip"
        url="${fonts_nerd_url}/${zip_file}"
        log_info "Download $font..."
        curl -fLo "${cache_dir}/${zip_file}" "$url"
        log_info "Extract $font..."
        unzip -o "${cache_dir}/${zip_file}" -d "$fonts_dir" >/dev/null
        rm -f "${cache_dir}/${zip_file}"
    done

    log_info "Updating fonts cache..."
    fc-cache -f >/dev/null

    ok "Nerd Fonts installed to $fonts_dir"
}

# -----------------------------------------------------------------------------
_install_microsoft_fonts() {
    step "Installing Microsoft core fonts"
    if [[ "${INSTALL_MICROSOFT_FONTS:-true}" != "true" ]]; then
        skip "Microsoft fonts install disabled in config"
        return
    fi    
 
    local sentinel="/usr/share/fonts/msttcore/arial.ttf"
    if [[ -f "$sentinel" ]]; then
        skip "Microsoft fonts already installed"
        return
    fi
 
    local installer_url="https://downloads.sourceforge.net/project/mscorefonts2/rpms/msttcore-fonts-installer-2.6-1.noarch.rpm"
    local installer_rpm="${CACHE_DIR}/msttcore-fonts-installer.rpm"
 
    dnf_install cabextract
 
    log_info "Downloading msttcore-fonts-installer..."
    if curl -fsSL --retry 3 --retry-delay 5 --max-time 60 \
            -o "$installer_rpm" "$installer_url"; then
        sudo rpm -i --nosignature --nodigest "$installer_rpm" && \
            sudo fc-cache -f /usr/share/fonts/msttcore 2>/dev/null || true
        rm -f "$installer_rpm"
        ok "Microsoft fonts installed"
    else
        rm -f "$installer_rpm" 2>/dev/null || true
        log_warn "Could not download Microsoft fonts after 3 attempts"
        log_warn "To install manually later:"
        log_warn "  sudo dnf install cabextract xorg-x11-font-utils"
        log_warn "  sudo rpm -i --nosignature --nodigest '$installer_url'"
    fi
}

# -----------------------------------------------------------------------------
# Standalone entry point
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

  source "${SCRIPT_DIR}/utils.sh"

  # Exporta automaticamente todas as variáveis carregadas
  set -a
  source "${SCRIPT_DIR}/initora-default.config"
  [[ -f "${SETUP_HOME}/.config/initora/initora.config" ]] && \
    source "${SETUP_HOME}/.config/initora/initora.config"
  set +a

  module_30_desktop
fi