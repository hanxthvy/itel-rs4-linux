/*
 * miko-keys — tombol volume langsung dari /dev/input/event*, tanpa lewat
 * compositor.
 *
 * Kenapa tidak pakai bindsym sway: keypad mt6779-keypad terdaftar sebagai
 * keyboard di sway (masuk get_inputs, dapat keymap xkb), dan driver sudah
 * mengirim input_sync(), tapi key-nya tidak pernah sampai ke binding —
 * baik bindcode maupun bindsym. Membaca evdev langsung menghilangkan
 * ketergantungan pada jalur itu; OSD tetap sama karena miko-vol yang
 * memanggil swayosd-client.
 *
 * Build (laptop, cross):
 *   aarch64-linux-gnu-gcc -O2 -o miko-keys miko-keys.c
 * Pakai: miko-keys [device]   (default /dev/input/event2)
 */
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static void run(const char *arg)
{
	char cmd[64];

	snprintf(cmd, sizeof(cmd), "/usr/local/bin/miko-vol %s", arg);
	if (system(cmd) != 0)
		fprintf(stderr, "miko-keys: gagal menjalankan %s\n", cmd);
}

int main(int argc, char **argv)
{
	const char *dev = argc > 1 ? argv[1] : "/dev/input/event2";
	struct input_event ev;
	ssize_t n;
	int fd;

	fd = open(dev, O_RDONLY);
	if (fd < 0) {
		perror(dev);
		return 1;
	}

	while ((n = read(fd, &ev, sizeof(ev))) == sizeof(ev)) {
		if (ev.type != EV_KEY)
			continue;

		/* value: 1 tekan, 2 ulang, 0 lepas */
		if (ev.value == 0)
			continue;

		switch (ev.code) {
		case KEY_VOLUMEUP:
			run("up");
			break;
		case KEY_VOLUMEDOWN:
			run("down");
			break;
		case KEY_MUTE:
			run("mute");
			break;
		default:
			break;
		}
	}

	if (n < 0)
		perror("read");
	return 0;
}
