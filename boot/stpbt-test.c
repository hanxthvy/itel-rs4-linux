// SPDX-License-Identifier: GPL-2.0
/*
 * stpbt-test.c — send one HCI command over the CONNSYS STP BT channel and
 * print whatever comes back. Exists because this rootfs has no bluez, so
 * btattach/bluetoothd cannot be used to answer the only question that matters
 * when WiFi is broken: is the shared WMT core + MCU + A-die healthy?
 *
 *   stpbt-test            HCI_Reset
 *   stpbt-test <hex...>   arbitrary HCI command payload (no H4 byte)
 */
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int main(int argc, char **argv)
{
	unsigned char cmd[260];
	int len = 0, i;

	if (argc > 1) {
		for (i = 1; i < argc && len < (int)sizeof(cmd); i++)
			cmd[len++] = (unsigned char)strtoul(argv[i], NULL, 16);
	} else {
		/* H4: type 0x01 command, opcode 0x0c03 (Reset), plen 0 */
		cmd[0] = 0x01;
		cmd[1] = 0x03;
		cmd[2] = 0x0c;
		cmd[3] = 0x00;
		len = 4;
	}

	int fd = open("/dev/stpbt", O_RDWR | O_NOCTTY);
	if (fd < 0) {
		perror("open(/dev/stpbt)");
		return 1;
	}

	ssize_t w = write(fd, cmd, len);
	printf("write %zd/%d: %s\n", w, len, w == len ? "ok" : strerror(errno));

	struct pollfd p = { .fd = fd, .events = POLLIN };
	int r = poll(&p, 1, 2000);
	if (r <= 0) {
		printf("read: %s\n", r == 0 ? "timeout" : strerror(errno));
		close(fd);
		return 2;
	}

	unsigned char buf[260];
	ssize_t n = read(fd, buf, sizeof(buf));
	printf("read %zd:", n);
	for (i = 0; i < n && i < 32; i++)
		printf(" %02x", buf[i]);
	printf("\n");
	close(fd);
	return n > 0 ? 0 : 3;
}
