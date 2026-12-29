# SoftBank-Air-5-LibWrt-CI

面向 **SoftBank Air 5 (OPPO CKB01, IPQ8072A 512MB + SDX55 5G)** 的 LibWrt `25.12-nss` 专用 CI 构建、5G 控制面/OEM 软件包及 USB / SDX55-NAND 持久化镜像打包仓库。

## 仓库分层架构

为确保向 `LiBwrt/LibWrt` 提交主线 PR 时**零专有二进制、零非标准目录、对其他机型零影响**，项目拆分为两部分：

1. **主线源码（[SoftBank-Air-5-LibWrt](https://github.com/baiyunquan/SoftBank-Air-5-LibWrt) 分支 `oppo-ckb01-upstream` → 待合并至 `LiBwrt/LibWrt:25.12-nss`）**：
   - 板级 DTS（`ipq8072-ckb01.dts`，双核 NSS + GICv2m MSI + 512MB）、`ipq807x.mk`、`02_network`、`11-ath11k-caldata`、`uboot-envtools`、`ipq-wifi-oppo_ckb01`
   - 严格板级门控的 SDX55 MHI 内核补丁（`1001` / `1002`）
   - `qca-nss-pbuf.init` 可选双核 UCI 覆盖支持
   - 纯 GPL-2.0 内核模块 `package/kernel/rmnet-nss`
2. **本仓库（`SoftBank-Air-5-LibWrt-CI`）**：
   - `.github/workflows/build-air5-libwrt.yml`：手动 `workflow_dispatch` 构建工作流，支持自由指定 `libwrt_repo` 与 `libwrt_ref`
   - `config/ckb01-libwrt-512m.config`：512MB 双核 NSS + `rmnet_nss` + SquashFS/USB/NAND 完整构建配置
   - `packages/`：`ckb01-modem`、`luci-app-ckb01-modem`、`ckb01-oem-tools`（含 SDX55 OEM runtime 与一键升级脚本 `ckb01-sdx55-upgrade`）
   - `ckb01-files/`：512MB 紧凑型双核 `pbuf` 配置、ART 启动校验、Wi-Fi/LED/心跳/MHI IRQ 亲和性与 `ckb01-nss-status`
   - `overlays/target/linux/generic/other-files/init`：仅在 Air 5 构建时注入的 USB / SDX55-NAND `AIR5ROOT`（SquashFS + ext4 Overlay）引导 `/init`
   - `scripts/ckb01/`：FIT / USB 持久化 / USB Superfloppy / SDX55-NAND 打包校验脚本与 `patch-nss-feeds.sh`
   - `docs/nss-packages-rawip.patch`：用于向 `laipeng668/nss-packages` (`NSS-LibWrt`) 提交 `qca-nss-ecm` `ECM_INTERFACE_RAWIP_ENABLE` 支持的 4 行配套 PR 补丁草案

## 如何触发构建

在 GitHub 本仓库页面打开 **Actions → Build Air 5 LibWrt (IPQ8072A Dual-Core NSS) → Run workflow**：

| 参数 | 默认值 | 说明 |
| :--- | :--- | :--- |
| `libwrt_repo` | `baiyunquan/SoftBank-Air-5-LibWrt` | 主线 PR 合并后可改为 `LiBwrt/LibWrt` |
| `libwrt_ref` | `oppo-ckb01-upstream` | 主线 PR 合并后可改为 `25.12-nss` |
| `nss_fw` | `12.5` | 可选 QSDK NSS 固件版本（`12.5` / `11.4`） |
| `publish_release` | `false` | 是否顺便发布 GitHub Pre-release |

## 构建产物说明

- `libwrt-qualcommax-ipq807x-oppo_ckb01-initramfs-uImage.itb` / `uimage-initramfs.itb`（及 `.sha256`）：原始 FIT 引导镜像，已按 `SoftBank-Air-5-U-Boot` `air5_fit_ok()` 规格做非阻塞校验，`/init` 支持解析 U-Boot 传入的 `air5.boot_source=ram|external|internal`
- `air5-ckb01-usb.img.gz`：双分区 MBR 持久化 U 盘镜像（分区 1 `AIR5BOOT` FAT16 + 分区 2 `AIR5ROOT` SquashFS+ext4 Overlay，首次启动自动扩容外置 U 盘，跳过内置 SDX55 虚拟盘）
- `air5-ckb01-usb-default.img.gz`：原厂 U-Boot `usb 0:0` 整盘 FAT16 Superfloppy 临时 RAM 启动镜像
- `nand/air5-rw.img` / `nand/air5-rw.img.gz` / `nand/air5-rw.img.sha256`：SDX55 `/data/air5-openwrt/air5-rw.img` **140 MiB**（`146,800,640` 字节）双 LUN 持久化镜像，严格通过 `SoftBank-Air-5-U-Boot` `air5_layout()` 校验，可直接解压后配合 `air5-rw.img.sha256` 在 U-Boot Web 恢复页刷入 LUN1（注意保持与 LUN0 内核 `BUILD_ID` 一致），亦可在外置 USB 系统内直接运行 `ckb01-sdx55-upgrade` 一键写入 LUN0 + LUN1
