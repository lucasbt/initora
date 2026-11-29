#!/usr/bin/env bash
# migrations/0004-mise-runtimes.sh
#
# Replaces the shell activation blocks of the legacy version managers with
# mise and Oh My Posh. Directories such as ~/.sdkman, ~/.nvm and ~/.cargo are
# intentionally left untouched: this migration only edits initora-generated
# lines in the user's .bashrc.

migration_0004_mise_runtimes() {
  step "Running migration 0004 - mise runtimes..."

  local user="${SETUP_USER:-$USER}"
  local user_home="${SETUP_HOME:-$HOME}"
  local bashrc="${user_home}/.bashrc"

  if [[ ! -f "$bashrc" ]]; then
    log_info "No .bashrc found at $bashrc; nothing to migrate."
    return 0
  fi

  local tmp
  tmp=$(mktemp) || return 1

  # A block is removed only when its header is followed by the line initora
  # generated, so a user comment such as "# Golang" is never mistaken for one.
  # Each block had a fixed number of lines. Exit status 3 means no block found.
  local rc=0
  awk '
    function block_size(header, first) {
      if (header == "# SDKMAN -- SDK version manager" && first ~ /^export SDKMAN_DIR=/) return 3
      if (header == "# NVM -- Node Version Manager" && first ~ /^export NVM_DIR=/) return 4
      if (header == "# Golang" && first == "export GOPATH=\"$HOME/go\"") return 3
      if (header == "# Rust / Cargo" && first == "[[ -f \"$HOME/.cargo/env\" ]] && source \"$HOME/.cargo/env\"") return 2
      if (header == "# Starship -- modern dev-focused shell prompt" && first == "eval \"$(starship init bash)\"") return 2
      return 0
    }
    { line[NR] = $0 }
    END {
      for (i = 1; i <= NR; i++) {
        size = block_size(line[i], line[i + 1])
        if (size > 0) { removed = 1; i += size - 1; continue }
        print line[i]
      }
      exit removed ? 0 : 3
    }
  ' "$bashrc" > "$tmp" || rc=$?

  if [[ $rc -eq 3 ]]; then
    rm -f "$tmp"
    log_info "No legacy runtime blocks in .bashrc; nothing to migrate."
    return 0
  elif [[ $rc -ne 0 ]]; then
    log_error "Failed to rewrite $bashrc"
    rm -f "$tmp"
    return 1
  fi

  backup_file "$bashrc" || { rm -f "$tmp"; return 1; }

  local uid gid
  uid=$(id -u "$user") || { rm -f "$tmp"; return 1; }
  gid=$(id -gn "$user") || { rm -f "$tmp"; return 1; }

  run_as_root install -o "$uid" -g "$gid" -m 0644 "$tmp" "$bashrc" || {
    log_error "Failed to install migrated $bashrc"
    rm -f "$tmp"
    return 1
  }
  rm -f "$tmp"
  log_success "Legacy runtime activation blocks removed from .bashrc"

  local mise_bin="${user_home}/.local/bin/mise"
  if [[ -x "$mise_bin" ]]; then
    set_user_bashrc_block "mise" "eval \"\$(${mise_bin} activate bash)\"" || return 1
    log_success "mise activation added to .bashrc"
  else
    log_info "mise is not installed yet; its activation will be added by module 20."
  fi

  if has_cmd oh-my-posh; then
    set_user_bashrc_block "oh-my-posh" \
      'eval "$(oh-my-posh init bash --config pure)"' || return 1
    log_success "Oh My Posh activation added to .bashrc"
  fi

  ok "'Migration 0004 - mise runtimes' finished!"
}
