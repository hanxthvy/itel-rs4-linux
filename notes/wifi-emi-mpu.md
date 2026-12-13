# Wi-Fi: where the CONNSYS power-on actually stops

Measured on the device, Dec 13 session. Every claim below has the probe that
produced it; nothing here is carried over from another SoC's port.

## The symptom

    EMI verify soc2_2_ram_mcu_1d_1_hdr.bin: wrote 0x3420d047 read 0x00000000
    EMI verify soc2_2_ram_wifi_1d_1_hdr.bin: wrote 0xa0020f46 read 0x00000000
    EMI verify soc2_2_ram_bt_1d_1_hdr.bin: wrote 0x00049df0 read 0x00000000

All three ROM patch images read back zero immediately after
`osal_memcpy_toio()`. Everything downstream follows: the MCU never reaches ROM
idle (`consys_polling_goto_idle: CONSYS MCU not in ROM idle, continuing anyway`,
then power-on returns -7), and BTIF TX DMA never opens (`btif tx dma is not
allowed`, `stp btif write fail, written(0)`).

## What the probes ruled in, and out

`drivers/misc/emi_probe` (built as a module, `insmod` returns -EINVAL on purpose
so it only runs once) did write/read pairs over ioremap:

    emiprobe: connsys-emi 7e000000 wrote deadbeef read 00000000
    emiprobe: connsys-emi+17 7e170000 wrote feedface read 00000000
    emiprobe: wifi-pool bf000000 wrote cafebabe read cafebabe
    emiprobe: consys-reg 18002000 wrote 12345678 read 00008a00

Ordinary ioremap writes work on this kernel, and only the CONNSYS EMI window
swallows them.

The remapping is *not* the problem:

    emiprobe: connsys-remap 0x10001380=00007e00

`0x10001380` is `topckgen + CONSYS_EMI_MAPPING_OFFSET (0x380)`; bits 20:4 hold
`gConEmiPhyBase >> 20 == 0x7e0`, so the AP window really is `0x7e000000`, and
CONNSYS reads through `0xf0088000` as documented. Both sides agree on the base.

The EMI MPU hypothesis is **dead**. `mt6789.c` does own a writer
(`consys_emi_mpu_set_region_protection()`, at `0x10226100 + 23*4`) and
`emi_mng_init()` never calls it on this build — the conninfra ops pointer is
NULL because that object is not linked into `wmt_drv`. Calling it from
`consys_hw_power_ctrl(true)` printed:

    emi_mpu: region 23 = 0x3e00..0x3e4e (AP+CONN no protection)

and changed nothing: the read-back stayed zero. A direct scan of both
`0x10222000` and `0x10226100` then read **zero for all 32 regions**, including
the one just written — impossible for a live EMI MPU, since the bootloader
leaves ports configured. The base address taken from the Q25 port is wrong for
MT6789, so that function writes into nothing. The call was reverted; do not
re-add it until the base is measured.

`/dev/mem` cannot help here: reads of the window return `Bad address`, so the
framebuffer-cache trick used for the display early-peek does not apply.

## Dead ends, recorded so nobody repeats them

- `device/lk.dtb` is not a devicetree (all `0xff`, no `0xd00dfeed`).
- `device/lk.img` is a packed bootloader: seven zlib candidates, none
  decompress, and no `emi`/`mpu`/`consys` string survives in plaintext, so the
  MPU base cannot be carved out by hand.
- `/root/projects/s666ln-linux/work/vendor_boot_b.img` has a dtbo header at
  667648 whose `dt_entries_offset` is 32 but `dt_size_values` is 1: the blob is
  truncated, and no entry can be extracted.
- `vendor_dlkm.img` keeps only the `"emi-addr"` *property name*; the value
  lives in the dtbo, which is the file that is missing.

## What would settle it

In order of usefulness:

1. `dtbo.img` or an intact `vendor_boot` from either slot — carries the vendor
   `emi-addr`/`emi-size` for `consys@18002000` and pins the window.
2. On stock Android (slot b still has a stock boot image): `busybox devmem`
   around `0x10226000`..`0x10226400`, which gives both the real MPU base and
   the region number CONNSYS uses.
3. A dump of the CONNSYS EMI window from Android with Wi-Fi up, to compare
   against `0x7e000000` — it may not be the same physical window at all.

Until one of those exists, the honest state is: the stack loads, the A-die
answers, hardware init plus clock and PMIC sequencing run, the remap is
correct, and the only failure is the AP's access to the EMI window — exactly
the piece Android's bootloader configures and the Q25 chain does not.
