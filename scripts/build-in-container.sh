#!/usr/bin/env bash
set -euo pipefail

ROOT="${ROOT:-/work}"
KSRC="$ROOT/.work/kernel-6.1"
KOBJ="$ROOT/.work/kbuild"
RKWORK="$ROOT/.work/rkwifibt"
PKGROOT="$ROOT/.work/pkgroot"
OUT="$ROOT/out"

ARCH=arm64
CROSS_COMPILE="${CROSS_COMPILE:-aarch64-linux-gnu-}"
JOBS="${JOBS:-$(nproc)}"
PKG="unihiker-kernel-6.1.118"
VERSION="${VERSION:-6.1.118-1+unihiker0.6.0}"
DEB="$OUT/${PKG}_${VERSION}_arm64.deb"

export LC_ALL=C
export TZ=UTC
export ARCH CROSS_COMPILE
export KBUILD_BUILD_USER="${KBUILD_BUILD_USER:-unihiker}"
export KBUILD_BUILD_HOST="${KBUILD_BUILD_HOST:-unihiker-kbuild}"
export KBUILD_BUILD_VERSION="${KBUILD_BUILD_VERSION:-1}"
# Default fixed to the kernel commit date (2026-10-30 16:23:58 +0800) in UTC.
export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-1793348638}"
export KBUILD_BUILD_TIMESTAMP="${KBUILD_BUILD_TIMESTAMP:-$(date -u -d "@$SOURCE_DATE_EPOCH" '+%a %b %d %H:%M:%S UTC %Y')}"

[ -d "$KSRC/.git" ] || { echo "missing $KSRC; run scripts/fetch-sources.sh" >&2; exit 1; }
[ -f "$RKWORK/drivers/rtl8723ds/include/rtw_version.h" ]

rm -rf "$KOBJ"
mkdir -p "$KOBJ" "$OUT"

echo "==> Configuring kernel 6.1.118"
make -C "$KSRC" O="$KOBJ" unihikerM10_linux_defconfig

grep -q '^CONFIG_WL_ROCKCHIP=y$' "$KOBJ/.config"
grep -q '^CONFIG_CFG80211=y$' "$KOBJ/.config"
grep -q '^CONFIG_MAC80211=y$' "$KOBJ/.config"
grep -q '^CONFIG_BT=y$' "$KOBJ/.config"
grep -q '^CONFIG_PREEMPT=y$' "$KOBJ/.config"

echo "==> Building Image and in-tree modules"
make -C "$KSRC" O="$KOBJ" -j"$JOBS" Image modules

echo "==> Building Realtek RTL8723DS and Bluetooth hci_uart from fetched official source"
make -C "$KSRC" O="$KOBJ" M="$RKWORK/drivers/bluetooth_uart_driver" -j"$JOBS" modules
make -C "$KSRC" O="$KOBJ" M="$RKWORK/drivers/rtl8723ds" -j"$JOBS" modules

echo "==> Staging Debian package"
rm -rf "$PKGROOT"
mkdir -p "$PKGROOT"
make -C "$KSRC" O="$KOBJ" INSTALL_MOD_PATH="$PKGROOT" DEPMOD=true INSTALL_MOD_STRIP=1 modules_install
rm -f "$PKGROOT/lib/modules/6.1.118/build" "$PKGROOT/lib/modules/6.1.118/source"

install -D -m 644 "$KOBJ/arch/arm64/boot/Image" \
    "$PKGROOT/boot/vmlinuz-6.1.118"
install -D -m 644 "$ROOT/assets/rk3308bs-unihikerM10.dtb" \
    "$PKGROOT/boot/dtbs/6.1.118/rockchip/rk3308bs-unihikerM10.dtb"
aarch64-linux-gnu-strip --strip-debug \
    "$RKWORK/drivers/bluetooth_uart_driver/hci_uart.ko" \
    "$RKWORK/drivers/rtl8723ds/RTL8723DS.ko"
install -D -m 644 "$RKWORK/drivers/bluetooth_uart_driver/hci_uart.ko" \
    "$PKGROOT/lib/modules/6.1.118/kernel/drivers/bluetooth/hci_uart.ko"
install -D -m 644 "$RKWORK/drivers/rtl8723ds/RTL8723DS.ko" \
    "$PKGROOT/lib/modules/6.1.118/kernel/drivers/wifi/RTL8723DS.ko"
install -D -m 644 "$ROOT/assets/rtl8723ds.conf" \
    "$PKGROOT/etc/modules-load.d/rtl8723ds.conf"

depmod -a -b "$PKGROOT" 6.1.118

find "$PKGROOT" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +

mkdir -p "$PKGROOT/DEBIAN"
INSTALLED_SIZE="$(du -sk --exclude=DEBIAN "$PKGROOT" | awk '{print $1}')"
cat > "$PKGROOT/DEBIAN/control" <<EOF
Package: $PKG
Version: $VERSION
Section: kernel
Priority: optional
Architecture: arm64
Maintainer: LankeOS <root@unihiker>
Installed-Size: $INSTALLED_SIZE
Description: UNIHIKER M10 Linux kernel 6.1.118
EOF
printf '/etc/modules-load.d/rtl8723ds.conf\n' > "$PKGROOT/DEBIAN/conffiles"
(
    cd "$PKGROOT"
    find . -path ./DEBIAN -prune -o -type f -print \
        | sed 's#^\./##' | sort | xargs md5sum > DEBIAN/md5sums
)

rm -f "$DEB"
dpkg-deb --build --root-owner-group "$PKGROOT" "$DEB" >/dev/null

cp -f "$KOBJ/arch/arm64/boot/Image" "$OUT/Image-6.1.118"
cp -f "$KOBJ/.config" "$OUT/config-6.1.118"
cp -f "$ROOT/assets/rk3308bs-unihikerM10.dtb" "$OUT/rk3308bs-unihikerM10.dtb"

"$ROOT/scripts/verify.sh" "$DEB" "$OUT/Image-6.1.118" "$OUT/config-6.1.118"

(
    cd "$OUT"
    rm -f SHA256SUMS
    sha256sum "$(basename "$DEB")" Image-6.1.118 config-6.1.118 rk3308bs-unihikerM10.dtb > SHA256SUMS
)
echo "==> Done: $DEB"
