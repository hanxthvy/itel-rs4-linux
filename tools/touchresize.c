/* touchresize: tiga jari digeser = atur ukuran jendela.
 *
 * Di sway, mengubah ukuran jendela lewat tarikan butuh modifier ditahan plus
 * tombol kanan mouse ($mod + klik kanan lalu geser). Layar sentuh tidak punya
 * keduanya, dan menebalkan border hanya memperburuk tampilan - sedangkan hitbox
 * resize di sway persis selebar border.
 *
 * Jadi di sini event multi-touch dibaca langsung dari panel, lalu disuntikkan
 * sebagai pointer virtual: begitu tiga jari bergerak lebih dari START_PX,
 * kursor dipindah ke titik jari, jendela dipastikan melayang, lalu Super dan
 * tombol kanan ditekan dan gerak jari diteruskan sebagai gerak relatif.
 *
 * Satu dan dua jari tidak diapa-apakan.
 */
#include <fcntl.h>
#include <glob.h>
#include <linux/input.h>
#include <linux/uinput.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>

#define MT_MAX_SLOTS 10
#define START_PX 24
#define FINGERS 3

struct slot {
	int active;
	int x, y;
};

static int ufd = -1;
static char cmd[256];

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

static void sway(const char *c)
{
	snprintf(cmd, sizeof cmd, "swaymsg %s >/dev/null 2>&1", c);
	system(cmd);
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
	ioctl(ufd, UI_SET_KEYBIT, BTN_RIGHT);
	ioctl(ufd, UI_SET_KEYBIT, KEY_LEFTMETA);
	ioctl(ufd, UI_SET_RELBIT, REL_X);
	ioctl(ufd, UI_SET_RELBIT, REL_Y);

	memset(&usetup, 0, sizeof usetup);
	usetup.id.bustype = BUS_VIRTUAL;
	snprintf(usetup.name, UINPUT_MAX_NAME_SIZE, "touchresize");
	ioctl(ufd, UI_DEV_SETUP, &usetup);
	ioctl(ufd, UI_DEV_CREATE);
	usleep(200000);
}

int main(int argc, char **argv)
{
	const char *dev = "/dev/input/event1";
	struct slot slots[MT_MAX_SLOTS];
	struct input_event ev;
	int fd, cur = 0, dragging = 0;
	int sx = -1, sy = -1, px = 0, py = 0;

	if (argc > 1 && !strcmp(argv[1], "--test")) {
		uinput_open();
		emit(EV_KEY, KEY_LEFTMETA, 1);
		emit(EV_KEY, BTN_RIGHT, 1);
		syn();
		for (int i = 0; i < 60; i++) {
			emit(EV_REL, REL_X, 2);
			emit(EV_REL, REL_Y, 2);
			syn();
			usleep(20000);
		}
		emit(EV_KEY, BTN_RIGHT, 0);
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
	printf("touchresize: %s ready\n", dev);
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
				cur = ev.value;
			else if (ev.code == ABS_MT_TRACKING_ID)
				slots[cur].active = ev.value >= 0;
			else if (ev.code == ABS_MT_POSITION_X)
				slots[cur].x = ev.value;
			else if (ev.code == ABS_MT_POSITION_Y)
				slots[cur].y = ev.value;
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
			if (sx < 0) {
				sx = cx;
				sy = cy;
				px = cx;
				py = cy;
			} else if (!dragging) {
				if (abs(cx - sx) + abs(cy - sy) > START_PX) {
					char buf[96];

					dragging = 1;
					px = cx;
					py = cy;
					/* Panel portrait 720x1612 diputar 90 derajat
					 * dengan scale 2: titik jari (px,py) jatuh di
					 * area logis 806x360 pada (py/2, px/2). Tanpa
					 * ini kursor menyuntik di tempat lain dan
					 * tarikannya tidak mengenai jendela. */
					snprintf(buf, sizeof buf,
						 "seat - cursor set %d %d", cy / 2, cx / 2);
					sway(buf);
					/* resize hanya berlaku untuk jendela
					 * melayang; perintah ini aman diulang */
					sway("floating enable");
					emit(EV_KEY, KEY_LEFTMETA, 1);
					emit(EV_KEY, BTN_RIGHT, 1);
					syn();
				}
			} else {
				int dx = cx - px, dy = cy - py;

				if (dx || dy) {
					emit(EV_REL, REL_X, dx);
					emit(EV_REL, REL_Y, dy);
					syn();
				}
				px = cx;
				py = cy;
			}
		} else {
			if (dragging) {
				dragging = 0;
				emit(EV_KEY, BTN_RIGHT, 0);
				emit(EV_KEY, KEY_LEFTMETA, 0);
				syn();
			}
			sx = sy = -1;
		}
	}
}
