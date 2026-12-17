/*
 * SPDX-FileCopyrightText: 2026 Menu11 contributors
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

// Вертикальный алфавитный указатель «# A … Z» для списка «Все приложения»:
// клик или перетаскивание по букве прокручивает список к первой программе
// на эту букву («#» — цифры и символы). Механика перенесена из
// menu.11.next_1_3, но со шкалой у левого края колонки (как в конкурентных
// меню), без сторонних режимов сортировки — порядок в модели строго по
// возрастанию имени. Скроллбар списка остаётся у правого края и с зоной
// букв не пересекается.
Item {
    id: root

    readonly property var letters: ["#", "A", "B", "C", "D", "E", "F", "G", "H", "I",
                                    "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S",
                                    "T", "U", "V", "W", "X", "Y", "Z"]

    property string activeLetter: ""

    signal letterPicked(string letter)

    onVisibleChanged: if (!visible) activeLetter = ""

    function pickLetter(y) {
        var idx = Math.floor(y / track.height * letters.length);
        idx = Math.max(0, Math.min(letters.length - 1, idx));
        var letter = letters[idx];
        if (letter !== activeLetter) {
            activeLetter = letter;
            letterPicked(letter);
        }
    }

    Item {
        id: track

        // Ширина колонки букв + увеличенная зона попадания справа, со
        // стороны отступа до списка; на сами элементы списка не заходит.
        x: 0
        width: root.implicitWidth + Kirigami.Units.gridUnit
               - Kirigami.Units.smallSpacing
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        Column {
            id: column
            // Явные размеры: если ширину брать из implicitWidth, а делегаты —
            // width: column.width, Column вырождается в 0×0 (ленивый Repeater
            // в Qt 6 не обновляет implicit-размеры), и буквы не рисуются.
            // Высота — весь трек: ячейка буквы = track.height / 27, тогда
            // зона нажатия (тот же делёж в pickLetter) совпадает с тем, где
            // буква нарисована.
            width: widthProbe.implicitWidth
            height: track.height
            anchors.left: parent.left
            anchors.leftMargin: Kirigami.Units.smallSpacing

            Repeater {
                model: root.letters
                delegate: PC3.Label {
                    required property string modelData
                    text: modelData
                    width: column.width
                    height: track.height / root.letters.length
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize - 2
                    font.bold: root.activeLetter === modelData
                    color: root.activeLetter === modelData
                           ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                    opacity: root.activeLetter === modelData ? 1.0 : 0.55
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: mouse => root.pickLetter(mouse.y)
            onPositionChanged: mouse => pressed ? root.pickLetter(mouse.y) : undefined
            onReleased: root.activeLetter = ""
        }
    }

    // Опорная строка для ширины: самая широкая буква набора.
    PC3.Label {
        id: widthProbe
        text: "M"
        font.pointSize: Kirigami.Theme.defaultFont.pointSize - 2
        visible: false
    }
    implicitWidth: widthProbe.implicitWidth + Kirigami.Units.smallSpacing * 2
}
