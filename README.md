# UNIHIKER M10 6.1.118 内核可复现构建工作流

从固定提交的源码构建与现有固件同功能的 Linux 6.1.118 内核，并**从源码编译** `RTL8723DS.ko` 和 `hci_uart.ko`，不再使用 BSP 预编译 `.ko`。

## 来源（全部固定版本）

### 内核
- 仓库：`https://github.com/UNIHIKER/kernel.git`
- 分支：`unhikerM10-6.1.118-product`
- 固定 commit：`e7327b516424352cfea3feaf4ec5472b1c959cf3`
- defconfig：`arch/arm64/configs/unihikerM10_linux_defconfig`

### Wi-Fi / 蓝牙驱动（官方仓库，构建时按固定提交稀疏获取）
- 仓库：`https://github.com/UNIHIKER/unihikerM10-product-BSP.git`
- 固定 commit：`7781207ad45a7036a4fa7d2968c7930fe5f2d3da`（2026-12-24 官方 main）
- 路径：`external/rkwifibt/drivers/rtl8723ds`、`external/rkwifibt/drivers/bluetooth_uart_driver`
- 目录树 hash：
  - rtl8723ds: `267d270d382b9d1917dc516ea28c7100c7a6c966`
  - bluetooth_uart_driver: `764eacf9eef54c8e972006885d5a062f5f0c2c9c`
- 驱动源码**不提交进本仓库**；`scripts/fetch-sources.sh` 从官方 commit 以 `blob:none` 部分获取，校验目录树 hash 后仅把这两个驱动目录和 `LICENSE` 导出到 gitignore 的 `.work/rkwifibt/`。
- 驱动版本与原有 BSP 预编译模块完全一致：
  - `RTL8723DS.ko`：`v5.13.5-91-gf00b2a755.20241203_COEX20220930-4541`
  - `hci_uart.ko`：`2.2.813d11a.20230526-133752`

### 板级资产
- `assets/rk3308bs-unihikerM10.dtb`（md5 `81b48225efe078e60bfa5bc43bdf7c71`）：V0.5.0 原厂 DTB，已用 `fdtput` 修正 aliases（`mmc0=/mmc@ff480000`、`mmc1=/mmc@ff490000`、`serial0=/serial@ff0a0000`），以适配原厂 U-Boot 的 `root=/dev/mmcblk1p5`
- `assets/rtl8723ds.conf`（md5 `1d871ba362cc73c4d7b5bc1ab1eaea8e`）：`/etc/modules-load.d/rtl8723ds.conf`

## 需要
- Docker
- 首次 fetch 需要访问 GitHub
- 磁盘约 4 GiB（内核源码 + kbuild + staging）

## 构建

```sh
# 可选：从 Dockerfile 构建镜像（不指定时默认使用已有 unihiker-kbuild:bookworm）
make image

# 拉取固定内核源码、编译内核+模块、打包 deb、验证
make build
# 或
./build.sh
```

清空构建目录：

```sh
make clean
```

可覆盖环境变量：

```sh
VERSION=6.1.118-1+unihiker0.6.0 ./build.sh
JOBS=16 ./build.sh
IMAGE=unihiker-kbuild:bookworm ./build.sh
```

## 产物

```text
out/unihiker-kernel-6.1.118_6.1.118-1+unihiker0.6.0_arm64.deb
out/Image-6.1.118
out/config-6.1.118
out/rk3308bs-unihikerM10.dtb
out/SHA256SUMS
```

Debian 包内容：

- `/boot/vmlinuz-6.1.118`（内核 `Image`）
- `/boot/dtbs/6.1.118/rockchip/rk3308bs-unihikerM10.dtb`
- `/lib/modules/6.1.118/kernel/**`（内核编译出的 163 个模块 + 源码编译的 2 个驱动模块）
  - `/lib/modules/6.1.118/kernel/drivers/bluetooth/hci_uart.ko`（从 `drivers/bluetooth_uart_driver` 编译）
  - `/lib/modules/6.1.118/kernel/drivers/wifi/RTL8723DS.ko`（从 `drivers/rtl8723ds` 编译）
- `/lib/modules/6.1.118/modules.*`（`depmod` 生成）
- conffile `/etc/modules-load.d/rtl8723ds.conf`

## 可复现性
- 源码 commit、驱动目录树哈希、DTB/配置文件 md5 均在 `scripts/fetch-sources.sh` / `scripts/verify.sh` 校验
- 构建容器内路径固定为 `/work/.work/...`
- 固定 `KBUILD_BUILD_USER=unihiker`、`KBUILD_BUILD_HOST=unihiker-kbuild`、`KBUILD_BUILD_VERSION=1`、`KBUILD_BUILD_TIMESTAMP`（默认取内核 commit 时间 `2026-10-30 08:23:58 UTC`）和 `SOURCE_DATE_EPOCH=1793348638`
- `build-in-container.sh` 每次清空 `kbuild` 和 staging 目录后从头构建
- 构建后由 `scripts/verify.sh` 校验 deb 控制信息、模块版本/vermagic、`modules.dep`、cfg80211 内置状态、DTB/配置 md5，并确认不含 BSP 预编译模块引用
- 已在主机上两次独立构建（包括一次使用由本仓库 `Dockerfile` 新建的镜像）验证：`out/SHA256SUMS` 中的 deb、Image、config、DTB 哈希完全一致：
  - deb sha256：`73e7978500ff17364665c41bc60f6609f77ba79ab18fc59f777caa82d647748d`
  - Image sha256：`17de537e989f2ef5220aaaa463b2224e3d19964084db66305ae12bab0d825eb3`

## 安装提醒（UNIHIKER M10）
板子 `/boot` 是 vfat，直接覆盖已存在文件可能触发 dpkg 硬链接备份失败。安装新内核 deb 前先备份并删除旧 `/boot/vmlinuz-6.1.118` 和 `/boot/dtbs/6.1.118/rockchip/rk3308bs-unihikerM10.dtb`，再 `dpkg -i`，并保持 `apt-mark hold unihiker-kernel-6.1.118`。
