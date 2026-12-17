// SPDX-License-Identifier: GPL-2.0
/*
 * fs15xx.c - driver minimal amplifier speaker FourSemi FS15xx/FS1599
 *
 * itel RS4 (S666LN / MT6789) memakai amplifier speaker FourSemi di i2c4 0x34
 * (dan i2c7 0x35 untuk speaker kedua). Vendor punya driver sendiri
 * ("foursemi,fs15xx") yang tidak ada di mainline, akibatnya kartu suara
 * mediatek,mt6789-mt6366-sound tidak pernah bisa mengikat link "Speaker Codec":
 * tanpa komponen codec, backend I2S3 tidak pernah dijalankan, jadi amplifier
 * tidak menerima data I2S dan speaker tetap bisu walau register-nya bisa
 * ditulis dari userspace.
 *
 * Driver ini sengaja minimal: satu DAI playback, satu widget output, dan
 * menyalakan amplifier (pin enable + register 0x0e = 0x0300) saat stream
 * dimulai. Tidak ada DSP, EQ, atau proteksi - itu pekerjaan driver vendor.
 */
#include <linux/i2c.h>
#include <linux/module.h>
#include <linux/regmap.h>
#include <linux/gpio/consumer.h>
#include <linux/delay.h>
#include <linux/of.h>
#include <sound/soc.h>
#include <sound/soc-dai.h>
#include <sound/soc-component.h>

#define FS15XX_REG_STATE	0x0e
#define FS15XX_STATE_ON		0x0300

struct fs15xx_priv {
	struct device *dev;
	struct regmap *regmap;
	struct gpio_desc *enable;
	bool powered;
};

static int fs15xx_set_power(struct fs15xx_priv *priv, bool on)
{
	int ret;

	if (priv->powered == on)
		return 0;

	if (on) {
		/* Enable dulu, beri waktu chip bangun, baru unmute. */
		gpiod_set_value_cansleep(priv->enable, 1);
		msleep(30);
		ret = regmap_write(priv->regmap, FS15XX_REG_STATE,
				   FS15XX_STATE_ON);
	} else {
		ret = regmap_write(priv->regmap, FS15XX_REG_STATE, 0x0000);
		gpiod_set_value_cansleep(priv->enable, 0);
	}
	if (ret)
		return ret;

	priv->powered = on;
	return 0;
}

static int fs15xx_dai_hw_params(struct snd_pcm_substream *substream,
				struct snd_pcm_hw_params *params,
				struct snd_soc_dai *dai)
{
	struct snd_soc_component *c = dai->component;
	struct fs15xx_priv *priv = snd_soc_component_get_drvdata(c);

	return fs15xx_set_power(priv, true);
}

static int fs15xx_dai_trigger(struct snd_pcm_substream *substream, int cmd,
			      struct snd_soc_dai *dai)
{
	struct snd_soc_component *c = dai->component;
	struct fs15xx_priv *priv = snd_soc_component_get_drvdata(c);

	switch (cmd) {
	case SNDRV_PCM_TRIGGER_START:
	case SNDRV_PCM_TRIGGER_RESUME:
		return fs15xx_set_power(priv, true);
	case SNDRV_PCM_TRIGGER_STOP:
	case SNDRV_PCM_TRIGGER_SUSPEND:
		return fs15xx_set_power(priv, false);
	}
	return 0;
}

static const struct snd_soc_dai_ops fs15xx_dai_ops = {
	.hw_params = fs15xx_dai_hw_params,
	.trigger = fs15xx_dai_trigger,
};

static struct snd_soc_dai_driver fs15xx_dai = {
	.name = "fs15xx-aif",
	.playback = {
		.stream_name = "Speaker Playback",
		.channels_min = 1,
		.channels_max = 2,
		.rates = SNDRV_PCM_RATE_8000_192000,
		.formats = SNDRV_PCM_FMTBIT_S16_LE | SNDRV_PCM_FMTBIT_S24_LE
			 | SNDRV_PCM_FMTBIT_S32_LE,
	},
	.ops = &fs15xx_dai_ops,
};

