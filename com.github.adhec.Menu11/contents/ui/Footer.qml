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

    function closePopups() {
        powerMenu.close();
    }

    KCoreAddons.KUser {   id: kuser  }
    Logic {   id: logic }

    SessionManagement {
        id: sessionManager
    }

    RowLayout{
        Image {
            id: iconUser
            source: {
                var faceUrl = kuser.faceIconUrl.toString()
                if (faceUrl !== "") {
                    return faceUrl
                }
                return "user-identity"
            }
            cache: false
            visible: source !== ""
            sourceSize.height: 24
            sourceSize.width: 24
            fillMode: Image.PreserveAspectFit
            Layout.alignment: Qt.AlignVCenter
            layer.enabled: true
            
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
            text: qsTr(kuser.fullName)
            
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
        icon.width: 24
        icon.height: 24
        icon.name: "system-lock-screen"
        Layout.rightMargin: 10
        PlasmaComponents3.ToolTip.delay: 1000
        PlasmaComponents3.ToolTip.timeout: 1000
        PlasmaComponents3.ToolTip.visible: hovered
        PlasmaComponents3.ToolTip.text: i18n("Lock Screen")
        visible: sessionManager.canLock
        MouseArea {
            cursorShape: Qt.PointingHandCursor
            anchors.fill: parent
            onClicked: sessionManager.lock()
        }
    }

    PlasmaComponents3.ToolButton {
        icon.width: 24
        icon.height: 24
        icon.name:  "system-switch-user"
        Layout.rightMargin: 10
        PlasmaComponents3.ToolTip.delay: 1000
        PlasmaComponents3.ToolTip.timeout: 1000
        PlasmaComponents3.ToolTip.visible: hovered
        PlasmaComponents3.ToolTip.text: i18n("Switch User")
        MouseArea {
                cursorShape: Qt.PointingHandCursor
                anchors.fill: parent
                onClicked: sessionManager.switchUser()
        }
    }

    PlasmaComponents3.ToolButton {
        id: powerButton
        icon.width: 24
        icon.height: 24
        icon.name:  "system-shutdown"
        Layout.rightMargin: 10
        PlasmaComponents3.ToolTip.delay: 1000
        PlasmaComponents3.ToolTip.timeout: 1000
        PlasmaComponents3.ToolTip.visible: hovered && !powerMenu.visible
        PlasmaComponents3.ToolTip.text: i18n("Power")
        MouseArea {
            cursorShape: Qt.PointingHandCursor
            anchors.fill: parent
            onClicked: {
                if (powerMenu.visible) {
                    powerMenu.close();
                } else {
                    // flyout над кнопкой, выровнен по её правому краю (как power-меню Windows 11)
                    powerMenu.popup(powerButton,
                                    Math.max(powerButton.width - powerMenu.implicitWidth, 0),
                                    -powerMenu.implicitHeight - Kirigami.Units.smallSpacing);
                }
            }
        }
    }

    // Меню выхода в духе классического kicker / power-flyout Windows 11.
    // logout/restart/shutdown идут через request*(ForcePrompt): KSM показывает
    // полноэкранное подтверждение с обратным отсчётом — если пользователь не
    // нажал кнопку, действие происходит само. suspend/hibernate/lock/switch —
    // немедленные действия (подтверждения для них в API нет).
    Menu {
        id: powerMenu

        MenuItem {
            text: i18n("Switch User")
            icon.name: "system-switch-user"
            visible: sessionManager.canStartNewSession
            onTriggered: {
                footer.powerActionRequested();
                sessionManager.switchUser();
            }
        }
        MenuItem {
            text: i18n("Lock")
            icon.name: "system-lock-screen"
            visible: sessionManager.canLock
            onTriggered: {
                footer.powerActionRequested();
                sessionManager.lock();
            }
        }
        MenuItem {
            text: i18n("Log Out")
            icon.name: "system-log-out"
            visible: sessionManager.canLogout
            onTriggered: {
                footer.powerActionRequested();
                sessionManager.requestLogout(SessionManagement.ConfirmationMode.ForcePrompt);
            }
        }

        MenuSeparator {}

        MenuItem {
            text: i18n("Sleep")
            icon.name: "system-suspend"
            visible: sessionManager.canSuspend
            onTriggered: {
                footer.powerActionRequested();
                sessionManager.suspend();
            }
        }
        MenuItem {
            text: i18n("Hibernate")
            icon.name: "system-suspend-hibernate"
            visible: sessionManager.canHibernate
            onTriggered: {
                footer.powerActionRequested();
                sessionManager.hibernate();
            }
        }
        MenuItem {
            text: i18n("Restart")
            icon.name: "system-reboot"
            visible: sessionManager.canReboot
            onTriggered: {
                footer.powerActionRequested();
                sessionManager.requestReboot(SessionManagement.ConfirmationMode.ForcePrompt);
            }
        }
        MenuItem {
            text: i18n("Shut Down")
            icon.name: "system-shutdown"
            visible: sessionManager.canShutdown
            onTriggered: {
                footer.powerActionRequested();
                sessionManager.requestShutdown(SessionManagement.ConfirmationMode.ForcePrompt);
            }
        }
    }
}
