#!/bin/sh
# Checks that the Droidian kernel series (droidian/kernel/patches, written for beyond2lte) applies in order
# on the LineageOS beyond0lte kernel tree at the pin in droidian/env.sh (KERNEL_BASE). Nothing is built.
# It says where the series still names the S10+ device, so the S10e work knows what to change.
# Needs git and network (fetches one commit). Usage: droidian/beyond0lte/check-kernel-series.sh [workdir]
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
W=${1:-$root/sources/droidian-check}
base=$(sed -n 's/^KERNEL_BASE=\([0-9a-f]*\).*/\1/p' "$root/droidian/env.sh")
url=$(sed -n 's/^KERNEL_REPO=\(.*\)$/\1/p' "$root/droidian/env.sh")
[ -n "$base" ] || { echo "no KERNEL_BASE in droidian/env.sh" >&2; exit 1; }
mkdir -p "$W"
if [ ! -d "$W/k/.git" ]; then
	git init -q "$W/k"; git -C "$W/k" remote add origin "$url"
fi
git -C "$W/k" fetch -q --depth 1 origin "$base"
git -C "$W/k" -c advice.detachedHead=false checkout -q -f FETCH_HEAD
git -C "$W/k" clean -qfdx
git -C "$W/k" checkout -q -B series FETCH_HEAD
git -C "$W/k" -c user.name=check -c user.email=check@localhost am -q "$root"/droidian/kernel/patches/*.patch \
	|| { echo "FAIL: the series does not apply in order on $base" >&2; git -C "$W/k" am --abort 2>/dev/null || true; exit 1; }
echo "OK: all $(ls "$root"/droidian/kernel/patches/*.patch | wc -l) patches apply in order on $base"
echo "beyond0lte defconfig in the base: $(test -f "$W/k/arch/arm64/configs/exynos9820-beyond0lte_defconfig" && echo yes || echo no)"
echo "S10+ names still in the patched tree (files):"
for pat in beyond2lte S6E3HA9; do
	printf '  %-10s %s\n' "$pat" "$(grep -rIl --exclude-dir=.git -e "$pat" "$W/k" 2>/dev/null | wc -l)"
done
