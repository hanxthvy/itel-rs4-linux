# Wi-Fi: why the CONNSYS power-on fails

State as of the Dec 13 session: the stack loads, CONNSYS hardware init runs, the
A-die answers `0x6631`, and the ROM patch download *appears* to succeed. It does
not. The evidence is a single line from `wmt_ic_soc.c`:

    EMI verify soc2_2_ram_mcu_1d_1_hdr.bin: wrote 0x3420d047 read 0x00000000

All three images (mcu, wifi, bt) read back zero right after
`osal_memcpy_toio()`. Everything after that is consequence: the MCU never
reaches ROM idle (`consys_polling_goto_idle` reports
`CONSYS MCU not in ROM idle, continuing anyway`, then power-on returns -7),
and BTIF TX DMA is never allowed (`btif tx dma is not allowed`,
`stp btif write fail, written(0)`).

`/dev/mem` reads of the CONNSYS window are refused (`Bad address`), so the
framebuffer cache trick used earlier cannot answer this. The kernel side decides:

- The EMI MPU region covering `0x7e000000..0x7e4fffff` is region 23,
  programmed at `0x10226100 + 23*4` (SA/EA) and `+0x200`/`+0x300` (APC),
  with `start = (pa >> 16) - 0x4000`, `end = ((pa+size-1) >> 16) - 0x4001`.
  On Android the bootloader sets this; the Q25 boot chain does not.
- Only `mt6789.c:consys_emi_mpu_set_region_protection()` writes it. The
  conninfra copy (`emi_mng_init()` -> `consys_ic_emi_mpu_set_region_protection`)
  is not linked into `wmt_drv` and read `NULL` ops at power-on, which is why
  nothing was ever programmed. MediaTek's own ports have the same shape; the
  mt6765 port hit the identical problem and it was the AP+CONN APC bits that
  mattered (see the ozobot mt6765 commit, "consys_emi_mpu_set_region_protection
  ... the whole thing was a no-op").
- Fix: call the writer from `consys_hw_power_ctrl(true)` in the MT6789 platform
  ops, immediately before `consys_emi_set_remapping_reg()`.

If the read-back is still zero after that, the next suspects in order are the
EMI remapping (CONN reads `0xf0088000`, AP writes `0x7e000000`, mapping only
enabled by `consys_cr_remapping`), then the MPU region number (23 is taken from
the vendor port, not measured).
