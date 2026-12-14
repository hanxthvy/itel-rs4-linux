/* pwrkeyd: power key -> console blank toggle.
 * The kernel mtk-pmic-keys driver delivers KEY_POWER on /dev/input/event0;
 * nothing in a console-only Void listens for it, so this does the one thing
 * a phone user expects: press = screen off, press again = screen on.
 */
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define STATE "/sys/power/state"
#define BLANK "/sys/class/graphics/fb0/blank"
#define SUSPEND_WORD "mem"

static int read_int(const char *p)
{
	int fd = open(p, O_RDONLY), v = -1;
	char b[16] = {0};
	if (fd < 0)
		return -1;
	if (read(fd, b, sizeof b - 1) > 0)
		v = atoi(b);
	close(fd);
	return v;
}

static void write_int(const char *p, int v)
{
	int fd = open(p, O_WRONLY);
	char b[16];
	if (fd < 0)
		return;
	snprintf(b, sizeof b, "%d", v);
	if (write(fd, b, strlen(b)) < 0)
		perror("write");
	close(fd);
}

/* Nothing exposes the panel backlight yet (the bias IC on I2C5 has no
 * mainline driver), so "screen off" is s2idle suspend. Two quirks this has to
 * paper over:
 *  - the mtk fbdev leaves /sys/class/graphics/fb0/blank at 4 (powerdown)
 *    across resume, so fbcon never repaints: write 0 back by hand.
 *  - both the press and the release edge wake the machine, so a tap would
 *    suspend and immediately wake again. Suspend on release instead, and
 *    ignore keys for a moment after resume so the waking release is not
 *    read as a new "turn off".
 */
static void set_blank(int v)
{
	int fd = open(BLANK, O_WRONLY);
	char b[4];

	if (fd < 0)
		return;
	snprintf(b, sizeof b, "%d", v);
	if (write(fd, b, 1) < 0)
		perror("blank");
	close(fd);
}

static void do_suspend(void)
{
	int fd = open(STATE, O_WRONLY);

	if (fd < 0) {
		perror(STATE);
		return;
	}
	sync();
	printf("power: suspend\n");
	fflush(stdout);
	if (write(fd, SUSPEND_WORD, strlen(SUSPEND_WORD)) < 0)
		perror("write");
	close(fd);
	set_blank(0);			/* fbcon would stay dark otherwise */
	printf("power: resumed\n");
	fflush(stdout);
}

int main(int argc, char **argv)
{
	const char *dev = argc > 1 ? argv[1] : "/dev/input/event0";
	struct input_event ev;
	int fd = open(dev, O_RDONLY);

	if (fd < 0) {
		perror(dev);
		return 1;
	}
	printf("pwrkeyd: watching %s\n", dev);
	fflush(stdout);
	int guard = 0;

	while (read(fd, &ev, sizeof ev) == sizeof ev) {
		if (ev.type != EV_KEY)
			continue;
		if (ev.code != KEY_POWER) {
			printf("key: code %d value %d\n", ev.code, ev.value);
			fflush(stdout);
			continue;
		}
		printf("power: key value %d\n", ev.value);
		fflush(stdout);
		if (guard) {
			if (ev.value == 0)
				guard = 0;	/* waking press fully consumed */
			continue;
		}
		if (ev.value == 0) {
			do_suspend();
			guard = 1;
		}
	}
	return 0;
}
