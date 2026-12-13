#!/bin/sh
# pack-stock-vendor.sh MANIFEST OUTDIR
#
# Makes a recovery zip (adb sideload in LineageOS recovery) that writes Samsung's stock images
# of the given partitions back to the phone, for a Galaxy S10e (beyond0lte).
#
# MANIFEST: one image per line, "partition<TAB>path-to-raw-image<TAB>sha256", '#' starts a comment.
#   Example: see manifest.example.txt. Partition names are the by-name labels on the phone
#   (ls /dev/block/platform/13d60000.ufs/by-name on a booted phone, or `ls -l /dev/block/by-name`).
#
# Refused on purpose (the zip never writes them):
#   efs, persist, param, sboot/bl/ap/cp/csc-like loader partitions : IMEI, calibration and the bootloader
#                 -> those go through Odin with the matching BL/AP/CP/CSC of the same build
#   userdata, omr : would erase the phone's data and the Linux partition carved from userdata
#   linux         : the Linux root file system (installed by mobian/zip, not by this zip)
#   recovery      : U-Boot lives here; the stock image would stop Linux from booting
# Images must be raw (ext4/f2fs/erofs or a boot/dtbo/vbmeta blob). Samsung's .img.lz4 files
# must be decompressed first (lz4 -d) and sparse images converted (simg2img); the script refuses both.
#
# Output: OUTDIR/s10e-stock-vendor-<date>.zip and its .sha256. Needs zip, sha256sum, and
# ZIPSRC pointing at a folder with LineageOS's lineage-bin/update-binary (same as mobian/zip/pack.sh).
set -eu
MAN=${1:?usage: pack-stock-vendor.sh MANIFEST OUTDIR}
OUT=${2:?usage: pack-stock-vendor.sh MANIFEST OUTDIR}
BIN=${ZIPSRC:?set ZIPSRC to the folder with lineage-bin/update-binary}/lineage-bin/update-binary
BY=/dev/block/platform/13d60000.ufs/by-name

REFUSED="efs persist param userdata omr linux recovery sboot bl ap cp csc"

die() { echo "ERROR: $*" >&2; exit 1; }
[ -f "$MAN" ] || die "no manifest $MAN"
[ -f "$BIN" ] || die "no update-binary at $BIN"
mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)

W=$(mktemp -d "$OUT/stock.XXXX")
trap 'rm -rf "$W"' EXIT
mkdir -p "$W/META-INF/com/google/android" "$W/img"
cp "$BIN" "$W/META-INF/com/google/android/update-binary"

ENTRIES=0
UPD="$W/META-INF/com/google/android/updater-script"
{
	echo 'ui_print("Samsung stock vendor images for the Galaxy S10e (beyond0lte)");'
	echo 'assert(getprop("ro.product.device") == "beyond0lte" || getprop("ro.build.product") == "beyond0lte" ||'
	echo '       abort("This package is for the Galaxy S10e (beyond0lte); this device is " + getprop("ro.product.device") + "."););'
	echo 'show_progress(1.000000, 0);'
} > "$UPD"

# Read the manifest on fd 3 so commands inside the loop cannot eat its lines.
exec 3< "$MAN"
while IFS= read -r line <&3 || [ -n "$line" ]; do
	case "$line" in ''|\#*) continue ;; esac
	part=$(printf '%s' "$line" | cut -f1)
	file=$(printf '%s' "$line" | cut -f2)
	sum=$(printf '%s' "$line" | cut -f3)
	[ -n "$part" ] && [ -n "$file" ] && [ -n "$sum" ] || die "bad manifest line: $line"
	case "$part" in */*|*" "*|"") die "bad partition name: $part" ;; esac
	for r in $REFUSED; do [ "$part" = "$r" ] && die "refusing to write partition '$part' from a zip (see the header)"; done
	[ -f "$file" ] || die "missing image for $part: $file"

	# Magic bytes: sparse (3aff26ed) and lz4 (04224d18 / 02214c18) cannot be written as-is.
	magic=$(od -An -tx1 -N4 "$file" | tr -d ' \n')
	case "$magic" in
	3aff26ed) die "$file is a sparse image; convert it with simg2img first" ;;
	04224d18|02214c18) die "$file is lz4-compressed; decompress it with lz4 -d first" ;;
	esac

	got=$(sha256sum "$file" | cut -d' ' -f1)
	[ "$got" = "$sum" ] || die "sha256 of $file is $got, manifest says $sum"

	cp "$file" "$W/img/$part.img"
	echo "package_extract_file(\"img/$part.img\", \"$BY/$part\") || abort(\"ERROR: could not write $part\");" >> "$UPD"
	ENTRIES=$((ENTRIES + 1))
done
exec 3<&-

[ "$ENTRIES" -gt 0 ] || die "the manifest lists no images"
echo 'ui_print("Done. Reboot the phone.");' >> "$UPD"
echo 'set_progress(1.000000);' >> "$UPD"

F="$OUT/s10e-stock-vendor-$(date +%Y%m%d).zip"
rm -f "$F"
(cd "$W" && zip -q -r -6 -X "$F" META-INF img)
(cd "$OUT" && sha256sum "$(basename "$F")" > "$(basename "$F").sha256")
echo "OK: $F ($ENTRIES images)"
cat "$F.sha256"
