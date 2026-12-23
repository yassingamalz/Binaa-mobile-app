#!/bin/bash
# Linux / cloud version of codex_generate.ps1: ONE picture with Codex CLI and
# the user's ChatGPT subscription (never a paid API key).
# Procedure: design/asset-generation-codex.md. Sign in once per machine with
# `codex login --device-auth`; the login stays on that machine.
#
# Usage: tool/assets/codex_generate.sh <work folder> <name.png> <A|B> "<subject>" [reference picture ...]
# The work folder is outside the repository. OPAQUE=1 for square tiles with a
# background.
set -eu
unset OPENAI_API_KEY
work=$1 name=$2 block=$3 subject=$4
shift 4
repo=$(cd "$(dirname "$0")/../.." && pwd)
python3 - <<'P'
import json, os, sys
a = json.load(open(os.path.expanduser("~/.codex/auth.json")))
if a.get("auth_mode") != "chatgpt" or a.get("OPENAI_API_KEY"):
    sys.exit("Codex must be signed in with ChatGPT, not with an API key")
P
background="square 1024x1024 PNG with a real transparent background (alpha channel), not a white or checkerboard background
- subject centred with about 10% padding on every side"
[ -z "${OPAQUE:-}" ] || background="square 1024x1024 PNG, the scene fills the whole square to the edges (no transparency, no frame, no rounded corners)"
style=$(grep -A1 "^\*\*Block $block" "$repo/design/asset-style.md" | sed -n 's/^> //p')
[ -n "$style" ] || { echo "style block $block not found" >&2; exit 1; }
stem=${name%.png}
dir="$work/$stem"
mkdir -p "$dir" "$work/logs"
refs=()
for r in "$@"; do
  # The bundled pictures are WebP: the references are sent as PNG.
  png="$dir/ref_$(basename "${r%.*}").png"
  ffmpeg -y -loglevel error -i "$r" "$png"
  refs+=(-i "$png")
done
[ -f "$dir/$name" ] && mv "$dir/$name" "$work/logs/$stem-before-$(date +%s).png"
cat > "$work/logs/$stem.prompt.txt" <<P
Generate exactly ONE image with your built-in image generation tool (image_gen).
Do not write code to draw it. Do not use any script, SDK or API fallback. If the built-in tool is not available, stop and say so.

The attached images are reference assets from the same app. Match their family exactly (same rendering style, lighting, shading, colour softness).

Image prompt:
$style $subject

Output requirements:
- $background
- copy the generated image into the current working directory as $name (resize to 1024x1024 only if the generator returns another size)
Finally, reply with the absolute path of the saved file and its pixel size.
P
codex exec --skip-git-repo-check --ephemeral -s workspace-write -C "$dir" "${refs[@]}" \
  -o "$work/logs/$stem.answer.txt" - < "$work/logs/$stem.prompt.txt" > "$work/logs/$stem.log" 2>&1 || true
[ -f "$dir/$name" ] || { echo "FAILED $name: $(tail -c 400 "$work/logs/$stem.log")" >&2; exit 1; }
echo "OK $dir/$name"
