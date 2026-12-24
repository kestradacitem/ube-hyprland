import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Two-pane clock dropdown: LEFT monthly calendar (busy/free days), RIGHT agenda for the next
// 10 days (auto-fetched from the user's Outlook iCal on every open). Structured like
// StyledPopup — a LazyLoader root whose inline component is a content-sized Overlay
// PanelWindow — which is the shape that actually paints on this Hyprland.
LazyLoader {
    id: root
    property Item anchorItem      // the ClockWidget
    property var barWindow        // the bar's QsWindow.window (for the focus grab)
    property bool shouldShow: false
    signal requestClose()

    active: shouldShow

    // ---- data (shared, reused across opens) ----
    property var data: ({ ok: false, events: [], month: null })
    property bool refreshing: false

    component: PanelWindow {
        id: win
        color: "transparent"

        // Data lives inside the window (LazyLoader only instantiates its `component`, not
        // sibling children) — so it (re)loads + refreshes on every open.
        FileView {
            id: agendaFile
            path: Qt.resolvedUrl(Directories.cache + "/kb-agenda/events.json")
            watchChanges: true
            onLoaded: { try { root.data = JSON.parse(agendaFile.text()); } catch (e) {} }
            onFileChanged: reload()   // auto-picks up the fresh file the fetch writes
        }
        Process {
            id: fetchProc
            command: ["bash", "-c", "kb-agenda-fetch"]
            onRunningChanged: root.refreshing = running
        }
        function refresh() { agendaFile.reload(); if (!fetchProc.running) fetchProc.running = true; }
        Component.onCompleted: refresh()
        // Re-fetch on every open (LazyLoader may keep this window alive between opens).
        Connections {
            target: root
            function onShouldShowChanged() { if (root.shouldShow) win.refresh(); }
        }
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:clockDropdown"
        WlrLayershell.layer: WlrLayer.Overlay

        // Full-screen transparent overlay: the empty area dismisses on click (reliable, unlike
        // HyprlandFocusGrab on a layer surface); the card is positioned under the clock.
        anchors { top: true; bottom: true; left: true; right: true }

        MouseArea {
            anchors.fill: parent
            onClicked: root.requestClose()
        }

        StyledRectangularShadow { target: card }

        Rectangle {
            id: card
            x: {
                const it = root.anchorItem;
                const sw = win.screen ? win.screen.width : 2880;
                let cx = sw / 2;
                if (it && it.width > 0) cx = it.mapToGlobal(it.width / 2, 0).x;
                return Math.max(6, Math.min(cx - width / 2, sw - width - 6));
            }
            y: Appearance.sizes.barHeight + 4

            // swallow clicks on the card so they don't dismiss
            MouseArea { anchors.fill: parent }
            implicitWidth: contentRow.implicitWidth + 2
            implicitHeight: contentRow.implicitHeight + 2
            radius: Appearance.rounding.windowRounding
            // Match the native bar popups (ResourcesPopup/BatteryPopup via StyledPopup):
            // solid m3surfaceContainer card + colLayer0Border, not the translucent colLayer0.
            color: Appearance.m3colors.m3surfaceContainer
            border.width: 1
            border.color: Appearance.colors.colLayer0Border

            RowLayout {
                id: contentRow
                anchors.fill: parent
                spacing: 0

                // ===================== LEFT: CALENDAR =====================
                ColumnLayout {
                    Layout.alignment: Qt.AlignTop
                    Layout.margins: 16
                    Layout.preferredWidth: 268
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        MaterialSymbol { text: "calendar_month"; iconSize: 20; color: Appearance.colors.colPrimary }
                        StyledText {
                            Layout.fillWidth: true
                            text: Qt.locale().toString(DateTime.clock.date, "MMMM yyyy")
                            font.pixelSize: Appearance.font.pixelSize.large
                            font.weight: Font.Medium
                            color: Appearance.colors.colOnLayer0
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 7
                        rowSpacing: 3
                        columnSpacing: 3

                        Repeater {
                            model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
                            delegate: Item {
                                required property var modelData
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 20
                                StyledText {
                                    anchors.centerIn: parent
                                    text: parent.modelData
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: Appearance.colors.colSubtext
                                }
                            }
                        }

                        Repeater {
                            model: {
                                const m = root.data.month;
                                if (!m) return [];
                                const lead = (m.first_weekday + 1) % 7;
                                const cells = [];
                                for (let i = 0; i < lead; i++) cells.push({ day: 0, busy: false, today: false });
                                for (let d = 1; d <= m.days_in_month; d++)
                                    cells.push({ day: d, busy: (m.busy_days || []).indexOf(d) >= 0, today: d === m.today });
                                return cells;
                            }
                            delegate: Item {
                                required property var modelData
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 28; height: 28
                                    radius: Appearance.rounding.full
                                    visible: parent.modelData.day > 0
                                    color: parent.modelData.today ? Appearance.colors.colPrimary
                                         : parent.modelData.busy ? Appearance.colors.colSecondaryContainer
                                         : "transparent"
                                    StyledText {
                                        anchors.centerIn: parent
                                        text: parent.parent.modelData.day > 0 ? parent.parent.modelData.day : ""
                                        font.pixelSize: Appearance.font.pixelSize.small
                                        font.weight: parent.parent.modelData.today ? Font.Bold : Font.Normal
                                        color: parent.parent.modelData.today ? Appearance.colors.colOnPrimary
                                             : parent.parent.modelData.busy ? Appearance.colors.colOnSecondaryContainer
                                             : Appearance.colors.colOnLayer0
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.topMargin: 2
                        spacing: 14
                        RowLayout {
                            spacing: 5
                            Rectangle { width: 10; height: 10; radius: 5; color: Appearance.colors.colPrimary }
                            StyledText { text: "Today"; font.pixelSize: Appearance.font.pixelSize.smaller; color: Appearance.colors.colSubtext }
                        }
                        RowLayout {
                            spacing: 5
                            Rectangle { width: 10; height: 10; radius: 5; color: Appearance.colors.colSecondaryContainer }
                            StyledText { text: "Busy"; font.pixelSize: Appearance.font.pixelSize.smaller; color: Appearance.colors.colSubtext }
                        }
                        RowLayout {
                            spacing: 5
                            Rectangle { width: 10; height: 10; radius: 5; color: "transparent"; border.width: 1; border.color: Appearance.colors.colSubtext }
                            StyledText { text: "Free"; font.pixelSize: Appearance.font.pixelSize.smaller; color: Appearance.colors.colSubtext }
                        }
                    }
                }

                Rectangle { Layout.fillHeight: true; Layout.topMargin: 12; Layout.bottomMargin: 12; implicitWidth: 1; color: Appearance.colors.colOutlineVariant }

                // ===================== RIGHT: AGENDA =====================
                ColumnLayout {
                    Layout.alignment: Qt.AlignTop
                    Layout.margins: 16
                    Layout.preferredWidth: 320
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        MaterialSymbol { text: "event_upcoming"; iconSize: 20; color: Appearance.colors.colPrimary }
                        StyledText {
                            Layout.fillWidth: true
                            text: "Agenda · upcoming"
                            font.pixelSize: Appearance.font.pixelSize.large
                            font.weight: Font.Medium
                            color: Appearance.colors.colOnLayer0
                        }
                        MaterialSymbol {
                            text: "sync"
                            iconSize: 16
                            color: Appearance.colors.colSubtext
                            opacity: root.refreshing ? 1 : 0.4
                            RotationAnimation on rotation { running: root.refreshing; loops: Animation.Infinite; from: 0; to: 360; duration: 900 }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 24
                        visible: (root.data.ok === true) && ((root.data.events ? root.data.events.length : 0) === 0)
                        spacing: 6
                        MaterialSymbol { Layout.alignment: Qt.AlignHCenter; text: "bedtime"; iconSize: 40; color: Appearance.colors.colSubtext }
                        StyledText { Layout.alignment: Qt.AlignHCenter; text: "Nothing scheduled"; color: Appearance.colors.colOnLayer0 }
                        StyledText { Layout.alignment: Qt.AlignHCenter; text: "You're free for the next few weeks 🎉"; font.pixelSize: Appearance.font.pixelSize.smaller; color: Appearance.colors.colSubtext }
                    }

                    StyledText {
                        visible: root.data.ok !== true
                        Layout.topMargin: 24
                        Layout.alignment: Qt.AlignHCenter
                        text: root.data.error ? ("Couldn't load calendar: " + root.data.error) : "Loading…"
                        color: Appearance.colors.colSubtext
                    }

                    Repeater {
                        model: root.data.events
                        delegate: ColumnLayout {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                Layout.topMargin: index === 0 ? 0 : 8
                                visible: index === 0 || root.data.events[index - 1].day !== modelData.day
                                text: root.dayLabel(modelData.day)
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                font.weight: Font.Bold
                                color: Appearance.colors.colPrimary
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                implicitHeight: evRow.implicitHeight + 16
                                radius: Appearance.rounding.small
                                color: Appearance.m3colors.m3surfaceContainerHigh

                                RowLayout {
                                    id: evRow
                                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 10 }
                                    spacing: 10

                                    ColumnLayout {
                                        Layout.preferredWidth: 46
                                        spacing: 0
                                        StyledText {
                                            text: modelData.allDay ? "All" : modelData.start
                                            font.pixelSize: Appearance.font.pixelSize.small
                                            font.weight: Font.Medium
                                            color: Appearance.colors.colOnLayer1
                                        }
                                        StyledText {
                                            visible: modelData.allDay || modelData.end
                                            text: modelData.allDay ? "day" : modelData.end
                                            font.pixelSize: Appearance.font.pixelSize.smaller
                                            color: Appearance.colors.colSubtext
                                        }
                                    }

                                    Rectangle { implicitWidth: 3; Layout.fillHeight: true; Layout.topMargin: 2; Layout.bottomMargin: 2; radius: 2; color: Appearance.colors.colPrimary }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        StyledText {
                                            Layout.fillWidth: true
                                            text: modelData.title
                                            font.pixelSize: Appearance.font.pixelSize.small
                                            color: Appearance.colors.colOnLayer1
                                            elide: Text.ElideRight
                                            maximumLineCount: 2
                                            wrapMode: Text.Wrap
                                        }
                                        RippleButton {
                                            visible: modelData.online
                                            implicitHeight: 24
                                            Layout.preferredWidth: joinRow.implicitWidth + 16
                                            buttonRadius: Appearance.rounding.full
                                            colBackground: Appearance.colors.colSecondaryContainer
                                            releaseAction: () => Quickshell.execDetached(["xdg-open", modelData.url])
                                            contentItem: RowLayout {
                                                id: joinRow
                                                anchors.centerIn: parent
                                                spacing: 5
                                                MaterialSymbol { text: "videocam"; iconSize: 15; color: Appearance.colors.colOnSecondaryContainer }
                                                StyledText {
                                                    text: (modelData.platform ? modelData.platform : "Join") + " · Join"
                                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                                    color: Appearance.colors.colOnSecondaryContainer
                                                }
                                            }
                                        }
                                        RippleButton {
                                            visible: modelData.onsite
                                            implicitHeight: 24
                                            Layout.preferredWidth: mapRow.implicitWidth + 16
                                            buttonRadius: Appearance.rounding.full
                                            colBackground: Appearance.colors.colSecondaryContainer
                                            releaseAction: () => Quickshell.execDetached(["xdg-open", modelData.mapUrl])
                                            contentItem: RowLayout {
                                                id: mapRow
                                                anchors.centerIn: parent
                                                spacing: 5
                                                MaterialSymbol { text: "location_on"; iconSize: 15; color: Appearance.colors.colOnSecondaryContainer }
                                                StyledText {
                                                    text: modelData.location + " · Map"
                                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                                    color: Appearance.colors.colOnSecondaryContainer
                                                    elide: Text.ElideRight
                                                    Layout.maximumWidth: 180
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    StyledText {
                        Layout.topMargin: 4
                        Layout.alignment: Qt.AlignRight
                        visible: !!root.data.updated
                        text: "updated " + root.shortUpdated(root.data.updated)
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: Appearance.colors.colSubtext
                    }
                }
            }
        }
    }

    function dayLabel(iso) {
        const d = new Date(iso + "T00:00:00");
        const today = new Date(); today.setHours(0, 0, 0, 0);
        const diff = Math.round((d - today) / 86400000);
        if (diff === 0) return "Today";
        if (diff === 1) return "Tomorrow";
        return Qt.locale().toString(d, "dddd, d MMMM");
    }
    function shortUpdated(iso) {
        try { return Qt.locale().toString(new Date(iso), "HH:mm"); } catch (e) { return ""; }
    }
}
