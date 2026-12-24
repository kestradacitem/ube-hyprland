import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell

Item {
    id: root
    property bool borderless: Config.options.bar.borderless
    property bool showDate: Config.options.bar.verbose

    // Full format: HH:MM · Thursday · 24 December · 2026
    readonly property string weekday: Qt.locale().toString(DateTime.clock.date, "dddd")
    readonly property string dayMonth: Qt.locale().toString(DateTime.clock.date, "d MMMM")
    readonly property string year: Qt.locale().toString(DateTime.clock.date, "yyyy")

    implicitWidth: rowLayout.implicitWidth + 16 // a little wider
    implicitHeight: Appearance.sizes.barHeight

    RowLayout {
        id: rowLayout
        anchors.centerIn: parent
        spacing: 6

        StyledText {
            font.pixelSize: Appearance.font.pixelSize.large
            color: Appearance.colors.colOnLayer1
            text: DateTime.time
        }

        StyledText {
            visible: root.showDate
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer1
            text: "·"
        }
        StyledText {
            visible: root.showDate
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer1
            text: root.weekday
        }

        StyledText {
            visible: root.showDate
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer1
            text: "·"
        }
        StyledText {
            visible: root.showDate
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer1
            text: root.dayMonth
        }

        StyledText {
            visible: root.showDate
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer1
            text: "·"
        }
        StyledText {
            visible: root.showDate
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.colors.colOnLayer1
            text: root.year
        }
    }

    property bool dropdownOpen: false

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        // Click the clock → two-pane calendar + agenda dropdown (consumes the click so it
        // does NOT fall through to the right-sidebar toggle on the surrounding group).
        onClicked: root.dropdownOpen = !root.dropdownOpen
    }

    // ClockDropdown is itself a LazyLoader (like StyledPopup) — instantiate it directly and
    // drive shouldShow; a window wrapped in an external Loader maps but never paints.
    ClockDropdown {
        id: dropdownLoader
        anchorItem: root
        barWindow: root.QsWindow.window
        shouldShow: root.dropdownOpen
        onRequestClose: root.dropdownOpen = false
    }
}
