#!/bin/bash
# User menu override for Appearance > Theme is added, verified for exact ownership,
# size-checked and backed up/restored for pre-existing user entries, and removed cleanly.

set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
export HOME=$(mktemp -d)
trap 'rm -rf "$HOME"' EXIT
MENU="$HOME/.config/omarchy/extensions/omarchy-menu.jsonc"
BACKUP="$HOME/.local/state/omarchy/themebook/menu-override-backup.json"
mkdir -p "$(dirname "$MENU")"

py=$(sed -n 's/.*readonly property string restoreMenuPy: "\(.*\)"/\1/p' "$root/Service.qml" | tail -n1)
[[ -n $py ]] || { echo "could not extract restoreMenuPy" >&2; exit 1; }
run_unload_restore() {
  python3 -c "$(printf '%b' "$py")" "$MENU"
}

# 1. Legacy ThemeBook style.theme is removed and style.themebook migrated.
printf '%s\n' '{
  "style.themebook": {"label":"ThemeBook","action":"x"},
  "style.theme": {"action":"omarchy-shell shell summon io.github.calebhat.themebook picker"}
}' >"$MENU"

"$root/scripts/set-default-picker" restore
if grep -q '"style.theme"' "$MENU"; then
  echo "restore left a ThemeBook style.theme override" >&2
  cat "$MENU" >&2
  exit 1
fi
if grep -q '"appearance.theme"' "$MENU"; then
  echo "restore left an appearance.theme override" >&2
  exit 1
fi
if ! grep -q '"appearance.themebook"' "$MENU"; then
  echo "restore did not move ThemeBook under Appearance" >&2
  cat "$MENU" >&2
  exit 1
fi

# 2. Replace (with no prior user override) adds ThemeBook entry, is idempotent, and restores cleanly.
"$root/scripts/set-default-picker" replace
if ! grep -q 'omarchy-shell themebook pick' "$MENU"; then
  echo "replace did not install pick action" >&2
  exit 1
fi
if ! grep -q 'omarchy.image-picker' "$MENU"; then
  echo "replace did not install stock-picker fallback" >&2
  cat "$MENU" >&2
  exit 1
fi
if ! grep -q '"appearance.theme"' "$MENU"; then
  echo "replace did not write appearance.theme" >&2
  exit 1
fi
if [[ -e $BACKUP ]]; then
  echo "replace created backup when no prior appearance.theme existed" >&2
  exit 1
fi
"$root/scripts/set-default-picker" replace
count=$(grep -c '"appearance.theme"' "$MENU" || true)
if (( count != 1 )); then
  echo "replace duplicated appearance.theme ($count)" >&2
  exit 1
fi
"$root/scripts/set-default-picker" restore
if grep -q '"appearance.theme"' "$MENU"; then
  echo "second restore failed" >&2
  exit 1
fi

# 3. Unload path (Service.restoreMenuPy) strips ThemeBook override when checkout is gone.
"$root/scripts/set-default-picker" replace
run_unload_restore
if grep -q '"appearance.theme"' "$MENU"; then
  echo "unload python restore left an appearance.theme override" >&2
  cat "$MENU" >&2
  exit 1
fi
if grep -q '"style.theme"' "$MENU"; then
  echo "unload python restore left a style.theme override" >&2
  exit 1
fi
if ! grep -q '"appearance.themebook"' "$MENU"; then
  echo "unload python restore removed ThemeBook row" >&2
  exit 1
fi

# 4. Exact ownership check: restore and unload MUST NOT remove or modify user-owned entries,
# including customized entries that share ThemeBook's action prefix or fields.
for case_json in \
  '{
  "appearance.theme": {
    "icon": "󰸌",
    "label": "My Custom Theme Picker",
    "action": "my-custom-theme-picker --flag"
  },
  "style.theme": {
    "label": "Legacy Custom",
    "action": "my-legacy-theme-picker"
  }
}' \
  '{
  "appearance.theme": {
    "icon": "󰸌",
    "label": "Theme",
    "aliases": ["theme", "themes"],
    "action": "omarchy-shell themebook pick || my-custom-fallback"
  }
}' \
  '{
  "appearance.theme": {
    "icon": "󰸌",
    "label": "Theme",
    "action": "omarchy-shell shell summon io.github.calebhat.themebook '\''{\"view\":\"schedule\"}'\''"
  }
}' \
  '{
  "appearance.theme": {
    "icon": "󰸌",
    "label": "My Customized Label",
    "aliases": ["theme", "themes"],
    "action": "omarchy-shell themebook pick || omarchy-shell shell summon omarchy.image-picker '\''{\"source\":\"themes\"}'\''"
  }
}'
do
  printf '%s\n' "$case_json" >"$MENU"
  before_user=$(cat "$MENU")
  "$root/scripts/set-default-picker" restore
  if [[ $(cat "$MENU") != "$before_user" ]]; then
    echo "restore modified customized non-owned entry" >&2
    cat "$MENU" >&2
    exit 1
  fi
  run_unload_restore
  if [[ $(cat "$MENU") != "$before_user" ]]; then
    echo "unload restoreMenuPy modified customized non-owned entry" >&2
    cat "$MENU" >&2
    exit 1
  fi
