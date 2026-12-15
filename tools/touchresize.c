/* touchresize: tiga jari digeser = atur ukuran jendela.
 *
 * Di sway, resize lewat tarikan butuh $mod + klik kanan lalu geser. Layar sentuh
 * tidak punya keduanya, dan hitbox resize persis selebar border - memperbesar
 * area pegang berarti menebalkan garis biru, yang tidak diinginkan.
 *
 * Percobaan pertama menyuntikkan pointer virtual (Super + tombol kanan) begitu
 * tiga jari bergerak. Itu gagal di perangkat: kursor hasil suntikan tidak berada
 * di atas jendela, jadi tarikannya tidak mengenai apa pun ("cuma munculin kursor
 * yang gerak"). Sekarang daemon ini tidak menyentuh pointer sama sekali: gerak
 * tiga jari diubah jadi selisih ukuran dan dikirim ke miko-resize-by, yang
 * menyasar jendela terfokus lewat IPC.
 *
 * Pemetaan sumbu: sekarang layar potret (transform 0, scale 2), jadi panel
 * 720x1612 jatuh 1:1 ke area logis 360x806:
 *     dx_logis = dx_panel / 2
 *     dy_logis = dy_panel / 2
 * (Untuk landscape transform 90 rumusnya dx = -dy/2, dy = dx/2.)
 *
 * Satu dan dua jari tidak diapa-apakan.
 */
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define MT_MAX_SLOTS 10
#define START_PX 20
#define STEP_PX 8
#define FINGERS 3

struct slot {
	int active;
	int x, y;
};

int main(int argc, char **argv)
{
	const char *dev = "/dev/input/event1";
	struct slot slots[MT_MAX_SLOTS];
	struct input_event ev;
	char buf[160];
	int fd, cur = 0, dragging = 0;
	int sx = -1, sy = -1, px = 0, py = 0, ax = 0, ay = 0;

	if (argc > 1 && !strcmp(argv[1], "--test")) {
		system("/usr/local/bin/miko-resize-by 80 60");
		printf("test done\n");
		return 0;
	}
	if (argc > 1 && argv[1][0] != '-')
		dev = argv[1];

	memset(slots, 0, sizeof slots);
	fd = open(dev, O_RDONLY | O_NONBLOCK);
	if (fd < 0) {
		perror(dev);
		return 1;
	}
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
					dragging = 1;
					px = cx;
					py = cy;
					ax = ay = 0;
				}
			} else {
				ax += (cx - px) / 2;
				ay += (cy - py) / 2;
				px = cx;
				py = cy;

				/* dikirim bertahap: tiap panggilan membaca ukuran
				 * jendela saat itu, dan mengirim tiap event berarti
				 * puluhan proses swaymsg per detik */
				if (abs(ax) >= STEP_PX || abs(ay) >= STEP_PX) {
					snprintf(buf, sizeof buf,
						 "/usr/local/bin/miko-resize-by %d %d",
						 ax, ay);
					if (system(buf) == -1)
						perror("miko-resize-by");
					ax = ay = 0;
				}
			}
		} else {
			dragging = 0;
			sx = sy = -1;
			ax = ay = 0;
		}
	}
}
