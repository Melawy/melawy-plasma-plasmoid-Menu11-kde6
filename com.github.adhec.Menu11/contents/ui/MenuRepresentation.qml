/***************************************************************************
 *   Copyright (C) 2014 by Weng Xuetian <wengxt@gmail.com>
 *   Copyright (C) 2013-2017 by Eike Hein <hein@kde.org>                   *
 *                                                                         *
 *   This program is free software; you can redistribute it and/or modify  *
 *   it under the terms of the GNU General Public License as published by  *
 *   the Free Software Foundation; either version 2 of the License, or     *
 *   (at your option) any later version.                                   *
 *                                                                         *
 *   This program is distributed in the hope that it will be useful,       *
 *   but WITHOUT ANY WARRANTY; without even the implied warranty of        *
 *   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the         *
 *   GNU General Public License for more details.                          *
 *                                                                         *
 *   You should have received a copy of the GNU General Public License     *
 *   along with this program; if not, write to the                         *
 *   Free Software Foundation, Inc.,                                       *
 *   51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA .        *
 ***************************************************************************/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.kicker as Kicker
import org.kde.kquickcontrolsaddons

import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.plasma.private.sessions

import "code/NewApps.js" as NewApps

PlasmaCore.Dialog {
    id: root
    backgroundHints: PlasmaCore.Types.SolidBackground | PlasmaCore.Types.ConfigurableBackground
    objectName: "popupWindow"
    flags: Qt.WindowStaysOnTopHint

    // Плавающая рамка: окно ставится вручную (popupPosition) по фактическим
    // глобальным координатам кнопки на панели — они корректны и для панели,
    // прижатой к краю, и для плавающей (KDE 6.5+), в т.ч. когда панель
    // «прилипает» к краю при максимизированных окнах.
    // location=Floating не припечатывает окно к краю экрана и сохраняет
    // скруглёнными все углы фона.
    location: PlasmaCore.Types.Floating

    // CompactRepresentation задаёт этот якорь сам: у Dialog (QQuickWindow)
    // нет свойства parent, полагаться на него нельзя.
    property Item anchorItem: null

    hideOnWindowDeactivate: true

    // Ensure minimum dimensions to prevent empty dialog error
    width: Math.max(rootItem.width, 300)
    height: Math.max(rootItem.height, 200)

    property int iconSize: {
        switch (Plasmoid.configuration.appsIconSize) {
        case 0:
            return Kirigami.Units.iconSizes.smallMedium;
        case 1:
            return Kirigami.Units.iconSizes.medium;
        case 2:
            return Kirigami.Units.iconSizes.large;
        case 3:
            return Kirigami.Units.iconSizes.huge;
        default:
            return 64;
        }
    }

    property int docsIconSize: {
        switch (Plasmoid.configuration.docsIconSize) {
        case 0:
            return Kirigami.Units.iconSizes.smallMedium;
        case 1:
            return Kirigami.Units.iconSizes.medium;
        case 2:
            return Kirigami.Units.iconSizes.large;
        case 3:
            return Kirigami.Units.iconSizes.huge;
        default:
            return Kirigami.Units.iconSizes.medium;
        }
    }

    property int cellSizeHeight: iconSize
                                 + Kirigami.Units.gridUnit * 2
                                 + (2 * Math.max(highlightItemSvg.margins.top + highlightItemSvg.margins.bottom,
                                                 highlightItemSvg.margins.left + highlightItemSvg.margins.right))
    property int cellSizeWidth: cellSizeHeight + Kirigami.Units.gridUnit

    // Чтение моделей. У C++-моделей kicker roleNames() в QML недоступен, а
    // get() отсутствует — читаем числовыми ролями (actionlist.h kicker'а:
    // имя=Qt.DisplayRole, favoriteId=Qt.UserRole+3; на этих же константах
    // много лет работает предок menu.11.next_1_3). JS-модели (ListModel)
    // через такие data() не отдают данные — для них резервный путь get().
    readonly property int displayRole: Qt.DisplayRole
    readonly property int favoriteIdRole: Qt.UserRole + 3

    function modelRowText(m, index, role) {
        // JS-модели (ListModel и т.п.) выдают данные только через get(); у
        // них data(DisplayRole) возвращает мусор, поэтому get() — первый путь.
        if (typeof m.get === "function") {
            var row = m.get(index);
            if (row) {
                var v = row.name ?? row.display;
                if (typeof v === "string" && v.length > 0)
                    return v;
            }
        }
        try {
            var d = m.data(m.index(index, 0), role);
            if (typeof d === "string" && d.length > 0)
                return d;
        } catch (e) {
        }
        return "";
    }

    // Полка имени для алфавитной шкалы: латиница — своя буква, кириллица —
    // буква по транслитерации (Калькулятор→K, Сеть→S, Ядро→Y), всё остальное
    // — «#». Прямое сравнение первой буквы с A…Z не работало: коды кириллицы
    // выше латинских, первая же русская программа подходила под любую букву
    // и список всегда прыгал на нулевой строке.
    function letterBucket(name) {
        if (name.length === 0)
            return "";
        var c = name.charAt(0).toUpperCase();
        if (c >= "A" && c <= "Z")
            return c;
        var cyr = "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ";
        var lat = "ABVGDEEZZIIKLMNOPRSTUFKCSSS#Y#EYY";
        var i = cyr.indexOf(c);
        if (i >= 0)
            return lat.charAt(i);
        return "#";
    }

    // Прокрутка «Всех приложений» к первой программе на букву («#» — цифры,
    // символы и всё, что не легло на A–Z). Если программ ровно на эту букву
    // нет, прокручиваем к ближайшей строке ранее по алфавиту — пользователю
    // видна окрестность нужного места.
    function scrollToLetter(letter) {
        var m = allAppsGrid.model;
        if (!m || typeof m.count === "undefined" || m.count === 0) {
            console.warn("menu11-letter-nomodel", letter);
            return;
        }
        var hit = -1;
        var before = -1;
        for (var i = 0; i < m.count; ++i) {
            var name = modelRowText(m, i, displayRole);
            if (name.length === 0) {
                continue;
            }
            var b = letterBucket(name);
            if (b === letter) {
                hit = i;
                break;
            }
            if (letter !== "#" && b !== "" && b < letter) {
                before = i;
            }
        }
        var target = hit >= 0 ? hit : before;
        if (target < 0) {
            console.warn("menu11-letter-none", letter, m.count);
            return;
        }
        console.warn("menu11-letter-index", letter, target);
        allAppsGrid.scrollToIndex(target);
    }

    // Эффективное число строк «Избранного»: на экранах с высотой 1080 и больше
    // берётся значение из конфига; на меньших разрешениях (ноутбуки 1366x768
    // и т.п.) строки урезаются пропорционально свободной высоте, чтобы окно
    // меню всегда влазило между краем экрана и панелью. Экран берётся тот,
    // на котором стоит панель (kicker.screenGeometry).
    readonly property int effectiveRows: {
        var configured = Plasmoid.configuration.numberRows;
        var screenH = kicker.screenGeometry.height;
        if (screenH >= 1080)
            return configured;

        // Сколько забирает панель: высота ячейки плазкоида плюс выступы рамки;
        // при позиционировании «по центру экрана» панель не учитываем.
        var reserve = (Plasmoid.configuration.displayPosition === 1 || !anchorItem)
            ? 0 : Math.min(anchorItem.height + panelSvg.margins.top + panelSvg.margins.bottom,
                           Math.floor(screenH / 4));
        var fixedHeight = searchField.height + footer.height
                        + topRow.height * 2
                        + (Plasmoid.configuration.showRecentDocuments
                           ? (documentsGrid.height + Kirigami.Units.largeSpacing) : 0)
                        + (3 * Kirigami.Units.largeSpacing)
                        + Kirigami.Units.gridUnit * 3;
        var free = screenH - reserve - 2 * Kirigami.Units.largeSpacing - fixedHeight;
        var rows = Math.floor(free / cellSizeHeight);
        return Math.max(1, Math.min(configured, rows));
    }

    property bool searching: (searchField.text != "")

    onSearchingChanged: {
        if (searching) {
            view.currentIndex = 2;
        } else {
            view.currentIndex = 0;
        }
    }

    // ── Палитра команд «/…» (по мотивам Eisteed/menu-11-next) ──────────────
    // В строке поиска префикс '/' переключает на список команд вместо
    // результатов раннера; Enter/клик выполняет первую совпавшую.
    property bool paletteActive: searchField.text.startsWith("/")
    property var paletteMatches: []

    Logic { id: dashLogic }

    // PlasmaCore.Dialog допускает только Item-потомков (contentData типизирован
    // QQuickItem), поэтому SessionManagement — как свойство, а не дочерний объект.
    property SessionManagement sessionManager: SessionManagement { }

    readonly property var paletteCommands: [
        { name: "lock", icon: "system-lock-screen", desc: i18n("Lock the screen"),
          enabled: function () { return sessionManager.canLock; },
          run: function () { sessionManager.lock(); } },
        { name: "switch", icon: "system-switch-user", desc: i18n("Switch User"),
          enabled: function () { return sessionManager.canSwitchUser; },
          run: function () { sessionManager.switchUser(); } },
        { name: "logout", icon: "system-log-out", desc: i18n("Log out"),
          enabled: function () { return sessionManager.canLogout; },
          run: function () { sessionManager.requestLogout(SessionManagement.ConfirmationMode.ForcePrompt); } },
        { name: "sleep", icon: "system-suspend", desc: i18n("Suspend to RAM"),
          enabled: function () { return sessionManager.canSuspend; },
          run: function () { sessionManager.suspend(); } },
        { name: "hibernate", icon: "system-hibernate", desc: i18n("Hibernate"),
          enabled: function () { return sessionManager.canHibernate; },
          run: function () { sessionManager.hibernate(); } },
        { name: "reboot", icon: "system-reboot", desc: i18n("Restart the computer"),
          enabled: function () { return sessionManager.canReboot; },
          run: function () { sessionManager.requestReboot(SessionManagement.ConfirmationMode.ForcePrompt); } },
        { name: "shutdown", icon: "system-shutdown", desc: i18n("Shut down the computer"),
          enabled: function () { return sessionManager.canShutdown; },
          run: function () { sessionManager.requestShutdown(SessionManagement.ConfirmationMode.ForcePrompt); } },
        { name: "screenshot", icon: "spectacle", desc: i18n("Take a screenshot"),
          cmd: "spectacle" },
        { name: "settings", icon: "preferences-system", desc: i18n("Open System Settings"),
          cmd: "systemsettings" },
        { name: "files", icon: "system-file-manager", desc: i18n("Open file manager"),
          cmd: "xdg-open ~" },
        { name: "terminal", icon: "utilities-terminal", desc: i18n("Open a terminal"),
          cmd: "konsole" }
    ]

    function paletteRun(cmd) {
        if (cmd.run)
            cmd.run();
        else
            dashLogic.runCommand(cmd.cmd);
    }

    function paletteFilter() {
        var q = searchField.text.slice(1).toLowerCase().trim();
        return paletteCommands.filter(function (c) {
            if (c.enabled && !c.enabled())
                return false;
            return q === ""
                || c.name.startsWith(q)
                || c.desc.toLowerCase().indexOf(q) !== -1;
        });
    }

    // ── Закреплённые папки + подсветка новых приложений ─────────────────────
    // (перенесено из dane-berryman/menu-11-next-level; папки — только
    // представление, канонический список избранного в Kicker не трогаем)
    property var pinnedFoldersData: []

    function loadFolders() {
        var raw = Plasmoid.configuration.pinnedFolders;
        if (!raw || raw.length === 0) { pinnedFoldersData = []; return; }
        try { pinnedFoldersData = JSON.parse(raw); } catch (e) { pinnedFoldersData = []; }
    }

    function saveFolders() {
        Plasmoid.configuration.pinnedFolders = JSON.stringify(pinnedFoldersData);
    }

    function parseOrder(raw) {
        try { var parsed = JSON.parse(raw); return Array.isArray(parsed) ? parsed : []; }
        catch (e) { return []; }
    }

    // «Избранное» прокручивается свободно (колесо/клавиатура в PinnedGrid);
    // здесь только зеркалим текущую страницу viewport'а — она нужна для
    // tryActivate(row, col) из поиска и клавиатурной навигации
    property int pinnedCurrentPage: 0

    property var newAppState: NewApps.parse(Plasmoid.configuration.newAppsState)

    function saveNewAppState(state) {
        newAppState = state;
        var raw = JSON.stringify(state);
        if (Plasmoid.configuration.newAppsState !== raw)
            Plasmoid.configuration.newAppsState = raw;
    }

    function scanNewApps() {
        var m = allAppsGrid.model;
        if (!m || typeof m.count === "undefined")
            return;
        var ids = [];
        for (var i = 0; i < m.count; ++i) {
            var id = root.modelFavoriteId(m, i);
            if (id)
                ids.push(id);
        }
        saveNewAppState(NewApps.scan(newAppState, ids, Date.now()));
    }

    function isNewApp(id) {
        return view.currentIndex === 1 && Plasmoid.configuration.highlightNewApps
            && id !== "" && NewApps.isNew(newAppState, id, Date.now());
    }

    function recordLaunch(appId) {
        if (appId !== "")
            saveNewAppState(NewApps.launched(newAppState, appId));
    }

    function modelFavoriteId(m, index) {
        if (!m || typeof m.count === "undefined")
            return "";
        // делегатный wrapper отдаёт favoriteId свойством своей строки
        if (typeof m.favoriteId === "string" && m.favoriteId)
            return m.favoriteId;
        if (typeof m.get === "function") {
            var row = m.get(index);
            if (row && row.favoriteId)
                return String(row.favoriteId);
        }
        try {
            var id = m.data(m.index(index, 0), favoriteIdRole);
            if (typeof id === "string" && id.length > 0)
                return id;
        } catch (e) {
        }
        return "";
    }

    // Таймеры и Connections — не-Item, хранятся свойствами (см. sessionManager).
    // Клик мимо flyout: активация могла уйти на рабочий стол/чужое окно (тогда
    // меню закрываем вместе с flyout) или вернуться в само меню (клик внутри —
    // тогда остаётся только закрытый flyout). Кто реально стал активным,
    // видно чуть позже закрытия flyout — проверяет этот таймер.
    property Timer powerFlyoutCheck: Timer {
        interval: 100
        onTriggered: if (!root.active) { root.visible = false; }
    }

    property Timer newAppsRefresh: Timer {
        interval: 300
        onTriggered: root.scanNewApps()
    }

    property Timer newAppsTicker: Timer {
        interval: 60000
        repeat: true
        running: root.visible
        onTriggered: root.scanNewApps()
    }

    property Connections newAppsModelWatch: Connections {
        target: allAppsGrid.model
        ignoreUnknownSignals: true
        function onModelReset() { newAppsRefresh.restart(); }
        function onRowsInserted() { newAppsRefresh.restart(); }
        function onRowsRemoved() { newAppsRefresh.restart(); }
        function onRowsMoved() { newAppsRefresh.restart(); }
        function onDataChanged() { newAppsRefresh.restart(); }
    }

    onVisibleChanged: {
        if (visible) {
            var pos = popupPosition(width, height);
            x = pos.x;
            y = pos.y;
            reset();
        } else {
            view.currentIndex = 0;
            // flyout живёт в отдельном окне — при закрытии меню гасим и его
            footerItem.closePopups();
        }
    }

    onHeightChanged: {
        if (visible) {
            var pos = popupPosition(width, height);
            x = pos.x;
            y = pos.y;
        }
    }

    onWidthChanged: {
        if (visible) {
            var pos = popupPosition(width, height);
            x = pos.x;
            y = pos.y;
        }
    }

    function toggle() {
        root.visible = !root.visible;
    }

    function reset() {
        searchField.text = "";
        searchField.focus = true;
        view.currentIndex = 0;
        pinnedCurrentPage = 0;
        // свободная прокрутка может стоять посреди страницы при page == 0 —
        // при каждом открытии прокручиваем «Избранное» наверх явно
        globalFavoritesGrid.positionAtIndex(0);
        globalFavoritesGrid.currentIndex = -1;
        documentsGrid.currentIndex = -1;
        allAppsGrid.currentIndex = -1;
        footerItem.closePopups();
    }

    function clampCoord(v, lo, hi) {
        return Math.max(lo, Math.min(v, hi));
    }

    // Позиция окна меню. Точка отсчёта — фактические глобальные координаты
    // кнопки на панели (parent.mapToGlobal): они корректны и для панели,
    // прижатой к краю, и для плавающей (KDE 6.5+), и меняются динамически,
    // когда панель «прилипает» к краю при максимизированных окнах.
    function popupPosition(width, height) {
        var screen = kicker.screenGeometry;
        var spacing = Kirigami.Units.largeSpacing;
        if (!anchorItem) {
            return Qt.point(screen.x + (screen.width - width) / 2,
                            screen.y + (screen.height - height) / 2);
        }
        var appletTopLeft = anchorItem.mapToGlobal(0, 0);
        // размеры ячейки плазкоида (якорь — CompactRepresentation)
        var buttonW = anchorItem.width;
        var buttonH = anchorItem.height;
        // выступ рамки панели за пределы ячейки плазкоида
        var frameLeft = panelSvg.margins.left;
        var frameRight = panelSvg.margins.right;
        var frameTop = panelSvg.margins.top;
        var frameBottom = panelSvg.margins.bottom;

        // x кнопки на панели относительно центра экрана — куда «раскрывается» меню
        var horizMidPoint = screen.x + screen.width / 2;

        if (Plasmoid.configuration.displayPosition === 1) {
            // центр экрана
            return Qt.point(screen.x + (screen.width - width) / 2,
                            screen.y + (screen.height - height) / 2);
        }

        if (Plasmoid.configuration.displayPosition === 2) {
            // по центру экрана, над панелью (учитывая её реальное положение)
            var cx = clampCoord(screen.x + (screen.width - width) / 2,
                                screen.x, screen.x + screen.width - width);
            var cy = clampCoord(appletTopLeft.y - frameTop - height - spacing,
                                screen.y, screen.y + screen.height - height);
            return Qt.point(cx, cy);
        }

        // displayPosition === 0: примагничено к кнопке
        switch (plasmoid.location) {
            case PlasmaCore.Types.BottomEdge:
            case PlasmaCore.Types.TopEdge: {
                // левая половина экрана — выровнять левый край меню по левому
                // краю панели; правая — правый край меню по правому краю панели
                var x = (appletTopLeft.x < horizMidPoint)
                    ? appletTopLeft.x - frameLeft
                    : appletTopLeft.x + buttonW + frameRight - width;
                var y = (plasmoid.location === PlasmaCore.Types.BottomEdge)
                    ? appletTopLeft.y - frameBottom - height - spacing
                    : appletTopLeft.y + buttonH + frameTop + spacing;
                return Qt.point(clampCoord(x, screen.x, screen.x + screen.width - width),
                                clampCoord(y, screen.y, screen.y + screen.height - height));
            }

            case PlasmaCore.Types.LeftEdge: {
                var lx = appletTopLeft.x + buttonW + frameRight + spacing;
                var ly = clampCoord(appletTopLeft.y - frameTop,
                                    screen.y, screen.y + screen.height - height);
                return Qt.point(lx, ly);
            }

            case PlasmaCore.Types.RightEdge: {
                var rx = appletTopLeft.x - frameLeft - width - spacing;
                var ry = clampCoord(appletTopLeft.y - frameTop,
                                    screen.y, screen.y + screen.height - height);
                return Qt.point(clampCoord(rx, screen.x, screen.x + screen.width - width), ry);
            }

            default:
                return Qt.point(screen.x + (screen.width - width) / 2,
                                screen.y + (screen.height - height) / 2);
        }
    }

    function colorWithAlpha(color: color, alpha: real): color {
        return Qt.rgba(color.r, color.g, color.b, alpha);
    }

    mainItem: FocusScope {
        id: rootItem

        property int widthComputed: root.cellSizeWidth * Plasmoid.configuration.numberColumns + Kirigami.Units.gridUnit * 2

        width: Math.max(widthComputed + Kirigami.Units.gridUnit * 2, 300)
        height: view.height + searchField.height + footer.height + Kirigami.Units.gridUnit * 3

        Layout.minimumWidth: width
        Layout.maximumWidth: width
        Layout.minimumHeight: height
        Layout.maximumHeight: height

        focus: true
        onFocusChanged: searchField.focus = true

        Plasma5Support.DataSource {
            id: executable
            engine: "executable"
            connectedSources: []

            property bool dolphinRunning: false

            onNewData: function (source, data) {
                if (source.includes("pgrep")) {
                    dolphinRunning = data["exit code"] === 0;
                }
                disconnectSource(source);
            }

            function exec(cmd) {
                connectSource(cmd);
            }

            function checkDolphin() {
                connectSource("pgrep dolphin");
            }
        }

        Kirigami.Heading {
            id: dummyHeading
            visible: false
            width: 0
            level: 5
        }

        TextMetrics {
            id: headingMetrics
            font: dummyHeading.font
        }

        PC3.TextField {
            id: searchField
            anchors {
                top: parent.top
                topMargin: Kirigami.Units.gridUnit
                left: parent.left
                leftMargin: Kirigami.Units.gridUnit
                right: parent.right
                rightMargin: Kirigami.Units.gridUnit
            }
            focus: true
            placeholderText: i18n("Type here to search ... or / for a quick command")
            topPadding: 10
            bottomPadding: 10
            leftPadding: Kirigami.Units.gridUnit + Kirigami.Units.iconSizes.small
            text: ""
            font.pointSize: Kirigami.Theme.defaultFont.pointSize

            background: Rectangle {
                color: Kirigami.Theme.backgroundColor
                radius: 20
                border.width: 1
                border.color: colorWithAlpha(Kirigami.Theme.textColor, 0.05)
            }

            onTextChanged: {
                if (text.startsWith("/")) {
                    runnerModel.query = "";
                } else {
                    runnerModel.query = text;
                }
                paletteMatches = paletteFilter();
                paletteList.currentIndex = 0;
            }
            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_Escape) {
                    event.accepted = true;
                    if (root.searching) {
                        searchField.clear();
                    } else {
                        root.toggle();
                    }
                }

                // Палитра «/…»: стрелки листают список команд, а не сетку
                if (root.paletteActive) {
                    if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                        event.accepted = true;
                        if (paletteMatches.length > 0)
                            paletteList.currentIndex = Math.min(paletteList.currentIndex + 1,
                                                                paletteMatches.length - 1);
                        return;
                    }
                    if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
                        event.accepted = true;
                        paletteList.currentIndex = Math.max(paletteList.currentIndex - 1, 0);
                        return;
                    }
                }

                // Forward Up/Down keys directly to runnerGrid when on search page
                if (view.currentIndex === 2 && (event.key === Qt.Key_Up || event.key === Qt.Key_Down)) {
                    event.accepted = true;

                    // Make sure runnerGrid can receive the key event
                    runnerGrid.focus = true;

                    // Forward the key event to runnerGrid
                    if (event.key === Qt.Key_Down) {
                        // Simulate a down key press on the first item if nothing is selected
                        if (!runnerGrid.focus || runnerGrid.currentIndex === -1) {
                            runnerGrid.tryActivate(0, 0);
                        } else {
                            // Forward the down key to the currently focused grid
                            var currentGrid = runnerGrid.subGridAt(0); // or find the currently active grid
                            if (currentGrid) {
                                currentGrid.forceActiveFocus();
                                // Trigger the key navigation
                                currentGrid.keyNavDown();
                            }
                        }
                    } else if (event.key === Qt.Key_Up) {
                        // For up key, go to the last item or handle appropriately
                        var lastGridIndex = runnerGrid.count - 1;
                        if (lastGridIndex >= 0) {
                            var lastGrid = runnerGrid.subGridAt(lastGridIndex);
                            if (lastGrid && lastGrid.count > 0) {
                                lastGrid.tryActivate(lastGrid.lastRow(), 0);
                                lastGrid.focus = true;
                            }
                        }
                    }
                    return;
                }

                if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                    event.accepted = true;
                    if (view.currentIndex === 2) {
                        // For search results page
                        runnerGrid.focus = true;
                        runnerGrid.tryActivate(0, 0);
                    } else {
                        // For other pages
                        view.currentItem.forceActiveFocus();
                        view.currentItem.tryActivate(0, 0);
                    }
                }
            }

            Keys.onReturnPressed: {
                if (root.paletteActive) {
                    var pidx = paletteList.currentIndex >= 0 ? paletteList.currentIndex : 0;
                    var cmd = paletteMatches[pidx];
                    if (cmd) {
                        paletteRun(cmd);
                        root.toggle();
                    }
                    return;
                }
                if (view.currentIndex === 2) {
                    // On search results page, activate the first available item
                    runnerGrid.focus = true;

                    // Find the first grid with items and activate its first item
                    for (var i = 0; i < runnerGrid.count; i++) {
                        var grid = runnerGrid.subGridAt(i);
                        if (grid && grid.count > 0) {
                            grid.currentIndex = 0;
                            grid.focus = true;
                            grid.itemActivated(0, "", null);
                       
                            if ("trigger" in grid.model) {
                                //console.log("Calling grid.model.trigger(0)");
                                grid.model.trigger(0, "", null);
                                root.toggle();
                            }
                            return;
                        }
                    }
                } else {
                    // Original logic for other pages
                    for (var i = 0; i < runnerGrid.count; i++) {
                        var grid = runnerGrid.subGridAt(i)
                        if (grid && grid.count > 0) {
                            grid.currentIndex = 0
                            grid.focus = true
                            grid.itemActivated(0, "", null)
                            return
                        }
                    }
                }
            }
            function backspace() {
                if (!root.visible) {
                    return;
                }
                focus = true;
                text = text.slice(0, -1);
            }

            function appendText(newText) {
                if (!root.visible) {
                    return;
                }
                focus = true;
                text = text + newText;
            }

            Kirigami.Icon {
                source: 'search'
                anchors {
                    left: searchField.left
                    verticalCenter: searchField.verticalCenter
                    leftMargin: Kirigami.Units.smallSpacing * 2
                }
                height: Kirigami.Units.iconSizes.small
                width: height
            }
        }

        SwipeView {
            id: view

            interactive: false
            currentIndex: 0
            clip: true

            anchors {
                top: searchField.bottom
                topMargin: Kirigami.Units.gridUnit
                left: parent.left
                leftMargin: Kirigami.Units.gridUnit
                right: parent.right
                rightMargin: Kirigami.Units.gridUnit
            }

            onCurrentIndexChanged: {
                globalFavoritesGrid.currentIndex = -1;
                documentsGrid.currentIndex = -1;
            }

            width: rootItem.widthComputed / 0.1
            height: (root.cellSizeHeight * root.effectiveRows)
                  + (topRow.height * 2)
                  + (Plasmoid.configuration.showRecentDocuments
                     ? (documentsGrid.height + Kirigami.Units.largeSpacing) : 0)
                  + (3 * Kirigami.Units.largeSpacing)

            //
            // PAGE 1
            //
            Column {
            width: view.width // Ensure Column fills SwipeView
                height: view.height
                spacing: Kirigami.Units.largeSpacing
                function tryActivate(row, col) {
                    globalFavoritesGrid.tryActivate(row, col);
                }

                RowLayout {
                    id: topRow
                    width: parent.width
                    height: butttonActionAllApps.implicitHeight

                    Kirigami.Icon {
                        source: 'bookmarks'
                        implicitHeight: Kirigami.Units.iconSizes.smallMedium
                        implicitWidth: Kirigami.Units.iconSizes.smallMedium
                    }

                    PlasmaExtras.Heading {
                        id: headLabelFavorites
                        color: colorWithAlpha(Kirigami.Theme.textColor, 0.8)
                        level: 5
                        text: i18n("Pinned")
                        font.weight: Font.Bold
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    PC3.ToolButton {
                        icon.name: "folder-new"
                        Accessible.name: i18n("New folder")
                        PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
                        PC3.ToolTip.text: i18n("New folder")
                        PC3.ToolTip.visible: hovered
                        onClicked: globalFavoritesGrid.createEmptyFolder()
                    }

                    PC3.ToolButton {
                        id: butttonActionAllApps
                        icon.name: "go-next"
                        text: i18n("All apps")
                        MouseArea {
                            cursorShape: Qt.PointingHandCursor
                            anchors.fill: parent
                            onClicked: view.currentIndex = 1;
                        }
                    }
                }

                PinnedGrid {
                    id: globalFavoritesGrid
                    width: parent.width
                    height: {
                        if (Plasmoid.configuration.showRecentDocuments) {
                            return root.cellSizeHeight * root.effectiveRows;
                        } else {
                            return view.height - topRow.height - Kirigami.Units.largeSpacing - Kirigami.Units.gridUnit;
                        }
                    }
                    columns: Plasmoid.configuration.numberColumns
                    rows: root.effectiveRows
                    labels2lines: Plasmoid.configuration.labels2lines
                    page: root.pinnedCurrentPage
                    iconSize: root.iconSize
                    cellWidth: width / Plasmoid.configuration.numberColumns
                    cellHeight: root.cellSizeHeight
                    model: globalFavorites
                    folders: root.pinnedFoldersData
                    order: root.parseOrder(Plasmoid.configuration.pinnedOrder)
                    sortMode: Plasmoid.configuration.pinnedSortMode
                    externalDragSource: kicker.dragSource
                    onFoldersEdited: value => {
                        root.pinnedFoldersData = value;
                        root.saveFolders();
                    }
                    onOrderEdited: value => Plasmoid.configuration.pinnedOrder = JSON.stringify(value)
                    onManualOrderRequested: Plasmoid.configuration.pinnedSortMode = 0
                    onAppActivated: favoriteId => {
                        root.recordLaunch(favoriteId);
                        root.visible = false;
                    }
                    // свободная прокрутка: зеркалим страницу viewport'а
                    onViewportPageChanged: page => root.pinnedCurrentPage = page
                    onKeyNavUp: {
                        globalFavoritesGrid.focus = false;
                        searchField.focus = true;
                    }
                    onKeyNavDown: {
                        globalFavoritesGrid.focus = false;
                        if (Plasmoid.configuration.showRecentDocuments) {
                            documentsGrid.tryActivate(0, 0);
                        }
                    }
                    onTabRequested: {
                        globalFavoritesGrid.focus = false;
                        searchField.focus = true;
                    }
                }

                RowLayout {
                    visible: Plasmoid.configuration.showRecentDocuments
                    width: parent.width
                    height: butttonActionAllApps.implicitHeight

                    Kirigami.Icon {
                        source: 'tag-recents'
                        implicitHeight: Kirigami.Units.iconSizes.smallMedium
                        implicitWidth: Kirigami.Units.iconSizes.smallMedium
                    }

                    PlasmaExtras.Heading {
                        color: colorWithAlpha(Kirigami.Theme.textColor, 0.8)
                        level: 5
                        text: i18n("Recent documents")
                        Layout.leftMargin: Kirigami.Units.smallSpacing
                        font.weight: Font.Bold
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    PC3.ToolButton {
                        id: butttonActionRecentMore
                        icon.name: "go-next"
                        text: i18n("Show more")
                        MouseArea {
                            cursorShape: Qt.PointingHandCursor
                            anchors.fill: parent
                            onClicked: {
                                executable.checkDolphin();
                                if (executable.dolphinRunning) {
                                    executable.exec("dolphin 'recentlyused:/files/'");
                                } else {
                                    executable.exec("dolphin --new-window 'recentlyused:/files/'");
                                }
                                root.toggle();
                            }
                        }
                    }
                }

                ItemGridView {
                    visible: Plasmoid.configuration.showRecentDocuments
                    id: documentsGrid
                    width: parent.width
                    height: cellHeight * 3
                    itemColumns: 2
                    dragEnabled: true
                    dropEnabled: true
                    cellWidth: (width - Kirigami.Units.gridUnit) / 2
                    cellHeight: docsIconSize + Kirigami.Units.largeSpacing * 2
                    iconSize: docsIconSize
                    clip: true
                    handleTriggerManually: true
                    onItemActivated: (index, actionId, argument) => {
                         var url = documentsGrid.currentItem.url.toString();
                         executable.exec("xdg-open '" + url.replace(/'/g, "'\\''") + "'");
                         root.toggle();
                    }
                    onKeyNavUp: {
                        globalFavoritesGrid.tryActivate(0, 0);
                        documentsGrid.focus = false;
                    }
                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Tab) {
                            event.accepted = true;
                            searchField.focus = true;
                            documentsGrid.focus = false;
                        }
                    }
                }
            }

            //
            // PAGE 2
            //
            Column {
                width: view.width // Ensure Column fills SwipeView
                height: view.height
                spacing: Kirigami.Units.largeSpacing
                function tryActivate(row, col) {
                    allAppsGrid.tryActivate(row, col);
                }

                RowLayout {
                    id: allAppsTopRow
                    width: parent.width
                    height: butttonActionAllApps.implicitHeight

                    Kirigami.Icon {
                        source: 'view-grid'
                        implicitHeight: Kirigami.Units.iconSizes.smallMedium
                        implicitWidth: Kirigami.Units.iconSizes.smallMedium
                    }

                    PlasmaExtras.Heading {
                        color: colorWithAlpha(Kirigami.Theme.textColor, 0.8)
                        level: 5
                        text: i18n("All apps")
                        Layout.leftMargin: Kirigami.Units.smallSpacing
                        font.weight: Font.Bold
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    PC3.ToolButton {
                        icon.name: 'go-previous'
                        text: i18n("Pinned")
                        MouseArea {
                            cursorShape: Qt.PointingHandCursor
                            anchors.fill: parent
                            onClicked: view.currentIndex = 0;
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: view.height - allAppsTopRow.height
                            - Kirigami.Units.largeSpacing - Kirigami.Units.gridUnit

                    ItemGridView {
                        id: allAppsGrid
                        // Освобождаем место слева под алфавитную шкалу;
                        // скроллбар остаётся у правого края сетки и с
                        // буквенным треком не пересекается.
                        anchors {
                            fill: parent
                            leftMargin: allAppsAlphabet.implicitWidth + Kirigami.Units.smallSpacing
                        }
                        itemColumns: 1
                        forceListDelegate: true
                        // Описание второй строкой — всегда (как в menu.11.next_1_3).
                        showDescriptions: true
                        // Видимая полоса прокрутки, перетаскиваемая мышью.
                        verticalScrollBarPolicy: PC3.ScrollBar.AlwaysOn
                        verticalScrollBarInteractive: true
                        dragEnabled: false
                        dropEnabled: false
                        // Отступ справа, чтобы элементы не наезжали на полосу.
                        cellWidth: width - Kirigami.Units.gridUnit
                        // Двухстрочный элемент + зазор между строками списка.
                        cellHeight: root.iconSize + 3 * Kirigami.Units.largeSpacing
                        iconSize: root.iconSize
                        onItemActivated: (index, actionId, argument) => {
                            root.recordLaunch(modelFavoriteId(model, index));
                        }
                        onKeyNavUp: {
                            searchField.focus = true;
                            allAppsGrid.focus = false;
                        }
                        Keys.onPressed: (event) => {
                            if (event.key === Qt.Key_Tab) {
                                event.accepted = true;
                                searchField.focus = true;
                                allAppsGrid.focus = false;
                            }
                        }
                    }

                    AlphabetIndex {
                        id: allAppsAlphabet
                        anchors.top: allAppsGrid.top
                        anchors.bottom: allAppsGrid.bottom
                        anchors.left: parent.left
                        visible: view.currentIndex === 1
                        onLetterPicked: letter => {
                            console.warn("menu11-letter-pick", letter);
                            root.scrollToLetter(letter);
                        }
                    }
                }
            }

            //
            // PAGE 3
            //
            ItemMultiGridView {
                id: runnerGrid
                width: rootItem.widthComputed
                height: view.height
                itemColumns: 3
                cellWidth: rootItem.widthComputed - Kirigami.Units.gridUnit * 2
                cellHeight: root.iconSize + Kirigami.Units.smallSpacing * 4
                model: runnerModel
                grabFocus: true  // Change this to true
                focus: view.currentIndex === 2  // Add this line
                onKeyNavUp: {
                    runnerGrid.focus = false;
                    searchField.focus = true;
                }
            }
        }

        // ── Список палитры команд: перекрывает результаты при '/' ──
        // Прозрачный контейнер (как в menu.11.next_1_3): список рисуется на
        // обычном фоне меню, никакой белой подложки.
        Item {
            id: paletteOverlay
            anchors.fill: view
            visible: root.paletteActive
            z: 10

            ListView {
                id: paletteList
                anchors.fill: parent
                anchors.margins: Kirigami.Units.smallSpacing
                model: root.paletteMatches
                currentIndex: 0
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: PC3.ScrollBar { policy: PC3.ScrollBar.AsNeeded }

                Label {
                    anchors.centerIn: parent
                    visible: paletteList.count === 0
                    text: i18n("No matching commands")
                    color: Kirigami.Theme.disabledTextColor
                }

                delegate: PC3.ItemDelegate {
                    width: paletteList.width
                    height: contentItem.implicitHeight + topPadding + bottomPadding
                    highlighted: paletteList.currentIndex === index
                    onClicked: {
                        root.paletteRun(modelData);
                        root.toggle();
                    }

                    contentItem: RowLayout {
                        spacing: Kirigami.Units.largeSpacing

                        Kirigami.Icon {
                            source: modelData.icon
                            Layout.preferredWidth: Kirigami.Units.iconSizes.small
                            Layout.preferredHeight: Kirigami.Units.iconSizes.small
                            Layout.alignment: Qt.AlignVCenter
                        }

                        ColumnLayout {
                            spacing: 0
                            Layout.fillWidth: true

                            PC3.Label {
                                text: "/" + modelData.name
                                font.bold: true
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            PC3.Label {
                                text: modelData.desc
                                opacity: 0.65
                                font.pointSize: Kirigami.Theme.defaultFont.pointSize - 1
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
        }

        PlasmaExtras.PlasmoidHeading {
            id: footer
            contentWidth: parent.width
            contentHeight: Kirigami.Units.gridUnit * 3
            anchors.bottom: parent.bottom
            position: PC3.ToolBar.Footer

            Footer {
                id: footerItem
                anchors.fill: parent
                anchors.leftMargin: Kirigami.Units.gridUnit
                anchors.rightMargin: Kirigami.Units.gridUnit
                onPowerActionRequested: root.visible = false
                // Flyout закрылся потерей активации — через 100 мс смотрим,
                // стало ли главным окном меню (клик внутри → меню живёт)
                // или что-то чужое (клик мимо → закрываем и меню)
                onPowerFlyoutDismissed: root.powerFlyoutCheck.start()
                // Пока открыт power-flyout (он забирает активацию окна),
                // главному меню нельзя закрываться по deactivate
                onPowerFlyoutOpenChanged: root.hideOnWindowDeactivate = !open
            }
        }

        Keys.onPressed: (event) => {
            if (event.modifiers & Qt.ControlModifier || event.modifiers & Qt.ShiftModifier) {
                searchField.focus = true;
                return;
            }
            if (event.key === Qt.Key_Escape) {
                event.accepted = true;
                if (root.searching) {
                    reset();
                } else {
                    root.visible = false;
                }
                return;
            }

            if (searchField.focus) {
                return;
            }

            if (event.key === Qt.Key_Backspace) {
                event.accepted = true;
                searchField.backspace();
            } else if (event.text !== "") {
                event.accepted = true;
                searchField.appendText(event.text);
            }
        }
    }

    function setModels() {
        globalFavoritesGrid.model = globalFavorites;
        allAppsGrid.model = rootModel.modelForRow(2);
        documentsGrid.model = rootModel.modelForRow(1);
        newAppsRefresh.restart();
    }

    Component.onCompleted: { rootModel.refreshed.connect(setModels); loadFolders(); reset(); rootModel.refresh(); }
}
