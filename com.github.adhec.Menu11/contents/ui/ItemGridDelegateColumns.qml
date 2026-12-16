/*
    SPDX-FileCopyrightText: 2015 Eike Hein <hein@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import QtQuick.Layouts
import "code/tools.js" as Tools

Item {
    id: item

    width: GridView.view.cellWidth
    height: GridView.view.cellHeight

    enabled: !model.disabled

    property int iconSize
    property bool showLabel: true
    property int itemIndex: model.index
    property string favoriteId: model.favoriteId !== undefined ? model.favoriteId : ""
    property url url: model.url !== undefined ? model.url : ""
    property variant icon: model.decoration !== undefined ? model.decoration : ""
    property var m: model
    // Функции новых приложений объявлены на корневом Dialog меню (id root);
    // rootItem — внутренний FocusScope, у их нет. Если делегат живёт вне
    // меню, root указывает на чужой корень и isNewApp там не объявлен —
    // проверяем тип, чтобы не валить binder-ошибками весь журнал.
    property bool newlyInstalled: favoriteId !== "" && typeof root !== "undefined"
                                  && typeof root.isNewApp === "function"
                                  && root.isNewApp(favoriteId)
    property bool hasActionList: ((model.favoriteId !== null)
                                  || (("hasActionList" in model) && (model.hasActionList === true)))

    property int itemColumns
    property bool handleTriggerManually: false
    Accessible.role: Accessible.MenuItem
    Accessible.name: newlyInstalled ? model.display + ", " + i18n("Newly installed") : model.display

    function openActionMenu(x, y) {
        var actionList = [];
        if (hasActionList && model.actionList !== undefined) {
            actionList = model.actionList;
        }
        Tools.fillActionMenu(i18n, actionMenu, actionList, GridView.view.model.favoritesModel, model.favoriteId);
        actionMenu.visualParent = item;
        actionMenu.open(x, y);
    }

    function actionTriggered(actionId, actionArgument) {
        var close = (Tools.triggerAction(GridView.view.model, model.index, actionId, actionArgument) === true);

        if (close) {
            root.toggle();
        }
    }

    property bool showDescriptions: true
    property bool labels2lines: false

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.largeSpacing
        anchors.rightMargin: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.largeSpacing

        Kirigami.Icon {
            id: icon
            Layout.preferredWidth: iconSize
            Layout.preferredHeight: iconSize
            Layout.alignment: Qt.AlignVCenter
            source: model.decoration
            animated: false
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // List View Layout (itemColumns == 1): имя первой строкой,
            // описание второй (как в menu.11.next_1_3) — так читается
            // удобнее и между элементами остаётся воздух.
            ColumnLayout {
                anchors.fill: parent
                anchors.topMargin: Kirigami.Units.smallSpacing
                anchors.bottomMargin: Kirigami.Units.smallSpacing
                visible: itemColumns == 1
                spacing: Kirigami.Units.smallSpacing / 2

                PlasmaComponents3.Label {
                    id: labelList
                    text: ("name" in model ? model.name : model.display)
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: Kirigami.Theme.textColor
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize
                    font.bold: true
                    horizontalAlignment: Text.AlignLeft
                    Layout.alignment: Qt.AlignVCenter
                }

                PlasmaComponents3.Label {
                    id: descList
                    text: ("description" in model ? model.description : "")
                    visible: item.showDescriptions && text.length > 0 && text !== model.display
                    Layout.fillWidth: true
                    Layout.maximumWidth: parent.width - Kirigami.Units.largeSpacing
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: colorWithAlpha(Kirigami.Theme.textColor, 0.6)
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize - 1
                    horizontalAlignment: Text.AlignLeft
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            // Grid View Layout (itemColumns == 2)
            ColumnLayout {
                anchors.fill: parent
                visible: itemColumns == 2
                spacing: 0

                PlasmaComponents3.Label {
                    id: labelGrid
                    text: ("name" in model ? model.name : model.display)
                    Layout.fillWidth: true
                    elide: item.labels2lines ? Text.ElideNone : Text.ElideRight
                    maximumLineCount: item.labels2lines ? 2 : 1
                    color: Kirigami.Theme.textColor
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize
                    horizontalAlignment: Text.AlignLeft
                }

                PlasmaComponents3.Label {
                    id: descGrid
                    text: ("description" in model ? model.description : "")
                    visible: item.showDescriptions && text.length > 0 && text !== model.display
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: colorWithAlpha(Kirigami.Theme.textColor, 0.6)
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize - 1
                    horizontalAlignment: Text.AlignLeft
                }
            }
        }
    }

    property Item currentLabel: itemColumns == 1 ? labelList : labelGrid

    PlasmaCore.ToolTipArea {
        id: toolTip

        property string text: model.display

        anchors.fill: parent
        active: root.visible && currentLabel.truncated
        mainItem: toolTipDelegate

        onContainsMouseChanged: item.GridView.view.itemContainsMouseChanged(containsMouse)
    }

    NewAppBadge {
        visible: item.newlyInstalled
        anchors.top: item.top
        anchors.right: item.right
        anchors.topMargin: Kirigami.Units.smallSpacing
        anchors.rightMargin: Kirigami.Units.largeSpacing
        z: 4
    }

    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Menu && hasActionList) {
                            event.accepted = true;
                            openActionMenu(item);
                        } else if ((event.key === Qt.Key_Enter || event.key === Qt.Key_Return)) {
                            event.accepted = true;

                            if (!handleTriggerManually && "trigger" in GridView.view.model) {
                                GridView.view.model.trigger(index, "", null);
                                if (newlyInstalled)
                                    root.recordLaunch(favoriteId);
                                root.toggle();
                            }

                            itemGrid.itemActivated(index, "", null);
                        }
                    }
}
