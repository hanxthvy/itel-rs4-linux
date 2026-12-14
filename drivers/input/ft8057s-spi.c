// SPDX-License-Identifier: GPL-2.0
/*
 * FocalTech FT8057S touchscreen over SPI, itel RS4 (S666LN).
 *
 * Wire protocol (recovered from the vendor module focaltech_ft8057s_spi.ko and
 * matched against the mainline edt-ft5x06 SPI transport):
 *
 *	write: [reg, 0x00, len_hi, len_lo, 0, 0, 0, payload...]
 *	read:  [reg, 0xA0, len_hi, len_lo, 0, 0, 0, 0, ...]
 *
 * The chip answers a read with seven status bytes and then the payload, so rx
 * data starts at offset 7.  Clocking 3 bytes past the header is required: read
 * the payload any earlier and the chip returns 0x03 (the register echoed back).
 *
 * The FT8057S has no flash.  After every reset it sits in its boot ROM and
 * answers 0xef to application registers until a firmware image is written into
 * program/data RAM and started, which is what the vendor driver does at probe.
 */

#include <linux/delay.h>
#include <linux/firmware.h>
#include <linux/fs.h>
#include <linux/kthread.h>
#include <linux/sysfs.h>
#include <linux/gpio/consumer.h>
#include <linux/input.h>
#include <linux/input/mt.h>
#include <linux/interrupt.h>
#include <linux/module.h>
#include <linux/of.h>
#include <linux/spi/spi.h>
#include <linux/unaligned.h>

#define FT_HDR_LEN		4
#define FT_DUMMY_LEN		3
#define FT_RX_OFF		(FT_HDR_LEN + FT_DUMMY_LEN)
#define FT_CTRL_READ		0xa0
#define FT_MAX_TOUCH		5
#define FT_REPORT_LEN		(2 + FT_MAX_TOUCH * 6)
#define FT_REG_REPORT		0xa0
#define FT_REG_CHIP_ID		0xa3

/* boot ROM commands */
#define FT_BOOT_START		0x55
#define FT_BOOT_READ_ID		0x90
#define FT_BOOT_START_APP	0x08
#define FT_BOOT_SET_ADDR	0xad
#define FT_BOOT_WRITE		0xae
#define FT_BOOT_ECC		0xcc
#define FT_BOOT_ECC_READ	0xcd
#define FT_BOOT_ECC_FINISH	0xce
#define FT_BOOT_ECC_OK		0xa5
#define FT_BOOT_ECC_POLY	0x8408

/* firmware image layout */
#define FT_FW_INFO_OFFSET	0x100
#define FT_FW_MIN_LEN		0x120
#define FT_DRAM_BASE		0xd00000
#define FT_PACKET_LEN		(32 * 1024 - 16)
#define FT_LEN_UNIT		2

static int spi_mode_param = 3;
static int spi_speed_param = 1000000;
static int probe_reg;
static int probe_len = 8;
static int report_dumps;
static int report_reg = 0x00;
static int report_len = 32;
static int skip_fwload;
/* seconds to watch registers for changes: any register that moves while a
 * finger is on the glass is a touch register. 0 disables. */
static int hold_secs;
/* trace=1: on every touch IRQ dump the whole 256 byte register window, so a
 * finger-on/off pair can be diffed instead of guessing addresses. */
static int trace_mode;
static int poll_ms = 20;
static int poll_secs = 12;
static char *fw_name = "focaltech/ft8057s_dpt_fw.bin";
module_param_named(mode, spi_mode_param, int, 0444);
module_param_named(speed, spi_speed_param, int, 0444);
module_param_named(reg, probe_reg, int, 0444);
module_param_named(len, probe_len, int, 0444);
module_param_named(reports, report_dumps, int, 0444);
module_param_named(rreg, report_reg, int, 0444);
module_param_named(rlen, report_len, int, 0444);
module_param_named(nofw, skip_fwload, int, 0444);
module_param_named(hold, hold_secs, int, 0444);
module_param_named(trace, trace_mode, int, 0444);
module_param_named(poll_ms, poll_ms, int, 0444);
module_param_named(poll_secs, poll_secs, int, 0444);
module_param(fw_name, charp, 0444);

struct ft8057s {
	struct spi_device *spi;
	struct input_dev *input;
	struct gpio_desc *reset_gpio;
	u8 tx[FT_HDR_LEN + FT_DUMMY_LEN + 64];
	u8 buf[FT_HDR_LEN + FT_DUMMY_LEN + 64];
};

