#!/usr/bin/env bash
# NFR-SEC-10: no credentials in the repository. Pattern scan over every tracked text file
# plus forbidden secret files. [Suggestion] A dedicated scanner (e.g. gitleaks) can be added
# later; this script has no external dependency and runs the same locally and in CI.
# A reviewed false positive can be silenced on its line with `secret-scan: allow`.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
root="$(repo_root)"
cd "$root"
echo "Secret scan"

patterns="$(grep -vE '^\s*(#|$)' "$root/tool/checks/secret_patterns.tsv")"

# Values that are documented local defaults, not secrets.
benign='postgres(ql)?://postgres:postgres@(localhost|127\.0\.0\.1)|secret-scan: allow'

forbidden_files='(^|/)(\.env(\..*)?|key\.properties|google-services\.json|GoogleService-Info\.plist|.*\.(jks|keystore|p12|pem|key|mobileprovision))$'
allowed_env='(^|/)\.env\.example$'

files=0
while read -r f; do
  [[ -f "$f" ]] || continue
  if [[ "$f" =~ $forbidden_files && ! "$f" =~ $allowed_env ]]; then
    report "$f: secret file must not be in the repository"
  fi
  case "$f" in tool/checks/secret_scan.sh|tool/checks/secret_patterns.tsv) continue ;; esac
  is_text "$f" || continue
  files=$((files + 1))
  while IFS=$'\t' read -r name re; do
    while IFS= read -r hit; do
      [[ "$hit" == GREP_ERROR ]] && { report "scanner error for pattern '$name'"; continue; }
      report "$f:${hit%%:*}: possible $name"
    done < <(grep_lines "$re" "$f" | grep -vE -e "$benign" || true)
  done <<< "$patterns"
done < <(repo_files | sort)

if [[ $fail_count -eq 0 ]]; then echo "  ok ($files text files scanned)"; else echo "  $fail_count possible secret(s)"; exit 1; fi
