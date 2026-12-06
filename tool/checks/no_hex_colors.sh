#!/usr/bin/env bash
# NFR-MAINT-05 / CLAUDE.md §10: no colour literals in app or package code outside
# packages/design_system. Checks Dart files under */lib/ (tests and generated files excluded).
# Flags: Color(0x…), 0xAARRGGBB literals, Color.fromARGB/fromRGBO, '#RRGGBB' strings.
# A line may opt out with the comment `hex-check: allow` (reviewed exception).
set -euo pipefail
source "$(dirname "$0")/lib.sh"
root="$(repo_root)"
cd "$root"
echo "No hex colours outside packages/design_system"

pattern='Color\(\s*0x|\b0x[0-9A-Fa-f]{8}\b|Color\.fromA?RGBO?\(|["'"'"']#([0-9A-Fa-f]{3}|[0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})["'"'"']'
checked=0
while read -r f; do
  case "$f" in
    packages/design_system/*) continue ;;
    *.g.dart|*.freezed.dart|*/generated/*) continue ;;
  esac
  [[ "$f" == apps/*/lib/*.dart || "$f" == packages/*/lib/*.dart ]] || continue
  [[ -f "$f" ]] || continue
  checked=$((checked + 1))
  while IFS= read -r hit; do
    report "$f:$hit"
  done < <(grep -nE "$pattern" "$f" | grep -v 'hex-check: allow' || true)
done < <(repo_files | grep -E '\.dart$' | sort)

if [[ $fail_count -eq 0 ]]; then echo "  ok ($checked Dart files checked)"; else echo "  $fail_count hit(s)"; exit 1; fi
