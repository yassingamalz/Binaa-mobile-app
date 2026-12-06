#!/usr/bin/env bash
# NFR-PRIV-11: fixtures and test data are fictional. Scans code, seeds, tests, content and
# ARB files for patterns of real personal data:
#  - e-mail addresses outside reserved example domains (RFC 2606/6761);
#  - Egyptian mobile numbers (+20 1x / 01x, 11 digits);
#  - 14-digit numbers shaped like an Egyptian national ID.
# Documentation (docs/) is out of scope: it is reviewed by hand and cites sources.
# A reviewed false positive can be silenced on its line with `fictional-scan: allow`.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
root="$(repo_root)"
cd "$root"
echo "Fictional-data scan"

email_re='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
ok_email_re='@([A-Za-z0-9-]+\.)*(example\.(com|org|net|test)|test|invalid|localhost|example)$'
file_name_re='\.(png|jpe?g|gif|svg|webp|pdf|json|ttf|otf|m4a|mp3|wav|riv|lottie)$'
phone_re='(\+|00)20[ -]?1[0125][ -]?[0-9]{4}[ -]?[0-9]{4}|(^|[^0-9])01[0125][0-9]{8}([^0-9]|$)'
nid_re='(^|[^0-9A-Za-z])[23][0-9]{2}(0[1-9]|1[0-2])(0[1-9]|[12][0-9]|3[01])[0-9]{7}([^0-9A-Za-z]|$)'

files=0
while read -r f; do
  case "$f" in
    docs/*|tool/checks/*|out/*|*/build/*|*.lock|*.png|*.jpg|*.ttf|*.otf) continue ;;
    apps/*|packages/*|backend/*|content/*|design/*|tool/*|.github/*) ;;
    *) continue ;;
  esac
  [[ -f "$f" ]] && is_text "$f" || continue
  files=$((files + 1))
  while IFS= read -r line; do
    [[ "$line" == GREP_ERROR ]] && { report "scanner error (e-mail pattern)"; continue; }
    ln="${line%%:*}"; text="${line#*:}"
    [[ "$text" == *'fictional-scan: allow'* ]] && continue
    while read -r e; do
      [[ -z "$e" ]] && continue
      [[ "$e" =~ $file_name_re ]] && continue     # e.g. Icon-App-20x20@2x.png
      [[ "$e" =~ $ok_email_re ]] || report "$f:$ln: e-mail outside example domains: $e"
    done < <(grep -oE "$email_re" <<< "$text" || true)
  done < <(grep_lines "$email_re" "$f")
  while IFS= read -r hit; do
    [[ "$hit" == GREP_ERROR ]] && { report "scanner error (phone pattern)"; continue; }
    [[ "$hit" == *'fictional-scan: allow'* ]] && continue
    report "$f:${hit%%:*}: looks like a phone number"
  done < <(grep_lines "$phone_re" "$f")
  while IFS= read -r hit; do
    [[ "$hit" == GREP_ERROR ]] && { report "scanner error (ID pattern)"; continue; }
    [[ "$hit" == *'fictional-scan: allow'* ]] && continue
    report "$f:${hit%%:*}: looks like a national ID number"
  done < <(grep_lines "$nid_re" "$f")
done < <(repo_files | sort)

if [[ $fail_count -eq 0 ]]; then echo "  ok ($files files scanned)"; else echo "  $fail_count hit(s)"; exit 1; fi