done

# 5. Backup & restore: enabling ThemeBook saves user's appearance.theme (leaving user's style.theme alone),
# repeated replace preserves backup, and restore/unload restores exact user entry and deletes backup.
cat >"$MENU" <<'JSONC'
{
  "appearance.theme": {
    "icon": "󰸌",
    "label": "My Custom Theme Picker",
    "action": "my-custom-theme-picker --flag"
  },
  "style.theme": {
    "label": "Legacy Custom",
    "action": "my-legacy-theme-picker"
  }
}
JSONC
"$root/scripts/set-default-picker" replace
if ! grep -q 'omarchy-shell themebook pick' "$MENU"; then
  echo "replace did not install ThemeBook override over user entry" >&2
  exit 1
fi
if ! grep -q 'my-legacy-theme-picker' "$MENU"; then
  echo "replace dropped user-owned style.theme" >&2
  cat "$MENU" >&2
  exit 1
fi
if [[ ! -f $BACKUP ]]; then
  echo "replace did not back up pre-existing user appearance.theme" >&2
  exit 1
fi
# Repeated replace must NOT overwrite the backup with ThemeBook's own override.
"$root/scripts/set-default-picker" replace
if grep -q 'omarchy-shell themebook pick' "$BACKUP"; then
  echo "second replace overwrote backup with ThemeBook's own override" >&2
  cat "$BACKUP" >&2
  exit 1
fi
"$root/scripts/set-default-picker" restore
if ! grep -q 'my-custom-theme-picker --flag' "$MENU"; then
  echo "restore did not restore user's previous appearance.theme" >&2
  cat "$MENU" >&2
  exit 1
fi
if grep -q 'omarchy-shell themebook pick' "$MENU"; then
  echo "restore left ThemeBook override behind" >&2
  cat "$MENU" >&2
  exit 1
fi
if [[ -e $BACKUP ]]; then
  echo "restore left backup file behind after restoring" >&2
  exit 1
fi

# Same backup & restore through unload path (Service.restoreMenuPy).
"$root/scripts/set-default-picker" replace
run_unload_restore
if ! grep -q 'my-custom-theme-picker --flag' "$MENU"; then
  echo "unload restoreMenuPy did not restore user's previous appearance.theme" >&2
  cat "$MENU" >&2
  exit 1
fi
if grep -q 'omarchy-shell themebook pick' "$MENU"; then
  echo "unload restoreMenuPy left ThemeBook override behind" >&2
  cat "$MENU" >&2
  exit 1
fi
if [[ -e $BACKUP ]]; then
  echo "unload restoreMenuPy left backup file behind after restoring" >&2
  exit 1
fi

# 6. Oversized pre-existing user appearance.theme (> 64 KiB backup payload) MUST be refused
# before modifying omarchy-menu.jsonc or writing an un-restorable backup.
python3 - "$MENU" <<'PY'
import json, pathlib, sys
big = "x" * 70000
doc = '{\n  "appearance.theme": ' + json.dumps({"label": "Huge", "action": "my-picker", "note": big}) + '\n}\n'
pathlib.Path(sys.argv[1]).write_text(doc, encoding="utf-8")
PY
before_big=$(sha256sum "$MENU")
if "$root/scripts/set-default-picker" replace 2>/dev/null; then
  echo "replace unexpectedly succeeded on oversized appearance.theme entry" >&2
  exit 1
fi
if [[ $(sha256sum "$MENU") != "$before_big" ]]; then
  echo "replace modified omarchy-menu.jsonc despite oversized backup failure" >&2
  exit 1
fi
if [[ -e $BACKUP ]]; then
  echo "replace wrote an oversized backup file" >&2
  exit 1
fi