/* one full-duplex transfer: header (+ dummy) (+ payload out) in, payload back */
static int ft_xfer(struct ft8057s *ts, u8 reg, const void *data, size_t len,
		   size_t rx_len, bool read)
{
	/* tx and rx must not alias: spi-mt65xx hands the buffers to the DMA
	 * engine, which would otherwise read back what it is writing. */
	struct spi_transfer xfer = {
		.tx_buf = ts->tx,
		.rx_buf = ts->buf,
		.len = FT_RX_OFF + max(len, rx_len) + 2,
	};
	u8 hdr[FT_RX_OFF];
	int ret;

	/* packets larger than the header buffer go straight to the SPI driver */
	if (xfer.len > sizeof(ts->tx)) {
		u8 *tx = kzalloc(xfer.len, GFP_KERNEL);
		u8 *rx = kzalloc(xfer.len, GFP_KERNEL);

		if (!tx || !rx) {
			kfree(tx);
			kfree(rx);
			return -ENOMEM;
		}
		tx[0] = reg;
		if (read)
			tx[1] = FT_CTRL_READ;
		tx[2] = (len >> 8) & 0xff;
		tx[3] = len & 0xff;
		if (data && len && !read)
			memcpy(tx + FT_RX_OFF, data, len);
		xfer.tx_buf = tx;
		xfer.rx_buf = rx;
		ret = spi_sync_transfer(ts->spi, &xfer, 1);
		if (!ret && rx_len)
			memcpy((void *)data, rx + FT_RX_OFF, rx_len);
		kfree(tx);
		kfree(rx);
		return ret;
	}

	memset(hdr, 0, sizeof(hdr));
	memset(ts->tx, 0, xfer.len);
	memset(ts->buf, 0, xfer.len);
	hdr[0] = reg;
	if (read)
		hdr[1] = FT_CTRL_READ;
	hdr[2] = (len >> 8) & 0xff;
	hdr[3] = len & 0xff;
	memcpy(ts->tx, hdr, sizeof(hdr));
	if (data && len && !read)
		memcpy(ts->tx + FT_RX_OFF, data, len);

	ret = spi_sync_transfer(ts->spi, &xfer, 1);
	if (!ret && rx_len)
		memcpy((void *)data, ts->buf + FT_RX_OFF, rx_len);
	return ret;
}

static int ft_read(struct ft8057s *ts, u8 reg, void *out, size_t len)
{
	return ft_xfer(ts, reg, out, len, len, true);
}

static int ft_write(struct ft8057s *ts, u8 reg, const void *data, size_t len)
{
	return ft_xfer(ts, reg, data, len, 0, false);
}

static u16 ft_ecc(const u8 *data, u32 len)
{
	u16 ecc = 0;
	u32 i;
	int j;

	for (i = 0; i + 1 < len; i += 2) {
		ecc ^= get_unaligned_be16(data + i);
		for (j = 0; j < 16; j++)
			ecc = (ecc & 1) ? (ecc >> 1) ^ FT_BOOT_ECC_POLY : ecc >> 1;
	}
	return ecc;
}

static int ft_boot_enter(struct ft8057s *ts)
{
	u8 id[2] = { };
	int ret = -ENODEV, i;

	for (i = 0; i < 3; i++) {
		if (i) {
			gpiod_set_value_cansleep(ts->reset_gpio, 1);
			usleep_range(1000, 2000);
			gpiod_set_value_cansleep(ts->reset_gpio, 0);
		}
		msleep(8);
		if (ft_write(ts, FT_BOOT_START, NULL, 0))
			continue;
		msleep(8);
		if (ft_read(ts, FT_BOOT_READ_ID, id, sizeof(id)))
			continue;
		if (id[0] == 0x80 && id[1] == 0x57)
			return 0;
		ret = -ENODEV;
	}
	dev_err(&ts->spi->dev, "boot ROM silent, id %02x%02x\n", id[0], id[1]);
	return ret;
}

