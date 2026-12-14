// SPDX-License-Identifier: GPL-2.0
/* mt6358_isink: poke the PMIC ISINK enable bit (the LCD backlight sink).
 *
 * /proc/mt6358_isink  read  = "isink_en=0x%x con0=0x%x con1=0x%x"
 *                     write "0" | "1"  -> clear/set CH0_EN
 * Addresses from the vendor upmu_hw.h (MT6358_PMIC_BASE + 0x1f0a/0x1f10).
 */
#include <linux/module.h>
#include <linux/of.h>
#include <linux/of_platform.h>
#include <linux/platform_device.h>
#include <linux/proc_fs.h>
#include <linux/regmap.h>
#include <linux/seq_file.h>
#include <linux/uaccess.h>

#define ISINK0_CON1		0x1f0a
#define ISINK_EN_CTRL		0x1f10
#define ISINK_CH0_EN		BIT(1)
#define ISINK_CH1_EN		BIT(0)

static struct regmap *pmic;

static int isink_show(struct seq_file *m, void *v)
{
	unsigned int en = 0, con0 = 0, con1 = 0;

	if (!pmic)
		return -ENODEV;
	regmap_read(pmic, ISINK_EN_CTRL, &en);
	regmap_read(pmic, 0x1f08, &con0);
	regmap_read(pmic, ISINK0_CON1, &con1);
	seq_printf(m, "isink_en=0x%04x con0=0x%04x con1=0x%04x\n", en, con0, con1);
	return 0;
}

static int isink_open(struct inode *i, struct file *f)
{
	return single_open(f, isink_show, NULL);
}

static ssize_t isink_write(struct file *f, const char __user *buf,
			   size_t n, loff_t *pos)
{
	char b[8];
	unsigned int en;
	int ret;

	if (!pmic)
		return -ENODEV;
	if (n > sizeof(b) - 1)
		n = sizeof(b) - 1;
	if (copy_from_user(b, buf, n))
		return -EFAULT;
	b[n] = 0;

	switch (b[0]) {
	case '0':
		ret = regmap_update_bits(pmic, ISINK_EN_CTRL,
					 ISINK_CH0_EN | ISINK_CH1_EN, 0);
		break;
	case '1':
		ret = regmap_update_bits(pmic, ISINK_EN_CTRL,
					 ISINK_CH0_EN, ISINK_CH0_EN);
		break;
	default:
		return -EINVAL;
	}
	if (ret)
		return ret;
	regmap_read(pmic, ISINK_EN_CTRL, &en);
	pr_info("mt6358_isink: en=0x%04x\n", en);
	return n;
}

static const struct proc_ops isink_fops = {
	.proc_open = isink_open,
	.proc_read = seq_read,
	.proc_lseek = seq_lseek,
	.proc_release = single_release,
	.proc_write = isink_write,
};

static int __init isink_init(void)
{
	struct device *dev;

	/* the MT6397/MT6358 mfd child of the pwrap bridge owns the regmap */
	static const char *const names[] = {
		"10026000.pmic-wrapper",
		"10026000.pmic-wrapper:pmic",
	};
	int i;

	for (i = 0; i < ARRAY_SIZE(names) && !pmic; i++) {
		dev = bus_find_device_by_name(&platform_bus_type, NULL, names[i]);
		if (!dev)
			continue;
		pmic = dev_get_regmap(dev, NULL);
		put_device(dev);
	}
	if (!pmic)
		return -EPROBE_DEFER;

	proc_create("mt6358_isink", 0600, NULL, &isink_fops);
	pr_info("mt6358_isink: ready\n");
	return 0;
}

static void __exit isink_exit(void)
{
	remove_proc_entry("mt6358_isink", NULL);
}

module_init(isink_init);
module_exit(isink_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("MT6358/MT6366 ISINK enable poke for the s666ln backlight");
