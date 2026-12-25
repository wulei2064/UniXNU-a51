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
| patches/xnu/ | Board XNU patch series and its `series` file |
| scripts/package.sh | Framework packaging template, copied unchanged |
| scripts/build-darwinboot.sh | Builds DarwinBoot.efi from the assembled tree |
| scripts/build-esp.sh | Unpacks the payload volume into a bootable ESP tree |
| proprietary-files.txt | Firmware files required from the device |
| .github/workflows/validate.yml | CI: dtc compile, defconfig, status, fetch, tree |
| .github/workflows/package.yml | Manual macOS-runner build of the kernel, UniXNU.efi, payload, DarwinBoot and the ESP tree |

## Verified so far

- USB boot works and the stock UEFI loads a non-Microsoft-signed EFI image once
  Secure Boot is off (GRUB menu reached from an external FAT32 disk).
- The UEFI GOP framebuffer renders correctly on the 2560x1600 panel.
- CI compiles `dts/a51.dts` with dtc and resolves defconfig, status, fetch and tree.
- The three board patches apply cleanly, in order, to `apple-oss-distributions/xnu` tag
  `xnu-10063.141.1` (commit `d8b80295118ef25ac3a784134bcf95cd8e88109f`), which is
  exactly the revision the profile pins. `status --json` resolves the series in CI.

## Board XNU patches

| Patch | What it does |
| --- | --- |
| `0001-sc8180x-el1pcen-physical-timer.patch` | Skips XNU's precautionary `CNTP_CTL_EL0` write. The stock Qualcomm UEFI leaves the HLOS at EL1 with `CNTHCTL_EL2.EL1PCEN` clear, so that write raises EC 0x00 inside `fiq_context_init()`, before any console exists. `a51-phys-timer=1` restores it. **Assumed, not measured on this board**: the same QHEE behaviour was measured on SM8350. |
| `0002-sc8180x-panic-psci-reset.patch` | Resets through PSCI `SYSTEM_RESET` after a panic instead of spinning forever, because this port has no PMGR. `panic-psci-delay=<seconds>` (default 10) keeps the panic log readable; `panic-psci-reset=0` restores the spin. |
| `0003-sc8180x-framebuffer-console.patch` | Mirrors kprintf onto the GOP framebuffer DarwinBoot puts in `boot_args.Video`. XNU's own video console never enables itself when the booter already asked for graphics mode, and this board has no serial console. `a51-fb-console=0` turns it off. |

## Missing before the first build

1. The memory node and `owned_memory_size` need the measured UEFI memory map.
2. The device tree has never been turned into an ADT; dtc compiles it, nothing else has run.
3. No board package exists yet: no USB root storage and no NVMe driver.
4. `.github/workflows/package.yml` exists but has never run: kernel, package, payload, DarwinBoot and the ESP tree have never been produced. It needs the repository secret `UNIXNU_UNIQUE_CHIP_ID` (8 hex digits) and a `macos-26` runner.
5. Patch 0001 has not been confirmed on hardware; if the firmware does allow EL1 access to the physical timer, the board needs `a51-phys-timer=1` or a default change.

## Safety

Stage 1 runs from an external USB disk. The internal NVMe, the Windows ESP,
the UEFI boot entries and the Secure Boot setting are not modified.
