# 源与固定校验值

| 组件 | 来源 | 固定版本 | 校验 |
|---|---|---|---|
| Linux kernel 6.1.118 | https://github.com/UNIHIKER/kernel.git | `e7327b516424352cfea3feaf4ec5472b1c959cf3` | commit hash |
| RTL8723DS WiFi driver | 官方 https://github.com/UNIHIKER/unihikerM10-product-BSP.git（fetch 到 `.work/`，不提交） | commit `7781207ad45a7036a4fa7d2968c7930fe5f2d3da` | tree `267d270d382b9d1917dc516ea28c7100c7a6c966`；版本 `v5.13.5-91-gf00b2a755.20241203_COEX20220930-4541` |
| Realtek Bluetooth UART driver | 官方 https://github.com/UNIHIKER/unihikerM10-product-BSP.git（fetch 到 `.work/`，不提交） | commit `7781207ad45a7036a4fa7d2968c7930fe5f2d3da` | tree `764eacf9eef54c8e972006885d5a062f5f0c2c9c`；版本 `2.2.813d11a.20230526-133752` |
| Board DTB | V0.5.0 factory DTB + aliases fix | md5 `81b48225efe078e60bfa5bc43bdf7c71` | `assets/rk3308bs-unihikerM10.dtb` |
| modules-load config | board rootfs | md5 `1d871ba362cc73c4d7b5bc1ab1eaea8e` | `assets/rtl8723ds.conf` |
