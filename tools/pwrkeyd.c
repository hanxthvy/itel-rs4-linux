/* pwrkeyd: power key -> backlight toggle, hold -> power menu.
 *
 * The DDIC owns the LED string (DCS 0x51 through panel-s666ln-ft8057s), so
 * this only pokes /sys/class/backlight/ft8057s-backlight/brightness. No
 * suspend: s2idle hangs on this board and fb0/blank tears the DSI link down.
 *
 * Duration is measured by polling EVIOCGKEY, not by subtracting event
 * timestamps. mtk-pmic-keys on this board does not report the press when it
 * happens: a 3 s hold arrives as press+release only 1636 ms apart, and
 * sometimes both land in the same millisecond. That made "hold" impossible to
 * detect and turned long presses into backlight toggles. The key state inside
 * the kernel is accurate, so that is what we watch, every 50 ms.
 *
 *   press < 1.5 s  -> toggle the backlight on release
 *   press >= 1.5 s -> open the power menu once; the release does nothing
 */
#include <dirent.h>
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/select.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>

#define BL_DIR "/sys/class/backlight"
#define HOLD_MS 1500
#define POLL_MS 50

static char brightness_path[256];
static int max_brightness = 4095;

static int find_backlight(void)
{
	DIR *d = opendir(BL_DIR);
	struct dirent *de;

	if (!d)
		return -1;
	while ((de = readdir(d)) != NULL) {
		char p[300];
		FILE *f;

		if (de->d_name[0] == '.')
			continue;
		snprintf(brightness_path, sizeof(brightness_path),
			 "%s/%s/brightness", BL_DIR, de->d_name);
		closedir(d);

		snprintf(p, sizeof(p), "%s/%s/max_brightness", BL_DIR, de->d_name);
		f = fopen(p, "r");
		if (f) {
			if (fscanf(f, "%d", &max_brightness) != 1)
				max_brightness = 4095;
			fclose(f);
		}
		return 0;
	}
	closedir(d);
	return -1;
}

static int read_int(const char *p, int fallback)
{
	FILE *f = fopen(p, "r");
	int v = fallback;

	if (!f)
		return fallback;
	if (fscanf(f, "%d", &v) != 1)
		v = fallback;
	fclose(f);
	return v;
}

static int write_int(const char *p, int v)
{
	FILE *f = fopen(p, "w");
	int ret;

	if (!f)
		return -1;
	ret = fprintf(f, "%d\n", v);
	fclose(f);
	return ret < 0 ? -1 : 0;
}

static void toggle(void)
{
	static int off;
	int cur;

	/* brightness alone is enough: the DDIC drives the LED string, so
	 * bl_power would just add a second DCS round trip. */
	if (!off) {
		cur = read_int(brightness_path, 0);
		if (cur > 0)
			write_int(brightness_path, 0);
		off = 1;
		printf("power: screen off\n");
	} else {
		write_int(brightness_path, max_brightness);
		off = 0;
		printf("power: screen on (%d)\n", max_brightness);
	}
	fflush(stdout);
}

/* Ask the bar to show the power menu. quickshell needs the wayland session
 * environment, which the runit service does not have, so it is set here. */
static void power_menu(void)
{
	setenv("XDG_RUNTIME_DIR", "/run/user/0", 1);
	setenv("WAYLAND_DISPLAY", "wayland-1", 1);
	setenv("HOME", "/root", 1);
	system("/usr/bin/quickshell -c mikobar ipc call power toggle "
	       ">/dev/null 2>&1");
	printf("power: menu\n");
	fflush(stdout);
}

static long now_ms(void)
{
	struct timespec ts;

	clock_gettime(CLOCK_MONOTONIC, &ts);
	return ts.tv_sec * 1000L + ts.tv_nsec / 1000000L;
}

/* KEY_POWER bit of the key-state bitmap, i.e. "is the button down right now".
 * Accurate even when the event stream is late. */
static int key_down(int fd)
{
	unsigned char keybits[KEY_MAX / 8 + 1];

	memset(keybits, 0, sizeof keybits);
	if (ioctl(fd, EVIOCGKEY(sizeof keybits), keybits) < 0)
		return 0;
	return (keybits[KEY_POWER / 8] >> (KEY_POWER % 8)) & 1;
}

int main(int argc, char **argv)
{
	const char *dev = argc > 1 ? argv[1] : "/dev/input/event0";
	struct input_event ev;
	int fd, was_down = 0, menu_shown = 0;
	long pressed_at = 0;

	if (find_backlight() < 0) {
		fprintf(stderr, "pwrkeyd: no backlight under %s\n", BL_DIR);
		return 1;
	}

	fd = open(dev, O_RDONLY | O_NONBLOCK);
	if (fd < 0) {
		perror(dev);
		return 1;
	}

	printf("pwrkeyd: watching %s, backlight=%s (max %d), hold=%dms\n",
	       dev, brightness_path, max_brightness, HOLD_MS);
	fflush(stdout);

	for (;;) {
		struct timeval tv = { 0, POLL_MS * 1000 };
		fd_set rfds;
		int down;

		FD_ZERO(&rfds);
		FD_SET(fd, &rfds);
		if (select(fd + 1, &rfds, NULL, NULL, &tv) > 0)
			while (read(fd, &ev, sizeof ev) == sizeof ev)
				if (ev.type != EV_KEY || ev.code != KEY_POWER)
					continue;

		down = key_down(fd);
		if (down && !was_down) {
			pressed_at = now_ms();
			menu_shown = 0;
			printf("power: press\n");
			fflush(stdout);
		} else if (down && !menu_shown
			   && now_ms() - pressed_at >= HOLD_MS) {
			menu_shown = 1;
			power_menu();
		} else if (!down && was_down) {
			if (!menu_shown)
				toggle();
			printf("power: release after %ldms%s\n",
			       now_ms() - pressed_at,
			       menu_shown ? " (menu)" : "");
			fflush(stdout);
		}
		was_down = down;
	}
	return 0;
}
