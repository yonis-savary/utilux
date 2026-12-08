# KDE Plasma layout

My Plasma panels, Konsole profile and custom global shortcuts, packaged as a template that can be applied on any Plasma 6 session.

| File | Content |
|---|---|
| `themes/panels.js` | Plasma scripting layout: a top bar (launcher, system tray, clock, show desktop) and a bottom task manager |
| `themes/konsole/Utilux.profile` | Konsole profile (JetBrains Mono 13, green cursor, 10k lines history) |
| `themes/konsole/kubuntu-black.colorscheme` | Color scheme used by the profile |
| `themes/kglobalshortcutsrc` | Global shortcuts that differ from the KDE defaults, merged into `~/.config/kglobalshortcutsrc` |
| `themes/applications/` | Commands added in the shortcut settings (`net.local.*.desktop`), installed into `~/.local/share/applications/` |
| `apply-config` | Applies the template on the current session |
| `export-config` | Replaces the template with the current session |

## Apply

```bash
~/utilux/setup/kde/apply-config
```

`utilux-setup` also lists it in its menu when launched in a KDE session.

The script:
1. Backs up the current layout, Konsole files, global shortcuts and shortcut commands in `~/.local/share/utilux/kde-backups/<date>/`
2. Removes every existing panel and creates the template ones
3. Installs the Konsole profile and color scheme, and sets `Utilux` as the default profile
4. Installs the shortcut commands, then writes the template shortcuts into `~/.config/kglobalshortcutsrc`, leaving the
   other shortcuts of the machine as they are

KDE reads its shortcuts at login only: log out and back in to use the applied ones.

The shortcuts are merged, not replaced: a shortcut removed from the template stays on the machines that already have
it. To remove one everywhere, keep its line and disable it (`_launch=none`, or an empty value).

## Restore a backup

```bash
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat ~/.local/share/utilux/kde-backups/<date>/layout.js)"
cp ~/.local/share/utilux/kde-backups/<date>/konsolerc ~/.config/
cp ~/.local/share/utilux/kde-backups/<date>/kglobalshortcutsrc ~/.config/
```

## Update the template

```bash
~/utilux/setup/kde/export-config
```

Replaces the template with the current session: the panels (the `desktops` part, holding wallpapers with absolute paths, is left out) and the default Konsole profile, renamed `Utilux`, with its color scheme when it is not a built-in one.

The panels length mode, floating state, visibility, opacity and screen are not part of Plasma's serialized layout: they are exported into `panelSettings`, at the end of `themes/panels.js`, and applied once the panels are created. To move a panel to another screen, edit its `screen` there (Plasma screen index, starting at 0).

The shortcuts exported are the `[services]` entries (application shortcuts, an empty value meaning disabled) and, in
the other groups, the ones whose current value differs from the default. The file is replaced by the shortcuts of the
machine the export runs on: review the diff before committing.

A command added with "Add Command" in the shortcut settings is a `net.local.*.desktop` file, and its shortcut points to
it: both are exported, the shortcut in `kglobalshortcutsrc` and the command in `themes/applications/`.
