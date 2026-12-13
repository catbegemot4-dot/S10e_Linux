#!/bin/sh
# Builds the S10e kernel (Image and modules) out of tree, the way the kernel's own README says:
# mobian/kernel.config as .config, olddefconfig, LLVM=1, LOCALVERSION= on every make
# (without it the release string gains a "+").
#
# Needs: make, clang, lld, llvm (LLVM=1), flex, bison, bc, perl, openssl and libelf headers.
# On NixOS, without touching the system configuration:
#   nix-shell -p gnumake clang lld llvm flex bison bc perl openssl elfutils ncurses pkg-config
#
# Usage: scripts/fetch-s10e-sources.sh && scripts/build-s10e-kernel.sh
#   OUT=dir   build directory (default sources/build-s10e)    JOBS=n   parallel jobs (default: nproc)
# Result: $OUT/arch/arm64/boot/Image and the modules in $OUT.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
k="$root/sources/linux-beyond0lte"
out=${OUT:-$root/sources/build-s10e}

[ -f "$k/mobian/kernel.config" ] || { echo "ERROR: no kernel tree; run scripts/fetch-s10e-sources.sh first" >&2; exit 1; }
mkdir -p "$out"
cp "$k/mobian/kernel.config" "$out/.config"

make -C "$k" O="$out" ARCH=arm64 LLVM=1 LOCALVERSION= olddefconfig
make -C "$k" O="$out" ARCH=arm64 LLVM=1 LOCALVERSION= -j"${JOBS:-$(nproc)}" Image modules
echo "OK: $out/arch/arm64/boot/Image"