/* The boot ROM takes 32 KiB chunks at most; RAM is written in one go. */
static int ft_boot_write_ram(struct ft8057s *ts, u32 base, const u8 *data,
			     u32 len)
{
	u8 *chunk;
	u32 off, n;
	int ret = 0;

	chunk = kmalloc(FT_PACKET_LEN + FT_RX_OFF + 2, GFP_KERNEL);
	if (!chunk)
		return -ENOMEM;

	for (off = 0; off < len; off += n) {
		u8 addr[3];

		n = min(len - off, (u32)FT_PACKET_LEN);
		put_unaligned_be24(base + off, addr);
		ret = ft_write(ts, FT_BOOT_SET_ADDR, addr, sizeof(addr));
		if (ret)
			break;

		/* header and payload go out inside one spi_message so CS stays
		 * asserted across the whole packet; splitting them corrupts it */
		u8 hdr[FT_RX_OFF] = { FT_BOOT_WRITE, 0,
				      (n >> 8) & 0xff, n & 0xff, 0, 0, 0 };
		struct spi_transfer xh = { .tx_buf = hdr, .len = sizeof(hdr) };
		struct spi_transfer xd = { .tx_buf = chunk, .len = n };

		memcpy(chunk, data + off, n);
		ret = spi_sync_transfer(ts->spi, (struct spi_transfer[]){ xh, xd }, 2);
		if (ret)
			break;
	}
	kfree(chunk);
	return ret;
}

static int ft_boot_check_ecc(struct ft8057s *ts, const u8 *data, u32 len)
{
	u8 cmd[6], val[2];
	int ret, i;

	put_unaligned_be24(0, &cmd[0]);
	put_unaligned_be24(len, &cmd[3]);
	ret = ft_write(ts, FT_BOOT_ECC, cmd, sizeof(cmd));
	if (ret)
		return ret;

	usleep_range(2000, 3000);
	for (i = 0; i < 100; i++) {
		ret = ft_read(ts, FT_BOOT_ECC_FINISH, val, 1);
		if (ret)
			return ret;
		if (val[0] == FT_BOOT_ECC_OK)
			break;
		usleep_range(1000, 2000);
	}
	if (i == 100)
		return -ETIMEDOUT;

	ret = ft_read(ts, FT_BOOT_ECC_READ, val, sizeof(val));
	if (ret)
		return ret;
	if (get_unaligned_be16(val) != ft_ecc(data, len)) {
		dev_err(&ts->spi->dev, "ECC mismatch %04x != %04x\n",
			get_unaligned_be16(val), ft_ecc(data, len));
		return -EIO;
	}
	return 0;
}

/* Lengths live at 0x100 as big endian counts, each followed by its complement. */
static u32 ft_fw_len(const struct firmware *fw, unsigned int off)
{
	const u8 *info = fw->data + FT_FW_INFO_OFFSET + off;
	u16 len = get_unaligned_be16(info);

	if ((u16)(len + get_unaligned_be16(info + 2)) != 0xffff)
		return 0;
	return len * FT_LEN_UNIT;
}

static int ft_load_firmware(struct ft8057s *ts)
{
	struct device *dev = &ts->spi->dev;
	const struct firmware *fw;
	u32 pram_len, dram_len;
	u8 id = 0;
	int ret, i;

	ret = request_firmware(&fw, fw_name, dev);
	if (ret)
		return dev_err_probe(dev, ret, "no %s\n", fw_name);

	ret = -EINVAL;
	if (fw->size < FT_FW_MIN_LEN) {
		dev_err(dev, "%s too short\n", fw_name);
		goto out;
	}

	pram_len = ft_fw_len(fw, 0);
	dram_len = ft_fw_len(fw, 8);
	dev_info(dev, "%s: pram %u dram %u\n", fw_name, pram_len, dram_len);
	if (!pram_len || pram_len + dram_len > fw->size) {
		dev_err(dev, "invalid firmware layout\n");
		goto out;
	}

	ret = ft_boot_enter(ts);
	if (ret)
		goto out;

	ret = ft_boot_write_ram(ts, 0, fw->data, pram_len);
	if (!ret)
		ret = ft_boot_check_ecc(ts, fw->data, pram_len);
	if (ret) {
		dev_err(dev, "program RAM load failed: %d\n", ret);
		goto out;
	}

	if (dram_len) {
		ret = ft_boot_write_ram(ts, FT_DRAM_BASE, fw->data + pram_len,
					dram_len);
		if (!ret)
			ret = ft_boot_check_ecc(ts, fw->data + pram_len, dram_len);
		if (ret) {
			dev_err(dev, "data RAM load failed: %d\n", ret);
			goto out;
		}
	}

	ret = ft_write(ts, FT_BOOT_START_APP, NULL, 0);
	if (ret)
		goto out;

	for (i = 0; i < 30; i++) {
		msleep(10);
		if (!ft_read(ts, FT_REG_CHIP_ID, &id, 1) && id != 0xef && id != 0xff)
			break;
	}
	if (i == 30) {
		dev_err(dev, "firmware did not start (chip id %02x)\n", id);
		ret = -EIO;
		goto out;
	}
	dev_info(dev, "firmware running, chip id 0x%02x\n", id);
out:
	release_firmware(fw);
	return ret;
}

