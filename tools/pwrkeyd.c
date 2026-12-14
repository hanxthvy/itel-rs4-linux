/* pwrkeyd: power key -> backlight off / full.
 *
 * The DDIC owns the LED string (DCS 0x51 through panel-s666ln-ft8057s), so
 * this only pokes /sys/class/backlight/ft8057s-backlight/{brightness,bl_power}.
 * No suspend: s2idle hangs on this board, and fb0/blank tears the DSI link
 * down for good.
 *
 * Toggle on release, because both the press and the release edge are wakeup
 * sources and toggling on press made a single tap fire twice.
 */
#include <dirent.h>
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define BL_DIR "/sys/class/backlight"

static char brightness_path[256];
static char bl_power_path[256];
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
		snprintf(bl_power_path, sizeof(bl_power_path),
			 "%s/%s/bl_power", BL_DIR, de->d_name);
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

	if (!off) {
		cur = read_int(brightness_path, 0);
		if (cur > 0)
			write_int(brightness_path, 0);
		else
			write_int(bl_power_path, 4);	/* power the string down */
		off = 1;
		printf("power: screen off\n");
	} else {
		write_int(bl_power_path, 0);
		write_int(brightness_path, max_brightness);
		off = 0;
		printf("power: screen on (%d)\n", max_brightness);
	}
	fflush(stdout);
}

int main(int argc, char **argv)
{
	const char *dev = argc > 1 ? argv[1] : "/dev/input/event0";
	struct input_event ev;
	int fd, guard = 0;

	if (find_backlight() < 0) {
		fprintf(stderr, "pwrkeyd: no backlight under %s\n", BL_DIR);
		return 1;
	}

	fd = open(dev, O_RDONLY);
	if (fd < 0) {
		perror(dev);
		return 1;
	}

	printf("pwrkeyd: watching %s, backlight=%s (max %d)\n",
	       dev, brightness_path, max_brightness);
	fflush(stdout);

	while (read(fd, &ev, sizeof ev) == sizeof ev) {
		if (ev.type != EV_KEY || ev.code != KEY_POWER)
			continue;
		if (guard) {
			if (ev.value == 0)
				guard = 0;
			continue;
		}
		if (ev.value == 0) {
			toggle();
			guard = 1;
		}
	}
	return 0;
}
