/* touchmove: dua jari digeser = geser jendela.
 *
 * Sway menggeser jendela lewat floating_modifier ($mod = Super) yang ditahan
 * sambil drag. Layar sentuh tidak punya tombol Super, dan bindgesture hanya
 * berlaku untuk touchpad, jadi di sini dibaca langsung event multi-touch dari
 * panel lalu disuntikkan sebagai pointer virtual:
 *
 *   dua jari turun lalu digeser -> tegakkan Super, tekan tombol kiri, ikuti gerak
 *   jari lepas                  -> lepas tombol kiri, lepas Super
 *
 * Sway melihatnya sebagai mouse biasa, jadi jendela melayang ikut tergeser dan
 * jendela tiling otomatis jadi melayang seperti mod+drag di desktop.
 *
 * Satu jari tidak diapa-apakan: sentuhan normal tetap milik aplikasi. Geseran
 * baru dimulai setelah dua jari bergerak lebih dari START_PX, supaya ketukan
 * dua jari (misalnya untuk zoom) tidak ikut menggeser jendela.
 */
#include <fcntl.h>
#include <linux/input.h>
#include <linux/uinput.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <glob.h>
#include <unistd.h>

#define MT_MAX_SLOTS 10
#define START_PX 24
#define FINGERS 2

struct slot {
	int active;
	int x, y;
};

static int ufd = -1;
static char swaycmd[512];

/* Sway perlu SWAYSOCK, dan service runit tidak mewarisinya. */
static void sway_env(void)
{
	glob_t g;

	if (getenv("SWAYSOCK"))
		return;
	if (glob("/run/user/0/sway-ipc.*", 0, NULL, &g) == 0 && g.gl_pathc > 0) {
		setenv("SWAYSOCK", g.gl_pathv[0], 1);
		setenv("XDG_RUNTIME_DIR", "/run/user/0", 1);
	}
	globfree(&g);
}

static void sway(const char *cmd)
{
	snprintf(swaycmd, sizeof swaycmd, "swaymsg %s >/dev/null 2>&1", cmd);
	system(swaycmd);
}

static void emit(int type, int code, int value)
{
	struct input_event ev = { 0 };

	ev.type = type;
	ev.code = code;
	ev.value = value;
	if (write(ufd, &ev, sizeof ev) != sizeof ev)
		perror("write uinput");
}

static void syn(void)
{
	struct input_event ev = { 0 };

	ev.type = EV_SYN;
	ev.code = SYN_REPORT;
	if (write(ufd, &ev, sizeof ev) != sizeof ev)
		perror("write uinput sync");
}

static void uinput_open(void)
{
	struct uinput_setup usetup;

	ufd = open("/dev/uinput", O_WRONLY | O_NONBLOCK);
	if (ufd < 0) {
		perror("/dev/uinput");
		exit(1);
	}

	ioctl(ufd, UI_SET_EVBIT, EV_KEY);
	ioctl(ufd, UI_SET_EVBIT, EV_REL);
	ioctl(ufd, UI_SET_EVBIT, EV_SYN);
	ioctl(ufd, UI_SET_KEYBIT, BTN_LEFT);
	ioctl(ufd, UI_SET_KEYBIT, KEY_LEFTMETA);
	ioctl(ufd, UI_SET_RELBIT, REL_X);
	ioctl(ufd, UI_SET_RELBIT, REL_Y);

	memset(&usetup, 0, sizeof usetup);
	usetup.id.bustype = BUS_VIRTUAL;
	snprintf(usetup.name, UINPUT_MAX_NAME_SIZE, "touchmove");
	ioctl(ufd, UI_DEV_SETUP, &usetup);
	ioctl(ufd, UI_DEV_CREATE);
	usleep(200000);
}