# 7. If user manually replaces ThemeBook's entry with another custom action,
# restore and unload MUST leave the new custom action intact.
printf '%s\n' '{"other.item": {"action": "true"}}' >"$MENU"
"$root/scripts/set-default-picker" replace
cat >"$MENU" <<'JSONC'
{
  "appearance.theme": {"label": "Other Plugin", "action": "omarchy-shell shell summon io.example.other-picker '{}'"}
}
JSONC
after_manual=$(cat "$MENU")
"$root/scripts/set-default-picker" restore
if [[ $(cat "$MENU") != "$after_manual" ]]; then
  echo "restore overwrote user's manual replacement" >&2
  cat "$MENU" >&2
  exit 1
fi
run_unload_restore
if [[ $(cat "$MENU") != "$after_manual" ]]; then
  echo "unload restoreMenuPy overwrote user's manual replacement" >&2
  cat "$MENU" >&2
  exit 1
fi
rm -f "$BACKUP"

# 8. Null appearance.theme (user hid the menu item) is preserved across replace/restore.
cat >"$MENU" <<'JSONC'
{
  "appearance.theme": null
}
JSONC
"$root/scripts/set-default-picker" restore
if ! grep -q '"appearance.theme": null' "$MENU"; then
  echo "restore dropped user's null appearance.theme" >&2
  cat "$MENU" >&2
  exit 1
fi
"$root/scripts/set-default-picker" replace
run_unload_restore
if ! grep -q '"appearance.theme": null' "$MENU"; then
  echo "unload restore did not restore user's null appearance.theme" >&2
  cat "$MENU" >&2
  exit 1
fi

# 9. Regression: braces (and comma-brace) inside multiline strings and comments must not corrupt
# neighboring entries in either scripts/set-default-picker or Service.restoreMenuPy.
cat >"$MENU" <<'JSONC'
{
  // Header comment with { unmatched brace
  "before.item": {"label": "Before {keep,}", "action": "echo } still here"},
  /* Block comment with } and { braces */
  "appearance.theme": {
    "icon": "󰸌",
    // Inline comment with } brace
    "label": "Theme",
    "aliases": ["theme", "themes"],
    "action": "omarchy-shell themebook pick || omarchy-shell shell summon omarchy.image-picker '{\"source\":\"themes\"}'"
  },
  "after.item": {"label": "After {keep}", "action": "true"}
}
JSONC

"$root/scripts/set-default-picker" restore
if grep -q '"appearance.theme"' "$MENU"; then
  echo "jsonc restore left exact ThemeBook appearance.theme" >&2
  cat "$MENU" >&2
  exit 1
fi
if ! grep -q '"before.item"' "$MENU" || ! grep -q '"after.item"' "$MENU"; then
  echo "jsonc restore corrupted neighboring entries" >&2
  cat "$MENU" >&2
  exit 1
fi

# Same regression check through Service.restoreMenuPy (exact ThemeBook-owned multiline entry).
cat >"$MENU" <<'JSONC'
{
  // Comment with { brace
  "before.item": {"label": "Before } keep, }"},
  "appearance.theme": {
    "icon": "󰸌",
    "label": "Theme",
    "aliases": ["theme", "themes"],
    "action": "omarchy-shell themebook pick || omarchy-shell shell summon omarchy.image-picker '{\"source\":\"themes\"}'"
  },
  /* Comment with { brace */
  "after.item": {"label": "After { keep"}
}
JSONC
run_unload_restore
if grep -q '"appearance.theme"' "$MENU"; then
  echo "restoreMenuPy left exact ThemeBook appearance.theme on multiline brace entry" >&2
  cat "$MENU" >&2
  exit 1
fi
if ! grep -q '"before.item"' "$MENU" || ! grep -q '"after.item"' "$MENU"; then
  echo "restoreMenuPy corrupted neighboring entries" >&2
  cat "$MENU" >&2
  exit 1
fi

# User-owned multiline entry with braces MUST stay untouched under restoreMenuPy.
cat >"$MENU" <<'JSONC'
{
  // Comment with { brace
  "before.item": {"label": "Before } keep"},
  "appearance.theme": {
    "label": "Theme } brace",
    "action": "echo '{\"a\":1}'"
  },
  /* Comment with { brace */
  "after.item": {"label": "After { keep"}
}
JSONC
before_custom_multiline=$(cat "$MENU")
run_unload_restore
if [[ $(cat "$MENU") != "$before_custom_multiline" ]]; then
  echo "restoreMenuPy modified user-owned multiline appearance.theme" >&2
  cat "$MENU" >&2
  exit 1
fi

echo "picker-menu ok"
