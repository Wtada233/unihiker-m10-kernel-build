#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
KSRC="$ROOT/.work/kernel-6.1"
BSP="$ROOT/.work/product-bsp"
RKW="$ROOT/.work/rkwifibt"

KERNEL_REPO="https://github.com/UNIHIKER/kernel.git"
KERNEL_COMMIT="e7327b516424352cfea3feaf4ec5472b1c959cf3"

BSP_REPO="https://github.com/UNIHIKER/unihikerM10-product-BSP.git"
BSP_COMMIT="7781207ad45a7036a4fa7d2968c7930fe5f2d3da"
RTL_TREE="267d270d382b9d1917dc516ea28c7100c7a6c966"
BT_TREE="764eacf9eef54c8e972006885d5a062f5f0c2c9c"

mkdir -p "$ROOT/.work"

fetch_commit() {
    local dir="$1" repo="$2" commit="$3"
    if [ ! -d "$dir/.git" ]; then
        rm -rf "$dir"
        mkdir -p "$dir"
        git -C "$dir" init -q
        git -C "$dir" remote add origin "$repo"
    fi
    if ! git -C "$dir" cat-file -e "$commit^{commit}" 2>/dev/null; then
        git -C "$dir" fetch --depth 1 origin "$commit"
    fi
    git -C "$dir" checkout -q --detach "$commit"
    git -C "$dir" reset -q --hard "$commit"
    git -C "$dir" clean -fdxq
    [ "$(git -C "$dir" rev-parse HEAD)" = "$commit" ] || {
        echo "commit mismatch in $dir: expected $commit" >&2
        exit 1
    }
}

echo "==> Fetching pinned kernel source"
fetch_commit "$KSRC" "$KERNEL_REPO" "$KERNEL_COMMIT"
[ -f "$KSRC/arch/arm64/configs/unihikerM10_linux_defconfig" ]

echo "==> Fetching pinned official product-BSP driver sources (metadata only)"
if [ ! -d "$BSP/.git" ]; then
    rm -rf "$BSP"
    mkdir -p "$BSP"
    git -C "$BSP" init -q
    git -C "$BSP" remote add origin "$BSP_REPO"
fi
if ! git -C "$BSP" cat-file -e "$BSP_COMMIT^{commit}" 2>/dev/null; then
    git -C "$BSP" fetch --depth 1 --filter=blob:none origin "$BSP_COMMIT"
fi
ACTUAL_RTL="$(git -C "$BSP" rev-parse "$BSP_COMMIT:external/rkwifibt/drivers/rtl8723ds")"
ACTUAL_BT="$(git -C "$BSP" rev-parse "$BSP_COMMIT:external/rkwifibt/drivers/bluetooth_uart_driver")"
[ "$ACTUAL_RTL" = "$RTL_TREE" ] || { echo "rtl8723ds tree mismatch: $ACTUAL_RTL" >&2; exit 1; }
[ "$ACTUAL_BT" = "$BT_TREE" ] || { echo "bluetooth_uart_driver tree mismatch: $ACTUAL_BT" >&2; exit 1; }

rm -rf "$RKW"
mkdir -p "$RKW"
git -C "$BSP" archive "$BSP_COMMIT" \
    external/rkwifibt/LICENSE \
    external/rkwifibt/drivers/rtl8723ds \
    external/rkwifibt/drivers/bluetooth_uart_driver \
    | tar -x -C "$RKW" --strip-components=2

grep -q 'v5\.13\.5-91-gf00b2a755\.20241203_COEX20220930-4541' \
    "$RKW/drivers/rtl8723ds/include/rtw_version.h"
grep -q '2\.2\.813d11a\.20230526-133752' \
    "$RKW/drivers/bluetooth_uart_driver/hci_ldisc.c"
printf '%s  %s\n' '81b48225efe078e60bfa5bc43bdf7c71' \
    "$ROOT/assets/rk3308bs-unihikerM10.dtb" | md5sum -c -
printf '%s  %s\n' '1d871ba362cc73c4d7b5bc1ab1eaea8e' \
    "$ROOT/assets/rtl8723ds.conf" | md5sum -c -

echo "Sources ready:"
echo "  kernel  $KERNEL_COMMIT"
echo "  drivers $BSP_COMMIT (rtl8723ds=$RTL_TREE, bluetooth=$BT_TREE)"
