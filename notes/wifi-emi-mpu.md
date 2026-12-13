# Wi-Fi: the CONNSYS EMI window is 0x7d000000, not 0x7e000000

Measured on the device, Dec 13 session. Every claim below came from a probe or a
log line; the earlier MPU theory is dead and was removed.

## The fix that worked

`emi-addr = <0x7e000000>` was wrong. That value is mt8781 (Q25) heritage, not
this board's window. The real one is in the Android `mblock` table, still
readable in the `expdb` partition:

    mblock-R[32].start: 0x7d000000, size: 0x500000, name: consys_emi_reserved

Changing the DT (`consys_emi@7e000000` -> `@7d000000`, `emi-addr` likewise) made
the ROM patch land:

    EMI verify soc2_2_ram_mcu_1d_1_hdr.bin:  wrote 0x3420d047 read 0x3420d047
    EMI verify soc2_2_ram_wifi_1d_1_hdr.bin: wrote 0xa0020f46 read 0xa0020f46
    EMI verify soc2_2_ram_bt_1d_1_hdr.bin:   wrote 0x00049df0 read 0x00049df0

Before the change all three read back `0x00000000`. After it: HW version id
`0x6789`, `load for patch frag` passes, `WMT-CORE: SW Rst succeed`. Direct probes
agree — `0x7d000000`, `+0x170000`, `+0x2a0000` round-trip, and their original
contents read back as `0x3420d047`, `0x00049df0`, `0xa0020f46`: exactly the patch
words the old window had been silently dropping.

A wrong window address explains everything the earlier session could not:
`/dev/mem` "Bad address", ioremap writes vanishing, MPU registers reading zero.
They were never the blockers — the AP was writing 16 MB outside the window.

## Second, separate bug: the driver probes before the chip is on

    [wlan][237]wlanProbe:(INIT ERROR) wlanProbe: probe failed, reason:3

`reason:3` is `BUS_SET_IRQ_FAIL` in `wlanOnAtReset()`'s enum, at 5.19 s — before
CONNSYS power-on, because udev autoloads `wlan_drv_gen4m_6789` from the
`18000000.wifi` platform device. Reloading it *after* power-on works:

    axiCsrIoremap: CSRBaseAddress ioremap region 0x100000 @ 0x18000000
    _init_resv_mem: MPU-in-lk gWifiRsvMemSize: 0x600000
    wlan 18000000.wifi: assigned reserved memory node wifi@bf000000
    axiAllocHifMem: pucRsvMemBase[0xbf000000]
    mtk_axi_probe: mtk_axi_probe() done, ret: 0
    initWlan::End

So the load order wants to be WMT stack -> power-on -> gen4m, with gen4m
blacklisted from udev autoload (it cannot succeed earlier). Not wired up yet.

## Third stage, where it currently stops

`echo 1 > /dev/wmtWifi` now reaches the MCU, and the MCU faults:

    <EXCEPTION>, id=0x8 IDLE, isr=0x0, irq=0x16, lr=0x21F8A, ipc=0x21FE2, eva=0x21FE2
    [STP] stp_tx_timeout_handler:[W] Starting coredump, skip tx retry

Immediately before it:

    [wlan][235]kalSetEmiMpuProtection:(SW4 WARN) EMI MPU function is not defined
    [WMT-CONSYS-HW][I]consys_set_mcif_emi_mpu_protection:Setup region 23 for domain 0 as SEC_R_NSEC_R

`kalSetEmiMpuProtection` is a stub in this build (conninfra EMI ops not linked),
so WLAN cannot protect its own buffer; instead the CONNSYS side sets region 23 to
`SEC_R_NSEC_R` as WiFi comes up. The fault is at `eva=0x21FE2` inside what the log
calls `Patch` memory — i.e. inside the firmware image the AP just wrote. Next
question: does that region-23 protection cut the MCU off from its own patch area,
and what does the coredump say. Not investigated.

## Dead ends, recorded so nobody repeats them

- **Do not** reuse an MPU base from another SoC's port. `0x10226100` and
  `0x10222000` both read zero for all 32 regions on this chip; MTK programs the
  EMI MPU through ATF/SMC, not over the AP's register bus. That is also why the
  `consys_emi_mpu_set_region_protection()` call was reverted — it wrote nowhere.
- `device/lk.dtb` is not a devicetree (all `0xff`, no `0xd00dfeed`).
- `device/lk.img` carries no plaintext MPU base: seven zlib candidates, none
  decompress, no `emi`/`mpu`/`consys` strings survive.
- `vendor_boot_b.img` has a dtbo header at 667648 with `dt_size_values = 1`:
  truncated, no entry extractable.
- **Never** blind-write across `0x70000000..0x80000000` to hunt for a window. One
  such scan reset the phone. Only write addresses already known to be ours.
- `kalSetEmiMpuProtection` printing "function is not defined" is expected in this
  build, not a symptom to chase on its own.
- The `0x7e000000` value appears in `topckgen` remap reads
  (`0x10001380 = 0x7e00`) because the driver programs the remap *from* the DT
  value; it agreeing with the DT proves nothing about the address being right.

## Resolved: the two things that were left

Both were load-order, not silicon.

`wlan_drv_gen4m_6789` probes the CONNSYS register block on insmod, so it has to be
loaded after power-on. udev was autoloading it from the `18000000.wifi` platform
device at 5 s, before power-on, and that failed probe left the HAL broken: the
next `wlanAdapterStart` reported `Fail reason: 5` = `RAM_CODE_DOWNLOAD_FAIL`, and
the WiFi enable then ended in `WMT turn on WIFI fail!`. Blacklisting it and
loading it in `boot/wifi-up` between `wmt-init --no-wifi` and
`wmt-init --wifi-only` gives a clean probe and a working enable.

`wpa_supplicant` must run with `-Dnl80211`. With `-Dwext` the scan works, the AP
is visible, and it never associates.

Also confirmed and worth not re-investigating:

- `consys_set_mcif_emi_mpu_protection()` in `mt6789.c` is a stub — the real call
  is commented out — so the `Setup region 23 ... SEC_R_NSEC_R` line is a log
  statement, not a cause.
- `wifi@bf000000` is correct: `expdb` mblock R[33] is
  `shared-dma-pool_wifi-reserve-memory_dma, 0xbf000000, 0x600000`.
- The old `0x7e000000` window sat inside `tee-secmem` (R[17], 0x7de00000
  +0x800000), which is why writes there vanished.
- The `<EXCEPTION> ... eva=0x21FE2` dump appears *after* `wmt_ctrl_trg_assert`,
  i.e. it is the host forcing an assert on an already-failed enable, not a crash
  that causes the failure.
- BT works over `/dev/stpbt` the whole time (`HCI_Reset` -> `04 0e 04 01 03 0c 00`),
  so WMT core / MCU / ROM patch / A-die / DCXO were never the problem.

Result: `wlanProbe: probe success, feature set: 0x8488141a`,
`Enabled Wi-Fi (/dev/wmtWifi '1'): 1`, wlan0 up with its real MAC, associated to
the AP, DHCP lease obtained, `ping 1.1.1.1` replies.
