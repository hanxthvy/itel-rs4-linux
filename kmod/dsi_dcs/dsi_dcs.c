// SPDX-License-Identifier: GPL-2.0
/* dsi_dcs: push raw MIPI DCS commands into the live panel.
 *
 *   echo "51 00 00" > /proc/dsi_dcs
 *
 * Used to prove which DCS opcode actually controls the s666ln backlight
 * (0x51 WRDISBV per the vendor DT led_mode=4 theory, or nothing at all).
 */
#include <linux/delay.h>
#include <linux/module.h>
#include <linux/of.h>
#include <linux/proc_fs.h>
#include <linux/uaccess.h>
#include <drm/drm_mipi_dsi.h>

static struct mipi_dsi_device *dsi;

static ssize_t dcs_write(struct file *f, const char __user *ubuf, size_t n, loff_t *pos)
{
	char buf[128];
	u8 cmd[32];
	int len = 0, val, i = 0, used;
	ssize_t ret;

	if (n > sizeof(buf) - 1)
		n = sizeof(buf) - 1;
	if (copy_from_user(buf, ubuf, n))
		return -EFAULT;
	buf[n] = 0;
	if (!dsi)
		return -ENODEV;

	while (i < (int)n && len < (int)sizeof(cmd)) {
		if (sscanf(buf + i, "%x%n", &val, &used) != 1)
			break;
		cmd[len++] = (u8)val;
		i += used;
	}
	if (!len)
		return -EINVAL;

	ret = mipi_dsi_dcs_write_buffer(dsi, cmd, len);
	pr_info("dsi_dcs: %d byte(s), ret=%zd\n", len, ret);
	return n;
}

static const struct proc_ops dcs_fops = {
	.proc_write = dcs_write,
};

static int __init dsi_dcs_init(void)
{
	struct device *dev;

	dev = bus_find_device_by_name(&mipi_dsi_bus_type, NULL, "14013000.dsi.0");
	if (!dev)
		return -EPROBE_DEFER;
	dsi = to_mipi_dsi_device(dev);
	put_device(dev);

	proc_create("dsi_dcs", 0200, NULL, &dcs_fops);
	pr_info("dsi_dcs: ready (%s)\n", dsi->name);
	return 0;
}

static void __exit dsi_dcs_exit(void)
{
	remove_proc_entry("dsi_dcs", NULL);
}

module_init(dsi_dcs_init);
module_exit(dsi_dcs_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Raw MIPI DCS writer for the s666ln panel");
