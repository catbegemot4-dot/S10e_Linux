# Stock Samsung vendor zip (S10e, beyond0lte)

`pack-stock-vendor.sh` makes a LineageOS-recovery zip (`adb sideload`) that writes Samsung's stock images of
chosen partitions back to the phone. It follows the layout of `mobian/zip/pack.sh` in the kernel tree.

## Steps

1. Take the images from the firmware build that matches the bootloader on the phone (for example
   `G970FXXUHHXJ1`). A bootloader from one build with vendor images from another can stop the phone from booting.
2. Make a raw image of each partition: decompress `.img.lz4` with `lz4 -d`, and convert sparse images with
   `simg2img`. The packer refuses both formats.
3. Check the partition names on the phone: `ls /dev/block/platform/13d60000.ufs/by-name`.
4. Write a manifest (`partition<TAB>file<TAB>sha256`, see `manifest.example.txt`).
5. `ZIPSRC=<folder with lineage-bin/update-binary> recovery/stock-vendor/pack-stock-vendor.sh manifest.txt out/`
6. In LineageOS recovery: Apply update → Apply from ADB → `adb sideload out/s10e-stock-vendor-<date>.zip`.

## What the zip never writes

- `efs`, `persist`, `param`, and the loader partitions (`sboot`, `bl`, `ap`, `cp`, `csc`): IMEI, calibration and
  the bootloader. Those go through Odin with the matching BL/AP/CP/CSC from the same build.
- `userdata`, `omr`, `linux`: data, Android's metadata and the Linux root carved out of `userdata`.
- `recovery`: U-Boot lives there. Stock recovery would stop Linux from booting.

The packer exits with an error for any of these, a missing file, a sha256 mismatch, or a sparse or lz4 image.

## Not checked

The script was tested on the build machine with fake images: the success path, all four refusals, and a relative
output path. The `updater-script` was not run through edify, and the partition names were not checked on a
phone. Check both before flashing. Flash a backup or a stock image set you can restore from, with a charged battery.
