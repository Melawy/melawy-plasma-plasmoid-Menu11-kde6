# melawy-plasma-plasmoid-Menu11
Menu11 plasmoid

### Features (beyond upstream menu-11)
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
- Configuration (incl. pinned folders layout) can be shared between Menu11 instances on
  different panels/screens via ~/.config/menu11-shared.conf.

### Install
`sudo ./install.sh` from `com.github.adhec.Menu11/`, then restart plasmashell
(or re-add the widget).

### Donate
[Tinkoff](https://www.tinkoff.ru/rm/fadeeva.valeriya96/9bLRi79066)

[YooMoney](https://yoomoney.ru/to/4100115921160758)

Etherium 0x981FBf878fe451BDB83BEaF68078394d4B13213f
