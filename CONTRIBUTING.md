# Contributing

Source of truth: this repository, installed as a normal Omarchy plugin.
Display name is **ThemeBook**; plugin id is `io.github.calebhat.themebook`.

```bash
omarchy plugin add https://github.com/calebhat/omarchy-themebook.git --enable
omarchy plugin validate ~/.config/omarchy/plugins/io.github.calebhat.themebook
```

On this machine, development can live in `~/Work/omarchy-themebook` and deploy with rsync (plugin folders must not contain symlinks):

```bash
rsync -a --delete --exclude .git --exclude .gitignore \
  ~/Work/omarchy-themebook/ \
  ~/.config/omarchy/plugins/io.github.calebhat.themebook/
omarchy restart shell
```

Do not keep a second copy inside private dotfiles.

Commit as `calebhat <97716470+calebhat@users.noreply.github.com>`.

Marketplace: one `[Plugin]: ThemeBook` issue. Edit that issue to revalidate. Do not open a duplicate.

Do not auto-insert an Appearance > ThemeBook row in `omarchy-menu.jsonc`. Theme menu must default off (opt-in), back up any pre-existing user `appearance.theme` entry before replacing it, and verify ownership before restoring that backup or removing ThemeBook's override (and any ThemeBook-owned legacy `style.theme`) when the checkbox is off or the service unloads. The Apps launcher is created only when that desktop file is missing.

## Palette regression check

With this checkout mounted in an isolated Omarchy/Quickshell desktop, run:

```bash
python3 test/check_theme_colors.py
```

The check instantiates the actual catalog and picker and compares their color
bindings with `qs.Commons.Color`. Run it against both a dark and a light theme.
It does not start ThemeBook's service, apply themes, or write configuration.
