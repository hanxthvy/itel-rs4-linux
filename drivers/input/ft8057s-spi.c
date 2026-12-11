// SPDX-License-Identifier: GPL-2.0
/*
 * FocalTech FT8057S touchscreen over SPI, itel RS4 (S666LN).
 *
 * Protocol recovered from the vendor module focaltech_ft8057s_spi.ko:
 * every transfer starts with a 7 byte header
 *
 *	[0]     register / command
 *	[1]     0
 *	[2:4]   payload length, big endian
 *	[4:7]   0
 *
 * followed by the payload.  Writes send header+payload in one transfer, reads
 * send the header and clock the payload back in the same transfer, so the data
 * lands at offset 7 of the rx buffer.
 *
 * Bring-up stage: probe, reset, and dump raw report frames.  Coordinate
 * decoding is deliberately not guessed; `cat /sys/kernel/debug/ft8057s/raw`
 * or dmesg while a finger is on the glass tells us the real layout.
 */

#include <linux/delay.h>
#include <linux/gpio/consumer.h>
#include <linux/input.h>
#include <linux/interrupt.h>
#include <linux/module.h>
#include <linux/of.h>
#include <linux/spi/spi.h>

#define FT_HDR_LEN		7
#define FT_MAX_TOUCH		5
#define FT_REPORT_LEN		(2 + FT_MAX_TOUCH * 6)
#define FT_REG_CHIP_ID		0xa3

static int spi_mode_param = 3;
static int spi_speed_param = 8000000;
static int probe_reg = 0x90;
static int probe_len = 4;
static int poll_attempts = 30;
static int report_dumps;		/* N reads of the report register after probe */
static int report_reg = 0x00;
static int report_len = 16;
module_param_named(reports, report_dumps, int, 0644);
module_param_named(rreg, report_reg, int, 0644);
module_param_named(rlen, report_len, int, 0644);
module_param_named(poll, poll_attempts, int, 0644);
module_param_named(reg, probe_reg, int, 0644);
module_param_named(len, probe_len, int, 0644);
module_param_named(mode, spi_mode_param, int, 0644);
module_param_named(speed, spi_speed_param, int, 0644);

struct ft8057s {
	struct spi_device *spi;
	struct input_dev *input;
	struct gpio_desc *reset_gpio;
	u8 tx[FT_HDR_LEN + 64];
	u8 buf[FT_HDR_LEN + 64];	/* rx: the controller writes here */
	int last_slot;
	bool read_cmd;
};

static int ft_xfer(struct ft8057s *ts, u8 reg, void *data, size_t len,
		   size_t rx_len)
{
	/* tx and rx must not alias: spi-mt65xx can hand the buffers to the DMA
	 * engine, which would read back what it is writing. */
	struct spi_transfer xfer = {
		.tx_buf = ts->tx,
		.rx_buf = ts->buf,
		/* the vendor clocks two extra bytes past the payload */
		.len = FT_HDR_LEN + max(len, rx_len) + 2,
	};
	u8 *out = ts->buf + FT_HDR_LEN;
	int ret;

	memset(ts->tx, 0, xfer.len);
	memset(ts->buf, 0, xfer.len);
	ts->tx[0] = reg;
	if (ts->read_cmd)
		ts->tx[1] = 0xa0;
	ts->tx[2] = (len >> 8) & 0xff;
	ts->tx[3] = len & 0xff;
	if (data && len && !ts->read_cmd)
		memcpy(ts->tx + FT_HDR_LEN, data, len);

	ret = spi_sync_transfer(ts->spi, &xfer, 1);
	if (ret)
		return ret;
	if (rx_len)
		memcpy(data, out, rx_len);

	return 0;
}

static int ft_read(struct ft8057s *ts, u8 reg, void *data, size_t len)
{
	int ret;

	/* reads are marked with 0xa0 in the second header byte; writes use 0 */
	ts->read_cmd = true;
	ret = ft_xfer(ts, reg, data, len, len);
	ts->read_cmd = false;
	return ret;
}

