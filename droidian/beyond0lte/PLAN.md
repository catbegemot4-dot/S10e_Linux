# Droidian on the Galaxy S10e (beyond0lte): what exists and what is left

Status: planning and checks only. Nothing here is built or flashed.

## Verified here

- The 29 patches of `droidian/kernel/patches` apply in order on the LineageOS beyond0lte kernel tree at
  `a412cfaf` (the pin in `droidian/env.sh`). Run `droidian/beyond0lte/check-kernel-series.sh`.
- That base has `exynos9820-beyond0lte_defconfig`, `s6e3fa7` panel code and the beyond0lte DTS files
  (`exynos9820-beyond0lte_eur_open_17.dts`, camera and battery includes).

## Still names the S10+ device (must change for S10e)

- `debian/kernel-info.mk`: `DEVICE_MODEL = beyond2lte`, `KERNEL_DEFCONFIG = exynos9820-beyond2lte_defconfig`,
  `FLASH_INFO_DEVICE_IDS`.
- `droidian/beyond2lte.config` and the defconfig patch 0027 (the beyond2lte defconfig is edited, not the beyond0lte one).
- `droidian/image/community_devices.yml` and `image/build.sh` (`samsung_beyond2lte`, vendor from `G975FXXSGHWC1`).
- `adaptation/` (`adaptation-samsung-beyond2lte*` packages).
- The display: the series is built for the S6E3HA9 panel (1440x3040). The S10e panel is S6E3FA7 (1080x2280).
  The display, DSI and DECON patches need the S10e values, and the framebuffer address in the DTS is
  S10+-specific (`0xca000000` with 1440x3040 in several places).

## Needs hardware or data not in this repo

- The S10e vendor partition and firmware from the matching build (e.g. `G970FXXUHHXJ1`): Droidian's vendor
  interface needs the vendor blobs of the device.
- Phone-side checks: touch, battery, camera, modem and audio all need the S10e hardware; none can be
  tested on this machine.

## Order I would take

1. Make the kernel build for beyond0lte: a `debian/kernel-info.mk` and defconfig variant, build the packages in
   `droidian/kernel/build.sh` with `DEVICE=beyond0lte`. Check the build, not the boot.
2. Port the display: S6E3FA7 panel parameters and the DECON/DSI values for 1080x2280.
3. Adaptation package and image recipe for beyond0lte, with the S10e vendor.
4. Boot test on the phone, one subsystem at a time.
