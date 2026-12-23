#!/bin/bash
# Smoke-test ThemeBook catalog JSON.

set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)

write_png() {
  python3 - "$1" <<'PY'
import pathlib, sys
pathlib.Path(sys.argv[1]).write_bytes(bytes.fromhex(
  "89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c489"
  "0000000a49444154789c63000100000500010d0a2db40000000049454e44ae426082"
))
PY
}

# Isolated home: a user theme without colors.toml used to abort the whole
# producer (set -e + get_color return 1). Stock and the incomplete theme
# must both appear.
fake=$(mktemp -d)
trap 'rm -rf "$fake"' EXIT
mkdir -p "$fake/home/.config/omarchy/themes/aether/backgrounds/loops"
mkdir -p "$fake/home/.config/omarchy/themes/aether/backgrounds/intros"
mkdir -p "$fake/home/.config/omarchy/themes/bad theme/backgrounds"
mkdir -p "$fake/home/.local/state/omarchy/current/theme/backgrounds/loops"
mkdir -p "$fake/omarchy/themes/catppuccin/backgrounds/loops"
write_png "$fake/home/.config/omarchy/themes/aether/backgrounds/wall.png"
printf 'not a video\n' >"$fake/home/.config/omarchy/themes/aether/backgrounds/loops/wall.mp4"
printf 'not a video\n' >"$fake/home/.config/omarchy/themes/aether/backgrounds/intros/wall.mp4"
printf 'not a video\n' >"$fake/home/.config/omarchy/themes/aether/backgrounds/clip.mp4"
write_png "$fake/home/.config/omarchy/themes/bad theme/backgrounds/wall.png"
mkdir -p "$fake/home/.config/omarchy/themes/ancient-portal/backgrounds"
write_png "$fake/home/.config/omarchy/themes/ancient-portal/backgrounds/0-deep-forest.jpg"
write_png "$fake/home/.config/omarchy/themes/ancient-portal/backgrounds/ancient-portal.png"
write_png "$fake/omarchy/themes/catppuccin/preview.png"
write_png "$fake/omarchy/themes/catppuccin/backgrounds/1.jpg"
printf 'not a video\n' >"$fake/omarchy/themes/catppuccin/backgrounds/loops/1.mp4"
write_png "$fake/home/.local/state/omarchy/current/theme/backgrounds/1.jpg"
printf 'not a video\n' >"$fake/home/.local/state/omarchy/current/theme/backgrounds/loops/1.mp4"
ln -s "$fake/home/.local/state/omarchy/current/theme/backgrounds/1.jpg" "$fake/home/.local/state/omarchy/current/background"
printf 'accent = "#aabbcc"\nbackground = "#111111"\nforeground = "#eeeeee"\nmode = "dark"\n' \
  >"$fake/omarchy/themes/catppuccin/colors.toml"
printf 'catppuccin\n' >"$fake/home/.local/state/omarchy/current/theme.name"

isolated=$(HOME="$fake/home" OMARCHY_PATH="$fake/omarchy" THEMEBOOK_CATALOG_WRAPPED=1 "$root/scripts/catalog")
echo "$isolated" | jq -e 'type == "array" and length == 3' >/dev/null
echo "$isolated" | jq -e 'any(.[]; .slug == "aether" and .source == "user" and (.backgrounds | length) > 0 and any(.backgrounds[]; endswith("clip.mp4")) and (.backgroundPosters | type == "object") and (.backgroundLoops | to_entries | any((.key | endswith("wall.png")) and (.value | endswith("loops/wall.mp4")))) and (.backgroundIntros | to_entries | any((.key | endswith("wall.png")) and (.value | endswith("intros/wall.mp4")))))' >/dev/null
# Staged currentBackground maps back to catppuccin/backgrounds/1.jpg and keeps its loop.
echo "$isolated" | jq -e 'any(.[]; .slug == "catppuccin" and .source == "stock" and .preview != "" and (.appPreview | endswith("preview.png")) and (.currentBackground | endswith("/omarchy/themes/catppuccin/backgrounds/1.jpg")) and (.backgroundLoops | length == 1))' >/dev/null
echo "$isolated" | jq -e 'any(.[]; .slug == "ancient-portal" and .appPreview == "")' >/dev/null
echo "$isolated" | jq -e 'any(.[]; .slug == "ancient-portal" and (.preview | endswith("ancient-portal.png")))' >/dev/null
echo "$isolated" | jq -e 'all(.[]; .slug != "bad theme")' >/dev/null
echo "$isolated" | jq -e 'all(.[]; (.added | type == "number") and .added > 0 and (.ownedBackgrounds | type == "array"))' >/dev/null
echo "$isolated" | jq -e 'any(.[]; .slug == "aether" and (.ownedBackgrounds | length) > 0)' >/dev/null
echo "$isolated" | jq -e 'any(.[]; .slug == "catppuccin" and (.ownedBackgrounds | length) == 0)' >/dev/null

# Stamp stays stable when unchanged and changes when a new theme or wallpaper is added.
stamp1=$(HOME="$fake/home" OMARCHY_PATH="$fake/omarchy" THEMEBOOK_CATALOG_WRAPPED=1 "$root/scripts/catalog" stamp)
stamp2=$(HOME="$fake/home" OMARCHY_PATH="$fake/omarchy" THEMEBOOK_CATALOG_WRAPPED=1 "$root/scripts/catalog" stamp)
[[ -n $stamp1 && $stamp1 == "$stamp2" ]]
mkdir -p "$fake/home/.config/omarchy/themes/fresh-theme/backgrounds"
stamp3=$(HOME="$fake/home" OMARCHY_PATH="$fake/omarchy" THEMEBOOK_CATALOG_WRAPPED=1 "$root/scripts/catalog" stamp)
[[ -n $stamp3 && $stamp3 != "$stamp1" ]]
rm -rf "$fake/home/.config/omarchy/themes/fresh-theme"
stamp4=$(HOME="$fake/home" OMARCHY_PATH="$fake/omarchy" THEMEBOOK_CATALOG_WRAPPED=1 "$root/scripts/catalog" stamp)
[[ -n $stamp4 && $stamp4 != "$stamp3" ]]

out=$("$root/scripts/catalog")
echo "$out" | jq -e 'type == "array" and length > 0' >/dev/null
echo "$out" | jq -e 'all(.[]; has("slug") and has("name") and has("source") and has("colors") and (.added | type == "number") and .added > 0 and (.ownedBackgrounds | type == "array") and (.appPreview | type == "string") and (.backgroundPosters | type == "object") and (.backgroundLoops | type == "object") and (.backgroundIntros | type == "object"))' >/dev/null
echo "$out" | jq -e 'any(.[]; .current == true)' >/dev/null
echo "catalog ok ($("$root/scripts/catalog" | jq 'length') themes, isolated $(echo "$isolated" | jq 'length'))"