static irqreturn_t ft8057s_irq(int irq, void *dev_id)
{
	struct ft8057s *ts = dev_id;
	u8 *p = ts->buf + FT_HDR_LEN;
	int ret;

	ret = ft_read(ts, 0x00, p, FT_REPORT_LEN);
	if (ret) {
		dev_warn_ratelimited(&ts->spi->dev, "report read failed: %d\n", ret);
		return IRQ_HANDLED;
	}

	dev_info_ratelimited(&ts->spi->dev,
			     "raw %*ph\n", FT_REPORT_LEN, p);
	return IRQ_HANDLED;
}

static int ft8057s_probe(struct spi_device *spi)
{
	struct device *dev = &spi->dev;
	struct ft8057s *ts;
	struct input_dev *input;
	u8 id[2] = {0};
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

	/* reset is ACTIVE_LOW: OUT_HIGH asserts it, 0 releases it */
	ts->reset_gpio = devm_gpiod_get(dev, "reset", GPIOD_OUT_HIGH);
	if (IS_ERR(ts->reset_gpio))
		return dev_err_probe(dev, PTR_ERR(ts->reset_gpio), "no reset gpio\n");

	/* vendor timings: reset asserted 20 ms, then released, settle 200 ms */
	msleep(20);
	gpiod_set_value_cansleep(ts->reset_gpio, 0);
	msleep(200);

	for (int i = 0; i < poll_attempts; i++) {
		ret = ft_read(ts, probe_reg, ts->buf + FT_HDR_LEN, probe_len);
		/* 0xef is what an un-ready chip returns (the bus floats high); it
		 * looked like a valid id and made the driver give up at 3 s, before
		 * the panel rail is up. Treat it as "not yet". */
		if (!ret && ts->buf[FT_HDR_LEN] != 0x00 &&
		    ts->buf[FT_HDR_LEN] != 0xff && ts->buf[FT_HDR_LEN] != 0xef)
			break;
		msleep(100);
	}
	if (ret) {
		dev_err(dev, "chip id read failed: %d\n", ret);
		return ret;
	}
	dev_info(dev, "probe reg 0x%02x raw %*ph\n", probe_reg, 16, ts->buf);
	memcpy(id, ts->buf + FT_HDR_LEN, 2);
	{
		u8 start = 0x00;
		ret = ft_xfer(ts, 0x00, &start, 1, 0);
		dev_info(dev, "work mode: %d\n", ret);
	}
	dev_info(dev, "chip id 0x%02x\n", id[0]);

	input = devm_input_allocate_device(dev);
	if (!input)
		return -ENOMEM;
	ts->input = input;
	input->name = "ft8057s-spi";
	input->id.bustype = BUS_SPI;
	input_set_abs_params(input, ABS_X, 0, 5759, 0, 0);
	input_set_abs_params(input, ABS_Y, 0, 12895, 0, 0);
	input_set_abs_params(input, ABS_PRESSURE, 0, 255, 0, 0);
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

	for (int i = 0; i < report_dumps; i++) {
		u8 rep[32] = { 0 };
		int n = report_len > (int)sizeof(rep) ? (int)sizeof(rep) : report_len;
		ret = ft_read(ts, report_reg, rep, n);
		dev_info(dev, "rep %02d hdr %*ph data %*ph\n", i, 7, ts->buf, n, rep);
		msleep(30);
	}

	spi_set_drvdata(spi, ts);
	dev_info(dev, "probed, irq %d\n", irq);
	return 0;
}

static const struct of_device_id ft8057s_of_match[] = {
	{ .compatible = "focaltech,ft8057s" },
	{ }
};
MODULE_DEVICE_TABLE(of, ft8057s_of_match);

static struct spi_driver ft8057s_driver = {
	.driver = {
		.name = "ft8057s",
		.of_match_table = ft8057s_of_match,
	},
	.probe = ft8057s_probe,
};
module_spi_driver(ft8057s_driver);

MODULE_DESCRIPTION("FocalTech FT8057S SPI touchscreen (bring-up)");
MODULE_LICENSE("GPL");
