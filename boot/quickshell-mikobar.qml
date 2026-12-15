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

    // ---------- wifi ----------
    // Backend: /usr/local/bin/mikowifi (wpa_supplicant + dhcpcd, bukan
    // NetworkManager, sama seperti laptop). Bar cuma menampilkan status; daftar
    // AP, sambung, dan input password ada di kartu modal.
    property var netList: []
    property string netKey: ""
    property string pskTarget: ""
    property string pskText: ""
    readonly property string currentSsid: curOut.text.trim()

    Process {
        id: wifiScanProc
        command: ["/usr/local/bin/mikowifi", "list"]
        stdout: StdioCollector {
            id: wifiScanOut
            onStreamFinished: root.ingestWifi(wifiScanOut.text)
        }
    }

    Process {
        id: wifiActProc
        command: ["true"]
        stdout: StdioCollector {
            id: wifiActOut
            onStreamFinished: root.scheduleRescan(700)
        }
    }

    Process {
        id: curProc
        command: ["/usr/local/bin/mikowifi", "current"]
        stdout: StdioCollector {
            id: curOut
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!curProc.running) curProc.running = true
    }

    Timer {
        id: rescanTimer
        interval: 400
        onTriggered: if (root.popover === "net") wifiScanProc.running = true
    }

    // selama kartu wifi terbuka, daftar AP di-refresh sendiri
    Timer {
        running: root.popover === "net"
        interval: 4000
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!wifiScanProc.running) wifiScanProc.running = true
    }

    onPopoverChanged: {
        if (root.popover === "net")
            wifiScanProc.running = true;
        else {
            root.pskTarget = "";
            root.pskText = "";
            action.run("pkill -x wvkbd-mobintl");
        }
    }

    function scheduleRescan(delay) {
        rescanTimer.interval = delay;
        rescanTimer.restart();
    }

    function ingestWifi(txt) {
        if (!txt || txt.trim() === "")
            return;
        let arr;
        try {
            arr = JSON.parse(txt);
        } catch (e) {
            return;
        }
        const out = [];
        for (let i = 0; i < arr.length; i++) {
            const n = arr[i];
            if (!n.ssid)
                continue;
            const pct = Math.max(0, Math.min(100, Math.round((n.signal + 90) / 50 * 100)));
            out.push({
                ssid: n.ssid,
                strength: pct,
                known: !!n.known,
                secured: !!n.secured,
                connected: !!n.connected,
                strengthIcon: String.fromCodePoint(pct >= 80 ? 0xF0928 : pct >= 60 ? 0xF0925 : pct >= 40 ? 0xF0922 : pct >= 20 ? 0xF091F : 0xF092F)
            });
        }
        const key = JSON.stringify(out.map(function (e) {
            return [e.ssid, e.connected, e.known, Math.round(e.strength / 10)];
        }));
        if (key !== root.netKey) {
            root.netKey = key;
            root.netList = out;
        }
    }

    function runWifi(args, delay) {
        wifiActProc.command = ["/usr/local/bin/mikowifi"].concat(args);
        wifiActProc.running = true;
        root.scheduleRescan(delay === undefined ? 1200 : delay);
    }

    function pickNet(e) {
        if (e.connected)
            runWifi(["disconnect"], 1500);
        else if (e.known)
            runWifi(["connect", e.ssid], 2500);
        else if (e.secured) {
            root.pskTarget = e.ssid;
            root.pskText = "";
            // keyboard layar cuma untuk kolom password
            action.run("pgrep -x wvkbd-mobintl >/dev/null || setsid wvkbd-mobintl -L 200 >/dev/null 2>&1 &");
        } else
            runWifi(["connect-psk", e.ssid, ""], 2500);
    }

    function submitPsk() {
        if (!root.pskTarget)
            return;
        runWifi(["connect-psk", root.pskTarget, root.pskText], 3000);
        root.pskTarget = "";
        root.pskText = "";
        action.run("pkill -x wvkbd-mobintl");
    }

    // ikon baterai Nerd Font sesuai tingkat
    function battIcon() {
        if (root.battPct >= 95) return String.fromCodePoint(0xF240);
        if (root.battPct >= 70) return String.fromCodePoint(0xF241);
        if (root.battPct >= 45) return String.fromCodePoint(0xF242);
        if (root.battPct >= 20) return String.fromCodePoint(0xF243);
        return String.fromCodePoint(0xF244);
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
    // Baris daftar AP di kartu wifi: ikon kekuatan sinyal, nama, gembok kalau
    // profilnya belum tersimpan, centang kalau sedang tersambung.
    component NetRow: Rectangle {
        id: row
        required property var entry
        width: 276
        height: 32
        radius: 7
        color: rowHover.hovered ? "#26263a" : "transparent"
        Behavior on color {
            ColorAnimation { duration: 110 }
        }

        // TapHandler, bukan MouseArea: baris ini hidup di dalam ListView, dan
        // Flickable menelan press supaya bisa digeser - MouseArea jadi cuma
        // dapat hover, tapnya hilang. TapHandler menangani gesture sendiri.
        HoverHandler {
            id: rowHover
            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: root.pickNet(row.entry)
        }

        Text {
            id: rowGlyph
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: row.entry.strengthIcon
            color: row.entry.connected ? "#7e9cd8" : "#dcd7ba"
            font.family: root.mono
            font.pixelSize: 14
        }

        Text {
            anchors.left: rowGlyph.right
            anchors.leftMargin: 10
            anchors.right: rowTail.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: row.entry.ssid.trim()
            color: row.entry.connected ? "#7e9cd8" : "#dcd7ba"
            font.family: root.mono
            font.pixelSize: 11
            elide: Text.ElideRight
        }

        Row {
            id: rowTail
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Text {
                visible: row.entry.secured && !row.entry.known
                text: String.fromCodePoint(0xF033E)
                color: "#727169"
                font.family: root.mono
                font.pixelSize: 11
            }

            Text {
                visible: row.entry.connected
                text: String.fromCodePoint(0xF012C)
                color: "#7e9cd8"
                font.family: root.mono
                font.pixelSize: 11
            }
        }

    }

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

            // kiri: logo omarchy (drawer), lalu baterai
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

                NumText {
                    label: root.battIcon()
                        + (root.battChg ? " " + String.fromCodePoint(0xF0E7) : "")
                        + " " + root.battPct + "%"
                    fontSize: 12
                    padRight: 14
                    color: root.battPct <= 15 && !root.battChg ? "#c34043" : root.fg
                }


                Item {
                    width: 20
                    height: 1
                }

            }

            // kanan: keyboard layar, jam
            Row {
                id: rightGroup
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                NumText {
                    label: String.fromCodePoint(0xF1EB)
                    padRight: 16
                    hoverable: true
                    hoverOpacity: 0.7
                    color: root.currentSsid === "" ? root.inact : root.fg
                    actLeft: function () { root.popover = root.popover === "net" ? "" : "net"; }
                }

                NumText {
                    label: "\uf11c"
                    padRight: 18
                    hoverable: true
                    hoverOpacity: 0.7
                    actLeft: function () {
                        action.run("pkill -x wvkbd-mobintl || setsid wvkbd-mobintl -L 200 >/dev/null 2>&1 &");
                    }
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

            // ---------- kartu wifi (modal dari ikon wifi di bar) ----------
            Rectangle {
                id: netCard
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: 8
                anchors.bottomMargin: root.barH + 6
                width: root.popover === "net" ? 300 : 0
                // tinggi mengikuti isi: header + baris AP (maks 3) + footer,
                // plus kolom password kalau AP-nya baru
                height: root.popover === "net"
                    ? Math.min(root.netList.length, 3) * 30 + 53
                        + (root.pskTarget !== "" ? 34 : 0)
                    : 0
                radius: 12
                color: "#16161d"
                border.width: 1
                border.color: "#2a2a37"
                clip: true
                opacity: root.popover === "net" ? 1 : 0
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
                    width: parent.width
                    y: 8
                    spacing: 2

                    Item {
                        width: 300
                        height: 24

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Wi-Fi"
                            color: "#dcd7ba"
                            font.family: root.mono
                            font.pixelSize: 13
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 190
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideRight
                            text: root.currentSsid === "" ? "tidak tersambung" : root.currentSsid.trim()
                            color: root.currentSsid === "" ? "#727169" : "#7e9cd8"
                            font.family: root.mono
                            font.pixelSize: 11
                        }
                    }

                    Rectangle {
                        width: 276
                        height: 1
                        x: 12
                        color: "#2a2a37"
                    }

                    Text {
                        visible: root.netList.length === 0
                        width: 300
                        height: 32
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: "Mencari jaringan..."
                        color: "#727169"
                        font.family: root.mono
                        font.pixelSize: 11
                    }

                    ListView {
                        width: 300
                        height: Math.min(root.netList.length, 3) * 30
                        clip: true
                        model: root.netList
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: NetRow {
                            required property var modelData
                            x: 12
                            entry: modelData
                        }
                    }

                    // input password untuk AP yang profilnya belum tersimpan;
                    // diketik lewat keyboard layar (permukaan popover sudah
                    // Exclusive keyboardFocus selama popover terbuka)
                    Rectangle {
                        width: 276
                        height: root.pskTarget !== "" ? 34 : 0
                        x: 12
                        radius: 7
                        color: "#1f1f28"
                        clip: true
                        visible: height > 0.5

                        TextInput {
                            id: pskInput
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            color: "#dcd7ba"
                            font.family: root.mono
                            font.pixelSize: 11
                            echoMode: TextInput.Password
                            focus: root.pskTarget !== ""
                            text: root.pskText
                            onTextEdited: root.pskText = text
                            onAccepted: root.submitPsk()

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: pskInput.text.length === 0
                                text: "Password " + root.pskTarget.trim()
                                color: "#727169"
                                font.family: root.mono
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                    }

                    // footer: TUI pengelola jaringan. Di laptop ini nmtui
                    // (NetworkManager); di sini mikowifi-tui di atas
                    // wpa_supplicant, karena NM tidak dipakai.
                    Item {
                        width: 300
                        height: 28

                        Rectangle {
                            width: 276
                            height: 1
                            x: 12
                            color: "#2a2a37"
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Kelola jaringan"
                            color: "#727169"
                            font.family: root.mono
                            font.pixelSize: 11
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                root.popover = "";
                                root.popover = "netfull";
                            }
                        }
                    }
                }
            }

            // ---------- pengelola jaringan (footer "Kelola jaringan") ----------
            // Bukan TUI: daftar AP yang bisa digeser dengan jari, tekan baris
            // untuk menyambung. Keyboard layar hanya dipakai untuk password.
            Rectangle {
                id: netFullCard
                anchors.centerIn: parent
                width: root.popover === "netfull" ? Math.min(popWindow.width - 60, 520) : 0
                height: root.popover === "netfull"
                    ? Math.min(popWindow.height - root.barH - 20, 300)
                    : 0
                radius: 14
                color: "#16161d"
                border.width: 1
                border.color: "#2a2a37"
                clip: true
                opacity: root.popover === "netfull" ? 1 : 0
                Behavior on width {
                    SpringAnimation { spring: 3.5; damping: 0.32 }
                }
                Behavior on height {
                    SpringAnimation { spring: 3.5; damping: 0.34 }
                }
                Behavior on opacity {
                    NumberAnimation { duration: 130 }
                }

                MouseArea {
                    anchors.fill: parent
                }

                Column {
                    id: netFullBody
                    width: parent.width
                    y: 8
                    spacing: 4

                    Item {
                        width: parent.width
                        height: 28

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Jaringan"
                            color: "#dcd7ba"
                            font.family: root.mono
                            font.pixelSize: 14
                        }

                        Text {
                            anchors.right: actions.left
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            width: 240
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideRight
                            text: root.currentSsid === "" ? "tidak tersambung" : root.currentSsid.trim()
                            color: root.currentSsid === "" ? "#727169" : "#7e9cd8"
                            font.family: root.mono
                            font.pixelSize: 11
                        }

                        Row {
                            id: actions
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 14

                            Text {
                                text: String.fromCodePoint(0xF0450)
                                color: actRescan.containsMouse ? "#dcd7ba" : "#727169"
                                font.family: root.mono
                                font.pixelSize: 13

                                MouseArea {
                                    id: actRescan
                                    anchors.fill: parent
                                    anchors.margins: -8
                                    hoverEnabled: true
                                    onClicked: if (!wifiScanProc.running) wifiScanProc.running = true
                                }
                            }

                            Text {
                                text: String.fromCodePoint(0xF0156)
                                color: actClose.containsMouse ? "#c34043" : "#727169"
                                font.family: root.mono
                                font.pixelSize: 14

                                MouseArea {
                                    id: actClose
                                    anchors.fill: parent
                                    anchors.margins: -8
                                    hoverEnabled: true
                                    onClicked: root.popover = ""
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width - 24
                        height: 1
                        x: 12
                        color: "#2a2a37"
                    }

                    Text {
                        visible: root.netList.length === 0
                        width: parent.width
                        height: 40
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: "Mencari jaringan..."
                        color: "#727169"
                        font.family: root.mono
                        font.pixelSize: 12
                    }

                    // daftar bisa digeser; tiap baris tinggi 34
                    ListView {
                        id: netFullList
                        width: parent.width - 24
                        x: 12
                        height: Math.max(34, netFullCard.height - 8 - 28 - 4 - 1 - 4 - (root.pskTarget !== "" ? 40 : 0))
                        clip: true
                        model: root.netList
                        boundsBehavior: Flickable.StopAtBounds
                        flickDeceleration: 2400

                        delegate: NetRow {
                            required property var modelData
                            width: netFullList.width
                            height: 34
                            radius: 8
                            entry: modelData
                        }
                    }

                    // keyboard layar hanya untuk kolom ini
                    Rectangle {
                        width: parent.width - 24
                        height: root.pskTarget !== "" ? 36 : 0
                        x: 12
                        radius: 8
                        color: "#1f1f28"
                        clip: true
                        visible: height > 0.5

                        TextInput {
                            id: pskInputFull
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            verticalAlignment: TextInput.AlignVCenter
                            color: "#dcd7ba"
                            font.family: root.mono
                            font.pixelSize: 12
                            echoMode: TextInput.Password
                            focus: root.pskTarget !== ""
                            text: root.pskText
                            onTextEdited: root.pskText = text
                            onAccepted: root.submitPsk()

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: pskInputFull.text.length === 0
                                text: "Password " + root.pskTarget.trim()
                                color: "#727169"
                                font.family: root.mono
                                font.pixelSize: 12
                                elide: Text.ElideRight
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

    IpcHandler {
        target: "netfull"
        function toggle(): void {
            root.popover = root.popover === "netfull" ? "" : "netfull";
            if (root.popover === "netfull" && !wifiScanProc.running) wifiScanProc.running = true;
        }
    }

    IpcHandler {
        target: "wifi"
        function open(): void { root.popover = "net" }
        function close(): void { root.popover = "" }
        function toggle(): void { root.popover = root.popover === "net" ? "" : "net" }
    }
}
