# UniXNU-a51

Device repository for the Xiaomi Book 12.4 (codename a51, board TIMI TM2133,
Qualcomm SC8180X / Snapdragon 8cx Gen 2), following the
[UniXNU device repository specification](https://unixnu.com/porting/device-repository).

**Target: iPadOS 17.7.11 (arm64), not macOS.** SC8180X is ARMv8.2-A
(Kryo 495 = 4x Cortex-A76 + 4x Cortex-A55) and has no FEAT_PAuth. macOS 27.3 is
an arm64e-only target and UniXNU requires native PAC hardware for arm64e, so
macOS 27.3 is not reachable on this hardware. The board therefore selects the
`ipados-17.7.11-21H461` arm64 profile (iPad Pro 12.9-inch 2nd generation
personality), the same choice other non-PAC Qualcomm boards make.

Status: **draft. Nothing here has been built or booted yet.**

## Hardware

| Item | Value |
| --- | --- |
| SoC | SC8180X, Kryo 495 (4x A76 + 4x A55), ARMv8.2-A, no PAC |
| GPU | Adreno 680 (A6xx) |
| Memory | 8 GB LPDDR4X |
| Storage | NVMe, PCIe2 x4 |
| Panel | 2560x1600 DSC DSI |
| Wireless | WCN3990 (ath10k) |
| Audio | WCD9340 + WSA881x |
| Firmware | Stock ARM64 UEFI (TIMI XM28C2B0P16), Secure Boot disabled |

## Layout

| Path | Purpose |
| --- | --- |
| board.toml | Board configuration, components, payload and ADT inputs |
| feeds.toml | Pinned SoC source |
| configs/a51_defconfig | Kernel configuration |
| dts/a51.dts | Board device tree (includes the SoC DTSI) |
| porting.toml | Porting record |
| proprietary-files.txt | Firmware files required from the device |
| .github/workflows/validate.yml | CI: dtc compile, defconfig, status, fetch, tree |

## Verified so far

- USB boot works and the stock UEFI loads a non-Microsoft-signed EFI image once
  Secure Boot is off (GRUB menu reached from an external FAT32 disk).
- The UEFI GOP framebuffer renders correctly on the 2560x1600 panel.
- CI compiles `dts/a51.dts` with dtc and resolves defconfig, status, fetch and tree.

## Missing before the first build

1. The memory node and `owned_memory_size` need the measured UEFI memory map.
2. The device tree has never been turned into an ADT; dtc compiles it, nothing else has run.
3. No board package exists yet: no USB root storage, no console helpers, no XNU patches.
4. No packaging script: no ESP packer and no macOS-runner build workflow.

## Safety

Stage 1 runs from an external USB disk. The internal NVMe, the Windows ESP,
the UEFI boot entries and the Secure Boot setting are not modified.
