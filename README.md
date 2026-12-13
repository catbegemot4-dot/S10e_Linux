### Linux on the Samsung Galaxy S10e (SM-G970F, Exynos 9820)

Mainline Linux for the **Exynos** Galaxy S10e (`beyond0lte`). On this branch the **kernel and the
bootloader come from the S10e tree**, not from the S10+ patch series this repository started as.

> This is **only** for the Exynos **SM-G970F** (`beyond0lte`). It is **not** for the S10 / S10+
> (`beyond1lte` / `beyond2lte`) nor for any Snapdragon model. Flashing it on another model will not
> boot and can brick the device.

### Where the kernel and U-Boot come from

| part | source | pin |
|---|---|---|
| kernel | [pulpoff/linux-beyond0lte](https://github.com/pulpoff/linux-beyond0lte), branch `main` | `afb7f3a2aed7` (Linux 7.2.15, release `7.2.15-s10e-2`) |
| U-Boot | [chiffathefox/u-boot](https://github.com/chiffathefox/u-boot), branch `exynos9820`, plus `mobian/uboot/u-boot-s10e.patch` from the kernel tree | `dec4927b4ad5` |

The kernel tree is stable v7.2.15 plus the Exynos 9820 work of
[chiffathefox/exynos-9820-mainline-linux](https://github.com/chiffathefox/exynos-9820-mainline-linux) plus the
S10e changes. **The device tree is not in the kernel tree**: `u-boot-s10e.patch` adds
`exynos9820-beyond0lte.dts` to U-Boot, which hands its own DTB to Linux.

```
scripts/fetch-s10e-sources.sh     # clones both pins into sources/ and applies u-boot-s10e.patch
scripts/build-s10e-kernel.sh      # Image + modules into sources/build-s10e (needs clang, lld, flex, bison, ...)
```

The build script runs the commands of the kernel's own README (`mobian/kernel.config` as `.config`,
`olddefconfig`, `LLVM=1`, `LOCALVERSION=` on every `make`). On NixOS the tools can come from
`nix-shell -p gnumake clang lld llvm flex bison bc perl openssl elfutils ncurses pkg-config`.
Pins can be overridden with `KERNEL_COMMIT` / `UBOOT_COMMIT` (full SHA-1). Everything under
`sources/` is git-ignored.

What was checked when the scripts were written: both pins exist, `u-boot-s10e.patch` applies cleanly
on the U-Boot pin, and `olddefconfig` accepts `mobian/kernel.config`. A full kernel and U-Boot build
and a boot on the phone were **not** run from here.

### What this branch no longer uses

`patches/`, `patches-uboot/` and `droidian/` are the S10+ (`beyond2lte`) port by Artur Szafraniec.
They are written against vanilla Linux v7.2.0, U-Boot upstream and the LineageOS beyond2lte kernel, not
against the S10e tree, so nothing here applies them. They stay in the repository as reference
(`docs/README-s10plus.md` describes them). The Droidian packaging needs an Android kernel and cannot
run on the mainline S10e kernel.

### What works on the S10e kernel

Taken from the kernel's README at the pin; it is the authority and is more detailed:

- display 1080x2280 (S6E3FA7) with brightness, colour, panel self-refresh and an always-on display;
  Mali-G76 GPU through panfrost; S6SY761 touchscreen with double tap to wake;
- Wi-Fi and Bluetooth (BCM4375), speaker and microphones (CS47L93 codec, CS35L41 amplifiers),
  modem (calls, SMS, LTE data), sensor hub (accelerometer, light, proximity, compass);
- cameras (S5K2L4 wide with AK7375 autofocus, S5K3P9 ultra-wide, S5K3J1 front), MFC hardware video decode,
  USB device and host mode, USB-C DisplayPort to HDMI docks, MAX77705 charging and fuel gauge;
- suspend to idle (the phone sleeps after the screen goes off), SoC watchdog.

Not done there: GPS, the fingerprint sensor (S-Boot locks its SPI bus to the secure world), NFC beyond the
driver probing, VoLTE, the SoC's own deep sleep in everyday use, MFC encode.

### Installing it

The phone keeps LineageOS. U-Boot goes into the **recovery** partition and boots a Debian root file system
from a partition labelled `linux`, carved out of the end of `userdata`. The kernel tree's `mobian/zip/` builds
a LineageOS recovery zip (`adb sideload`) that does this; `mobian/README.md` there describes the boot menu,
the initramfs and the services. Installing **changes the partition table and can wipe Android's data**: back up
first, and read those READMEs before flashing anything. The bootloader must be unlocked.

### Credits and license

S10e kernel, U-Boot patch and userspace: [pulpoff/linux-beyond0lte](https://github.com/pulpoff/linux-beyond0lte),
built on [chiffathefox's Exynos 9820 tree](https://github.com/chiffathefox/exynos-9820-mainline-linux).
The S10+ port this repository was forked from: **Artur Szafraniec**
(`gangg111/S10Plus_Linux`). Each component keeps the license of its upstream project.