int main(int argc, char **argv)
{
	const char *dev = "/dev/input/event1";
	struct slot slots[MT_MAX_SLOTS];
	struct input_event ev;
	int fd, cur_slot = 0, dragging = 0;
	int start_x = -1, start_y = -1, prev_x = 0, prev_y = 0;

	if (argc > 1 && !strcmp(argv[1], "--test")) {
		/* uji jalur suntikan tanpa menyentuh layar */
		uinput_open();
		emit(EV_KEY, KEY_LEFTMETA, 1);
		emit(EV_KEY, BTN_LEFT, 1);
		syn();
		for (int i = 0; i < 60; i++) {
			emit(EV_REL, REL_X, 2);
			emit(EV_REL, REL_Y, 1);
			syn();
			usleep(20000);
		}
		emit(EV_KEY, BTN_LEFT, 0);
		emit(EV_KEY, KEY_LEFTMETA, 0);
		syn();
		ioctl(ufd, UI_DEV_DESTROY);
		printf("test done\n");
		return 0;
	}
	if (argc > 1 && argv[1][0] != '-')
		dev = argv[1];

	memset(slots, 0, sizeof slots);
	sway_env();
	fd = open(dev, O_RDONLY | O_NONBLOCK);
	if (fd < 0) {
		perror(dev);
		return 1;
	}
	uinput_open();
	printf("touchmove: %s ready\n", dev);
	fflush(stdout);

	for (;;) {
		int active = 0, cx = 0, cy = 0;

		if (read(fd, &ev, sizeof ev) != sizeof ev) {
			usleep(2000);
			continue;
		}
		if (ev.type == EV_ABS) {
			if (ev.code == ABS_MT_SLOT && ev.value >= 0
			    && ev.value < MT_MAX_SLOTS)
				cur_slot = ev.value;
			else if (ev.code == ABS_MT_TRACKING_ID)
				slots[cur_slot].active = ev.value >= 0;
			else if (ev.code == ABS_MT_POSITION_X)
				slots[cur_slot].x = ev.value;
			else if (ev.code == ABS_MT_POSITION_Y)
				slots[cur_slot].y = ev.value;
			continue;
		}
		if (ev.type != EV_SYN || ev.code != SYN_REPORT)
			continue;

		for (int i = 0; i < MT_MAX_SLOTS; i++)
			if (slots[i].active) {
				active++;
				cx += slots[i].x;
				cy += slots[i].y;
			}
		if (active) {
			cx /= active;
			cy /= active;
		}

		if (active == FINGERS) {
			if (start_x < 0) {
				start_x = cx;
				start_y = cy;
				prev_x = cx;
				prev_y = cy;
			} else if (!dragging) {
				if (abs(cx - start_x) + abs(cy - start_y) > START_PX) {
					int lx, ly;
					char buf[128];

					dragging = 1;
					prev_x = cx;
					prev_y = cy;

					/* Panel portrait 720x1612 diputar 90 derajat dengan
					 * scale 2, jadi titik jari (px,py) jatuh di area
					 * logis 806x360 pada (py/2, px/2). */
					lx = cy / 2;
					ly = cx / 2;
					snprintf(buf, sizeof buf,
						 "seat - cursor set %d %d", lx, ly);
					sway(buf);
					/* sway tidak menggeser jendela tiling dengan
					 * mod+drag; jadikan melayang dulu */
					sway("floating enable");

					emit(EV_KEY, KEY_LEFTMETA, 1);
					emit(EV_KEY, BTN_LEFT, 1);
					syn();
				}
			} else {
				int dx = cx - prev_x, dy = cy - prev_y;

				if (dx || dy) {
					emit(EV_REL, REL_X, dx);
					emit(EV_REL, REL_Y, dy);
					syn();
				}
				prev_x = cx;
				prev_y = cy;
			}
		} else {
			if (dragging) {
				dragging = 0;
				emit(EV_KEY, BTN_LEFT, 0);
				emit(EV_KEY, KEY_LEFTMETA, 0);
				syn();
			}
			start_x = start_y = -1;
		}
	}
}
