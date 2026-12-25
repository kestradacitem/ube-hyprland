// KbDashboard — oxblood-style control center for the ube/end-4 right sidebar.
// Replicates the oxblood layout (header+power, quick-launch, toggles, XDG places,
// resource bars, docker containers, notifications) but themed with the live
// Material-You (ube) tokens so it matches whatever accent the shell is on.
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

Item {
    id: root
    property int pad: 12
    property int gap: 10
    property string home: Quickshell.env("HOME") ?? "/home/kb"

    // ---- polled data ----
    property string uptimeText: "--"
    property real cpu: ResourceUsage.cpuUsage
    property real ramUsed: ResourceUsage.memoryUsed / (1024*1024)      // GiB
    property real ramTotal: ResourceUsage.memoryTotal / (1024*1024)
    property real diskUsed: 0
    property real diskTotal: 0
    property real diskPct: diskTotal > 0 ? diskUsed/diskTotal : 0
    property var containers: []

    function run(cmd) { Quickshell.execDetached(["bash","-lc",cmd]); }
    function openDir(sub) { run("xdg-open " + (sub ? ("'" + home + "/" + sub + "'") : ("'" + home + "'"))); }
    function glob(name) { run("hyprctl dispatch 'hl.dsp.global(\"quickshell:" + name + "\")'"); }

    // uptime (/proc/uptime seconds -> "up Xh Ym")
    Process {
        id: uptimeProc
        command: ["cat","/proc/uptime"]
        stdout: StdioCollector { id: upOut; onStreamFinished: {
            const s = parseInt(upOut.text.split(" ")[0]);
            if (!isNaN(s)) {
                const d = Math.floor(s/86400), h = Math.floor((s%86400)/3600), m = Math.floor((s%3600)/60);
                root.uptimeText = "up " + (d>0 ? d+"d " : "") + (h>0||d>0 ? h+"h " : "") + m+"m";
            }
        }}
    }
    // disk (root fs used/total bytes -> GiB)
    Process {
        id: diskProc
        command: ["bash","-c","df -B1 --output=used,size / | tail -1"]
        stdout: StdioCollector { id: dkOut; onStreamFinished: {
            const p = dkOut.text.trim().split(/\s+/);
            if (p.length >= 2) { root.diskUsed = parseInt(p[0])/(1024**3); root.diskTotal = parseInt(p[1])/(1024**3); }
        }}
    }
    // docker containers (running first)
    Process {
        id: dockProc
        command: ["bash","-c","docker ps -a --format '{{.Names}}\\t{{.State}}\\t{{.Status}}' 2>/dev/null"]
        stdout: StdioCollector { id: dkcOut; onStreamFinished: {
            const rows = dkcOut.text.trim().split("\n").filter(l => l.length).map(l => {
                const c = l.split("\t"); return { name: c[0], state: c[1]||"", status: c[2]||"" };
            });
            rows.sort((a,b) => (a.state==="running"?0:1) - (b.state==="running"?0:1));
            root.containers = rows;
        }}
    }
    // screen-recording state (drives the red Record tile)
    property bool recording: false
    Process {
        id: recProc
        command: ["kb-screenrec","status"]
        stdout: StdioCollector { id: recOut; onStreamFinished: root.recording = (recOut.text.trim() === "recording") }
    }
    Timer { id: recPoll; interval: 800; repeat: true     // quick catch-up right after toggling
        property int n: 0
        onRunningChanged: if (running) n = 0
        onTriggered: { recProc.running = true; if (++n >= 5) stop(); } }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { uptimeProc.running = true; diskProc.running = true; dockProc.running = true; recProc.running = true; } }

    implicitWidth: parent ? parent.width : 460

    Rectangle {
        anchors.fill: parent
        radius: Appearance.rounding.screenRounding - Appearance.sizes.hyprlandGapsOut + 1
        color: Appearance.colors.colLayer0
        border.width: 1
        border.color: Appearance.colors.colLayer0Border
        clip: true

        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: root.pad
            contentHeight: col.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            ColumnLayout {
                id: col
                width: flick.width
                spacing: root.gap

                // ============ HEADER: identity + power ============
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Rectangle {
                        implicitWidth: 52; implicitHeight: 52
                        radius: Appearance.rounding.small
                        color: Appearance.colors.colLayer1
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "deployed_code"; iconSize: 30; fill: 1
                            color: Appearance.colors.colPrimary
                        }
                    }
                    ColumnLayout {
                        spacing: 0
                        StyledText {
                            text: SystemInfo.username || "user"
                            font.pixelSize: Appearance.font.pixelSize.larger
                            font.weight: Font.DemiBold
                            color: Appearance.colors.colOnLayer0
                        }
                        StyledText {
                            text: root.uptimeText
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colSubtext
                        }
                    }
                    Item { Layout.fillWidth: true }   // spacer: push the 5 icons flush to the right edge
                    Repeater {
                        model: [
                            { icon: "power_settings_new", act: "poweroff" },
                            { icon: "restart_alt",        act: "reboot" },
                            { icon: "logout",             act: "logout" },
                            { icon: "bedtime",            act: "suspend" },
                        ]
                        delegate: RippleButton {
                            id: pbtn
                            required property var modelData
                            property bool armed: false   // first click arms ("OK?"), second click fires
                            implicitWidth: 40; implicitHeight: 40
                            buttonRadius: Appearance.rounding.small
                            colBackground: armed ? "#c41e2a" : Appearance.colors.colPrimary
                            colBackgroundHover: armed ? "#d93a45" : Appearance.colors.colPrimaryHover
                            Timer { id: disarm; interval: 2500; onTriggered: pbtn.armed = false }
                            onClicked: {
                                if (!pbtn.armed) { pbtn.armed = true; disarm.restart(); return; }
                                pbtn.armed = false;
                                if (modelData.act === "poweroff") Session.poweroff();
                                else if (modelData.act === "reboot") Session.reboot();
                                else if (modelData.act === "logout") Session.logout();
                                else if (modelData.act === "suspend") Session.suspend();
                            }
                            contentItem: Item {
                                anchors.fill: parent
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    visible: !pbtn.armed
                                    text: pbtn.modelData.icon; iconSize: 20; fill: 1
                                    horizontalAlignment: Text.AlignHCenter
                                    color: Appearance.colors.colOnPrimary
                                }
                                StyledText {
                                    anchors.centerIn: parent
                                    visible: pbtn.armed
                                    text: "OK?"; font.pixelSize: Appearance.font.pixelSize.smaller
                                    font.weight: Font.DemiBold
                                    color: "#ffffff"
                                }
                            }
                        }
                    }
                    // caffeine / keep-awake toggle (lit = idle & sleep inhibited)
                    RippleButton {
                        id: caffeine
                        implicitWidth: 40; implicitHeight: 40
                        buttonRadius: Appearance.rounding.small
                        colBackground: Idle.inhibit ? Appearance.colors.colPrimary : Appearance.colors.colLayer1
                        colBackgroundHover: Idle.inhibit ? Appearance.colors.colPrimaryHover : Appearance.colors.colLayer1Hover
                        onClicked: Idle.toggleInhibit()
                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "coffee"; iconSize: 20; fill: 1
                            horizontalAlignment: Text.AlignHCenter
                            color: Idle.inhibit ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1
                        }
                    }
                }

                // ============ QUICK LAUNCH ============
                GridLayout {
                    Layout.fillWidth: true
                    columns: 8; columnSpacing: 6; rowSpacing: 6
                    Repeater {
                        model: [
                            { icon: "language",               cmd: "thorium-browser" },
                            { icon: "chat",                   cmd: "viber" },
                            { icon: "graphic_eq",             cmd: "spotify" },
                            { icon: "search",                 glob: "overviewWorkspacesToggle" },
                            { icon: "desktop_windows",        cmd: "remmina" },
                            { icon: "photo_camera",           glob: "regionScreenshot" },
                            { icon: "settings",               cmd: "qs -p ~/.config/quickshell/ii/settings.qml" },
                            { icon: "radio_button_checked",   rec: true },
                        ]
                        delegate: RippleButton {
                            id: ql
                            required property var modelData
                            readonly property bool recOn: (modelData.rec ?? false) && root.recording
                            Layout.fillWidth: true
                            implicitHeight: 44
                            buttonRadius: Appearance.rounding.small
                            colBackground: recOn ? "#c41e2a" : Appearance.colors.colPrimary
                            colBackgroundHover: recOn ? "#d93a45" : Appearance.colors.colPrimaryHover
                            onClicked: {
                                if (modelData.rec) { root.run("kb-screenrec toggle"); recPoll.restart(); }
                                else if (modelData.glob) root.glob(modelData.glob);
                                else root.run(modelData.cmd);
                            }
                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                text: ql.modelData.icon; iconSize: 21; fill: 1
                                horizontalAlignment: Text.AlignHCenter
                                color: ql.recOn ? "#ffffff" : Appearance.colors.colOnPrimary
                            }
                        }
                    }
                }

                // ============ TOGGLES ============
                GridLayout {
                    Layout.fillWidth: true
                    columns: 5; columnSpacing: 6; rowSpacing: 6
                    Repeater {
                        model: 5
                        delegate: RippleButton {
                            id: tog
                            required property int index
                            Layout.fillWidth: true
                            implicitHeight: 48
                            buttonRadius: Appearance.rounding.small
                            readonly property bool on: {
                                switch (index) {
                                    case 0: return Network.wifiEnabled;
                                    case 1: return BluetoothStatus.enabled;
                                    case 2: return !Notifications.silent;      // DND off => notifications on
                                    case 3: return !(Audio.sink?.audio?.muted ?? false);
                                    case 4: return !(Audio.source?.audio?.muted ?? false);
                                }
                                return false;
                            }
                            readonly property string sym: {
                                switch (index) {
                                    case 0: return on ? "wifi" : "wifi_off";
                                    case 1: return on ? "bluetooth" : "bluetooth_disabled";
                                    case 2: return on ? "notifications" : "notifications_off";
                                    case 3: return on ? "volume_up" : "volume_off";
                                    case 4: return on ? "mic" : "mic_off";
                                }
                                return "";
                            }
                            colBackground: on ? Appearance.colors.colPrimary : Appearance.colors.colLayer1
                            colBackgroundHover: on ? Appearance.colors.colPrimaryHover : Appearance.colors.colLayer1Hover
                            onClicked: {
                                switch (index) {
                                    case 0: Network.toggleWifi(); break;
                                    case 1: if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled; break;
                                    case 2: Notifications.silent = !Notifications.silent; break;
                                    case 3: if (Audio.sink?.audio) Audio.sink.audio.muted = !Audio.sink.audio.muted; break;
                                    case 4: if (Audio.source?.audio) Audio.source.audio.muted = !Audio.source.audio.muted; break;
                                }
                            }
                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                text: tog.sym; iconSize: 22; fill: 1
                                horizontalAlignment: Text.AlignHCenter
                                color: tog.on ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1
                            }
                        }
                    }
                }

                // ============ XDG PLACES ============
                Rectangle {
                    Layout.fillWidth: true
                    radius: Appearance.rounding.small
                    color: Appearance.colors.colLayer1
                    implicitHeight: placesGrid.implicitHeight + 20
                    GridLayout {
                        id: placesGrid
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                        columns: 2; columnSpacing: 12; rowSpacing: 10
                        Repeater {
                            model: [
                                { icon: "download",    label: "Downloads", dir: "Downloads" },
                                { icon: "description", label: "Documents", dir: "Documents" },
                                { icon: "movie",       label: "Videos",    dir: "Videos" },
                                { icon: "image",       label: "Pictures",  dir: "Pictures" },
                                { icon: "music_note",  label: "Music",     dir: "Music" },
                                { icon: "home",        label: "Home",      dir: "" },
                            ]
                            delegate: MouseArea {
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: placeRow.implicitHeight
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openDir(modelData.dir)
                                RowLayout {
                                    id: placeRow
                                    anchors.fill: parent
                                    spacing: 8
                                    MaterialSymbol { text: modelData.icon; iconSize: 20; fill: 1; color: Appearance.colors.colPrimary }
                                    StyledText {
                                        text: modelData.label; Layout.fillWidth: true
                                        font.pixelSize: Appearance.font.pixelSize.normal
                                        color: Appearance.colors.colOnLayer1
                                    }
                                }
                            }
                        }
                    }
                }

                // ============ RESOURCES ============
                Rectangle {
                    Layout.fillWidth: true
                    radius: Appearance.rounding.small
                    color: Appearance.colors.colLayer1
                    implicitHeight: resCol.implicitHeight + 20
                    ColumnLayout {
                        id: resCol
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                        spacing: 10
                        Repeater {
                            model: [
                                { icon: "developer_board", frac: root.cpu,     label: Math.round(root.cpu*100) + "%" },
                                { icon: "memory",          frac: root.ramTotal>0 ? root.ramUsed/root.ramTotal : 0, label: root.ramUsed.toFixed(1) + "/" + root.ramTotal.toFixed(0) + " GiB" },
                                { icon: "storage",         frac: root.diskPct, label: root.diskUsed.toFixed(0) + "/" + root.diskTotal.toFixed(0) + " GiB" },
                            ]
                            delegate: RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 10
                                MaterialSymbol { text: modelData.icon; iconSize: 18; fill: 1; color: Appearance.colors.colPrimary }
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 8; radius: 4
                                    color: Appearance.m3colors.m3surfaceContainerHighest
                                    Rectangle {
                                        height: parent.height; radius: 4
                                        width: parent.width * Math.max(0, Math.min(1, modelData.frac))
                                        color: Appearance.colors.colPrimary
                                        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                                    }
                                }
                                StyledText {
                                    text: modelData.label
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: Appearance.colors.colOnLayer1
                                    Layout.minimumWidth: 86
                                    horizontalAlignment: Text.AlignRight
                                }
                            }
                        }
                    }
                }

                // ============ CONTAINERS ============
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    visible: root.containers.length > 0
                    StyledText {
                        text: "Containers"
                        font.pixelSize: Appearance.font.pixelSize.large
                        font.weight: Font.DemiBold
                        color: Appearance.colors.colOnLayer0
                    }
                    Repeater {
                        model: root.containers
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 8
                            readonly property bool up: modelData.state === "running"
                            // click the icon/name to open the container's web UI (starts it if stopped)
                            MouseArea {
                                Layout.fillWidth: true
                                implicitHeight: openRow.implicitHeight
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { root.run("kb-container-open '" + modelData.name + "'"); dockProc.running = true; }
                                RowLayout {
                                    id: openRow
                                    anchors.fill: parent
                                    spacing: 8
                                    MaterialSymbol { text: "deployed_code"; iconSize: 18; fill: 1
                                        color: up ? Appearance.colors.colPrimary : Appearance.colors.colSubtext }
                                    ColumnLayout {
                                        spacing: 0; Layout.fillWidth: true
                                        StyledText {
                                            text: modelData.name
                                            font.pixelSize: Appearance.font.pixelSize.normal
                                            color: Appearance.colors.colOnLayer0
                                            elide: Text.ElideRight; Layout.fillWidth: true
                                        }
                                        StyledText {
                                            text: modelData.status
                                            font.pixelSize: Appearance.font.pixelSize.smaller
                                            color: up ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                                            elide: Text.ElideRight; Layout.fillWidth: true
                                        }
                                    }
                                }
                            }
                            // start/stop
                            RippleButton {
                                implicitWidth: 32; implicitHeight: 32
                                buttonRadius: Appearance.rounding.small
                                colBackground: up ? Appearance.colors.colPrimary : Appearance.colors.colLayer2
                                colBackgroundHover: up ? Appearance.colors.colPrimaryHover : Appearance.colors.colLayer2Hover
                                onClicked: { root.run("docker " + (up ? "stop" : "start") + " " + modelData.name); dockProc.running = true; }
                                contentItem: MaterialSymbol { anchors.centerIn: parent
                                    text: up ? "stop" : "play_arrow"; iconSize: 18; fill: 1
                                    color: up ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer2 }
                            }
                            // restart
                            RippleButton {
                                implicitWidth: 32; implicitHeight: 32
                                buttonRadius: Appearance.rounding.small
                                enabled: up
                                opacity: up ? 1 : 0.4
                                colBackground: Appearance.colors.colLayer2
                                colBackgroundHover: Appearance.colors.colLayer2Hover
                                onClicked: { root.run("docker restart " + modelData.name); dockProc.running = true; }
                                contentItem: MaterialSymbol { anchors.centerIn: parent
                                    text: "restart_alt"; iconSize: 18; fill: 1; color: Appearance.colors.colOnLayer2 }
                            }
                        }
                    }
                }

                // ============ NOTIFICATIONS ============
                RowLayout {
                    Layout.fillWidth: true
                    StyledText {
                        text: "Notifications"; Layout.fillWidth: true
                        font.pixelSize: Appearance.font.pixelSize.large
                        font.weight: Font.DemiBold
                        color: Appearance.colors.colOnLayer0
                    }
                    RippleButton {
                        visible: Notifications.list.length > 0
                        implicitHeight: 28
                        buttonRadius: Appearance.rounding.small
                        colBackground: Appearance.colors.colPrimary
                        colBackgroundHover: Appearance.colors.colPrimaryHover
                        onClicked: Notifications.discardAllNotifications()
                        contentItem: StyledText {
                            anchors.centerIn: parent
                            leftPadding: 10; rightPadding: 10
                            text: "Clear all"; font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colOnPrimary
                        }
                    }
                }
                StyledText {
                    visible: Notifications.list.length === 0
                    text: "No new notifications"
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                }
                Repeater {
                    model: Notifications.list
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        radius: Appearance.rounding.small
                        color: Appearance.colors.colLayer1
                        implicitHeight: ntfCol.implicitHeight + 16
                        RowLayout {
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                            spacing: 8
                            ColumnLayout {
                                id: ntfCol
                                spacing: 1; Layout.fillWidth: true
                                StyledText {
                                    text: (modelData.appName || "notice")
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: Appearance.colors.colPrimary
                                }
                                StyledText {
                                    text: modelData.summary || ""
                                    visible: text.length > 0
                                    font.pixelSize: Appearance.font.pixelSize.normal
                                    font.weight: Font.DemiBold
                                    color: Appearance.colors.colOnLayer1
                                    elide: Text.ElideRight; Layout.fillWidth: true
                                }
                                StyledText {
                                    text: modelData.body || ""
                                    visible: text.length > 0
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: Appearance.colors.colSubtext
                                    wrapMode: Text.WordWrap; Layout.fillWidth: true
                                    maximumLineCount: 2; elide: Text.ElideRight
                                }
                            }
                            RippleButton {
                                implicitWidth: 28; implicitHeight: 28
                                buttonRadius: Appearance.rounding.small
                                colBackground: Appearance.colors.colLayer2
                                colBackgroundHover: Appearance.colors.colLayer2Hover
                                onClicked: Notifications.discardNotification(modelData.notificationId)
                                contentItem: MaterialSymbol { anchors.centerIn: parent
                                    text: "close"; iconSize: 16; color: Appearance.colors.colOnLayer2 }
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true; implicitHeight: 4 }
            }
        }
    }
}