static void ft_report(struct ft8057s *ts)
{
	struct input_dev *input = ts->input;
	u8 rep[FT_REPORT_LEN] = { };
	int ret, n, i;


	ret = ft_read(ts, report_reg, rep, sizeof(rep));
	if (ret) {
		dev_warn_ratelimited(&ts->spi->dev, "report read failed %d\n", ret);
		return;
	}

	dev_info(&ts->spi->dev, "rep %*phN\n", FT_REPORT_LEN, rep);
	n = rep[1] & 0x0f;
	if (n > FT_MAX_TOUCH)
		n = FT_MAX_TOUCH;

	for (i = 0; i < FT_MAX_TOUCH; i++) {
		const u8 *t = rep + 2 + i * 6;
		bool down = i < n && (t[0] >> 6);

		input_mt_slot(input, i);
		input_mt_report_slot_state(input, MT_TOOL_FINGER, down);
		if (!down)
			continue;
		input_report_abs(input, ABS_MT_POSITION_X,
				 ((t[0] & 0x0f) << 8) | t[1]);
		input_report_abs(input, ABS_MT_POSITION_Y,
				 ((t[2] & 0x0f) << 8) | t[3]);
		input_report_abs(input, ABS_MT_PRESSURE, t[4]);
	}
	input_mt_sync_frame(input);
	input_sync(input);
}

static irqreturn_t ft8057s_irq(int irq, void *dev_id)
{
	ft_report(dev_id);
	return IRQ_HANDLED;
}


/* Watch the two plausible register windows for movement.  A touch register
 * changes while a finger is down; everything else is static.  Cheaper and more
 * honest than guessing an address out of the vendor binary. */
#define FT_SCAN_N	256
static u8 ft_scan_reg(int i)
{
	return i;
}

static void ft_scan(struct ft8057s *ts)
{
	struct device *dev = &ts->spi->dev;
	u8 first[FT_SCAN_N][8], cur[8];
	bool moved[FT_SCAN_N] = { };
	int i, pass, passes = hold_secs * 2;

	for (i = 0; i < FT_SCAN_N; i++)
		ft_read(ts, ft_scan_reg(i), first[i], 8);

	for (pass = 0; pass < passes; pass++) {
		msleep(250);
		for (i = 0; i < FT_SCAN_N; i++) {
			if (ft_read(ts, ft_scan_reg(i), cur, 8))
				continue;
			if (memcmp(cur, first[i], 8))
				moved[i] = true;
		}
	}

	for (i = 0; i < FT_SCAN_N; i++)
		if (moved[i]) {
			ft_read(ts, ft_scan_reg(i), cur, 8);
			dev_info(dev, "SCAN reg 0x%02x was %*phN now %*phN\n",
				 ft_scan_reg(i), 8, first[i], 8, cur);
		}
	dev_info(dev, "SCAN done over %d s\n", hold_secs);
}


/* The touch IRQ barely fires on this board, so capture is timer driven: sample
 * the whole 256 byte window every poll_ms and append it to a file we can scp.
 * Comparing a run with a finger down against one without shows which offsets
 * carry coordinates -- no address guessing. */
#define FT_TRACE_MAX	(600 * 256)
#define FT_WIN_LEN	256
static u8 ft_trace_buf[FT_TRACE_MAX];
static size_t ft_trace_len;
static DEFINE_MUTEX(ft_trace_lock);

static ssize_t ft_trace_read(struct file *f, struct kobject *kobj,
			     const struct bin_attribute *attr, char *buf,
			     loff_t off, size_t count)
{
	ssize_t ret;

	mutex_lock(&ft_trace_lock);
	ret = memory_read_from_buffer(buf, count, &off, ft_trace_buf,
				      ft_trace_len);
	mutex_unlock(&ft_trace_lock);
	return ret;
}

static struct bin_attribute ft_trace_attr = {
	.attr = { .name = "trace512", .mode = 0444 },
	.size = FT_TRACE_MAX,
	.read = ft_trace_read,
};

