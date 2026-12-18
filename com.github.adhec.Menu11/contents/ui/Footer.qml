import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtCore

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras

import org.kde.plasma.private.kicker as Kicker
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.private.shell

import org.kde.kwindowsystem
import org.kde.kquickcontrolsaddons

import org.kde.plasma.components as PlasmaComponents3

import org.kde.kirigami as Kirigami
import org.kde.plasma.private.sessions

RowLayout {
    id: footer

    spacing: Kirigami.Units.largeSpacing

    // Power-flyout выбрал действие — родительское окно закрывает меню
    signal powerActionRequested
    // Flyout открыт/закрыт — родитель на время гасит hideOnWindowDeactivate,
    // иначе главное меню закроется, когда flyout заберёт активацию окна
    signal powerFlyoutOpenChanged(bool open)
    // Flyout закрылся сам (потерял активацию — клик по рабочему столу/другому
    // окну): родитель должен закрыть и главное меню
    signal powerFlyoutDismissed
    // Внутренний флаг: закрытие по нашей команде (кнопка/пункт/closePopups),
    // не по потере активации
    property bool flyoutCloseByProgram: false

    function closePopups() {
        if (powerDialog.visible) {
            flyoutCloseByProgram = true;
        }
        powerDialog.visible = false;
    }

    KCoreAddons.KUser {   id: kuser  }
    Logic {   id: logic }

    SessionManagement {
        id: sessionManager
    }

    RowLayout{
        Item {
            id: iconUser
            property url source
            implicitWidth: footer.height;
            implicitHeight: footer.height;
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Qt.alpha(Kirigami.Theme.highlightColor, 0.15)
                // Подложка-силуэт, пока фото не готово: KUser обычно сам
                // разрешает «user-identity» в файл темы, но файл лица может
                // быть битым/удалённым — тогда Image в Error и canvas пуст.
                Kirigami.Icon {
                    anchors.fill: parent;
                    anchors.margins: width * 0.15;
                    source: "user-identity"
                    visible: photo.status !== Image.Ready
                }
            }

            // Canvas clipping also works with Qt's software renderer.
            Image {
                id: photo
                objectName: "avatarPhoto"
                visible: false
                source: {
                    var faceUrl = kuser.faceIconUrl.toString()
                    if (faceUrl !== "") {
                        return faceUrl
                    }
                    return "user-identity"
                }
                onStatusChanged: {
                    if (status === Image.Ready) canvas.loadImage(source);
                    canvas.requestPaint();
                }
            }

            Canvas {
                id: canvas
                objectName: "iconUserCanvas"
                anchors.fill: parent
                // плотность экрана Canvas берёт сам из окна (Qt ≥6.6 —
                // read-only preferredPixelRatio), вручную назначать нельзя
                onImageLoaded: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    if (photo.status !== Image.Ready || !isImageLoaded(photo.source)) return;
                    var scale = Math.max(width / photo.implicitWidth, height / photo.implicitHeight);
                    var w = photo.implicitWidth * scale, h = photo.implicitHeight * scale;
                    ctx.save();
                    ctx.beginPath();
                    ctx.arc(width / 2, height / 2, Math.min(width, height) / 2, 0, 2 * Math.PI);
                    ctx.clip();
                    ctx.drawImage(photo.source, (width - w) / 2, (height - h) / 2, w, h);
                    ctx.restore();
                }
            }

            MouseArea {
                cursorShape: Qt.PointingHandCursor
                anchors.fill: parent
                onClicked: logic.runCommand("systemsettings kcm_users")
            }
        }

        PlasmaExtras.Heading {
            wrapMode: Text.NoWrap
            color: Kirigami.Theme.textColor
            level: 3
            text: kuser.fullName
            
            MouseArea {
                cursorShape: Qt.PointingHandCursor
                anchors.fill: parent
                onClicked: logic.runCommand("systemsettings kcm_users")
            }
        }   
    }

    PlasmaComponents3.ToolButton {
        icon.width: 24
        icon.height: 24
        icon.name:  "user-home"
        Layout.leftMargin: 10
        PlasmaComponents3.ToolTip.delay: 1000
        PlasmaComponents3.ToolTip.timeout: 1000
        PlasmaComponents3.ToolTip.visible: hovered
        PlasmaComponents3.ToolTip.text: i18n("User Home")
        MouseArea {
                cursorShape: Qt.PointingHandCursor
                anchors.fill: parent
                onClicked: logic.openUrl(StandardPaths.writableLocation(StandardPaths.HomeLocation).toString())
        }
    }

    PlasmaComponents3.ToolButton {
        icon.width: 24
        icon.height: 24
        icon.name:  "configure"
        Layout.leftMargin: 10
        PlasmaComponents3.ToolTip.delay: 1000
        PlasmaComponents3.ToolTip.timeout: 1000
        PlasmaComponents3.ToolTip.visible: hovered
        PlasmaComponents3.ToolTip.text: i18n("System Preferences")
        MouseArea {
                cursorShape: Qt.PointingHandCursor
                anchors.fill: parent 
                onClicked: logic.runCommand("systemsettings")
        }
    }

    Item{
        Layout.fillWidth: true
    }

    PlasmaComponents3.ToolButton {
        id: powerButton
        icon.width: 24
        icon.height: 24
        icon.name:  "system-shutdown-symbolic"
        Layout.rightMargin: 10
        PlasmaComponents3.ToolTip.delay: 1000
        PlasmaComponents3.ToolTip.timeout: 1000
        PlasmaComponents3.ToolTip.visible: hovered && !powerDialog.visible
        PlasmaComponents3.ToolTip.text: i18n("Power")
        MouseArea {
            cursorShape: Qt.PointingHandCursor
            anchors.fill: parent
            onClicked: {
                if (powerDialog.visible) {
                    flyoutCloseByProgram = true;
                    powerDialog.visible = false;
                } else {
                    // flyout над кнопкой, выровнен по её правому краю (как power-flyout Windows 11);
                    // reposition() вызывается и при смене размера — финальный размер
                    // окна с полями фона plasma применяет только к концу первого show
                    powerDialog.reposition();
                    powerDialog.visible = true;
                }
            }
        }
    }

    // Меню выхода в духе классического kicker / power-flyout Windows 11.
    // logout/restart/shutdown идут через request*(ForcePrompt): KSM показывает
    // полноэкранное подтверждение с обратным отсчётом — если пользователь не
    // нажал кнопку, действие происходит само. suspend/hibernate/lock/switch —
    // немедленные действия (подтверждения для них в API нет).
    //
    // Это второй PlasmaCore.Dialog, а не QQC2 Menu: тот же тип окна, что у
    // главного меню, — фон наследует общие настройки «настраиваемого фона»
    // (полупрозрачность и размытие), а не матовую подложку всплывающего окна.
    PlasmaCore.Dialog {
        id: powerDialog
        location: PlasmaCore.Types.Floating
        backgroundHints: PlasmaCore.Types.SolidBackground | PlasmaCore.Types.ConfigurableBackground
        hideOnWindowDeactivate: true
        flags: Qt.WindowStaysOnTopHint
        width: Math.max(powerColumn.implicitWidth, 200)
        height: powerColumn.implicitHeight
        visible: false

        function reposition() {
            var g = powerButton.mapToGlobal(0, 0);
            x = g.x + powerButton.width - width;
            y = g.y - height - Kirigami.Units.smallSpacing;
        }
        // при первом show plasma доворачивает реальный размер окна (поля
        // настраиваемого фона) — перевыравниваем flyout по кнопке следом
        onWidthChanged: if (visible) { reposition(); }
        onHeightChanged: if (visible) { reposition(); }
        onVisibleChanged: {
            if (visible) {
                reposition();
            } else if (!footer.flyoutCloseByProgram) {
                // закрытие потерей активации (клик по рабочему столу/чужому
                // окну) — главное меню в этот момент «оглушено» и само не
                // закроется, просим родителя
                footer.powerFlyoutDismissed();
            }
            footer.flyoutCloseByProgram = false;
            footer.powerFlyoutOpenChanged(visible);
        }

        // mainItem (default property Dialog) позиционирует сам DialogPrivate —
        // якоря (anchors.fill) на нём запрещены: конфликт с внутренним
        // позиционированием даёт рост окна при каждом show.
        mainItem: ColumnLayout {
            id: powerColumn
            spacing: 0
            width: implicitWidth
            height: implicitHeight

            Repeater {
                model: footer.powerActions
                delegate: PowerActionRow {}
            }
        }
    }

    // Порядок как в Windows 11 + suspend/hibernate; check() — ленивые
    // видимость-биндинги (sessionManager заполняется асинхронно).
    readonly property var powerActions: [
        { text: i18n("Switch User"), icon: "system-switch-user-symbolic",
          check: function() { return sessionManager.canSwitchUser; },
          run: function() { sessionManager.switchUser(); } },
        { text: i18n("Lock"), icon: "system-lock-screen-symbolic",
          check: function() { return sessionManager.canLock; },
          run: function() { sessionManager.lock(); } },
        { text: i18n("Log Out"), icon: "system-log-out-symbolic",
          check: function() { return sessionManager.canLogout; },
          run: function() { sessionManager.requestLogout(SessionManagement.ConfirmationMode.ForcePrompt); } },
        { separator: true,
          check: function() { return true; },
          run: function() {} },
        { text: i18n("Sleep"), icon: "system-suspend-symbolic",
          check: function() { return sessionManager.canSuspend; },
          run: function() { sessionManager.suspend(); } },
        { text: i18n("Hibernate"), icon: "system-hibernate-symbolic",
          check: function() { return sessionManager.canHibernate; },
          run: function() { sessionManager.hibernate(); } },
        { text: i18n("Restart"), icon: "system-reboot-symbolic",
          check: function() { return sessionManager.canReboot; },
          run: function() { sessionManager.requestReboot(SessionManagement.ConfirmationMode.ForcePrompt); } },
        { text: i18n("Shut Down"), icon: "system-shutdown-symbolic",
          check: function() { return sessionManager.canShutdown; },
          run: function() { sessionManager.requestShutdown(SessionManagement.ConfirmationMode.ForcePrompt); } },
    ]

    // Инлайн-компонент: делегат Repeater, загружаемый компонент (Loader)
    // required-свойства не пробрасывает — проверено offscreen-харнесом.
    component PowerActionRow: ColumnLayout {
        required property var modelData
        spacing: 0
        // Чек-функция есть не у всех действий списка; без проверки binding
        // падает («Unable to assign [undefined] to bool») на всех остальных.
        visible: modelData.check ? modelData.check() : true

        PlasmaComponents3.ItemDelegate {
            Layout.fillWidth: true
            visible: modelData.separator !== true
            text: modelData.separator === true ? "" : modelData.text
            icon.name: modelData.separator === true ? "" : modelData.icon
            highlighted: hovered
            onClicked: {
                footer.flyoutCloseByProgram = true;
                powerDialog.visible = false;
                footer.powerActionRequested();
                modelData.run();
            }
        }

        PlasmaComponents3.MenuSeparator {
            Layout.fillWidth: true
            visible: modelData.separator === true
        }
    }
}
