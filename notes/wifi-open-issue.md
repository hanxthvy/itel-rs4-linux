# CONNSYS WiFi: calibration_table fail(-1) after ROM patch, MT6789 / MT6631

Status: **blocked, reproducible**. Void Linux native boots and runs; WiFi does not
always come up. This file is the exact state of the investigation so someone else
can pick it up without redoing it.

## Symptom

`wmt-init --no-wifi` (the power-on half) fails to finish. Kernel log, in order:

    [WMT-IC][I]mtk_wcn_soc_rom_patch_dwn:[Rom Patch]Name=soc2_2_ram_mcu_1d_1_hdr.bin,EmiOffset=0x0,Size=0x30548
    [WMT-IC][I]mtk_wcn_soc_rom_patch_dwn:physAddr=0x7d000000, size=197960
    [WMT-IC][I]mtk_wcn_soc_rom_patch_dwn:EMI verify soc2_2_ram_bt_1d_1_hdr.bin: wrote 0x00049df0 read 0x00049df0
    [WMT-IC][I]mtk_wcn_soc_rom_patch_dwn:EMI verify soc2_2_ram_wifi_1d_1_hdr.bin: wrote 0xa0020f46 read 0xa0020f46
    [WMT-CORE][E]wmt_core_rx(423):WMT-CORE: wmt_core_ctrl failed: WMT_CTRL_RX, iRet:-1
    [WMT-CORE][E]wmt_core_init_script_retry(717):WMT-CORE: read (start RF calibration data) iRet(-1) evt len err(rx:0, exp:6)
    [WMT-IC][I]mtk_wcn_soc_do_calibration:Calibration end
    [WMT-IC][E]mtk_wcn_soc_do_calibration(4028):do calibration failed (-1)
    [WMT-IC][E]mtk_wcn_soc_calibration(4081):calibration_table fail(-1)
    [WMT-IC][E]mtk_wcn_soc_sw_init(1501):calibration failed
    [WMT-CORE][E]wmt_core_stp_init(928):gMtkWmtCtx.p_ic_ops->sw_init fail:-36
    [WMT-CORE][E]opfunc_sw_rst(2229):WMT-CORE: SW Rst failed
    [WMT-IC][E]mtk_wcn_soc_restore_wifi_cal_result(3717):ioremap fail

Then the WiFi enable half fails too:

    [MTK-WIFI] WIFI_write[E]: WMT turn on WIFI fail!
    [wlan][..]wlanNvramUpdateOnTestMode:(INIT ERROR) wlanNvramUpdateOnTestMode invalid!!

`sw_init fail:-36` is **not** `WMT_ERRCODE_STP_CONFIG_FAIL`. `-36` is `-EIO`;
the printed value is the errno of the callback, and the actual code is the
`calibration_table fail(-1)` above it.

## Why this is not a userland problem

This was wrongly blamed on Void vs Alpine earlier. It is not:

- Same kernel image, same `/ko/connsys` modules, same `/lib/firmware` blobs,
  same load order (`wmt_ccci_stub btif_drv connadp connfem wmt_drv
  wmt_chrdev_wifi bt_drv_connac1x` -> `wmt-init --no-wifi` -> gen4m ->
  `wmt-init --wifi-only`) on both.
- The **same Void rootfs** brought up `wlan0` on 192.168.1.18, joined SSID
  `kasir` and pinged 1.1.1.1 at 12 ms on one boot, then failed on the next
  boot with nothing changed.
- Retrying `wmt-init --no-wifi` inside one boot (3 attempts, 3 s apart) never
  recovers. So it is not a timing race in the init sequence either.
- `udev` does not autoload `gen4m` (blacklist written by the initramfs), so the
  known early-probe trap (`wlanProbe reason:3` = `BUS_SET_IRQ_FAIL`) is out.

What it is: the MCU stops answering on STP right after the ROM patch is
verified. `wmt_core_rx` returns `-1` (no event) for the `start RF calibration`
command, so `do_calibration` gets no table. Everything before that point is
healthy: chip id `0x6789`, A-die `0x6631`, `-->[HW RST] ok`, EMI write/read
verify equal for all three patch payloads, BTIF register dump sane
(`IER:0x1 IIR:0x1 LSR:0x60`, Tx DMA enabled).

## What is already ruled out

- `emi-addr` / `consys_emi` base: the DT uses `0x7d000000`, matching the
  `consys_emi_reserved` mblock reported by the stock bootloader
  (`start 0x7d000000, size 0x500000`). Patching the MPU in `mt6789.c` and the
  `emi_probe` dance did nothing; scanning/writing blindly around
  `0x70000000..0x80000000` hard-resets the phone, do not repeat that.
- Firmware search path: `/vendor/firmware` is now created by the initramfs as a
  symlink to `/lib/firmware`, `WMT_SOC.cfg` and all `soc2_2_*` headers are in
  place. Adding it did not change the outcome.
- Rootfs contents: 120 xbps packages, `udevd`, `sshd`, runit services all up.
- Module load order and the two-phase `wmt-init`.

## Hypotheses left, in the order I would test them

1. **Power rail / efuse readiness at calibration time.** The good log shows
   `turn on vcn28 for efuse usage` appearing only *after* the failed
   calibration; on the failing path calibration is attempted while VCN28/VCN18
   state may differ. Instrument `consys_hw_vcn18_ctrl` /
   `consys_platform_spm_conn_ctrl_mt6789` ordering around
   `mtk_wcn_soc_do_calibration`, or pin the rails on before `sw_init`.
2. **`restore_wifi_cal_result` ioremap failure poisoning the flow.** It fails
   with `ioremap fail` right after the SW reset, so the saved calibration from
   the previous (successful) boot is never restored. If the driver could read
   the backup from the `expdb`/`consys_emi` area instead of re-calibrating, the
   flaky calibration step would not be on the critical path at all. This is the
   line I would chase first, because it makes the boot deterministic instead of
   lucky.
3. **STP/MCU handshake after patching** — *tested and rejected*: retrying the
   calibration frame 5x with a 50 ms gap changes nothing, because the MCU has
   already printed `go into idle loop pass, count=[14]` and stops executing
   commands. The frame is written; nothing answers. So the question is not
   timing, it is why the MCU parks in the idle loop on the failing boot. Compare
   the `mtk_wcn_soc_patch_dwn()` / `init_table_3` path between a good and a bad
   boot.
4. Whether the stock bootloader leaves CONNSYS in a state the driver expects
   (some MT6789 trees need the `consys` power domain to be reset by the
   bootloader's `lk` — note `lk` is intentionally untouched here).

## Reachable state right now

- Phone boots Void (glibc, runit, xbps) from `/dev/sdc65`, SSH root works,
  `gadget-shell` gives a serial shell on `/dev/ttyGS0` as a safety net.
- Alpine rootfs still present at `/dev/sdc64/void`, unused, to be deleted once
  Native Void + WiFi both hold.
- Build/flash loop: `tools/build-s666ln.sh boot`, then
  `fastboot flash boot_a boot-s666ln.img` (device `117091545E002847`).
- `boot/wifi-up` retries power-on 3x; that did **not** help and can be dropped
  once the real fix lands. `/etc/wifi-skip` stops the script after power-on for
  bisecting without the WiFi half.
