// SPDX-License-Identifier: GPL-2.0
/*
 * conninfra shim for the s666ln bring-up.
 *
 * On this device the CONNSYS power/EMI manager that actually runs is wmt_drv
 * (compiled from connectivity/common). The vendored conninfra.ko cannot probe
 * alongside it -- both want the "mediatek,mt6789-consys" node, and the loser
 * never initialises the chip, so conninfra_core_pre_cal_blocking spins forever
 * (ret=1) while Bluetooth waits inside bt_open().
 *
 * btmtkbtif_unify only needs seven conninfra_* symbols, all of them
 * bookkeeping around a power state that wmt_drv already owns. Exporting benign
 * versions keeps Bluetooth on the same power rail as WiFi instead of fighting
 * for it.
 *
 * Replace this with the real conninfra once wmt_drv stops carrying its own copy
 * of the CONNSYS init code.
 */
#include <linux/kernel.h>
#include <linux/module.h>
#include <linux/types.h>

#include "conninfra.h"

/* Provided by wmt_drv on this platform. */
extern int mtk_wcn_wmt_func_on(unsigned int type);
extern int mtk_wcn_wmt_func_off(unsigned int type);
#define WMTDRV_TYPE_BT 0

static struct sub_drv_ops_cb *g_bt_cb;

void conninfra_get_phy_addr(phys_addr_t *addr, unsigned int *size)
{
	if (addr)
		*addr = 0;
	if (size)
		*size = 0;
}

int conninfra_pwr_on(enum consys_drv_type drv_type)
{
	/* wmt_drv owns the CONNSYS power rail here, so route the request
	 * through its combo-control API instead of touching registers ourselves.
	 */
	if (drv_type == CONNDRV_TYPE_BT) {
		/* wmt returns MTK_WCN_BOOL (1 = ok); conninfra returns 0 = ok. */
		int ret = mtk_wcn_wmt_func_on(WMTDRV_TYPE_BT);

		pr_info("conninfra_shim: wmt_func_on(BT) ok=%d\n", ret);
		return ret ? 0 : -EIO;
	}
	return 0;
}

int conninfra_pwr_off(enum consys_drv_type drv_type)
{
	if (drv_type == CONNDRV_TYPE_BT)
		return mtk_wcn_wmt_func_off(WMTDRV_TYPE_BT) ? 0 : -EIO;
	return 0;
}

int conninfra_reg_readable(void)
{
	return 1;
}

int conninfra_is_bus_hang(void)
{
	return 0;
}

int conninfra_trigger_whole_chip_rst(enum consys_drv_type drv, char *reason)
{
	pr_warn("conninfra_shim: chip reset ignored (%s)\n", reason ? reason : "?");
	return 0;
}

int conninfra_sub_drv_ops_register(enum consys_drv_type drv_type,
				   struct sub_drv_ops_cb *cb)
{
	pr_info("conninfra_shim: sub_drv_ops_register type=%d\n", drv_type);
	if (drv_type == CONNDRV_TYPE_BT)
		g_bt_cb = cb;
	return 0;
}

int conninfra_sub_drv_ops_unregister(enum consys_drv_type drv_type)
{
	if (drv_type == CONNDRV_TYPE_BT)
		g_bt_cb = NULL;
	return 0;
}

EXPORT_SYMBOL(conninfra_get_phy_addr);
EXPORT_SYMBOL(conninfra_pwr_on);
EXPORT_SYMBOL(conninfra_pwr_off);
EXPORT_SYMBOL(conninfra_reg_readable);
EXPORT_SYMBOL(conninfra_is_bus_hang);
EXPORT_SYMBOL(conninfra_trigger_whole_chip_rst);
EXPORT_SYMBOL(conninfra_sub_drv_ops_register);
EXPORT_SYMBOL(conninfra_sub_drv_ops_unregister);

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("MediaTek conninfra shim (s666ln bring-up)");
