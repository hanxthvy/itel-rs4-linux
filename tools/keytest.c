/* keytest: pembanding dua sumber status tombol power, untuk diagnosis.
 *
 * Mencatat, selama 30 detik:
 *   - setiap event evdev KEY_POWER (press/release) beserta jam monotonic
 *   - hasil EVIOCGKEY tiap 100 ms, kalau berubah
 * Dipakai untuk memastikan mana yang bisa dipercaya di board ini.
 */
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <string.h>
#include <sys/select.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>

static long now_ms(void)
{
	struct timespec ts;

	clock_gettime(CLOCK_MONOTONIC, &ts);
	return ts.tv_sec * 1000L + ts.tv_nsec / 1000000L;
}

static int key_down(int fd)
{
	unsigned char keybits[KEY_MAX / 8 + 1];
	int r;

	memset(keybits, 0, sizeof keybits);
	r = ioctl(fd, EVIOCGKEY(sizeof keybits), keybits);
	if (r < 0) {
		printf("%ld ioctl failed r=%d\n", now_ms(), r);
		return -1;
	}
	return (keybits[KEY_POWER / 8] >> (KEY_POWER % 8)) & 1;
}

int main(int argc, char **argv)
{
	const char *dev = argc > 1 ? argv[1] : "/dev/input/event0";
	long t0 = now_ms(), end = t0 + 30000;
	int fd = open(dev, O_RDONLY | O_NONBLOCK), last = -2;

	if (fd < 0) {
		perror(dev);
		return 1;
	}
	printf("%ld start\n", t0);
	while (now_ms() < end) {
		struct timeval tv = { 0, 100000 };
		fd_set rfds;
		struct input_event ev;
		int down;

		FD_ZERO(&rfds);
		FD_SET(fd, &rfds);
		if (select(fd + 1, &rfds, NULL, NULL, &tv) > 0)
			while (read(fd, &ev, sizeof ev) == sizeof ev)
				if (ev.type == EV_KEY && ev.code == KEY_POWER)
					printf("%ld ev=%d\n", now_ms(), ev.value);
		down = key_down(fd);
		if (down != last) {
			printf("%ld state=%d\n", now_ms(), down);
			last = down;
		}
	}
	printf("%ld end\n", now_ms());
	return 0;
}
