#!/usr/bin/env bash
# migrations/0006-android-sdk-placeholders.sh
#
# Older versions created empty Android SDK directories. They make Flutter treat
# the SDK as present but broken until Android Studio installs it. Only empty
# directories are removed; anything with content is left untouched.

migration_0006_android_sdk_placeholders() {
  local sdk="${ANDROID_HOME:-${SETUP_HOME}/Android/Sdk}"
  local dir path removed=0

  # Children come before their parents
  for dir in cmdline-tools/latest/bin cmdline-tools/latest cmdline-tools emulator platform-tools; do
    path="${sdk}/${dir}"
    if [[ -d "$path" && ! -L "$path" && -z "$(ls -A "$path")" ]]; then
      rmdir "$path" || return 1
      log_info "Removed empty placeholder: $path"
      removed=$((removed + 1))
    fi
  done

  if (( removed == 0 )); then
    log_info "No empty Android SDK placeholders; nothing to do."
  fi
  return 0
}