static const struct snd_soc_dapm_widget fs15xx_widgets[] = {
	SND_SOC_DAPM_OUTPUT("SPK"),
};

static const struct snd_soc_dapm_route fs15xx_routes[] = {
	{ "SPK", NULL, "Speaker Playback" },
};

static const struct snd_soc_component_driver fs15xx_component = {
	.name = "fs15xx",
	.dapm_widgets = fs15xx_widgets,
	.num_dapm_widgets = ARRAY_SIZE(fs15xx_widgets),
	.dapm_routes = fs15xx_routes,
	.num_dapm_routes = ARRAY_SIZE(fs15xx_routes),
};

static const struct regmap_config fs15xx_regmap = {
	.reg_bits = 8,
	.val_bits = 8,
	.max_register = 0xff,
	.cache_type = REGCACHE_NONE,
};

static int fs15xx_i2c_probe(struct i2c_client *client)
{
	struct fs15xx_priv *priv;

	priv = devm_kzalloc(&client->dev, sizeof(*priv), GFP_KERNEL);
	if (!priv)
		return -ENOMEM;

	priv->dev = &client->dev;
	priv->regmap = devm_regmap_init_i2c(client, &fs15xx_regmap);
	if (IS_ERR(priv->regmap))
		return dev_err_probe(&client->dev, PTR_ERR(priv->regmap),
				     "regmap init gagal\n");

	/*
	 * Pin enable: DTBO vendor memakai extamp_gpio = GPIO151. Diambil lewat
	 * "enable-gpios" supaya tidak ada gpioset liar yang menahan pin.
	 */
	priv->enable = devm_gpiod_get_optional(&client->dev, "enable",
					       GPIOD_OUT_HIGH);
	if (IS_ERR(priv->enable))
		return dev_err_probe(&client->dev, PTR_ERR(priv->enable),
				     "gpio enable tidak valid\n");

	/*
	 * Nyalakan dan unmute saat probe, bukan saat stream DAI amp dibuka.
	 * Di board ini data ke amplifier datang dari jalur LoudSPK PMIC
	 * (DACL -> HPL Mux -> LINEOUT HSSPK), jadi DAI fs15xx tidak pernah
	 * dipakai; kalau enable ditunda sampai hw_params DAI, pin tetap LOW
	 * dan amplifier bisu sepanjang waktu.
	 */
	/*
	 * Jangan menulis register apa pun di sini. Register chip ini 8-bit dan
	 * nilai "unmute" vendor tidak diketahui; percobaan menulis 0x0300
	 * dengan val_bits 16 justru menimpa dua register sekaligus. Yang
	 * terbukti perlu hanyalah pin enable HIGH - dengan GPIO menyala dan
	 * I2S3 berjalan, chip memakai setelan default-nya.
	 */
	msleep(30);
	priv->powered = true;

	i2c_set_clientdata(client, priv);

	return devm_snd_soc_register_component(&client->dev, &fs15xx_component,
					       &fs15xx_dai, 1);
}

static const struct of_device_id fs15xx_of_match[] = {
	{ .compatible = "foursemi,fs15xx" },
	{}
};
MODULE_DEVICE_TABLE(of, fs15xx_of_match);

static const struct i2c_device_id fs15xx_i2c_id[] = {
	{ "fs15xx" },
	{}
};
MODULE_DEVICE_TABLE(i2c, fs15xx_i2c_id);

static struct i2c_driver fs15xx_i2c_driver = {
	.driver = {
		.name = "fs15xx",
		.of_match_table = fs15xx_of_match,
	},
	.probe = fs15xx_i2c_probe,
	.id_table = fs15xx_i2c_id,
};
module_i2c_driver(fs15xx_i2c_driver);

MODULE_DESCRIPTION("FourSemi FS15xx speaker amplifier (minimal)");
MODULE_LICENSE("GPL");
