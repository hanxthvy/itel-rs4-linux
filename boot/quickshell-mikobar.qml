// mikobar untuk itel RS4 (S666LN) — struktur, tema, dan animasinya sama dengan
// mikobar di laptop (omarchy-void): ShellRoot, NumText dengan SpringAnimation,
// bar menempel di bawah, kanagawa, CaskaydiaCove Nerd Font, ikon omarchy.
//
// Sel yang dipakai hanya yang datanya benar-benar ada di HP:
//   omarchy (buka fuzzel), workspace, cpu, ram, temp, terminal, keyboard layar,
//   wifi, jam
//
// Yang TIDAK diporting karena servisnya tidak ada di mesin ini:
//   baterai (sgm41542 belum mendaftarkan power_supply), volume (tanpa
//   pipewire), bluetooth (Quickshell.Bluetooth butuh bluez yang hidup), tray,
//   dan seluruh popover (apps/wifi/volume) beserta IpcHandler islet.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    readonly property color fg: "#dcd7ba"
    readonly property color bg: "#1f1f28"
    readonly property color accent: "#7e9cd8"
    readonly property color inact: "#2a2a37"
    readonly property string mono: "CaskaydiaCove Nerd Font"
    readonly property int barH: 34

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // ---------- data statistik (sama persis dengan laptop) ----------
    Process {
        id: netProc
        command: ["sh", "-c", "cat /sys/class/net/wlan0/operstate 2>/dev/null || echo down"]
        stdout: StdioCollector {
            id: netOut
        }
    }
    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!netProc.running) netProc.running = true;
        }
    }

    // ---------- baterai ----------
    // Tidak ada /sys/class/power_supply/battery di mesin ini; /usr/local/bin/batt
    // membaca BATADC MT6358 dan mengembalikan "persen charging".
    property int battPct: 0
    property bool battChg: false

    Process {
        id: battProc
        command: ["/usr/local/bin/batt"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(" ");
                root.battPct = parseInt(p[0]) || 0;
                root.battChg = (p[1] === "1");
            }
        }
    }
    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!battProc.running) battProc.running = true
    }

    // ikon baterai Nerd Font sesuai tingkat
    function battIcon() {
        if (root.battPct >= 95) return String.fromCodePoint(0xF240);
        if (root.battPct >= 70) return String.fromCodePoint(0xF241);
        if (root.battPct >= 45) return String.fromCodePoint(0xF242);
        if (root.battPct >= 20) return String.fromCodePoint(0xF243);
        return String.fromCodePoint(0xF244);
    }

    // ---------- workspace (laptop pakai hyprland, di sini sway) ----------
    property var workspaces: [1]
    property int focused: 1

    Process {
        id: wsProc
        command: ["swaymsg", "-t", "get_workspaces"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const list = JSON.parse(text);
                    root.workspaces = list.map(w => w.num);
                    const f = list.find(w => w.focused);
                    root.focused = f ? f.num : 1;
                } catch (e) {
                    root.workspaces = [1];
                }
            }
        }
    }
    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!wsProc.running) wsProc.running = true
    }

    // ---------- tombol bar ----------
    Process {
        id: action
        function run(cmd) {
            command = ["sh", "-c", cmd];
            running = true;
        }
    }

    // ---- drawer aplikasi (sama seperti laptop) ----
    // Daftar dari Quickshell.DesktopEntries; propertinya baru terisi beberapa
    // ratus ms setelah start, jadi onApplicationsChanged plus satu Timer.
    property string popover: ""
    property var appList: []
    property int appSel: 0

    // Kartunya seperempat lebar dan setengah tinggi layar, sama seperti di
    // laptop; jadi grid-nya 3 kolom x 2 baris dan pager muncul kalau lebih.
    readonly property int appPerPage: 6
    readonly property int appPages: Math.max(1, Math.ceil(root.appFiltered.length / root.appPerPage))
    readonly property int appPage: Math.min(root.appPages - 1, Math.floor(root.appSel / root.appPerPage))
    readonly property var appPageItems: {
        const s = root.appPage * root.appPerPage;
        return root.appFiltered.slice(s, s + root.appPerPage);
    }

    function appSetPage(p) {
        const np = Math.max(0, Math.min(root.appPages - 1, p));
        root.appSel = np * root.appPerPage;
    }

    function rebuildApps() {
        const v = DesktopEntries.applications.values;
        const seen = {};
        const out = [];
        for (let i = 0; i < v.length; i++) {
            const e = v[i];
            if (!e || e.noDisplay || !e.name || e.name.trim() === "")
                continue;
            const key = e.name.trim().toLowerCase();
            if (seen[key])
                continue;
            seen[key] = true;
            out.push({ name: e.name.trim(), icon: e.icon, entry: e });
        }
        out.sort(function (a, b) {
            return a.name.localeCompare(b.name);
        });
        root.appList = out;
    }

    readonly property var appFiltered: root.appList

    function launchApp(e) {
        if (!e || !e.entry)
            return;
        e.entry.execute();
        root.popover = "";
    }

    Timer {
        interval: 400
        running: root.appList.length === 0
        repeat: true
        onTriggered: root.rebuildApps()
    }
    Connections {
        target: DesktopEntries
        function onApplicationsChanged() {
            root.rebuildApps();
        }
    }

    // ---------- helper: teks yang lebarnya dianimasikan (persis laptop) ----------
    component NumText: Item {
        id: cell
        property string label: ""
        property int fontSize: 15
        property string family: root.mono
        property real padLeft: 0
        property real padRight: 0
        property bool hoverable: false
        property real hoverOpacity: 1.0
        property color color: root.fg
        property alias textItem: txt

        implicitHeight: root.barH
        width: anim
        property real anim: txt.implicitWidth + padLeft + padRight
        Behavior on anim {
            SpringAnimation {
                spring: 3.5
                damping: 0.3
            }
        }

        Text {
            id: txt
            text: cell.label
            color: cell.color
            font.family: cell.family
            font.pixelSize: cell.fontSize
            x: cell.padLeft
            anchors.verticalCenter: parent.verticalCenter
        }

        Item {
            id: hoverArea
            anchors.fill: parent
            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: function (m) {
                    if (m.button === Qt.RightButton) {
                        if (cell.actRight)
                            cell.actRight();
                    } else if (cell.actLeft) {
                        cell.actLeft();
                    }
                }
            }
        }
        property var actLeft: null
        property var actRight: null
        opacity: ma.containsMouse && hoverable ? hoverOpacity : 1.0
        Behavior on opacity {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutQuad
            }
        }
    }

    // ---------- sel aplikasi (persis laptop) ----------
    component AppCell: Item {
        id: cell
        required property var entry
        property bool selected: false
        width: appGrid.cellWidth
        height: appGrid.cellHeight

        Rectangle {
            anchors.fill: parent
            radius: 9
            color: cell.selected || cellArea.containsMouse ? "#26263a" : "transparent"
            border.width: cell.selected ? 1 : 0
            border.color: "#7e9cd8"
            Behavior on color {
                ColorAnimation {
                    duration: 110
                }
            }
        }

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 9
            width: 28
            height: 28
            source: Quickshell.iconPath(cell.entry.icon, "application-x-executable")
            sourceSize.width: 96
            sourceSize.height: 96
            smooth: true
            asynchronous: true
            fillMode: Image.PreserveAspectFit
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 40
            width: parent.width - 4
            horizontalAlignment: Text.AlignHCenter
            text: cell.entry.name
            color: "#dcd7ba"
            font.family: root.mono
            font.pixelSize: 9
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        MouseArea {
            id: cellArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.launchApp(cell.entry)
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: bar
            required property var modelData
            screen: modelData

            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            implicitHeight: root.barH
            color: root.bg
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: root.barH
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "mikobar"

            // kiri: logo omarchy, workspace, statistik
            Row {
                id: leftGroup
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                NumText {
                    label: "\ue900"
                    family: "omarchy"
                    fontSize: 18
                    padRight: 18
                    hoverable: true
                    hoverOpacity: 0.7
                    actLeft: function () { root.popover = root.popover === "apps" ? "" : "apps" }
                }

                // workspace: titik, bisa disentuh (tidak ada keyboard di HP)
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Repeater {
                        model: root.workspaces
                        delegate: Rectangle {
                            required property var modelData
                            width: 10
                            height: 10
                            radius: 5
                            anchors.verticalCenter: parent.verticalCenter
                            color: modelData === root.focused ? root.accent : root.inact
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -6
                                onClicked: action.run("swaymsg workspace number " + modelData)
                            }
                        }
                    }
                }

                Item {
                    width: 20
                    height: 1
                }

            }

            // kanan: terminal, keyboard, wifi, jam
            Row {
                id: rightGroup
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                NumText {
                    label: "\uf11c"
                    padRight: 18
                    hoverable: true
                    hoverOpacity: 0.7
                    actLeft: function () {
                        action.run("pkill -x wvkbd-mobintl || setsid wvkbd-mobintl -L 200 >/dev/null 2>&1 &");
                    }
                }

                NumText {
                    label: root.battIcon()
                        + (root.battChg ? " " + String.fromCodePoint(0xF0E7) : "")
                        + " " + root.battPct + "%"
                    padRight: 16
                    color: root.battPct <= 15 && !root.battChg ? "#c34043" : root.fg
                }

                Text {
                    id: clockItem
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: root.fg
                    font.family: root.mono
                    font.pixelSize: 15
                }
            }
        }
    }

    // ---------- popover drawer (window terpisah, seperti laptop) ----------
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: popWindow
            required property var modelData
            screen: modelData

            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            implicitWidth: modelData ? modelData.width : 0
            implicitHeight: modelData ? modelData.height : 0
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "mikobar-pop"
            WlrLayershell.keyboardFocus: root.popover !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            // Permukaan ini selalu ter-map supaya animasi masuk bisa jalan, tapi
            // area input-nya dikosongkan (mask 0x0) selama popover tertutup,
            // jadi sentuhan lewat ke bar seperti tidak ada apa-apa.
            mask: Region {
                item: popInput
            }

            Item {
                id: popInput
                width: root.popover !== "" ? parent.width : 0
                // strip bar sengaja tidak masuk area input, biar klik ke ikon bar
                // tetap milik bar
                height: root.popover !== "" ? parent.height - root.barH : 0
            }

            // sentuh di luar kartu menutup drawer
            MouseArea {
                anchors.fill: parent
                onClicked: root.popover = ""
            }

            Rectangle {
                id: appsCard
                anchors.left: parent.left
                anchors.leftMargin: 13
                anchors.bottom: parent.bottom
                anchors.bottomMargin: root.barH + 6
                // seperempat lebar, setengah tinggi layar (proporsi laptop)
                width: root.popover === "apps" ? Math.round(popWindow.width * 0.25) : 0
                height: root.popover === "apps" ? Math.round(popWindow.height * 0.5) : 0
                radius: 12
                color: "#16161d"
                border.width: 1
                border.color: "#2a2a37"
                clip: true
                opacity: root.popover === "apps" ? 1 : 0
                Behavior on width {
                    SpringAnimation { spring: 3.5; damping: 0.3 }
                }
                Behavior on height {
                    SpringAnimation { spring: 3.5; damping: 0.32 }
                }
                Behavior on opacity {
                    NumberAnimation { duration: 130 }
                }

                MouseArea {
                    anchors.fill: parent
                }

                Column {
                    id: appsBody
                    width: parent.width
                    y: 8
                    spacing: 2

                    GridView {
                        id: appGrid
                        width: parent.width - 24
                        x: 12
                        height: 2 * 66
                        cellWidth: width / 3
                        cellHeight: 66
                        clip: true
                        interactive: false
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.appPageItems

                        delegate: AppCell {
                            required property var modelData
                            entry: modelData
                        }
                    }

                    // pager: cuma muncul kalau aplikasinya lebih dari satu halaman
                    Item {
                        width: parent.width
                        height: root.appPages > 1 ? 26 : 0
                        visible: root.appPages > 1

                        Rectangle {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 40
                            height: 26
                            radius: 7
                            color: root.appPage > 0 ? "#1f1f28" : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: String.fromCodePoint(0xF0141)
                                color: root.appPage > 0 ? "#dcd7ba" : "#3b3b4d"
                                font.family: root.mono
                                font.pixelSize: 13
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: root.appPage > 0
                                onClicked: root.appSetPage(root.appPage - 1)
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "halaman " + (root.appPage + 1) + " / " + root.appPages
                            color: "#727169"
                            font.family: root.mono
                            font.pixelSize: 11
                        }

                        Rectangle {
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 40
                            height: 26
                            radius: 7
                            color: root.appPage < root.appPages - 1 ? "#1f1f28" : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: String.fromCodePoint(0xF0142)
                                color: root.appPage < root.appPages - 1 ? "#dcd7ba" : "#3b3b4d"
                                font.family: root.mono
                                font.pixelSize: 13
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: root.appPage < root.appPages - 1
                                onClicked: root.appSetPage(root.appPage + 1)
                            }
                        }
                    }
                }
            }
        }
    }

    // untuk uji dari luar: quickshell ipc call apps toggle
    IpcHandler {
        target: "apps"
        function open(): void { root.popover = "apps" }
        function close(): void { root.popover = "" }
        function toggle(): void { root.popover = root.popover === "apps" ? "" : "apps" }
    }
}
