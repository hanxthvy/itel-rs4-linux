/* fboot [bootloader|recovery|normal] - restart with a reason LK honours.
 *
 * The DT already binds syscon-reboot-mode to TOPRGU (offset 0x24), so the
 * string handed to the restart syscall becomes a register value that LK reads
 * on the next boot.  This is the way out of mainline without key combos.
 */
#include <stdio.h>
#include <sys/reboot.h>
#include <sys/syscall.h>
#include <unistd.h>

#define MAGIC1 0xfee1dead
#define MAGIC2 672274793
#define CMD_RESTART2 0xa1b2c3d4

int main(int argc, char **argv)
{
	const char *why = argc > 1 ? argv[1] : "bootloader";

	sync();
	if (syscall(SYS_reboot, MAGIC1, MAGIC2, CMD_RESTART2, why) < 0) {
		perror("fboot");
		return 1;
	}
	return 0;
}
