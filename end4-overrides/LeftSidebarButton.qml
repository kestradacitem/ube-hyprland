import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

RippleButton {
    id: root

    property bool showPing: false

    property bool aiChatEnabled: Config.options.policies.ai !== 0
    property bool translatorEnabled: Config.options.sidebar.translator.enable
    property bool animeEnabled: Config.options.policies.weeb !== 0
    visible: true  // show the Arch logo top-left

    property real buttonPadding: 5
    implicitWidth: distroIcon.width + buttonPadding * 2
    implicitHeight: distroIcon.height + buttonPadding * 2
    buttonRadius: Appearance.rounding.full
    colBackgroundHover: Appearance.colors.colLayer1Hover
    colRipple: Appearance.colors.colLayer1Active
    colBackgroundToggled: Appearance.colors.colSecondaryContainer
    colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
    colRippleToggled: Appearance.colors.colSecondaryContainerActive
    toggled: logoMenuLoader.active

    downAction: () => {
        logoMenuLoader.active = !logoMenuLoader.active;
    }

    // Arch-logo dropdown: About my System · Task Manager · Lock Screen
    Loader {
        id: logoMenuLoader
        active: false

        sourceComponent: PopupWindow {
            id: logoMenuWindow
            visible: true
            color: "transparent"

            readonly property real menuPadding: Appearance.sizes.elevationMargin
            implicitWidth: menuBackground.implicitWidth + menuPadding * 2
            implicitHeight: menuBackground.implicitHeight + menuPadding * 2

            anchor {
                window: root.QsWindow.window
                item: root
                gravity: Config.options.bar.vertical
                    ? (Config.options.bar.bottom ? Edges.Left : Edges.Right)
                    : (Config.options.bar.bottom ? Edges.Top : Edges.Bottom)
                edges: Config.options.bar.vertical
                    ? (Config.options.bar.bottom ? Edges.Left : Edges.Right)
                    : (Config.options.bar.bottom ? Edges.Top : Edges.Bottom)
                margins.left: Appearance.sizes.hyprlandGapsOut
            }

            // Delay the grab so the click that opened the menu isn't treated as "outside",
            // and include the bar window so clicking the logo again doesn't misfire.
            Timer {
                id: grabArmTimer
                interval: 150
                running: true
                onTriggered: logoMenuGrab.active = true
            }
            HyprlandFocusGrab {
                id: logoMenuGrab
                active: false
                windows: [logoMenuWindow, root.QsWindow.window]
                onCleared: logoMenuLoader.active = false
            }

            function runAndClose(cmd) {
                Quickshell.execDetached(["bash", "-c", cmd]);
                logoMenuLoader.active = false;
            }

            StyledRectangularShadow {
                target: menuBackground
            }

            Rectangle {
                id: menuBackground
                anchors.centerIn: parent
                readonly property real padding: 6
                implicitWidth: Math.max(240, menuColumn.implicitWidth + padding * 2)
                implicitHeight: menuColumn.implicitHeight + padding * 2
                color: Appearance.m3colors.m3surfaceContainer  // match native bar popups
                radius: Appearance.rounding.windowRounding
                border.width: 1
                border.color: Appearance.colors.colLayer0Border

                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }

                ColumnLayout {
                    id: menuColumn
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: menuBackground.padding
                    }
                    spacing: 2

                    Repeater {
                        model: [
                            { icon: "info", label: Translation.tr("About my System"), cmd: "XDG_CURRENT_DESKTOP=GNOME gnome-control-center about" },
                            { icon: "monitoring", label: Translation.tr("Task Manager"), cmd: "resources" },
                            { icon: "lock", label: Translation.tr("Lock Screen"), cmd: "qs -c ii ipc call lock activate" }
                        ]
                        delegate: RippleButton {
                            id: menuRow
                            required property var modelData
                            Layout.fillWidth: true
                            buttonRadius: menuBackground.radius - menuBackground.padding
                            horizontalPadding: 12
                            implicitHeight: 38
                            releaseAction: () => logoMenuWindow.runAndClose(menuRow.modelData.cmd)

                            contentItem: RowLayout {
                                anchors {
                                    verticalCenter: parent.verticalCenter
                                    left: parent.left
                                    right: parent.right
                                    leftMargin: menuRow.horizontalPadding
                                    rightMargin: menuRow.horizontalPadding
                                }
                                spacing: 12
                                MaterialSymbol {
                                    iconSize: 20
                                    text: menuRow.modelData.icon
                                    color: Appearance.colors.colOnLayer0
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    text: menuRow.modelData.label
                                    color: Appearance.colors.colOnLayer0
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Connections {
        target: Ai
        function onResponseFinished() {
            if (GlobalStates.sidebarLeftOpen) return;
            root.showPing = true;
        }
    }

    Connections {
        target: Booru
        function onResponseFinished() {
            if (GlobalStates.sidebarLeftOpen) return;
            root.showPing = true;
        }
    }

    Connections {
        target: GlobalStates
        function onSidebarLeftOpenChanged() {
            root.showPing = false;
        }
    }

    CustomIcon {
        id: distroIcon
        anchors.centerIn: parent
        width: 19.5
        height: 19.5
        source: Config.options.bar.topLeftIcon == 'distro' ? SystemInfo.distroIcon : `${Config.options.bar.topLeftIcon}-symbolic`
        colorize: true
        color: Appearance.colors.colOnLayer0

        Rectangle {
            opacity: root.showPing ? 1 : 0
            visible: opacity > 0
            anchors {
                bottom: parent.bottom
                right: parent.right
                bottomMargin: -2
                rightMargin: -2
            }
            implicitWidth: 8
            implicitHeight: 8
            radius: Appearance.rounding.full
            color: Appearance.colors.colTertiary

            Behavior on opacity {
                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
            }
        }
    }
}
