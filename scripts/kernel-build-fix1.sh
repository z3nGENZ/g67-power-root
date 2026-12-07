#!/bin/bash
# Fix 1: regenerate gki_defconfig canonically (savedefconfig) with KSU enabled, then rebuild.
WS=~/muse-home/kernel-build
cd "$WS"
exec > >(tee -a "$WS/build.log") 2>&1
set -x
say() { echo "=== $1 ==="; echo "$1" > "$WS/STATUS.txt"; }
fail() { echo "BUILD FAILED: $1" > "$WS/STATUS.txt"; echo "BUILD FAILED: $1"; exit 1; }

say "FIX1: canonical defconfig with KSU"
CLANG_DIR=$(ls -d "$WS"/prebuilts/clang/host/linux-x86/clang-r*/bin 2>/dev/null | sort | tail -1)
echo "CLANG_DIR=$CLANG_DIR"
[ -n "$CLANG_DIR" ] || fail "clang prebuilt not found"
export PATH="$CLANG_DIR:$PATH"
cd "$WS/common"
git checkout -- arch/arm64/configs/gki_defconfig || fail "restore defconfig"
rm -rf /tmp/kcfg
make ARCH=arm64 LLVM=1 O=/tmp/kcfg gki_defconfig || fail "gki_defconfig"
./scripts/config --file /tmp/kcfg/.config --enable KSU
make ARCH=arm64 LLVM=1 O=/tmp/kcfg olddefconfig || fail "olddefconfig"
make ARCH=arm64 LLVM=1 O=/tmp/kcfg savedefconfig || fail "savedefconfig"
cp /tmp/kcfg/defconfig arch/arm64/configs/gki_defconfig
grep -c "CONFIG_KSU=y" arch/arm64/configs/gki_defconfig

say "STEP 5/6 bazel build GKI kernel (long)"
cd "$WS"
tools/bazel run --jobs=10 //common:kernel_aarch64_dist -- --dist_dir="$WS/out/dist" || fail "bazel build"
ls -la "$WS/out/dist"
[ -f "$WS/out/dist/Image" ] || fail "Image missing in out/dist"

say "BUILD DONE - Image ready in out/dist"
