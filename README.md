# UniXNU-a51

macOS 27.3 bring-up for the Xiaomi Book 12.4 (codename a51, board TIMI TM2133,
Qualcomm SC8180X / Snapdragon 8cx Gen 2), booting from the stock ARM64 UEFI.

Status: **draft. Nothing here has been built or booted yet.**

## Hardware

| Item | Value |
|---|---|
| SoC | SC8180X, Kryo 495 (4x A76 + 4x A55) |
| GPU | Adreno 680 (A6xx) |
| Memory | 8 GB LPDDR4X |
| Storage | NVMe, PCIe2 x4 |
| Panel | 2560x1600 DSC DSI |
| Wireless | WCN3990 (ath10k) |
| Audio | WCD9340 + WSA881x |

## Layout

| Path | Purpose |
|---|---|
| board.toml | Board configuration, components, payload and ADT inputs |
| feeds.toml | Pinned SoC source |
| configs/a51_macos_defconfig | Kernel configuration |
| dts/a51.dts | Board device tree (includes the SoC DTSI) |
| porting.toml | Porting record |
| proprietary-files.txt | Firmware files required from the device |

## Missing before the first build

1. The SoC repository must be pushed and pinned in feeds.toml.
2. The memory node and owned-memory window need the measured UEFI memory map.
3. The packaging scripts are not written yet: ESP packer, macOS data seed, CI workflow.
4. The device tree has never been compiled; dtc diagnostics are unknown.

## Safety

Stage 1 runs from an external USB disk. The internal NVMe, the Windows ESP,
the UEFI boot entries and the Secure Boot setting are not modified.
