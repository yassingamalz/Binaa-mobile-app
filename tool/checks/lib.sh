# Shared helpers for the CI guard checks (BK-038). Sourced, not executed.
# shellcheck shell=bash

_BENAA_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
repo_root() { echo "$_BENAA_ROOT"; }

# Text files of the repository: tracked files when git is available, else a find
# that skips build output, tool caches, batch packages and the git folder.
repo_files() {
  local root; root="$(repo_root)"
  if git -C "$root" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -C "$root" ls-files --cached --others --exclude-standard
  else
    (cd "$root" && find . -type f \
      -not -path './.git/*' -not -path '*/build/*' -not -path '*/.dart_tool/*' \
      -not -path './out/*' -not -path '*/node_modules/*' | sed 's|^\./||')
  fi
}

# True for files that look like text (grep's own binary detection).
is_text() { [[ -f "$1" ]] && LC_ALL=C grep -Iq . "$1" 2>/dev/null; }

fail_count=0
report() { echo "  $*"; fail_count=$((fail_count + 1)); }

# grep -nE that never hides a broken pattern: prints matches; on a grep error (exit >1)
# prints the marker line "GREP_ERROR" so the caller reports it instead of passing.
grep_lines() {
  local rc=0
  grep -nE -e "$1" "$2" || rc=$?
  if [[ $rc -gt 1 ]]; then echo "GREP_ERROR"; fi
  return 0
}
