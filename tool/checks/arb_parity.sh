#!/usr/bin/env bash
# NFR-L10N-02: every ARB key exists in Arabic and English; no empty values;
# placeholders declared in the template (app_ar.arb, see packages/l10n/l10n.yaml)
# appear in both translations.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
root="$(repo_root)"
arb_dir="${ARB_DIR:-$root/packages/l10n/lib/arb}"   # ARB_DIR: override for self-tests
ar="$arb_dir/app_ar.arb"; en="$arb_dir/app_en.arb"

echo "ARB key parity (ar/en)"
for f in "$ar" "$en"; do
  jq -e 'type == "object"' "$f" >/dev/null || { report "$f is not a JSON object"; }
done

keys() { jq -r 'keys_unsorted[] | select(startswith("@") | not)' "$1" | sort; }
while read -r k; do [[ -n "$k" ]] && report "key only in app_ar.arb: $k"; done < <(comm -23 <(keys "$ar") <(keys "$en"))
while read -r k; do [[ -n "$k" ]] && report "key only in app_en.arb: $k"; done < <(comm -13 <(keys "$ar") <(keys "$en"))

for f in "$ar" "$en"; do
  while read -r k; do report "empty value in $(basename "$f"): $k"; done < <(
    jq -r 'to_entries[] | select((.key | startswith("@")) | not) | select((.value | type) != "string" or (.value | gsub("\\s"; "")) == "") | .key' "$f")
  # Metadata without a message
  while read -r k; do report "metadata without message in $(basename "$f"): @$k"; done < <(
    jq -r 'keys_unsorted[] | select(startswith("@") and (startswith("@@") | not)) | ltrimstr("@")' "$f" \
      | while read -r m; do jq -e --arg m "$m" 'has($m)' "$f" >/dev/null || echo "$m"; done)
done

# Declared placeholders must be used in both locales. Exception: a placeholder that the
# template uses only as a `select` switch (e.g. grammatical gender in Arabic) may be
# absent in a translation that has no such form (English).
while IFS=$'\t' read -r k p; do
  jq -e --arg k "$k" --arg p "$p" '(.[$k] // "") | contains("{" + $p)' "$ar" >/dev/null \
    || report "placeholder {$p} of '$k' declared but unused in app_ar.arb"
  if ! jq -e --arg k "$k" --arg p "$p" '(.[$k] // "") | contains("{" + $p)' "$en" >/dev/null; then
    jq -e --arg k "$k" --arg p "$p" '(.[$k] // "") | test("\\{" + $p + ",\\s*select\\s*,")' "$ar" >/dev/null \
      || report "placeholder {$p} of '$k' missing in app_en.arb"
  fi
done < <(jq -r 'to_entries[] | select(.key | startswith("@") and (startswith("@@") | not))
               | .key[1:] as $k | (.value.placeholders // {} | keys[]) | [$k, .] | @tsv' "$ar")

n_ar=$(keys "$ar" | wc -l); n_en=$(keys "$en" | wc -l)
if [[ $fail_count -eq 0 ]]; then echo "  ok ($n_ar keys in ar, $n_en in en)"; else echo "  $fail_count problem(s)"; exit 1; fi
