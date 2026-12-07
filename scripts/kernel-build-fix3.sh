#!/bin/bash
# Fix 3: KSU is default-y in its Kconfig. Pristine defconfig + wired drivers = KSU in. Rebuild + prove.
WS=~/muse-home/kernel-build
cd "$WS"
exec > >(tee -a "$WS/build.log") 2>&1
set -x
say() { echo "=== $1 ==="; echo "$1" > "$WS/STATUS.txt"; }
fail() { echo "BUILD FAILED: $1" > "$WS/STATUS.txt"; echo "BUILD FAILED: $1"; exit 1; }

say "FIX3: pristine defconfig, KSU via default-y"
[ -f common/drivers/kernelsu/Kconfig ] || fail "kernelsu wiring lost"
cd "$WS/common"
git checkout -- arch/arm64/configs/gki_defconfig || fail "restore defconfig"

say "STEP 5/6 bazel build GKI kernel with KSU (long)"
cd "$WS"
tools/bazel run --jobs=10 //common:kernel_aarch64_dist -- --dist_dir="$WS/out/dist" || fail "bazel build"
[ -f "$WS/out/dist/Image" ] || fail "Image missing in out/dist"
strings "$WS/out/dist/Image" | grep -qi "kernelsu" || fail "KernelSU strings NOT found in Image"
strings "$WS/out/dist/Image" | grep -i "kernelsu" | head -3

say "BUILD DONE - KernelSU kernel ready in out/dist"
