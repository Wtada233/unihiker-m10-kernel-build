#!/usr/bin/env bash
set -euo pipefail

DEB="$1"
IMAGE="$2"
CONFIG="$3"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ROOT="$TMP/root"
dpkg-deb -x "$DEB" "$ROOT"

[ "$(dpkg-deb -f "$DEB" Package)" = "unihiker-kernel-6.1.118" ]
[ "$(dpkg-deb -f "$DEB" Architecture)" = "arm64" ]
[ -f "$ROOT/boot/vmlinuz-6.1.118" ]
[ -f "$ROOT/boot/dtbs/6.1.118/rockchip/rk3308bs-unihikerM10.dtb" ]
[ -f "$ROOT/etc/modules-load.d/rtl8723ds.conf" ]
[ -f "$ROOT/lib/modules/6.1.118/kernel/drivers/bluetooth/hci_uart.ko" ]
[ -f "$ROOT/lib/modules/6.1.118/kernel/drivers/wifi/RTL8723DS.ko" ]

cmp -s "$IMAGE" "$ROOT/boot/vmlinuz-6.1.118"
printf '%s  %s\n' '81b48225efe078e60bfa5bc43bdf7c71' \
    "$ROOT/boot/dtbs/6.1.118/rockchip/rk3308bs-unihikerM10.dtb" | md5sum -c - >/dev/null

grep -q '^CONFIG_WL_ROCKCHIP=y$' "$CONFIG"
grep -q '^CONFIG_CFG80211=y$' "$CONFIG"
grep -q '^CONFIG_MAC80211=y$' "$CONFIG"
grep -q '^CONFIG_BT=y$' "$CONFIG"
grep -q '^CONFIG_PREEMPT=y$' "$CONFIG"
! grep -q '^CONFIG_MODULE_SIG=y' "$CONFIG"

modinfo -F version "$ROOT/lib/modules/6.1.118/kernel/drivers/wifi/RTL8723DS.ko" \
    | grep -Fx 'v5.13.5-91-gf00b2a755.20241203_COEX20220930-4541' >/dev/null
modinfo -F vermagic "$ROOT/lib/modules/6.1.118/kernel/drivers/wifi/RTL8723DS.ko" \
    | grep -Fx '6.1.118 SMP preempt mod_unload aarch64' >/dev/null
modinfo -F version "$ROOT/lib/modules/6.1.118/kernel/drivers/bluetooth/hci_uart.ko" \
    | grep -Fx '2.2.813d11a.20230526-133752' >/dev/null
modinfo -F vermagic "$ROOT/lib/modules/6.1.118/kernel/drivers/bluetooth/hci_uart.ko" \
    | grep -Fx '6.1.118 SMP preempt mod_unload aarch64' >/dev/null

grep -q 'kernel/drivers/wifi/RTL8723DS.ko' "$ROOT/lib/modules/6.1.118/modules.dep"
grep -q 'kernel/drivers/bluetooth/hci_uart.ko' "$ROOT/lib/modules/6.1.118/modules.dep"
grep -q 'kernel/net/wireless/cfg80211.ko' "$ROOT/lib/modules/6.1.118/modules.builtin"
[ "$(grep -c '\.ko:' "$ROOT/lib/modules/6.1.118/modules.dep")" -ge 165 ]

grep -qx 'hci_uart' "$ROOT/etc/modules-load.d/rtl8723ds.conf"
grep -qx 'RTL8723DS' "$ROOT/etc/modules-load.d/rtl8723ds.conf"

# Ensure the package contains no dependency on prebuilt BSP module files.
if grep -R -a -q '/usr/lib/rk3308bs/modules' "$ROOT/lib/modules/6.1.118" 2>/dev/null; then
    echo "unexpected BSP module reference" >&2
    exit 1
fi

echo "VERIFY OK: $(basename "$DEB")"
