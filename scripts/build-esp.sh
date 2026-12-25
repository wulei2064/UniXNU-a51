#!/usr/bin/env bash
# Assemble the a51 boot ESP directory from a unixnu work directory.
#
# The board boots from an external USB stick with the stock ARM64 UEFI, so there
# is no boot image and no firmware volume: the payload volume produced by
# `unixnu build payload` is unpacked next to the removable-media boot file.
#
# Result layout (this is what the firmware and UniXNU.efi expect):
#   EFI/BOOT/BOOTAA64.EFI                 UniXNU.efi, the removable-media application
#   EFI/UniXNU/unixnu.toml                menu written by the payload step
#   EFI/UniXNU/Payloads/kernel.macho      prelinked kernel
#   EFI/UniXNU/Payloads/kernel.macho.adt  Apple device tree sidecar
#   EFI/UniXNU/Payloads/DarwinBoot.efi    loader named by the [[driver]] entry
#
# Usage:
#   scripts/build-esp.sh --work out/a51/<profile>/<config> --out build/esp
#   scripts/build-esp.sh --work ... --out ... --install /Volumes/A51BOOT [--force]
#
# --install copies the tree into an already mounted FAT volume. It refuses a
# directory that is not a mounted msdos volume, one that has no EFI directory,
# and an existing EFI/BOOT/BOOTAA64.EFI unless --force is given, so it cannot
# silently replace a working bootloader.
set -euo pipefail

usage() {
  sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'
}

die() { echo "error: $*" >&2; exit 1; }

WORK=""
OUT=""
INSTALL=""
FORCE=0

while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --work) [ $# -ge 2 ] || die "--work requires a path"; WORK="$2"; shift 2 ;;
    --work=*) WORK="${1#*=}"; shift ;;
    --out) [ $# -ge 2 ] || die "--out requires a path"; OUT="$2"; shift 2 ;;
    --out=*) OUT="${1#*=}"; shift ;;
    --install) [ $# -ge 2 ] || die "--install requires a path"; INSTALL="$2"; shift 2 ;;
    --install=*) INSTALL="${1#*=}"; shift ;;
    --force) FORCE=1; shift ;;
    *) die "unknown option: $1" ;;
  esac
done

[ -n "$WORK" ] || { usage >&2; exit 2; }
[ -n "$OUT" ] || { usage >&2; exit 2; }
WORK=$(cd "$WORK" && pwd)

PAYLOAD="$WORK/payload/payload.img"
UNIXNU_EFI="${UNIXNU_EFI:-$WORK/package/Build/Out/AARCH64-DEBUG/UniXNU.efi}"
DARWINBOOT_EFI="${DARWINBOOT_EFI:-$WORK/darwinboot-build/DarwinBoot.efi}"

[ -f "$PAYLOAD" ] || die "no payload volume at $PAYLOAD (run unixnu build payload)"
[ -f "$UNIXNU_EFI" ] || die "no UniXNU.efi at $UNIXNU_EFI (run unixnu build package, or set UNIXNU_EFI)"
[ -f "$DARWINBOOT_EFI" ] || die "no DarwinBoot.efi at $DARWINBOOT_EFI (run scripts/build-darwinboot.sh, or set DARWINBOOT_EFI)"
command -v mcopy >/dev/null || die "mcopy not found (brew install mtools)"

rm -rf "$OUT"
mkdir -p "$OUT"
export MTOOLS_SKIP_CHECK=1
mcopy -i "$PAYLOAD" -s -Q -m '::/EFI' "$OUT"

[ -f "$OUT/EFI/UniXNU/unixnu.toml" ] || die "the payload volume has no EFI/UniXNU/unixnu.toml"
[ -f "$OUT/EFI/UniXNU/Payloads/kernel.macho" ] || die "the payload volume has no kernel.macho"
[ -f "$OUT/EFI/UniXNU/Payloads/kernel.macho.adt" ] || die "the payload volume has no kernel.macho.adt"
grep -q 'DarwinBoot.efi' "$OUT/EFI/UniXNU/unixnu.toml" ||
  die "EFI/UniXNU/unixnu.toml has no [[driver]] entry for DarwinBoot.efi; board.toml [payload] loader must not be \"firmware\""

mkdir -p "$OUT/EFI/BOOT"
cp "$UNIXNU_EFI" "$OUT/EFI/BOOT/BOOTAA64.EFI"
cp "$DARWINBOOT_EFI" "$OUT/EFI/UniXNU/Payloads/DarwinBoot.efi"

if [ -n "$INSTALL" ]; then
  [ -d "$INSTALL" ] || die "--install: $INSTALL is not a directory"
  mount | grep -q " on $INSTALL " || die "--install: $INSTALL is not a mount point"
  mount | grep " on $INSTALL " | grep -qi 'msdos\|fat' || die "--install: $INSTALL is not a mounted FAT volume"
  [ -d "$INSTALL/EFI" ] || die "--install: $INSTALL/EFI does not exist; refusing to create an ESP layout on an unknown volume"
  if [ -e "$INSTALL/EFI/BOOT/BOOTAA64.EFI" ] && [ "$FORCE" != 1 ]; then
    die "--install: $INSTALL/EFI/BOOT/BOOTAA64.EFI already exists; pass --force to replace it"
  fi
  mkdir -p "$INSTALL/EFI/BOOT" "$INSTALL/EFI/UniXNU/Payloads"
  cp "$OUT/EFI/BOOT/BOOTAA64.EFI" "$INSTALL/EFI/BOOT/BOOTAA64.EFI"
  cp "$OUT/EFI/UniXNU/unixnu.toml" "$INSTALL/EFI/UniXNU/unixnu.toml"
  cp "$OUT/EFI/UniXNU/Payloads/"* "$INSTALL/EFI/UniXNU/Payloads/"
  echo "== installed into $INSTALL"
fi

echo "== ESP tree: $OUT"
find "$OUT" -type f | sort | while read -r f; do
  printf '  %s  (%s bytes)\n' "${f#$OUT/}" "$(wc -c < "$f" | tr -d ' ')"
done