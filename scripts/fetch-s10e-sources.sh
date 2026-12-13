#!/bin/sh
# Fetches the S10e (beyond0lte) kernel and bootloader sources into sources/ (see SOURCES.md).
# Idempotent: a tree that is already at its pin is left alone.
#
#   kernel  pulpoff/linux-beyond0lte   Linux 7.2.15 + chiffathefox's Exynos 9820 work + the S10e changes
#   U-Boot  chiffathefox/u-boot        branch exynos9820, plus mobian/uboot/u-boot-s10e.patch from the kernel tree
#
# Override a pin with KERNEL_COMMIT / UBOOT_COMMIT (full SHA-1), a source with KERNEL_URL / UBOOT_URL.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
src="$root/sources"
mkdir -p "$src"

KERNEL_URL=${KERNEL_URL:-https://github.com/pulpoff/linux-beyond0lte.git}
KERNEL_COMMIT=${KERNEL_COMMIT:-afb7f3a2aed7983cfe75a920e254bb72247933be}   # main, Linux 7.2.15 (release 7.2.15-s10e-2)
UBOOT_URL=${UBOOT_URL:-https://github.com/chiffathefox/u-boot.git}
UBOOT_COMMIT=${UBOOT_COMMIT:-dec4927b4ad5b789b0854050096fc80250627de7}     # branch exynos9820, the base of u-boot-s10e.patch

fetch_pin() {   # $1 url  $2 dir under sources/  $3 full commit
	dir="$src/$2"
	if [ ! -d "$dir/.git" ]; then
		git init -q "$dir"
		git -C "$dir" remote add origin "$1"
	fi
	if ! git -C "$dir" cat-file -e "$3^{commit}" 2>/dev/null; then
		echo "  $2: fetching $3"
		git -C "$dir" fetch -q --depth 1 origin "$3"
	fi
	# A tree that already sits at the pin is not touched: it may carry local changes.
	if [ "$(git -C "$dir" rev-parse HEAD 2>/dev/null || true)" != "$3" ]; then
		git -C "$dir" -c advice.detachedHead=false checkout -q "$3"
	fi
	echo "  $2: at $3"
}

echo "S10e kernel"
fetch_pin "$KERNEL_URL" linux-beyond0lte "$KERNEL_COMMIT"
echo "U-Boot"
fetch_pin "$UBOOT_URL" u-boot-s10e "$UBOOT_COMMIT"

patch="$src/linux-beyond0lte/mobian/uboot/u-boot-s10e.patch"
[ -f "$patch" ] || { echo "ERROR: $patch is missing from the kernel tree" >&2; exit 1; }
if git -C "$src/u-boot-s10e" apply --check "$patch" 2>/dev/null; then
	git -C "$src/u-boot-s10e" apply "$patch"
	echo "  u-boot-s10e: u-boot-s10e.patch applied (adds exynos9820-beyond0lte.dts and the boot environment)"
elif git -C "$src/u-boot-s10e" apply --check -R "$patch" 2>/dev/null; then
	echo "  u-boot-s10e: u-boot-s10e.patch already applied"
else
	echo "ERROR: u-boot-s10e.patch neither applies nor is applied on $UBOOT_COMMIT" >&2
	exit 1
fi

echo "OK: $src/linux-beyond0lte and $src/u-boot-s10e"
