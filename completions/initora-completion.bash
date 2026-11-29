#!/usr/bin/env bash
# =============================================================================
# Bash completion for initora
#
# Install:
#   sudo cp initora-completion.bash /etc/bash_completion.d/initora
#   # or, for a single user:
#   mkdir -p ~/.local/share/bash-completion/completions
#   cp initora-completion.bash ~/.local/share/bash-completion/completions/initora
#
# Then reload your shell (or `source` the file directly).
# =============================================================================

_initora_module_ids() {
  # Tries to ask initora itself for the module list and extracts just the
  # bare name (description) of each module, e.g.:
  #
  #   00      00-system               /home/lucas/.../00-system.sh
  #   ->  system
  local out
  out=$(initora list 2>/dev/null) || return
  awk '
    /^[[:space:]]*[0-9]/ {
      name = $2
      sub(/^[0-9]+-/, "", name)
      print name
    }
  ' <<< "$out"
}

_initora_completion() {
  local cur prev words cword
  _init_completion 2>/dev/null || {
    # Fallback for systems without bash-completion's _init_completion helper
    cur="${COMP_WORDS[COMP_CWORD]}"
    prev="${COMP_WORDS[COMP_CWORD-1]}"
    words=("${COMP_WORDS[@]}")
    cword=$COMP_CWORD
  }

  local commands="install list doctor update migrate config log uninstall help version"
  local top_words="$commands --help --version -h -V -i -ia"
  local candidates=""

  if [[ $cword -eq 1 ]]; then
    candidates="$top_words"
  else
    case "${words[1]}" in
      install|-i)
        case "$prev" in
          -m|--module) candidates="$(_initora_module_ids)" ;;
          *)
            candidates="--all -a --module -m --yes -y --help"
            [[ "$cur" == -* ]] || candidates="$(_initora_module_ids) $candidates"
            ;;
        esac
        ;;
      -ia)       candidates="--yes -y --help" ;;
      log)       candidates="--list -l --follow -f --help" ;;
      uninstall) candidates="--yes -y --help" ;;
      help|-h|--help)
        [[ $cword -eq 2 ]] && candidates="$commands"
        ;;
      list|doctor|update|migrate|config|version) candidates="--help" ;;
    esac
  fi

  mapfile -t COMPREPLY < <(compgen -W "$candidates" -- "$cur")
  return 0
}

complete -F _initora_completion initora
