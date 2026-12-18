# melawy-plasma-plasmoid-Menu11-kde6

> 🌐 **Language:** **English** | [Русский (`README.ru.md`)](./README.ru.md)
>
> **License:** `AGPL-3.0-or-later` · **Author:** Valeria Fadeeva <<valeria.fadeeva.me+melawy@gmail.com>>

Menu 11 (Windows 11 style) grid application launcher for KDE Plasma 6.

The upstream original is [adhec/OnzeMenuKDE](https://github.com/adhec/OnzeMenuKDE)
("Menu 11", "onze" is eleven in Portuguese) — it only worked under KDE 5.
This fork has been reworked and bug-fixed and runs under KDE 6, developed and
tested on **KDE Plasma 6.8.4**. Code lineage and licenses: [SOURCES.md](SOURCES.md).

### Features (beyond upstream Menu 11)
- Power flyout in the footer (Switch User/Lock/Log Out, Sleep/Hibernate/Restart/Shut Down);
  Log Out/Restart/Shut Down go through the KDE session-management confirm screen.
- Menu window positions itself next to the taskbar button (floating or docked panels,
  multi-monitor aware) and keeps its chosen display position.
- Dynamic pinned rows: on displays under 1080 px tall (e.g. 1366x768 laptops) the number
  of pinned rows shrinks so the menu always fits; at 1080 px and above the configured
  row count is used as-is.
- Command palette in the search field: type `/` (e.g. `/shut`, `/lock`) for a keyboard-
  navigable list of session/system commands.
- Pinned folders on the Pinned page: create a folder, drag apps onto each other to group,
  right-click to rename/dissolve/unpin; manual ordering; paging with PageUp/PageDown.
- Newly installed apps are badged "New" in All apps for a week (toggleable).
- Full-height A–Z letter scale on the All apps page: click a letter to jump to that group
  (non-Latin names, digits and symbols live under `#`).
- Free mouse-wheel scrolling on every page (Pinned, All apps, search results).
- Round user avatar in the footer (face photo clipped to a circle over a tinted
  background, silhouette fallback when there is no readable face image); click
  opens the user settings.
- Configuration (incl. pinned folders layout) can be shared between Menu11 instances on
  different panels/screens via ~/.config/menu11-shared.conf.
- Russian translation (`contents/translate/ru.po`).

### Requirements
- KDE Plasma 6 (developed and tested on 6.8.4)

### Plasma 5 support libraries (`plasma5support`)
The dependency on Plasma 5 compatibility modules was reduced to the minimum that
Plasma 6 cannot express natively:

- Migrated to native Plasma 6/Qt in this fork: opening files and URLs now uses
  `Qt.openUrlExternally` (QDesktopServices — no shell, immune to spaces and
  quotes in paths), and "Edit Applications" uses
  `Kicker.ProcessRunner.runMenuEditor()` from `org.kde.plasma.private.kicker`.
  The racy `pgrep dolphin` check (its exit code arrived after it had already
  been read) is gone: Dolphin reuses its running instance by itself.
- Kept on purpose: two `Plasma5Support.DataSource { engine: "executable" }`
  runners. Plasma 6 exposes no generic "run a program, read the exit code" type
  in QML (Kicker's `ProcessRunner` only offers `runMenuEditor()`), so shell
  commands — the `/`-palette actions, `systemsettings`, `kioclient exec` for
  `.desktop` files, `dolphin 'recentlyused:/files/'` — still go through it.
  This module is part of Plasma 6 proper, not an orphaned leftover.
- Everything else was already native: `PlasmaCore.Dialog`/`Types`/`Action`/
  `ToolTipArea` come from `org.kde.plasma.core` (**libplasma**, a Plasma 6
  library — it just kept the old namespace), plus Kirigami, PlasmaComponents3,
  KSvg and the Kicker/sessions private models.

### Install
Run `./install.sh` from the repository root:
- as a regular user — installs into `~/.local/share/plasma/plasmoids` and restarts your
  `plasmashell`;
- with `sudo`/`su` — installs system-wide into `/usr/share/plasma/plasmoids`, removes the
  shadowing user-level copy and restarts the session user's `plasmashell`.

Or build the Arch package: `makepkg -p packaging/PKGBUILD` (see `packaging/` for the
two build variants).

### Donate
[TBank](https://www.tbank.ru/rm/fadeeva.valeriya96/9bLRi79066)

[YooMoney](https://yoomoney.ru/to/4100115921160758)

Ethereum 0x981FBf878fe451BDB83BEaF68078394d4B13213f
