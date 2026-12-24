import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

MouseArea {
    id: root
    property bool borderless: Config.options.bar.borderless
    readonly property var chargeState: Battery.chargeState
    readonly property bool isCharging: Battery.isCharging
    readonly property bool isPluggedIn: Battery.isPluggedIn
    readonly property real percentage: Battery.percentage
    readonly property bool isLow: percentage <= Config.options.battery.low / 100

    // Time remaining (seconds) in the active direction; shown only when UPower has a real estimate
    // (not fully charged, has a non-trivial power draw/charge rate).
    readonly property real secsRemaining: isCharging ? Battery.timeToFull : Battery.timeToEmpty
    readonly property bool showTime: secsRemaining > 0 && Battery.energyRate > 0.01 && chargeState != 4

    implicitWidth: contentRow.implicitWidth
    implicitHeight: Appearance.sizes.barHeight

    hoverEnabled: !Config.options.bar.tooltips.clickToShow
    acceptedButtons: Qt.RightButton
    onClicked: batteryPopup.manualShow = !batteryPopup.manualShow

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: 5

        ClippedProgressBar {
            id: batteryProgress
            Layout.alignment: Qt.AlignVCenter
            value: percentage
            text: Math.round(percentage * 100) + "%"   // percentage now carries the % sign
            valueBarWidth: 44                           // wide enough for "100%"
            highlightColor: (isLow && !isCharging) ? Appearance.m3colors.m3error : Appearance.colors.colOnSecondaryContainer

            // This child Item is the ClippedProgressBar's textMask (OneUI-style cut-out).
            Item {
                anchors.centerIn: parent
                width: batteryProgress.valueBarWidth
                height: batteryProgress.valueBarHeight

                RowLayout {
                    anchors {
                        horizontalCenter: parent.horizontalCenter
                        bottom: parent.bottom
                        bottomMargin: (parent.height - height) / 2
                    }
                    spacing: 0

                    MaterialSymbol {
                        id: boltIcon
                        Layout.alignment: Qt.AlignVCenter
                        Layout.leftMargin: -2
                        Layout.rightMargin: -2
                        fill: 1
                        text: "bolt"
                        iconSize: Appearance.font.pixelSize.smaller
                        visible: isCharging && percentage < 1 // TODO: animation
                    }
                    StyledText {
                        Layout.alignment: Qt.AlignVCenter
                        font: batteryProgress.font
                        text: batteryProgress.text
                    }
                }
            }
        }

        // Time remaining next to the percentage, e.g. "5h 21m" (or "21m").
        StyledText {
            id: timeText
            Layout.alignment: Qt.AlignVCenter
            visible: root.showTime
            text: {
                var s = root.secsRemaining;
                var h = Math.floor(s / 3600);
                var m = Math.floor((s % 3600) / 60);
                return h > 0 ? (h + "h " + m + "m") : (m + "m");
            }
            font.pixelSize: Appearance.font.pixelSize.small
            color: (isLow && !isCharging) ? Appearance.m3colors.m3error : Appearance.colors.colOnLayer1
        }
    }

    BatteryPopup {
        id: batteryPopup
        hoverTarget: root
    }
}
