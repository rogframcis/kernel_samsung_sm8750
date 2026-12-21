# kernel_samsung_sm8750

面向骁龙 8 Elite（SM8750）三星 Galaxy S25 系列的自定义 GKI 内核，基于 Google ACK `android15-6.6`（`6.6.161` / KMI `8`），仅支持 **KernelSU 官方 LKM**。

## 支持机型

| 机型 | 型号 | 代号 |
| :--- | :--- | :--- |
| Galaxy S25 | SM-S931 | `pa1q` |
| Galaxy S25+ | SM-S936 | `pa2q` |
| Galaxy S25 Ultra | SM-S938 | `pa3q` |
| Galaxy S25 Edge | SM-S937 | `psq` |

## 主要特性

- **官方 KernelSU LKM**：保留 `KPROBES` / `KRETPROBES` / `KALLSYMS` / `KALLSYMS_ALL`，不内置 Root（显式禁用 `KSU` / `KSU_SUSFS` / `ZEROMOUNT` / `KPM`），刷入后配合官方 KernelSU 管理器使用。
- **Re:Kernel 11.6**：Generic Netlink 通信（禁用旧 netlink 与 network hook），配合墓碑/冻结器使用。
- **Baseband-guard（LSM）**：基带分区写保护（`BBG_BLOCK_BOOT` / `BBG_BLOCK_RECOVERY` 关闭）。
- **原生内联 UID 优先级过滤**：`build/features/prio_uid_filter.patch` 直接内联于 `kernel/sys.c` 与 `block/ioprio.c`，限制跨应用用户优先级查询，无需外置模块。
- **平台对齐与精简**：`GKI_DYNAMIC_TASK_STRUCT_SIZE`（512）、`LTO_NONE`、`ZRAM_WRITEBACK` / `ZRAM_MULTI_COMP`、`CIFS`、`USB_NET_SMSC75XX/95XX`；已移除 `yucca_fast_charge`、`ntsync`、`Droidspaces` 等非必要特性（详见 `build/test_feature_integration.sh` 门禁）。
- **网络与文件系统**：默认 `FQ + BBR`、`IPv6 NAT`、`ipset`（含 `xt_set`）、`xt_HL`、`NTFS3`（含 LZX/XPRESS）、`TMPFS` ACL / xattr / inode64。

## 编译与刷入

工具链：`clang-r510928`（GitHub Actions 会自动拉取预编译工具链与 AnyKernel3）。

```bash
./build.sh lkm --pack
```

产物位于 `out/lkm/`：
- `SM8750_LKM_*.zip`：AnyKernel3 卡刷包
- `SM8750_LKM_*_boot.img`：三星 v4 `boot.img`（可直接刷入 `boot` 分区）

也可以在 GitHub Actions 中手动触发 **Build SM8750 LKM Kernel**，勾选 `create_release` 自动发布 Release。

## 致谢

- Linux Kernel / Google Android Common Kernel (`android15-6.6`) / Samsung Open Source
- 预编译工具链：[`yucca-a/sm8750-toolchain`](https://github.com/yucca-a/sm8750-toolchain)
- 打包工具：[`fei-ke/AnyKernel3`](https://github.com/fei-ke/AnyKernel3)（`s25` 分支）
- UID 优先级过滤规则参考：[`aerath-stuff/fgetpriority`](https://github.com/aerath-stuff/fgetpriority)

## 许可

遵循 Linux 内核原协议 `GPL-2.0 WITH Linux-syscall-note`（详见 [COPYING](COPYING) 与各源文件版权头）。
