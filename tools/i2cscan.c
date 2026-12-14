/* i2cscan: list addresses that ACK on the given bus, read-only probe. */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/ioctl.h>
#include <unistd.h>
#include <linux/i2c.h>
#include <linux/i2c-dev.h>

int main(int argc, char **argv)
{
	if (argc < 2) {
		fprintf(stderr, "usage: %s /dev/i2c-N\n", argv[0]);
		return 1;
	}
	int fd = open(argv[1], O_RDWR);
	unsigned char b;

	if (fd < 0) {
		perror(argv[1]);
		return 1;
	}
	printf("%s:", argv[1]);
	for (int a = 0x08; a < 0x78; a++) {
		if (ioctl(fd, I2C_SLAVE, a) < 0)
			continue;
		if (read(fd, &b, 1) == 1)
			printf(" %02x", a);
	}
	printf("\n");
	close(fd);
	return 0;
}
