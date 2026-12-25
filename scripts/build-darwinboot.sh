#!/usr/bin/env bash
# Build DarwinBoot.efi for the a51 external-ESP boot path.
#
# board.toml sets [payload] loader = "payload", so `unixnu build payload` writes a
# `[[driver]] path = "Payloads/DarwinBoot.efi"` entry into EFI/UniXNU/unixnu.toml
# and expects UniXNU.efi to load DarwinBoot from the payload volume. The
# framework's package/build.sh only builds UniXNUPkg (UniXNU.efi, UniXNUDxe,
# UniXNURamDiskDxe and the smoke-test payloads), and `unixnu build firmware`
# needs a Mu-Silicium checkout this board does not have, so DarwinBoot is built
# here from the assembled tree's drivers/DarwinBoot with the same edk2 that
# `unixnu build package` uses.
#
# Usage:
#   scripts/build-darwinboot.sh --work out/a51/<profile>/<config> [--target DEBUG|RELEASE]
#
# --work is the unixnu work directory, the one that holds tree/, payload/ and
# kernel/. DarwinBoot.efi is left in <work>/darwinboot-build/.
set -euo pipefail

usage() {
  sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'
}

die() { echo "error: $*" >&2; exit 1; }

WORK=""
TARGET=DEBUG
TOOLCHAIN=CLANGPDB
JOBS=${JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)}

while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --work) [ $# -ge 2 ] || die "--work requires a path"; WORK="$2"; shift 2 ;;
    --work=*) WORK="${1#*=}"; shift ;;
    --target) [ $# -ge 2 ] || die "--target requires a value"; TARGET="$2"; shift 2 ;;
    --target=*) TARGET="${1#*=}"; shift ;;
    *) die "unknown option: $1" ;;
  esac
done

[ -n "$WORK" ] || { usage >&2; exit 2; }
WORK=$(cd "$WORK" && pwd)
TREE="$WORK/tree"
DARWINBOOT="$TREE/drivers/DarwinBoot"
PACKAGE="$TREE/package"
EDK2="${UNIXNU_EDK2:-$TREE/refer/edk2}"

[ -f "$DARWINBOOT/DarwinBootPkg/Driver/DarwinBoot.inf" ] || die "no DarwinBoot source at $DARWINBOOT (run unixnu fetch and unixnu tree)"
[ -f "$PACKAGE/UniXNUPkg/UniXNUPkg.dec" ] || die "no UniXNU package at $PACKAGE (run unixnu tree)"
[ -f "$EDK2/MdePkg/MdePkg.dec" ] || die "no edk2 tree at $EDK2 (run unixnu fetch, or set UNIXNU_EDK2)"

if [ ! -x "$EDK2/BaseTools/Source/C/bin/GenFw" ]; then
  echo "== building BaseTools C utilities"
  make -C "$EDK2/BaseTools/Source/C" -j"$JOBS" >/dev/null
fi

SCRATCH="$WORK/darwinboot-build"
mkdir -p "$SCRATCH/Conf"
for f in target tools_def build_rule; do
  if [ ! -f "$SCRATCH/Conf/$f.txt" ] || [ "$EDK2/BaseTools/Conf/$f.template" -nt "$SCRATCH/Conf/$f.txt" ]; then
    cp "$EDK2/BaseTools/Conf/$f.template" "$SCRATCH/Conf/$f.txt"
  fi
done

export WORKSPACE="$SCRATCH"
export PACKAGES_PATH="$DARWINBOOT:$PACKAGE:$EDK2"
export EDK_TOOLS_PATH="$EDK2/BaseTools"
export CONF_PATH="$SCRATCH/Conf"
export PYTHON_COMMAND=${PYTHON_COMMAND:-python3}
export PATH="$EDK_TOOLS_PATH/BinWrappers/PosixLike:$EDK_TOOLS_PATH/Source/C/bin:$PATH"

if [ -z "${CLANG_BIN:-}" ]; then
  CLANG=$(command -v clang) || die "clang not found"
  export CLANG_BIN="$(dirname "$CLANG")/"
fi

echo "== edk2: $EDK2"
echo "== build DarwinBoot AARCH64 $TARGET $TOOLCHAIN"
build -p DarwinBootPkg/DarwinBoot.dsc -a AARCH64 -b "$TARGET" -t "$TOOLCHAIN" -n "$JOBS"

EFI="$SCRATCH/build/DarwinBoot/${TARGET}_${TOOLCHAIN}/AARCH64/DarwinBoot.efi"
[ -f "$EFI" ] || die "DarwinBoot.efi was not produced at $EFI"
cp "$EFI" "$SCRATCH/DarwinBoot.efi"
echo "== $SCRATCH/DarwinBoot.efi ($(wc -c < "$SCRATCH/DarwinBoot.efi" | tr -d ' ') bytes)"
