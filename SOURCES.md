# Sources and borrowed code

**melawy-plasma-plasmoid-Menu11-kde6** — a Windows 11 style grid application
launcher ("Menu 11") for KDE Plasma 6.
Author: Valeria Fadeeva <<valeria.fadeeva.me+melawy@gmail.com>>,
repository: <https://github.com/Melawy/melawy-plasma-plasmoid-Menu11-kde6>.

This project did not start from scratch: it grew out of a chain of forks around
the KDE Kicker grid launcher. The full code lineage is below — only projects
whose code this fork actually builds on are listed.

## Code lineage

1. **Kicker / Onze Menu — Eike Hein (KDE), 2013–2017.**
   The original application-launcher grid, delegates, action menus and helper
   code. These files arrived through the chain below and still carry their
   original SPDX headers: `Aurélien Gâteau <agateau@kde.org>` (2013),
   `Eike Hein <hein@kde.org>` (2014–2017), `Weng Xuetian <wengxt@gmail.com>`
   (2014) — `Footer.qml`, `ItemGridView.qml`, `ItemMultiGridView.qml`,
   `ActionMenu.qml`, `ItemGridDelegate*.qml`, `code/tools.js` and others,
   `GPL-2.0-or-later`.

2. **Onze Menu (Menu 11) — adhec.**
   <https://github.com/adhec/OnzeMenuKDE> (KDE Store:
   <https://store.kde.org/p/1545530>) — the Windows 11 look, menu positioning,
   favorites, recent documents. It worked under **KDE 5 only**. Its README
   claims GPL-2.0+, while the LICENSE file in that repository is GPL-3. Our
   plugin id `com.github.adhec.Menu11` comes from there and is kept unchanged
   so already-installed widget instances and their configurations keep working.

3. **Menu 11 Next — Eisteed.**
   <https://github.com/Eisteed/menu-11-next> — the port and fixes that made
   Menu 11 work under recent KDE Plasma 6 (navigation fixes, first-start
   crash, power buttons), the `/` command mode in the search field, sorting
   options. Several variants of this fork (e.g. "Menu 11 Next 1.3") exist;
   they are the direct working ancestor this branch started from.

4. **Menu 11 Enhanced — kurojs.**
   <https://github.com/kurojs/Menu-11-Enhanced> — the configurable grid
   (columns/rows, icon sizes), the metadata format and the "Menu 11 Enhanced"
   name, which this fork kept.

5. **Menu 11 Next Level — dane-berryman** (a branch of Menu 11 Next above).
   <https://github.com/dane-berryman/menu-11-next-level> — source of one
   specific piece of UI code: the round user avatar (`RoundAvatar.qml`,
   a Canvas-clipped face photo over a tinted circle), adapted into our footer.

## Added in this fork (on top of the above)

- Power flyout in the footer (Switch User / Lock / Log Out, Sleep / Hibernate /
  Restart / Shut Down) through the KDE session-management confirm dialogs;
- the menu window positions itself next to the panel button (floating and
  docked panels, multi-monitor aware);
- dynamic pinned-row count on displays under 1080 px tall, so the menu always fits;
- system command palette in the search field (`/shut`, `/lock`, …) with keyboard
  navigation;
- folders on the Pinned page: create, drag apps onto each other to group,
  rename/dissolve, manual ordering, PageUp/PageDown paging;
- a "New" badge for recently installed apps (one week, toggleable);
- full-height A–Z letter scale with correct per-letter jumping (Cyrillic names,
  digits and symbols live under `#`), free mouse-wheel scrolling on every page;
- round user avatar in the footer (face photo clipped to a circle over a tinted
  background, `user-identity` silhouette when there is no readable face image),
  adapted from `RoundAvatar.qml` of Menu 11 Next Level (dane-berryman);
- shared configuration between Menu11 instances
  (`~/.config/menu11-shared.conf`).

## Translations

The Russian translation (`contents/translate/ru.po`) continues the upstream
translation chain, but a substantial part of it was done personally by
Valeria Fadeeva: the wording is meant to read naturally and pleasantly for
Russian speakers, Windows 11-like in spirit, yet deliberately not a literal
copy of the Microsoft names.

## Licenses

- The project as a whole is published under **AGPL-3.0-or-later**
  (the `LICENSE` file in the repository root).
- Individual files keep their original KDE `GPL-2.0-or-later` headers; the AGPL
  covers the changes and additions made in this fork. The round-avatar block in
  `Footer.qml` is derived from `RoundAvatar.qml` of Menu 11 Next Level
  (dane-berryman), `GPL-2.0-or-later`.
- KDE Plasma 6 modules (Plasma, PlasmaQuick, Kirigami, PlasmaComponents3,
  org.kde.plasma.* services) are used under KDE's own licenses.
