/* devmem-lite: peek/poke a physical address through /dev/mem.
 *   devmem <addr> [value]   (hex ok)  -- no value = read 32 bits
 */
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/mman.h>
#include <unistd.h>

#define PAGE 4096

int main(int argc, char **argv)
{
	if (argc < 2) {
		fprintf(stderr, "usage: %s <addr> [value]\n", argv[0]);
		return 1;
	}
	unsigned long a = strtoul(argv[1], NULL, 0);
	unsigned long off = a & (PAGE - 1), base = a & ~(unsigned long)(PAGE - 1);
	int fd = open("/dev/mem", (argc > 2 ? O_RDWR : O_RDONLY) | O_SYNC);
	volatile unsigned *p;

	if (fd < 0) {
		perror("/dev/mem");
		return 1;
	}
	p = mmap(NULL, PAGE, (argc > 2 ? PROT_READ | PROT_WRITE : PROT_READ),
		 MAP_SHARED, fd, base);
	if (p == MAP_FAILED) {
		perror("mmap");
		return 1;
	}
	p = (volatile unsigned *)((char *)p + off);
	if (argc > 2) {
		p[0] = strtoul(argv[2], NULL, 0);
		printf("%08lx <- %08lx\n", a, (unsigned long)p[0]);
	} else {
		printf("%08lx = %08lx\n", a, (unsigned long)p[0]);
	}
	return 0;
}
