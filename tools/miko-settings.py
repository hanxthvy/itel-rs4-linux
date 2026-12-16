#!/usr/bin/env python3
"""miko-settings - panel setelan untuk itel RS4 (Void + sway).

Gaya mengikuti bahasa desain Apple (design.md): kanvas parchment #f5f5f7, kartu
putih radius 18 px dengan garis rambut 1 px, satu warna aksi biru #0066cc, pil
untuk tombol aksi, tanpa bayangan, tipografi tenang (judul 600, badan 400).

Empat halaman: Tampilan, Jaringan, Daya, Sistem. Semua aksi memakai skrip
/usr/local/bin yang sama dengan bar (mikowifi, batt, miko-rotate) supaya tidak
ada logika kedua yang bisa berbeda dari bar.
"""
import json
import os
import subprocess
import sys

import gi

gi.require_version("Gtk", "3.0")
from gi.repository import GLib, Gtk  # noqa: E402

BL = "/sys/class/backlight/ft8057s-backlight"
PATH = "/usr/local/sbin:/usr/local/bin:/usr/bin:/usr/sbin:/sbin:/bin"


def run(args, timeout=20):
    env = dict(os.environ, PATH=PATH)
    try:
        p = subprocess.run(args, capture_output=True, text=True, timeout=timeout,
                           env=env)
        return p.returncode, p.stdout.strip(), p.stderr.strip()
    except Exception as e:  # noqa: BLE001
        return 1, "", str(e)


def read(path, default=""):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return default


CSS = b"""
window { background-color: #f5f5f7; }
label { color: #1d1d1f; font-size: 14px; }
.title { color: #1d1d1f; font-size: 24px; font-weight: 600; }
.headline { color: #1d1d1f; font-size: 19px; font-weight: 600; }
.lead { color: #1d1d1f; font-size: 17px; }
.dim { color: #6e6e73; font-size: 12px; }
.body-dim { color: #6e6e73; font-size: 14px; }
.value { color: #1d1d1f; font-size: 14px; }

.card { background-color: #ffffff; border: 1px solid #e0e0e0;
        border-radius: 18px; }

button.pill { background-image: none; background-color: #0066cc; color: #ffffff;
              border: none; border-radius: 999px; padding: 9px 20px;
              font-size: 14px; font-weight: 600; }
button.pill:hover { background-color: #0071e3; }
button.ghost { background-image: none; background-color: #ffffff;
               color: #0066cc; border: 1px solid #e0e0e0;
               border-radius: 999px; padding: 9px 18px;
               font-size: 14px; font-weight: 600; }
button.ghost:hover { background-color: #fafafc; border-color: #d2d2d7; }
button.danger { background-image: none; background-color: #ffffff;
                color: #d70015; border: 1px solid #e0e0e0;
                border-radius: 999px; padding: 9px 18px;
                font-size: 14px; font-weight: 600; }
button.danger:hover { background-color: #fffafa; }
button.chip { background-image: none; background-color: #ffffff;
              color: #1d1d1f; border: 1px solid #e0e0e0;
              border-radius: 999px; padding: 7px 16px; font-size: 13px; }
button.chip:hover { background-color: #fafafc; }
button.chip.on { background-color: #1d1d1f; color: #ffffff; border-color: #1d1d1f; }

separator.hair { background-color: #e0e0e0; min-height: 1px; }

scale trough { background-color: #e0e0e0; min-height: 6px; border-radius: 3px; }
scale highlight { background-color: #0066cc; border-radius: 3px; }
scale slider { background-color: #ffffff; border: 1px solid #d2d2d7;
               min-width: 24px; min-height: 24px; border-radius: 12px;
               margin: -9px 0; }

entry { background-color: #ffffff; color: #1d1d1f; border: 1px solid #d2d2d7;
        border-radius: 999px; padding: 10px 18px; font-size: 15px; }
scrollbar slider { background-color: #d2d2d7; border-radius: 3px;
                   min-width: 4px; }
"""


def label(text, cls=None, wrap=False, xalign=0.0):
    w = Gtk.Label(label=text, xalign=xalign)
    w.set_use_markup(False)
    w.set_line_wrap(wrap)
    if cls:
        w.get_style_context().add_class(cls)
    return w