static int ft_trace_thread(void *data)
{
	struct ft8057s *ts = data;
	u8 win[FT_WIN_LEN];
	int i, n = poll_secs * 1000 / max(poll_ms, 1);

	mutex_lock(&ft_trace_lock);
	ft_trace_len = 0;
	mutex_unlock(&ft_trace_lock);

	for (i = 0; i < n && !kthread_should_stop(); i++) {
		if (ft_read(ts, report_reg, win, sizeof(win)))
			continue;
		mutex_lock(&ft_trace_lock);
		if (ft_trace_len + sizeof(win) <= FT_TRACE_MAX) {
			memcpy(ft_trace_buf + ft_trace_len, win, sizeof(win));
			ft_trace_len += sizeof(win);
		}
		mutex_unlock(&ft_trace_lock);
		msleep(poll_ms);
	}
	dev_info(&ts->spi->dev, "trace done, %d samples\n", i);
	return 0;
}

static int ft8057s_probe(struct spi_device *spi)
{
	struct device *dev = &spi->dev;
	struct ft8057s *ts;
	struct input_dev *input;
	int ret, irq;

	ts = devm_kzalloc(dev, sizeof(*ts), GFP_KERNEL);
	if (!ts)
		return -ENOMEM;
	ts->spi = spi;

	spi->mode = spi_mode_param;
	spi->bits_per_word = 8;
	spi->max_speed_hz = spi_speed_param;
	ret = spi_setup(spi);
	if (ret)
		return dev_err_probe(dev, ret, "spi_setup failed\n");

	/* vendor timings: reset asserted 20 ms, released, then settle 200 ms */
	ts->reset_gpio = devm_gpiod_get(dev, "reset", GPIOD_OUT_HIGH);
	if (IS_ERR(ts->reset_gpio))
		return dev_err_probe(dev, PTR_ERR(ts->reset_gpio), "no reset gpio\n");
	msleep(20);
	gpiod_set_value_cansleep(ts->reset_gpio, 0);
	msleep(200);

	if (!skip_fwload) {
		ret = ft_load_firmware(ts);
		if (ret)
			return ret;
	}

	input = devm_input_allocate_device(dev);
	if (!input)
		return -ENOMEM;
	ts->input = input;
	input->name = "ft8057s-touch";
	input->id.bustype = BUS_SPI;
	input_set_abs_params(input, ABS_MT_POSITION_X, 0, 5759, 0, 0);
	input_set_abs_params(input, ABS_MT_POSITION_Y, 0, 12895, 0, 0);
	input_set_abs_params(input, ABS_MT_PRESSURE, 0, 255, 0, 0);
	ret = input_mt_init_slots(input, FT_MAX_TOUCH, INPUT_MT_DIRECT);
	if (ret)
		return dev_err_probe(dev, ret, "slots failed\n");
	input_set_capability(input, EV_KEY, BTN_TOUCH);

	ret = input_register_device(input);
	if (ret)
		return dev_err_probe(dev, ret, "input_register failed\n");

	irq = spi->irq;
	if (irq < 0)
		return dev_err_probe(dev, irq, "no irq\n");
	ret = devm_request_threaded_irq(dev, irq, NULL, ft8057s_irq,
					IRQF_ONESHOT | IRQF_TRIGGER_FALLING,
					"ft8057s", ts);
	if (ret)
		return dev_err_probe(dev, ret, "irq request failed\n");

	if (probe_reg) {
		u8 raw[32] = { };

		ft_read(ts, probe_reg, raw, min(probe_len, (int)sizeof(raw)));
		dev_info(dev, "reg 0x%02x raw %*phN\n", probe_reg, probe_len, raw);
	}
	for (int i = 0; i < report_dumps; i++) {
		u8 rep[256] = { };

		ft_read(ts, report_reg, rep, min(report_len, (int)sizeof(rep)));
		dev_info(dev, "rep %02d %*phN\n", i, report_len, rep);
		msleep(30);
	}

	if (hold_secs)
		ft_scan(ts);
	if (trace_mode) {
		struct task_struct *t;

		device_remove_bin_file(dev, &ft_trace_attr);
		device_create_bin_file(dev, &ft_trace_attr);
		t = kthread_run(ft_trace_thread, ts, "ft-trace");
		if (IS_ERR(t))
			dev_err(dev, "trace thread failed\n");
	}

	dev_info(dev, "probed, irq %d\n", irq);
	return 0;
}

static const struct of_device_id ft8057s_of_match[] = {
	{ .compatible = "focaltech,ft8057s" },
	{ }
};
MODULE_DEVICE_TABLE(of, ft8057s_of_match);

static struct spi_driver ft8057s_driver = {
	.probe = ft8057s_probe,
	.driver = {
		.name = "ft8057s-spi",
		.of_match_table = ft8057s_of_match,
	},
};
module_spi_driver(ft8057s_driver);

MODULE_DESCRIPTION("FocalTech FT8057S SPI touchscreen");
MODULE_LICENSE("GPL");
