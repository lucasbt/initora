#!/usr/bin/env bash
# migrations/0005-refresh-completion.sh
#
# Bash completion is a copy of the file in the repository. This refreshes it for
# the new CLI commands: the `initora update` run that brings them in still
# executes the previous code, which does not refresh the copy by itself.

migration_0005_refresh_completion() {
  local completion_src="${SCRIPT_DIR}/completions/initora-completion.bash"
  local completion_dest_dir="${SETUP_HOME}/.local/share/bash-completion/completions"
  local completion_dest="${completion_dest_dir}/initora"

  if [[ ! -f "$completion_src" ]]; then
    log_error "Completion script not found at: ${completion_src}"
    return 1
  fi

  mkdir -p "$completion_dest_dir"
  cp -f "$completion_src" "$completion_dest"

  log_success "Autocomplete refreshed at: ${completion_dest}"
  return 0
}
