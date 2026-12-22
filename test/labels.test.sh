#!/bin/bash
# Fail if the panel is missing a labeled control from the product spec.

set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
qml_files=("$root/ThemeBook.qml" "$root/PreviewPane.qml" "$root/ScheduleView.qml" "$root/CatalogModals.qml")
i18n_en=$root/i18n/en.json
picker=$root/ThemePicker.qml
need=(
  'label: "All"'
  'label: "Favorites"'
  'label: "User"'
  'label: "Stock"'
  'label: "Light"'
  'label: "Dark"'
  'label: "Hidden"'
  'label: "Move to folder"'
  'label: "Favorite"'
  'label: "Edit in Aether"'
  'label: "Open folder"'
  'label: "Hide"'
  'label: "Show"'
  'text: "Add themes"'
  'Accessible.name: "Remove from folder"'
  'text: "Check to add. Uncheck to remove.'
  'text: "Save folder"'
  'text: "Save folders"'
  'label: "Random favorite"'
  'label: "Check git themes"'
  'label: "Rename"'
  'label: "Delete from OS"'
  '"Rename theme"'
  'text: "Copy to theme"'
  'text: "Move to theme"'
  'text: "Delete background"'
  '"Move background to"'
  '"Copy background to"'
  'label: "Apply theme"'
  'label: "Sunrise / sunset"'
  'label: "Timed Themes"'
  'text: "Wallpapers"'
  'text: "Apply and stop schedule"'
  'text: "New folder"'
  'id: folderActPopup'
  'folderActMenuOpensUp'
  '{ id: "rename", label: "Rename" }'
  '{ id: "delete", label: "Delete" }'
  'text: "Collapse all"'
  'text: "Expand all"'
  'text: "Theme menu"'
  'text: "Picker"'
  'label: "Theme cycle"'
  'label: "Wallpaper cycle"'
  'id: scheduleOnBadge'
  'id: themeList'
  'ListView {'
  'text: "Also cycle wallpapers"'
  'text: "Backgrounds — click to preview here. Apps returns to the theme preview. Star a wallpaper as default for apply and picker."'
  'text: "Apps"'
  'text: "Live"'
  'text: "Cycle themes"'
  'text: "Choose target"'
  'text: "Select a folder, or open it and pick one theme."'
  'text: "Select"'
  'text: "Copy palette"'
  'Click a color to copy its hex'
  '["wl-copy", "--", value]'
  'Choose folder…'
  'text: rule && Model.hourIsPm(rule.time) ? "PM" : "AM"'
  'text: "Delete folder'
  'onAccepted: root.submitPrompt()'
  'if (root.folderMenuOpen || root.promptKind || root.confirmRemove || root.confirmBg || root.bgDestMode) return'
)
for s in "${need[@]}"; do
  if ! grep -F -q -- "$s" "${qml_files[@]}"; then
    echo "missing: $s" >&2
    exit 1
  fi
done
for s in \
  'F Favorite   H Hide   U Check git   Del Delete from OS   Shift+↑/↓ Sort in folder' \
  'Esc catalog   Tab mode   C 12/24   ↑/↓ row   ←/→ field   Enter activate   A add time' \
  'F5 Refresh' \
  'Added %1'
do
  if ! grep -F -q -- "$s" "$i18n_en"; then
    echo "missing i18n string: $s" >&2
    exit 1
  fi
done
if ! grep -F -q -- "type to filter" "$picker"; then
  echo "missing: footer shortcuts in ThemePicker" >&2
  exit 1
fi
if ! grep -F -q -- "folderFilter" "$picker"; then
  echo "missing: independent folder filter" >&2
  exit 1
fi
if ! grep -F -q -- "themeFilter" "$picker"; then
  echo "missing: independent theme filter" >&2
  exit 1
fi
if ! grep -F -q -- "rememberLocation" "$picker"; then
  echo "missing: persistent picker location" >&2
  exit 1
fi
if ! grep -F -q -- "function keyText" "$picker"; then
  echo "missing: keyText fallback for filter typing" >&2
  exit 1
fi
if grep -F -q -- 'title: "ThemeBook Picker"' "${qml_files[@]}"; then
  echo "old picker window still present" >&2
  exit 1
fi
if [[ $(grep -c -- 'onSelectedSlugChanged' "$root/ThemeBook.qml") -ne 1 ]]; then
  echo "duplicate onSelectedSlugChanged (QML will refuse to load the catalog)" >&2
  exit 1
fi
if ! grep -F -q -- 'function togglePicker()' "$root/Service.qml"; then
  echo "missing: picker toggle so pick IPC can dismiss exclusive-focus overlay" >&2
  exit 1
fi
if ! grep -F -q -- 'function restorePickerMenuNow()' "$root/Service.qml"; then
  echo "missing: restore Style > Theme when the service unloads" >&2
  exit 1
fi
if ! grep -F -q -- 'Component.onDestruction: root.restorePickerMenuNow()' "$root/Service.qml"; then
  echo "missing: strip the theme override on plugin disable/remove" >&2
  exit 1
fi
if ! grep -F -q -- 'Quickshell.execDetached(["python3", "-c", root.restoreMenuPy, menu])' "$root/Service.qml"; then
  echo "missing: unload restore must strip the theme override without the plugin script" >&2
  exit 1
fi
if ! grep -F -q -- 'scriptPath("remove")' "$root/Service.qml"; then
  echo "missing: OS delete uses scripts/remove" >&2
  exit 1
fi
if grep -F -q -- 'omarchy", "theme", "remove"' "$root/Service.qml"; then
  echo "OS delete still calls omarchy theme remove (misses extra wallpapers)" >&2
  exit 1
fi
if ! grep -F -q -- 'scriptPath("update-git")' "$root/Service.qml"; then
  echo "missing: git update uses scripts/update-git" >&2
  exit 1
fi
if grep -F -q -- 'omarchy", "theme", "update"' "$root/Service.qml"; then
  echo "git update still calls omarchy theme update with no progress" >&2
  exit 1
fi
if ! grep -F -q -- 'Checking git themes' "${qml_files[@]}"; then
  echo "missing: git check progress overlay" >&2
  exit 1
fi
if grep -E -q 'git[^\n]*\b(pull| merge | checkout | reset )' "$root/scripts/update-git"; then
  echo "git helper still applies remote content" >&2
  exit 1
fi
if grep -E -q 'radius: (height / 2|[0-9]+)' "${qml_files[@]}" "$picker"; then
  echo "hardcoded radius; use Style.cornerRadius" >&2
  grep -nE 'radius: (height / 2|[0-9]+)' "${qml_files[@]}" "$picker" >&2
  exit 1
fi
echo "labels ok"
