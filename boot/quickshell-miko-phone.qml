// miko-phone: shell "mode ponsel" untuk itel RS4.
//
// Dipilih lewat `miko-mode phone` (menulis transform 0 ke sway, lalu menjalankan
// `quickshell -c miko-phone`). Isinya: bar atas (jam, baterai, wifi), laci
// aplikasi di layar utama, dan panel quick settings (tiles + notifikasi
// NotificationServer quickshell).
//
// Tema sama dengan mikobar (kanagawa, CaskaydiaCove) supaya dua mode tidak
// terlihat seperti dua sistem berbeda.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications

ShellRoot {
    id: root

    readonly property color fg: "#dcd7ba"
    readonly property color bg: "#1f1f28"
    readonly property color card: "#16161d"
    readonly property color accent: "#7e9cd8"
    readonly property color inact: "#2a2a37"
    readonly property string mono: "CaskaydiaCove Nerd Font"
    readonly property int barH: 28

    // ---------- jam ----------
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // ---------- baterai (skrip /usr/local/bin/batt, sama dengan mikobar) ----------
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
    property string ssid: ""
    Process {
        id: wifiProc
        command: ["/usr/local/bin/mikowifi", "current"]
        stdout: StdioCollector {
            onStreamFinished: root.ssid = text.trim()
        }
    }
    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!wifiProc.running) wifiProc.running = true
    }

    // ---------- quick settings ----------
    property bool qsOpen: false
    // Laci aplikasi = layar utama. Ditampilkan di layer Overlay dan memakai
    // mask supaya bisa muncul di atas jendela aplikasi yang sedang terbuka.
    property bool drawerOpen: false
    // Workspace yang sedang fokus di sway. Layar utama ponsel = workspace "hp"
    // (selalu kosong), aplikasi = workspace "app" (lihat miko-mode).
    property string focusedWs: ""

    Process {
        id: wsProc
        command: ["/usr/bin/swaymsg", "-t", "get_workspaces"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text);
                    for (let i = 0; i < arr.length; i++)
                        if (arr[i].focused) { root.focusedWs = arr[i].name; break; }
                } catch (e) {}
            }
        }
    }
    Timer {
        interval: 700
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!wsProc.running) wsProc.running = true
    }

    function sway(args) {
        Quickshell.execDetached(["/usr/bin/swaymsg"].concat(args));
    }
    property bool wlanOff: false
    property int bright: 0

    Process {
        id: brightRead
        command: ["sh", "-c", "cat /sys/class/backlight/ft8057s-backlight/brightness"]
        stdout: StdioCollector {
            onStreamFinished: root.bright = parseInt(text.trim()) || 0
        }
    }
    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!brightRead.running) brightRead.running = true
    }

    function brightness(v) {
        const x = Math.max(10, Math.min(4095, Math.round(v)));
        root.bright = x;
        Quickshell.execDetached(["sh", "-c",
            "echo " + x + " > /sys/class/backlight/ft8057s-backlight/brightness"]);
    }

    function setWifi(on) {
        root.wlanOff = !on;
        if (on)
            Quickshell.execDetached(["sh", "-c",
                "ip link set wlan0 up; sleep 1; dhcpcd -n wlan0"]);
        else
            Quickshell.execDetached(["sh", "-c", "ip link set wlan0 down"]);
    }

    // ---------- aplikasi ----------
    property var apps: []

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
        out.sort(function (a, b) { return a.name.localeCompare(b.name); });
        root.apps = out;
    }

    Timer {
        interval: 500
        running: root.apps.length === 0
        repeat: true
        onTriggered: root.rebuildApps()
    }
    Connections {
        target: DesktopEntries
        function onApplicationsChanged() { root.rebuildApps(); }
    }

    // ---------- notifikasi ----------
    property string lastNotif: ""
    // Daftar notifikasi disimpan sendiri: di quickshell versi ini
    // NotificationServer.trackedNotifications tetap kosong walau sinyal
    // notification datang (sudah dicek lewat IPC), jadi objeknya dikumpulkan di
    // sini dan di-dismiss() saat diketuk.
    property var notifs: []   // objek Notification asli (untuk dismiss)
    property var notifView: [] // salinan polos buat Repeater

    NotificationServer {
        id: notifServer
        keepOnReload: false
        onNotification: function(n) {
            root.lastNotif = (n.summary || "") + " | " + (n.body || "");
            const arr = [n];
            for (let i = 0; i < root.notifs.length && arr.length < 20; i++)
                arr.push(root.notifs[i]);
            root.notifs = arr;
            const view = [{
                app: n.appName || "",
                summary: n.summary || "",
                body: n.body || "",
                ref: n
            }];
            for (let i = 0; i < root.notifView.length && view.length < 20; i++)
                view.push(root.notifView[i]);
            root.notifView = view;
        }
    }

    // ---------- bar atas ----------
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: topBar
            required property var modelData
            screen: modelData

            anchors.top: true
            anchors.left: true
            anchors.right: true
            implicitHeight: root.barH
            color: Qt.rgba(0.12, 0.12, 0.16, 0.45)
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: root.barH
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "miko-phone-bar"

            MouseArea {
                anchors.fill: parent
                onClicked: root.qsOpen = !root.qsOpen
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(clock.date, "HH:mm")
                color: root.fg
                font.family: root.mono
                font.pixelSize: 13
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.ssid === "" ? String.fromCodePoint(0xF092F) : String.fromCodePoint(0xF0928)
                    color: root.fg
                    font.family: root.mono
                    font.pixelSize: 12
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: String.fromCodePoint(root.battChg ? 0xF0E7 : 0xF0BA)
                        + " " + root.battPct + "%"
                    color: root.battPct <= 15 && !root.battChg ? "#c34043" : root.fg
                    font.family: root.mono
                    font.pixelSize: 12
                }
            }
        }
    }

    // ---------- layar utama (home) ----------
    // Bersih ala Android: cuma wallpaper + pegangan laci di bawah. Ketuk di
    // mana saja atau pegangan itu untuk membuka laci aplikasi.
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: home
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
            visible: root.focusedWs === "hp" && !root.drawerOpen
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "miko-phone-home"

            MouseArea {
                anchors.fill: parent
                onClicked: root.drawerOpen = true
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 62
                width: 148
                height: 30
                radius: 15
                color: Qt.rgba(0.12, 0.12, 0.16, 0.55)

                Text {
                    anchors.centerIn: parent
                    text: "\u25b2  Laci aplikasi"
                    color: root.fg
                    font.family: root.mono
                    font.pixelSize: 10
                }
            }
        }
    }

    // ---------- laci aplikasi ala Android ----------
    // Semua aplikasi (DesktopEntries) dalam grid 4 kolom, bisa di-scroll.
    // Tombol back / home di navigation bar menutup laci ini.
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: drawer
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
            visible: root.drawerOpen
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "miko-phone-drawer"

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0.07, 0.07, 0.10, 0.88)
            }

            Flickable {
                anchors.fill: parent
                anchors.topMargin: root.barH + 6
                anchors.bottomMargin: 48
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                contentWidth: width
                contentHeight: grid.implicitHeight + 8
                boundsBehavior: Flickable.StopAtBounds

                Grid {
                    id: grid
                    width: parent.width
                    columns: 4
                    spacing: 6

                    Repeater {
                        model: root.apps

                        delegate: Item {
                            id: cell
                            required property var modelData
                            width: (grid.width - grid.spacing * 3) / 4
                            height: 88

                            Image {
                                id: appIcon
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.top
                                anchors.topMargin: 6
                                width: 44
                                height: 44
                                fillMode: Image.PreserveAspectFit
                                sourceSize.width: 88
                                source: Quickshell.iconPath(cell.modelData.icon, "application-x-executable")
                            }

                            Text {
                                anchors.top: appIcon.bottom
                                anchors.topMargin: 4
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width - 4
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: cell.modelData.name
                                color: root.fg
                                font.family: root.mono
                                font.pixelSize: 9
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    root.drawerOpen = false;
                                    cell.modelData.entry.execute();
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------- quick settings (panel dari atas) ----------
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: qsWin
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
            WlrLayershell.namespace: "miko-phone-qs"
            mask: Region { item: qsInput }

            Item {
                id: qsInput
                width: root.qsOpen ? parent.width : 0
                height: root.qsOpen ? parent.height : 0
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, root.qsOpen ? 0.35 : 0)
                Behavior on color { NumberAnimation { duration: 120 } }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.qsOpen = false
                }
            }

            Rectangle {
                id: sheet
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: root.qsOpen ? Math.min(parent.height - 60, 470) : 0
                color: root.card
                radius: 16
                clip: true

                Behavior on height {
                    SpringAnimation { spring: 3.5; damping: 0.35 }
                }

                Flickable {
                    anchors.fill: parent
                    anchors.margins: 12
                    contentWidth: parent.width
                    contentHeight: col.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: col
                        width: parent.width
                        spacing: 10

                        // tiles
                        Row {
                            spacing: 8

                            Rectangle {
                                width: (col.width - 24) / 4
                                height: 66
                                radius: 12
                                color: root.wlanOff ? "#1f1f28" : "#2a2a3a"
                                border.width: 1
                                border.color: root.wlanOff ? "#2a2a37" : root.accent
                                Text {
                                    anchors.centerIn: parent
                                    text: String.fromCodePoint(0xF1EB)
                                    color: root.wlanOff ? "#727169" : root.accent
                                    font.family: root.mono
                                    font.pixelSize: 20
                                }
                                Text {
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 6
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: root.wlanOff ? "Mati" : (root.ssid === "" ? "WiFi" : root.ssid)
                                    elide: Text.ElideRight
                                    width: parent.width - 8
                                    horizontalAlignment: Text.AlignHCenter
                                    color: root.fg
                                    font.family: root.mono
                                    font.pixelSize: 9
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.setWifi(root.wlanOff)
                                }
                            }

                            Rectangle {
                                width: (col.width - 24) / 4
                                height: 66
                                radius: 12
                                color: "#1f1f28"
                                border.width: 1
                                border.color: "#2a2a37"
                                Text {
                                    anchors.centerIn: parent
                                    text: String.fromCodePoint(0xF108)
                                    color: root.accent
                                    font.family: root.mono
                                    font.pixelSize: 20
                                }
                                Text {
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 6
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Desktop"
                                    color: root.fg
                                    font.family: root.mono
                                    font.pixelSize: 9
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        root.qsOpen = false;
                                        Quickshell.execDetached(["/usr/local/bin/miko-mode", "desktop"]);
                                    }
                                }
                            }

                            Rectangle {
                                width: (col.width - 24) / 4
                                height: 66
                                radius: 12
                                color: "#1f1f28"
                                border.width: 1
                                border.color: "#2a2a37"
                                Text {
                                    anchors.centerIn: parent
                                    text: String.fromCodePoint(0xF0129)
                                    color: root.accent
                                    font.family: root.mono
                                    font.pixelSize: 20
                                }
                                Text {
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 6
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Terang -"
                                    color: root.fg
                                    font.family: root.mono
                                    font.pixelSize: 9
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.brightness(root.bright - 500)
                                }
                            }

                            Rectangle {
                                width: (col.width - 24) / 4
                                height: 66
                                radius: 12
                                color: "#1f1f28"
                                border.width: 1
                                border.color: "#2a2a37"
                                Text {
                                    anchors.centerIn: parent
                                    text: String.fromCodePoint(0xF0281)
                                    color: root.accent
                                    font.family: root.mono
                                    font.pixelSize: 20
                                }
                                Text {
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 6
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Terang +"
                                    color: root.fg
                                    font.family: root.mono
                                    font.pixelSize: 9
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.brightness(root.bright + 500)
                                }
                            }
                        }

                        // kelola wifi / layar: pengaturan lengkap tetap di mode desktop
                        Text {
                            text: "Notifikasi"
                            color: "#727169"
                            font.family: root.mono
                            font.pixelSize: 10
                        }

                        Repeater {
                            model: root.notifView
                            delegate: Rectangle {
                                id: n
                                required property var modelData
                                width: col.width
                                height: 54
                                radius: 10
                                color: "#1f1f28"
                                border.width: 1
                                border.color: "#2a2a37"

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 10
                                    anchors.top: parent.top
                                    anchors.topMargin: 8
                                    width: parent.width - 20
                                    text: (n.modelData.app ? n.modelData.app + " · " : "")
                                        + n.modelData.summary
                                    elide: Text.ElideRight
                                    color: root.fg
                                    font.family: root.mono
                                    font.pixelSize: 11
                                }
                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 10
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 8
                                    width: parent.width - 20
                                    text: n.modelData.body
                                    elide: Text.ElideRight
                                    color: "#a9a59a"
                                    font.family: root.mono
                                    font.pixelSize: 10
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        n.modelData.ref.dismiss();
                                        const rest = [];
                                        for (let i = 0; i < root.notifView.length; i++)
                                            if (root.notifView[i] !== n.modelData)
                                                rest.push(root.notifView[i]);
                                        root.notifView = rest;
                                    }
                                }
                            }
                        }

                        Text {
                            visible: root.notifView.length === 0
                            width: col.width
                            horizontalAlignment: Text.AlignHCenter
                            text: "Tidak ada notifikasi"
                            color: "#727169"
                            font.family: root.mono
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
    }

    // ---------- navigation bar (3 tombol) ----------
    //   back    : tutup laci/QS kalau terbuka; kalau tidak, tutup jendela
    //             terfokus (swaymsg kill). Di layar utama tidak melakukan apa-apa
    //   home    : kembali ke layar utama = workspace "hp"
    //             (aplikasi tetap hidup di workspace "app")
    //   recents : tukar antara workspace sekarang dan sebelumnya
    //             (back_and_forth -> layar utama <-> aplikasi)
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            id: navBar
            required property var modelData
            screen: modelData

            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            implicitHeight: 44
            color: Qt.rgba(0.12, 0.12, 0.16, 0.55)
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 44
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "miko-phone-nav"

            Row {
                anchors.centerIn: parent
                spacing: 18

                Rectangle {
                    width: 92
                    height: 44
                    radius: 10
                    color: backArea.pressed ? Qt.rgba(1, 1, 1, 0.12) : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "\u25c0"
                        color: root.fg
                        font.family: root.mono
                        font.pixelSize: 17
                    }

                    MouseArea {
                        id: backArea
                        anchors.fill: parent
                        onClicked: {
                            if (root.drawerOpen) {
                                root.drawerOpen = false;
                            } else if (root.qsOpen) {
                                root.qsOpen = false;
                            } else if (root.focusedWs !== "hp") {
                                root.sway(["kill"]);
                            }
                        }
                    }
                }

                Rectangle {
                    width: 92
                    height: 44
                    radius: 10
                    color: homeArea.pressed ? Qt.rgba(1, 1, 1, 0.12) : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "\u25cb"
                        color: root.fg
                        font.family: root.mono
                        font.pixelSize: 21
                    }

                    MouseArea {
                        id: homeArea
                        anchors.fill: parent
                        onClicked: {
                            root.qsOpen = false;
                            root.drawerOpen = false;
                            root.sway(["workspace", "hp"]);
                        }
                    }
                }

                Rectangle {
                    width: 92
                    height: 44
                    radius: 10
                    color: recArea.pressed ? Qt.rgba(1, 1, 1, 0.12) : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "\u25a1"
                        color: root.fg
                        font.family: root.mono
                        font.pixelSize: 19
                    }

                    MouseArea {
                        id: recArea
                        anchors.fill: parent
                        onClicked: {
                            root.drawerOpen = false;
                            root.sway(["workspace", "back_and_forth"]);
                        }
                    }
                }
            }
        }
    }

    // uji dari luar: quickshell -c miko-phone ipc call phone qs
    IpcHandler {
        target: "phone"
        function qs(): void { root.qsOpen = !root.qsOpen }
        function close(): void { root.qsOpen = false }
        function notifCount(): int { return root.notifs.length }
        function lastNotif(): string { return root.lastNotif }
        function drawer(): void { root.drawerOpen = !root.drawerOpen }
        function home(): void { root.drawerOpen = false; root.qsOpen = false; root.sway(["workspace", "hp"]) }
        function ws(): string { return root.focusedWs }
    }
}
