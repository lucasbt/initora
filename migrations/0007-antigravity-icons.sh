#!/usr/bin/env bash
# migrations/0007-antigravity-icons.sh
#
# Older versions used the Antigravity executables as menu icons, so GNOME showed
# blank entries. Only initora-generated launchers with that value are changed.

migration_0007_antigravity_icons() {
  local name install_dir desktop_file exec_path icon fixed=0

  for name in antigravity-ide antigravity-desktop; do
    install_dir="/opt/${name}"
    desktop_file="/usr/local/share/applications/${name}.desktop"
    [[ -f "${install_dir}/.initora-source" && -f "$desktop_file" ]] || continue

    exec_path=$(sed -n 's/^Exec=\(.*\) %U$/\1/p' "$desktop_file")
    [[ "$exec_path" == "${install_dir}/"* ]] || continue
    grep -qxF "Icon=${exec_path}" "$desktop_file" || continue

    icon=$(antigravity_icon "$install_dir") || {
      log_error "Could not find the icon in $install_dir"
      return 1
    }
    run_as_root sed -i "s|^Icon=.*|Icon=${icon}|" "$desktop_file" || return 1
    run_as_root update-desktop-database "$(dirname "$desktop_file")" 2>/dev/null || true
    log_info "Fixed menu icon: $desktop_file"
    fixed=$((fixed + 1))
  done

  if (( fixed == 0 )); then
    log_info "No broken Antigravity icons; nothing to do."
  fi
  return 0
}
