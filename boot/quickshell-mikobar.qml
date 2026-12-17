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
    readonly property int barH: 31

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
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
    // Sumber yang sama dengan baris kartu wifi: flag `connected` dari
    // mikowifi list (di-refresh tiap 4 s selama kartu terbuka, 30 s di
    // belakang). Dulu cuma curOut (poll 10 s) - header telat satu poll
    // dibanding baris yang sudah menandai AP baru tersambung.
    readonly property string currentSsid: {
        for (let i = 0; i < root.netList.length; i++)
            if (root.netList[i].connected)
                return String(root.netList[i].ssid).trim();
        return curOut.text.trim();
    }
    // AP yang sedang diproses (spinner di barisnya + status di header).
    property string pendingSsid: ""
    property string wifiMsg: ""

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
            onStreamFinished: {
                const t = wifiActOut.text.trim();
                if (t.indexOf("error") === 0) {
                    root.wifiMsg = t;
                    root.pendingSsid = "";
                    pendingTimer.stop();
                    msgTimer.restart();
                }
                root.scheduleRescan(700);
            }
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

    // Scan tetap jalan saat kartu tertutup (30 s): ikon sinyal di bar dan
    // nama jaringan yang tersambung ikut daftar ini, jadi tidak boleh basi.
    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: if (root.popover !== "net" && !wifiScanProc.running)
            wifiScanProc.running = true
    }

    // Batas waktu sambung; kalau lewat, spinner dilepas dan header
    // menjelaskan gagal daripada menggantung di "menyambung...".
    Timer {
        id: pendingTimer
        interval: 15000
        onTriggered: {
            if (root.pendingSsid !== "") {
                root.pendingSsid = "";
                root.wifiMsg = "gagal menyambung";
                msgTimer.restart();
            }
        }
    }

    Timer {
        id: msgTimer
        interval: 5000
        onTriggered: root.wifiMsg = ""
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
        if (root.pendingSsid !== "") {
            for (let i = 0; i < out.length; i++) {
                if (out[i].connected && out[i].ssid === root.pendingSsid) {
                    root.pendingSsid = "";
                    root.wifiMsg = "";
                    pendingTimer.stop();
                    msgTimer.stop();
                    break;
                }
            }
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

    function beginPending(ssid) {
        root.wifiMsg = "";
        msgTimer.stop();
        root.pendingSsid = ssid;
        pendingTimer.restart();
    }

    function pickNet(e) {
        if (e.connected)
            runWifi(["disconnect"], 1500);
        else if (e.known) {
            beginPending(e.ssid);
            runWifi(["connect", e.ssid], 2500);
        } else if (e.secured) {
            root.pskTarget = e.ssid;
            root.pskText = "";
            // keyboard layar cuma untuk kolom password
            action.run("pgrep -x wvkbd-mobintl >/dev/null || setsid /usr/local/bin/miko-kbd >/dev/null 2>&1 &");
        } else {
            beginPending(e.ssid);
            runWifi(["connect-psk", e.ssid, ""], 2500);
        }
    }

    function submitPsk() {
        if (!root.pskTarget)
            return;
        beginPending(root.pskTarget);
        runWifi(["connect-psk", root.pskTarget, root.pskText], 3000);
        root.pskTarget = "";
        root.pskText = "";
        action.run("pkill -x wvkbd-mobintl");
    }

    // kekuatan sinyal. Bar laptop memakai /proc/net/wireless, tapi kernel ini
    // tidak menyediakan berkas itu (tidak ada CONFIG_CFG80211_WEXT), jadi
    // angkanya diambil dari `iw link` dan dipetakan dengan rumus yang sama
    // seperti daftar AP di mikowifi: (dBm + 90) / 50.
    Process {
        id: wqProc
        command: ["/usr/bin/iw", "dev", "wlan0", "link"]
        stdout: StdioCollector {
            id: wqOut
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!wqProc.running) wqProc.running = true
    }

    readonly property int wifiDbm: {
        // tanpa \s: backslash di QML harus dobel, dan dobel berarti regex-nya
        // mencari backslash harfiah lalu tidak pernah cocok (dbm selalu 0)
        const m = /signal: *(-?[0-9]+)/.exec(wqOut.text);
        return m ? parseInt(m[1]) : 0;
    }

    readonly property int wifiStrength: root.wifiDbm === 0
        ? 0
        : Math.max(0, Math.min(100, Math.round((root.wifiDbm + 90) / 50 * 100)))

    // ikon baterai Nerd Font sesuai tingkat
    function netIcon() {
        if (root.currentSsid === "")
            return String.fromCodePoint(0xF05AA);
        const v = root.wifiStrength;
        return String.fromCodePoint(v >= 80 ? 0xF0928 : v >= 60 ? 0xF0925 : v >= 40 ? 0xF0922 : v >= 20 ? 0xF091F : 0xF092F);
    }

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
    // Tombol Super di kartu Pintasan: selama menyala, tombol workspace
    // memindahkan jendela yang sedang fokus ke workspace itu, bukan berpindah
    // ke sana sendiri. Padanan $mod + angka di keyboard.
    property bool superMode: false
    property var appList: []
    property int appSel: 0

    // Kartunya seperempat lebar dan setengah tinggi layar, sama seperti di
    // laptop; jadi grid-nya 3 kolom x 2 baris dan pager muncul kalau lebih.
    // Potret: layar logis 360x806 setelah transform 0 di DSI-1. Kartu yang
    // dulu dihitung dari lebar layar landscape (25% dan 50%) jadi terlalu
    // sempit, jadi pembaginya ikut ukuran layar.
    readonly property bool potret: Quickshell.screens.length > 0
        && Quickshell.screens[0].width < Quickshell.screens[0].height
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

        // AP yang tersambung memakai angka yang sama dengan ikon di bar
        // (iw link, segar tiap 3 s); nilai hasil scan bisa beda BSSID / beda
        // waktu, dulu bar setengah tapi baris kartu penuh.
        readonly property int strengthPct: row.entry.connected
            ? root.wifiStrength : row.entry.strength
        readonly property bool pending: root.pendingSsid === row.entry.ssid
            && !row.entry.connected

        Text {
            id: rowGlyph
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: String.fromCodePoint(
                row.strengthPct >= 80 ? 0xF0928 : row.strengthPct >= 60 ? 0xF0925 :
                row.strengthPct >= 40 ? 0xF0922 : row.strengthPct >= 20 ? 0xF091F : 0xF092F)
            color: row.entry.connected || row.pending ? "#7e9cd8" : "#dcd7ba"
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
                visible: row.entry.secured && !row.entry.known && !row.pending
                text: String.fromCodePoint(0xF033E)
                color: "#727169"
                font.family: root.mono
                font.pixelSize: 11
            }

            // keadaan antara: menunggu asosiasi + DHCP, sebelum centang muncul
            Text {
                id: rowSpin
                visible: row.pending
                text: String.fromCodePoint(0xF110)
                color: "#7e9cd8"
                font.family: root.mono
                font.pixelSize: 12
                NumberAnimation on rotation {
                    running: rowSpin.visible
                    from: 0; to: 360; duration: 900
                    loops: Animation.Infinite
                }
            }

            Text {
                visible: row.entry.connected && !row.pending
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
            // wallpaper jadi latar bar, tapi digelapkan sedikit: teks bar
            // berwarna terang dan akan hilang di atas wallpaper terang
            color: Qt.rgba(0.12, 0.12, 0.16, 0.55)
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: root.barH
            // Overlay, bukan Top: jendela fullscreen digambar di atas layer Top,
            // jadi bar ikut hilang dan tidak ada jalan keluar selain keyboard.
            WlrLayershell.layer: WlrLayer.Overlay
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
                    label: root.netIcon()
                    padRight: 16
                    hoverable: true
                    hoverOpacity: 0.7
                    color: root.currentSsid === "" ? root.inact : root.fg
                    actLeft: function () { root.popover = root.popover === "net" ? "" : "net"; }
                }

                NumText {
                    // pintasan yang biasanya butuh keyboard layar
                    label: "\uf0e7"
                    padRight: 16
                    hoverable: true
                    hoverOpacity: 0.7
                    actLeft: function () { root.popover = root.popover === "shrt" ? "" : "shrt"; }
                }

                NumText {
                    label: "\uf11c"
                    padRight: 18
                    hoverable: true
                    hoverOpacity: 0.7
                    actLeft: function () {
                        action.run("pkill -x wvkbd-mobintl || setsid /usr/local/bin/miko-kbd >/dev/null 2>&1 &");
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
                width: root.popover === "apps" ? Math.round(popWindow.width * (root.potret ? 0.62 : 0.25)) : 0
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
                width: root.popover === "net" ? Math.round(popWindow.width * (root.potret ? 0.92 : 0.5)) : 0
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
                        width: parent.width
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
                            text: root.pendingSsid !== ""
                                ? "menyambung ke " + root.pendingSsid.trim() + "..."
                                : root.wifiMsg !== "" ? root.wifiMsg
                                : root.currentSsid === "" ? "tidak tersambung" : root.currentSsid.trim()
                            color: root.pendingSsid !== "" ? "#7e9cd8"
                                : root.wifiMsg !== "" ? "#e46876"
                                : root.currentSsid === "" ? "#727169" : "#7e9cd8"
                            font.family: root.mono
                            font.pixelSize: 11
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
                        height: 32
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: "Mencari jaringan..."
                        color: "#727169"
                        font.family: root.mono
                        font.pixelSize: 11
                    }

                    ListView {
                        width: parent.width - 24
                        height: Math.min(root.netList.length, 3) * 30
                        clip: true
                        model: root.netList
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: NetRow {
                            required property var modelData
                            x: 12
                            width: parent.width - 24
                            entry: modelData
                        }
                    }

                    // input password untuk AP yang profilnya belum tersimpan;
                    // diketik lewat keyboard layar (permukaan popover sudah
                    // Exclusive keyboardFocus selama popover terbuka)
                    Rectangle {
                        width: parent.width - 24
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


                }
            }

            // ---------- modal pintasan ----------
            // Keyboard layar dipakai sesekali saja, jadi aksi yang biasanya
            // butuh $mod+/$mod+A/$mod+angka dipindah ke sini.
            Rectangle {
                id: shrtCard
                anchors.centerIn: parent
                width: root.popover === "shrt" ? (root.potret ? 336 : 330) : 0
                height: root.popover === "shrt" ? 228 : 0
                radius: 14
                color: "#16161d"
                border.width: 1
                border.color: "#2a2a37"
                clip: true
                opacity: root.popover === "shrt" ? 1 : 0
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
                    width: parent.width
                    y: 10
                    spacing: 6

                    Item {
                        width: parent.width
                        height: 20

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Pintasan"
                            color: "#dcd7ba"
                            font.family: root.mono
                            font.pixelSize: 13
                        }
                    }

                    // workspace
                    Row {
                        x: 12
                        spacing: 6

                        Repeater {
                            model: 5

                            delegate: Rectangle {
                                id: wsBtn
                                required property int index
                                width: 57
                                height: 34
                                radius: 8
                                color: wsArea.containsMouse ? "#26263a" : "#1f1f28"

                                Text {
                                    anchors.centerIn: parent
                                    text: wsBtn.index + 1
                                    color: "#dcd7ba"
                                    font.family: root.mono
                                    font.pixelSize: 14
                                }

                                MouseArea {
                                    id: wsArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        if (root.superMode) {
                                            Quickshell.execDetached(["swaymsg", "move container",
                                                "to", "workspace", "number", String(wsBtn.index + 1)]);
                                            root.superMode = false;
                                        } else {
                                            Quickshell.execDetached(["swaymsg", "workspace", "number",
                                                String(wsBtn.index + 1)]);
                                        }
                                        root.popover = "";
                                    }
                                }
                            }
                        }
                    }

                    // tombol Super: state, bukan aksi sekali jalan
                    Rectangle {
                        x: 12
                        width: 306
                        height: 32
                        radius: 8
                        color: root.superMode ? "#dcd7ba" : (superArea.containsMouse ? "#26263a" : "#1f1f28")

                        Text {
                            anchors.centerIn: parent
                            text: root.superMode ? "Super aktif - tekan nomor workspace" : "Super"
                            color: root.superMode ? "#16161d" : "#dcd7ba"
                            font.family: root.mono
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: superArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.superMode = !root.superMode
                        }
                    }

                    // rotasi layar: landscape (806x360) <-> potret (360x806)
                    Rectangle {
                        x: 12
                        width: 306
                        height: 32
                        radius: 8
                        color: rotArea.containsMouse ? "#26263a" : "#1f1f28"

                        Text {
                            anchors.centerIn: parent
                            text: String.fromCodePoint(0xF0453) + "  Rotasi layar"
                            color: "#7e9cd8"
                            font.family: root.mono
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: rotArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                root.popover = "";
                                Quickshell.execDetached(["/usr/local/bin/miko-rotate"]);
                            }
                        }
                    }

                    // aksi jendela yang dipakai sehari-hari
                    Row {
                        x: 12
                        spacing: 6

                        Repeater {
                            model: [
                                { g: 0xF0D8, t: "Melayang", c: "exec /usr/local/bin/miko-float" },
                                { g: 0xF0650, t: "Penuh", c: "fullscreen toggle" },
                                { g: 0xF0156, t: "Tutup", c: "kill" }
                            ]

                            delegate: Rectangle {
                                id: actBtn
                                required property var modelData
                                width: 100
                                height: 40
                                radius: 8
                                color: actArea.containsMouse ? "#26263a" : "#1f1f28"

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 1

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: String.fromCodePoint(actBtn.modelData.g)
                                        color: actBtn.modelData.t === "Tutup" ? "#c34043" : "#7e9cd8"
                                        font.family: root.mono
                                        font.pixelSize: 13
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: actBtn.modelData.t
                                        color: actBtn.modelData.t === "Tutup" ? "#c34043" : "#dcd7ba"
                                        font.family: root.mono
                                        font.pixelSize: 10
                                    }
                                }

                                MouseArea {
                                    id: actArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        Quickshell.execDetached(["swaymsg", actBtn.modelData.c]);
                                        root.popover = "";
                                    }
                                }
                            }
                        }
                    }

                }
            }

            // ---------- menu power (tombol power ditahan 2,5 detik) ----------
            Rectangle {
                id: powerCard
                anchors.centerIn: parent
                width: root.popover === "power" ? 240 : 0
                height: root.popover === "power" ? 138 : 0
                radius: 14
                color: "#16161d"
                border.width: 1
                border.color: "#2a2a37"
                clip: true
                opacity: root.popover === "power" ? 1 : 0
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
                    width: parent.width
                    y: 8
                    spacing: 2

                    Item {
                        width: parent.width
                        height: 26

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Daya"
                            color: "#dcd7ba"
                            font.family: root.mono
                            font.pixelSize: 13
                        }
                    }

                    Rectangle {
                        width: parent.width - 24
                        height: 1
                        x: 12
                        color: "#2a2a37"
                    }

                    Repeater {
                        model: [
                            { label: "Nyalakan ulang", glyph: 0xF0709, cmd: "reboot" },
                            { label: "Matikan", glyph: 0xF0425, cmd: "poweroff" },
                            { label: "Batal", glyph: 0xF0156, cmd: "" }
                        ]

                        delegate: Rectangle {
                            id: powerRow
                            required property var modelData
                            width: 240
                            height: 32
                            radius: 8
                            color: powerArea.containsMouse ? "#26263a" : "transparent"

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 14
                                anchors.verticalCenter: parent.verticalCenter
                                text: String.fromCodePoint(powerRow.modelData.glyph)
                                color: powerRow.modelData.cmd === "" ? "#727169" : (powerRow.modelData.cmd === "poweroff" ? "#c34043" : "#7e9cd8")
                                font.family: root.mono
                                font.pixelSize: 13
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 40
                                anchors.verticalCenter: parent.verticalCenter
                                text: powerRow.modelData.label
                                color: powerRow.modelData.cmd === "poweroff" ? "#c34043" : "#dcd7ba"
                                font.family: root.mono
                                font.pixelSize: 12
                            }

                            MouseArea {
                                id: powerArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    root.popover = "";
                                    if (powerRow.modelData.cmd !== "")
                                        Quickshell.execDetached(["sh", "-c", powerRow.modelData.cmd]);
                                }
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
        target: "power"
        function open(): void { root.popover = "power" }
        function close(): void { root.popover = "" }
        function toggle(): void { root.popover = root.popover === "power" ? "" : "power" }
    }

    IpcHandler {
        target: "shrt"
        function open(): void { root.popover = "shrt"; }
        function setSuper(on: bool): void { root.superMode = on; }
        function getSuper(): bool { return root.superMode; }
        function close(): void { root.popover = "" }
        function toggle(): void { root.popover = root.popover === "shrt" ? "" : "shrt" }
    }

    IpcHandler {
        target: "wifi"
        function open(): void { root.popover = "net" }
        function close(): void { root.popover = "" }
        function toggle(): void { root.popover = root.popover === "net" ? "" : "net" }
    }
}