class Settings(Gtk.Window):
    def __init__(self):
        super().__init__(title="Setelan")
        self.set_default_size(760, 350)
        self.set_position(Gtk.WindowPosition.CENTER)
        self.set_decorated(False)
        self._bright_src = 0
        self.connect("destroy", Gtk.main_quit)

        css = Gtk.CssProvider()
        css.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_screen(
            self.get_screen(), css, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)

        pages = [("Tampilan", self.page_screen()),
                 ("Jaringan", self.page_net()),
                 ("Daya", self.page_power()),
                 ("Sistem", self.page_sys())]
        self.pages = {}

        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0,
                       margin_top=18, margin_bottom=16,
                       margin_start=20, margin_end=20)
        root.pack_start(label("Setelan", "title"), False, False, 0)

        chips = Gtk.Box(spacing=8, margin_top=12, margin_bottom=14)
        self.chips = []
        for name, page in pages:
            b = Gtk.Button(label=name)
            b.get_style_context().add_class("chip")
            b.connect("clicked", lambda _w, n=name: self.show_page(n))
            chips.pack_start(b, False, False, 0)
            self.chips.append((name, b))
        root.pack_start(chips, False, False, 0)

        # Hanya satu halaman tampil sekaligus. Gtk.Stack sempat membuat tata
        # letak kacau (isi halaman menumpuk di pojok kiri), jadi cukup
        # show/hide di box biasa.
        self.body = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        self.body.set_vexpand(True)
        self.body.set_hexpand(True)
        for name, page in pages:
            page.set_vexpand(True)
            page.set_hexpand(True)
            self.body.pack_start(page, True, True, 0)
            self.pages[name] = page
        root.pack_start(self.body, True, True, 0)

        self.add(root)
        start = "Tampilan"
        for a in sys.argv[1:]:
            if a in [n for n, _ in pages]:
                start = a
        self.show_page(start)

    def show_page(self, name):
        for n, page in self.pages.items():
            page.set_visible(n == name)
        for n, b in self.chips:
            ctx = b.get_style_context()
            if n == name:
                ctx.add_class("on")
            else:
                ctx.remove_class("on")

    # ---------- pembantu ----------
    def card(self, spacing=10, pad=20):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=spacing,
                      margin_top=pad, margin_bottom=pad,
                      margin_start=pad, margin_end=pad)
        box.get_style_context().add_class("card")
        return box

    def row(self, title, sub=None):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
        box.pack_start(label(title), False, False, 0)
        if sub:
            box.pack_start(label(sub, "body-dim", wrap=True), False, False, 0)
        return box

    # ---------- Tampilan ----------
    def page_screen(self):
        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)

        c1 = self.card()
        ori = Gtk.Box(spacing=12)
        ori.pack_start(self.row("Orientasi layar",
                                "Landscape 806x360 atau potret 360x806"),
                       True, True, 0)
        b = Gtk.Button(label="Putar")
        b.get_style_context().add_class("pill")
        b.connect("clicked", lambda *_: run(["/usr/local/bin/miko-rotate"]))
        ori.pack_start(b, False, False, 0)
        c1.pack_start(ori, False, False, 0)
        outer.pack_start(c1, False, False, 0)

        c2 = self.card()
        head = Gtk.Box(spacing=8)
        head.pack_start(self.row("Kecerahan layar"), True, True, 0)
        self.bright_val = label("", "value")
        head.pack_start(self.bright_val, False, False, 0)
        c2.pack_start(head, False, False, 0)

        # 2..100 persen: nilai 0 mematikan panel (DCS 0x51 = hitam total)
        self.scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 2,
                                              100, 1)
        cur = int(run(["/usr/local/bin/miko-bright"])[1] or 60)
        self.scale.set_value(max(2, min(100, cur)))
        self.bright_val.set_text("%d%%" % self.scale.get_value())
        self.scale.set_draw_value(False)
        self.scale.connect("value-changed", self.on_bright)
        c2.pack_start(self.scale, False, False, 0)
        outer.pack_start(c2, False, False, 0)
        return outer

    def on_bright(self, scale):
        pct = int(scale.get_value())
        self.bright_val.set_text("%d%%" % pct)
        # Satu tulisan per 180 ms: menulis DCS 0x51 berpuluh kali per detik
        # membuat panel berkedip.
        if self._bright_src:
            GLib.source_remove(self._bright_src)
        self._bright_src = GLib.timeout_add(180, self._apply_bright, pct)

    def _apply_bright(self, pct):
        self._bright_src = 0
        run(["/usr/local/bin/miko-bright", str(pct)])
        return False

    # ---------- Jaringan ----------
    def page_net(self):
        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)

        c1 = self.card()
        top = Gtk.Box(spacing=8)
        self.wifi_state = label("", "body-dim")
        head = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
        head.pack_start(self.row("Wi-Fi"), False, False, 0)
        head.pack_start(self.wifi_state, False, False, 0)
        top.pack_start(head, True, True, 0)

        for text, cls, cmd in (
                ("Nyalakan", "ghost", ["ip", "link", "set", "wlan0", "up"]),
                ("Matikan", "ghost", ["ip", "link", "set", "wlan0", "down"]),
                ("Putuskan", "ghost", ["/usr/local/bin/mikowifi", "disconnect"]),
                ("Pindai", "pill", None)):
            b = Gtk.Button(label=text)
            b.get_style_context().add_class(cls)
            if cmd is None:
                b.connect("clicked", lambda *_: self.refresh_wifi())
            else:
                b.connect("clicked",
                          lambda _w, c=cmd: (run(c), self.refresh_wifi()))
            top.pack_start(b, False, False, 0)
        c1.pack_start(top, False, False, 0)
        outer.pack_start(c1, False, False, 0)

        self.wifi_list = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        card = self.card(spacing=0, pad=0)
        card.pack_start(self.wifi_list, True, True, 0)
        sw = Gtk.ScrolledWindow()
        sw.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        sw.add(card)
        outer.pack_start(sw, True, True, 0)

        self.refresh_wifi()
        GLib.timeout_add_seconds(15, self.refresh_wifi)
        return outer

    def refresh_wifi(self):
        cur = run(["/usr/local/bin/mikowifi", "current"])[1] or "tidak tersambung"
        ip = ""
        for line in run(["ip", "-4", "addr", "show", "wlan0"])[1].splitlines():
            if "inet " in line:
                ip = line.split()[1]
        self.wifi_state.set_text(("Tersambung ke %s · %s" % (cur, ip)) if ip
                                 else "Tidak tersambung")

        for ch in self.wifi_list.get_children():
            self.wifi_list.remove(ch)

        rc, out, err = run(["/usr/local/bin/mikowifi", "list"], timeout=25)
        try:
            nets = json.loads(out) if out else []
        except ValueError:
            nets = []
        if not nets:
            self.wifi_list.pack_start(
                label(err or "Tidak ada jaringan terbaca.", "body-dim"),
                False, False, 16)
        nets.sort(key=lambda n: -int(n.get("signal") or 0))
        for i, n in enumerate(nets):
            ssid = n.get("ssid") or "(tanpa nama)"
            tags = []
            if n.get("connected"):
                tags.append("tersambung")
            if n.get("secured"):
                tags.append("terkunci")
            if n.get("known"):
                tags.append("tersimpan")
            row = Gtk.Box(spacing=10, margin_top=10, margin_bottom=10,
                          margin_start=20, margin_end=20)
            row.pack_start(self.row(ssid, " · ".join(tags) or None), True, True,
                           0)
            sig = label("%s%%" % n.get("signal", "?"), "dim")
            sig.set_size_request(44, -1)
            sig.set_xalign(1.0)
            row.pack_start(sig, False, False, 0)
            b = Gtk.Button(label="Sambung")
            b.get_style_context().add_class("ghost")
            b.connect("clicked", lambda _w, s=n: self.connect_net(s))
            row.pack_start(b, False, False, 0)
            self.wifi_list.pack_start(row, False, False, 0)
            if i < len(nets) - 1:
                sep = Gtk.Separator()
                sep.get_style_context().add_class("hair")
                self.wifi_list.pack_start(sep, False, False, 0)
        self.wifi_list.show_all()
        return True

    def connect_net(self, n):
        ssid = n.get("ssid")
        if n.get("known"):
            self.wifi_state.set_text("Menyambung ke %s ..." % ssid)
            GLib.idle_add(self._do_connect_known, ssid)
            return
        dlg = Gtk.Dialog(title="Kata sandi Wi-Fi", transient_for=self,
                         flags=Gtk.DialogFlags.MODAL)
        dlg.add_button("Batal", Gtk.ResponseType.CANCEL)
        dlg.add_button("Sambung", Gtk.ResponseType.OK)
        entry = Gtk.Entry(visibility=False)
        entry.set_placeholder_text("kata sandi %s" % ssid)
        dlg.get_content_area().add(entry)
        dlg.show_all()
        if dlg.run() == Gtk.ResponseType.OK:
            self.wifi_state.set_text("Menyambung ke %s ..." % ssid)
            GLib.idle_add(self._do_connect_psk, ssid, entry.get_text())
        dlg.destroy()

    def _do_connect_known(self, ssid):
        run(["/usr/local/bin/mikowifi", "connect", ssid], timeout=60)
        self.refresh_wifi()
        return False

    def _do_connect_psk(self, ssid, psk):
        run(["/usr/local/bin/mikowifi", "connect-psk", ssid, psk], timeout=60)
        self.refresh_wifi()
        return False

    # ---------- Daya ----------
    def page_power(self):
        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)

        c1 = self.card()
        self.batt = label("", "lead")
        c1.pack_start(self.row("Baterai"), False, False, 0)
        c1.pack_start(self.batt, False, False, 0)
        outer.pack_start(c1, False, False, 0)
        self.update_batt()
        GLib.timeout_add_seconds(15, self.update_batt)

        c2 = self.card()
        c2.pack_start(self.row("Matikan atau nyalakan ulang",
                               "Semua aplikasi akan ditutup."), False, False, 0)
        act = Gtk.Box(spacing=8, margin_top=4)
        for text, cmd in (("Mati", ["poweroff"]),
                          ("Nyalakan ulang", ["reboot"])):
            b = Gtk.Button(label=text)
            b.get_style_context().add_class("danger")
            b.connect("clicked", lambda _w, c=cmd, t=text: self.confirm(c, t))
            act.pack_start(b, False, False, 0)
        c2.pack_start(act, False, False, 0)
        outer.pack_start(c2, False, False, 0)
        return outer

    def update_batt(self):
        out = run(["/usr/local/bin/batt"])[1].split()
        if len(out) >= 2 and out[0].isdigit():
            self.batt.set_text("%s%%%s" % (out[0], "   sedang diisi"
                                           if out[1] == "1" else ""))
        return True

    def confirm(self, cmd, title):
        dlg = Gtk.MessageDialog(transient_for=self, flags=Gtk.DialogFlags.MODAL,
                                message_type=Gtk.MessageType.WARNING,
                                buttons=Gtk.ButtonsType.OK_CANCEL,
                                text="%s sekarang?" % title)
        if dlg.run() == Gtk.ResponseType.OK:
            run(cmd)
        dlg.destroy()

    # ---------- Sistem ----------
    def page_sys(self):
        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        card = self.card()
        rows = [
            ("Perangkat", run(["cat", "/proc/device-tree/model"])[1]
             .replace("\x00", "") or "itel RS4"),
            ("Kernel", run(["uname", "-r"])[1]),
            ("Desktop", "sway + quickshell mikobar"),
            ("Memori", run(["sh", "-c",
                            "free -m | awk 'NR==2{print $3\" MB / \"$2\" MB\"'"])[1]),
            ("Uptime", run(["uptime"])[1]),
            ("Repo paket", read("/etc/xbps.d/00-repository-main.conf")
             .replace("repository=", "").replace("https://", "").rstrip("/")),
        ]
        grid = Gtk.Grid(column_spacing=20, row_spacing=8)
        for i, (k, v) in enumerate(rows):
            grid.attach(label(k, "body-dim"), 0, i, 1, 1)
            val = label(v, "value", wrap=True)
            val.set_max_width_chars(46)
            val.set_hexpand(True)
            grid.attach(val, 1, i, 1, 1)
        card.pack_start(grid, False, False, 0)
        outer.pack_start(card, False, False, 0)

        note = self.card()
        note.pack_start(label("Audio belum tersedia", "headline"), False, False,
                        0)
        note.pack_start(label("Driver AFE MT6789 belum ada di kernel, jadi "
                              "speaker dan tombol volume belum bisa dipakai.",
                              "body-dim", wrap=True), False, False, 0)
        outer.pack_start(note, False, False, 0)
        return outer


def main():
    if not os.environ.get("WAYLAND_DISPLAY") and not os.environ.get("DISPLAY"):
        sys.exit("jalankan di dalam sesi sway")
    win = Settings()
    win.show_all()
    Gtk.main()


if __name__ == "__main__":
    main()
