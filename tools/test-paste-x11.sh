#!/usr/bin/env bash
# Run inside a disposable X server. This replaces the X clipboard.
set -euo pipefail
root=$(mktemp -d)
export HOME="$root" XDG_CONFIG_HOME="$root/config"
unset WAYLAND_DISPLAY
vault="$root/PasteTest"
mkdir -p "$vault/.obsidian" "$XDG_CONFIG_HOME"
echo '{"attachmentFolderPath":"assets"}' > "$vault/.obsidian/app.json"
echo 'Original text' > "$vault/Note.md"
convert -size 8x4 xc:red "PNG32:$root/input.png"
dist/bloodvault "$vault/Note.md" &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
window=$(timeout 30s xdotool search --sync --onlyvisible --name 'PasteTest.*BloodVault' | head -1)
xdotool windowfocus --sync "$window"
sleep 1
xclip -selection clipboard -target image/png -in < "$root/input.png"
xdotool key --delay 100 ctrl+e
sleep 0.5
xdotool key --delay 100 ctrl+v
for i in {1..50}; do
    if grep -Fq '![[assets/' "$vault/Note.md"; then break; fi
    sleep 0.2
done
cat "$vault/Note.md"
files=("$vault"/assets/*.png)
test "${#files[@]}" -eq 1
cmp "$root/input.png" "${files[0]}"
grep -Fq "![[assets/$(basename "${files[0]}")]]" "$vault/Note.md"
grep -Fq 'Original text' "$vault/Note.md"
