// mikobar versi HP: bar quickshell bergaya sama dengan yang di laptop
// (kanagawa, menempel di bawah, satu PanelWindow per layar), tapi isinya
// disesuaikan dengan apa yang benar-benar ada di S666LN:
//
//   - workspace diambil dari sway (laptop pakai hyprland/swaymix), karena
//     tidak ada keyboard, titik workspace-nya bisa disentuh
//   - jam dari SystemClock
//   - wifi dari operstate wlan0 (tidak ada NetworkManager di mesin ini)
//   - baterai TIDAK ada: sgm41542 belum mendaftarkan power_supply, jadi
//     /sys/class/power_supply hanya berisi tcpm-source-psy
//
// Yang tidak diporting dari laptop: pipewire volume, bluetooth, tray, CPU/RAM
// stats, popover -- semuanya butuh service yang belum ada di HP.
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
    readonly property string mono: "DejaVu Sans Mono"
    readonly property int barH: 30

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // ---------- workspace ----------
    property var workspaces: []
    property int focused: 0

    Process {
        id: wsProc
        command: ["swaymsg", "-t", "get_workspaces"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const list = JSON.parse(text);
                    root.workspaces = list.map(w => w.num);
                    const f = list.find(w => w.focused);
                    root.focused = f ? f.num : 0;
                } catch (e) {
                    root.workspaces = [];
                }
            }
        }
    }

    Process {
        id: wsSwitch
        function go(n) {
            command = ["swaymsg", "workspace", "number", String(n)];
            running = true;
        }
    }

    // ---------- wifi ----------
    property string net: "?"

    Process {
        id: netProc
        command: ["sh", "-c", "cat /sys/class/net/wlan0/operstate 2>/dev/null || echo down"]
        stdout: StdioCollector {
            onStreamFinished: root.net = text.trim()
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!wsProc.running) wsProc.running = true;
            if (!netProc.running) netProc.running = true;
        }
    }

    // ---------- tombol bar ----------
    // Terminal dan keyboard layar dibuka dari sini: tidak ada keyboard fisik,
    // dan keyboard yang selalu tampil memakan sepertiga layar.
    Process {
        id: action
        function run(cmd) {
            command = ["sh", "-c", cmd];
            running = true;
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

            // workspace: titik yang bisa disentuh
            Row {
                id: leftGroup
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12

                Repeater {
                    model: root.workspaces
                    delegate: Rectangle {
                        required property var modelData
                        width: 12
                        height: 12
                        radius: 6
                        anchors.verticalCenter: parent.verticalCenter
                        color: modelData === root.focused ? root.accent : root.inact

                        MouseArea {
                            anchors.fill: parent
                            onClicked: wsSwitch.go(modelData)
                        }
                    }
                }
            }

            // tengah-kiri: buka terminal, dan keyboard layar on/off
            Row {
                anchors.left: leftGroup.right
                anchors.leftMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                spacing: 16

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: ">_"
                    color: root.inact
                    font.family: root.mono
                    font.pixelSize: 14
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        onClicked: action.run("setsid alacritty >/dev/null 2>&1 &")
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "kb"
                    color: root.inact
                    font.family: root.mono
                    font.pixelSize: 14
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        onClicked: action.run("pkill -x wvkbd-mobintl || setsid wvkbd-mobintl -L 200 >/dev/null 2>&1 &")
                    }
                }
            }

            // kanan: wifi + jam
            Row {
                id: rightGroup
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "wlan " + root.net
                    color: root.net === "up" ? root.fg : root.inact
                    font.family: root.mono
                    font.pixelSize: 13
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: root.fg
                    font.family: root.mono
                    font.pixelSize: 14
                }
            }
        }
    }
}
