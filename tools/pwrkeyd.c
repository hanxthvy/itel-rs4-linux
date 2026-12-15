/* pwrkeyd: power key -> backlight toggle, long press -> power menu.
 *
 * The DDIC owns the LED string (DCS 0x51 through panel-s666ln-ft8057s), so
 * this only pokes /sys/class/backlight/ft8057s-backlight/brightness. No
 * suspend: s2idle hangs on this board and fb0/blank tears the DSI link down.
 *
 * Two gestures, decided on the release edge:
 *   short click  -> toggle the backlight
 *   hold >= 2.5s -> open the power menu in the bar (quickshell), no toggle
 * The release edge is the only place that can tell a click from a hold, and
 * acting there means one press is always exactly one action.
 */
#include <dirent.h>
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#define BL_DIR "/sys/class/backlight"
#define HOLD_MS 2500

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

int main(int argc, char **argv)
{
	const char *dev = argc > 1 ? argv[1] : "/dev/input/event0";
	struct input_event ev;
	long pressed_at = 0;
	int fd;

	if (find_backlight() < 0) {
		fprintf(stderr, "pwrkeyd: no backlight under %s\n", BL_DIR);
		return 1;
	}

	fd = open(dev, O_RDONLY);
	if (fd < 0) {
		perror(dev);
		return 1;
	}

	printf("pwrkeyd: watching %s, backlight=%s (max %d), hold=%dms\n",
	       dev, brightness_path, max_brightness, HOLD_MS);
	fflush(stdout);

	while (read(fd, &ev, sizeof ev) == sizeof ev) {
		if (ev.type != EV_KEY || ev.code != KEY_POWER)
			continue;
		if (ev.value == 1) {
			pressed_at = now_ms();
		} else if (ev.value == 0) {
			long held = pressed_at ? now_ms() - pressed_at : 0;

			pressed_at = 0;
			if (held >= HOLD_MS)
				power_menu();
			else
				toggle();
		}
	}
	return 0;
}
