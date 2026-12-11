// SPDX-License-Identifier: GPL-2.0
/*
 * The CONNSYS stack expects the modem driver (ECCCI) to own the shared memory
 * window it reserves for firmware. Modem support is not ported yet, so provide
 * the one symbol it needs and return "no memory" instead of pulling the whole
 * modem stack into the build.
 */
#include <linux/export.h>
#include <linux/module.h>
#include <linux/io.h>
#include <linux/types.h>
#include "mt-plat/mtk_ccci_common.h"

phys_addr_t get_smem_phy_start_addr(int md_id, enum SMEM_USER_ID user_id,
				    int *size_o)
{
	if (size_o)
		*size_o = 0;
	return 0;
}
EXPORT_SYMBOL(get_smem_phy_start_addr);

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("CCCI shared-memory stub for the CONNSYS stack");
