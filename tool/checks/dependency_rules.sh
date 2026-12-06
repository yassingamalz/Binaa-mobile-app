#!/usr/bin/env bash
# docs/12-architecture.md §5.2: package dependency rules, dependency allow-list and
# deny-list (NFR-PRIV-05, NFR-MAINT-09). Reads every pubspec.yaml and pubspec.lock.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
root="$(repo_root)"
cd "$root"
here="$root/tool/checks"
echo "Package dependency rules and allow-list"

# Dependencies (regular + dev) of one pubspec: "name" per line.
deps_of() {
  awk '
    /^[^ #]/ { insec = ($0 ~ /^(dependencies|dev_dependencies|dependency_overrides):/) ; next }
    insec && /^  [A-Za-z0-9_]+:/ { sub(/^  /, ""); sub(/:.*/, ""); print }
  ' "$1"
}
name_of() { awk '/^name:/ { print $2; exit }' "$1"; }

mapfile -t pubspecs < <(repo_files | grep -E '(^|/)pubspec\.yaml$' | grep -v '/build/' | sort)
declare -A dir_of_name=()
for p in "${pubspecs[@]}"; do dir_of_name["$(name_of "$p")"]="$(dirname "$p")"; done
is_repo_pkg() { [[ -n "${dir_of_name[$1]:-}" ]]; }
sdk_pkgs=' flutter flutter_localizations flutter_test flutter_driver integration_test flutter_web_plugins '

mapfile -t allowed < <(grep -vE '^\s*(#|$)' "$here/allowed_dependencies.txt" | sed 's/\s.*//')
deny_re="^($(grep -vE '^\s*(#|$)' "$here/denied_dependencies.txt" | paste -sd'|'))$"

for p in "${pubspecs[@]}"; do
  dir="$(dirname "$p")"
  while read -r d; do
    [[ -z "$d" ]] && continue
    if [[ "$d" =~ $deny_re ]]; then report "$p: '$d' is an analytics/ads SDK (NFR-PRIV-05)"; continue; fi
    if is_repo_pkg "$d"; then
      dep_dir="${dir_of_name[$d]}"
      # No package depends on an app; apps are the only composition roots.
      [[ "$dep_dir" == apps/* ]] && report "$p: depends on app '$d' (no package may depend on an app)"
      case "$dir" in
        packages/core_models) report "$p: core_models must not depend on repository package '$d'" ;;
        packages/game_engine) [[ "$dep_dir" == packages/data ]] && report "$p: game_engine must not depend on data" ;;
        packages/engines/*)
          case "$dep_dir" in packages/game_engine|packages/design_system|packages/l10n) ;;
            *) report "$p: engines may depend only on game_engine, design_system, l10n (found '$d')" ;; esac ;;
      esac
      continue
    fi
    [[ "$sdk_pkgs" == *" $d "* ]] && {
      [[ "$dir" == packages/core_models && "$d" == flutter* ]] && report "$p: core_models must stay pure Dart (found '$d')"
      continue
    }
    [[ "$d" == flame* && "$dir" != packages/engines/path ]] && report "$p: only packages/engines/path may use Flame (D3)"
    printf '%s\n' "${allowed[@]}" | grep -qx "$d" || report "$p: '$d' is not in tool/checks/allowed_dependencies.txt"
  done < <(deps_of "$p")
done

# core_models: no Flutter import in Dart code either.
if [[ -d packages/core_models ]]; then
  while IFS= read -r hit; do report "core_models imports Flutter: $hit"; done < <(
    grep -rnE "import ['\"]package:flutter/" packages/core_models --include='*.dart' || true)
fi

# Transitive dependencies in lock files: deny-list only.
while read -r lock; do
  while read -r d; do
    [[ "$d" =~ $deny_re ]] && report "$lock: transitive '$d' is an analytics/ads SDK (NFR-PRIV-05)"
  done < <(awk '/^packages:/ {p=1; next} /^[^ ]/ {p=0} p && /^  [A-Za-z0-9_]+:/ { sub(/^  /, ""); sub(/:.*/, ""); print }' "$lock")
done < <(repo_files | grep -E '(^|/)pubspec\.lock$' | sort)

if [[ $fail_count -eq 0 ]]; then echo "  ok (${#pubspecs[@]} pubspec files)"; else echo "  $fail_count problem(s)"; exit 1; fi
