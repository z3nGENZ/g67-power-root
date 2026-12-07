#!/bin/bash
# Fix 2: integrate KernelSU MANUALLY with hard verification at every step, rebuild, prove KSU in Image.
WS=~/muse-home/kernel-build
cd "$WS"
exec > >(tee -a "$WS/build.log") 2>&1
set -x
say() { echo "=== $1 ==="; echo "$1" > "$WS/STATUS.txt"; }
fail() { echo "BUILD FAILED: $1" > "$WS/STATUS.txt"; echo "BUILD FAILED: $1"; exit 1; }

say "FIX2: manual KernelSU integration"
cd "$WS"
if [ ! -d KernelSU/kernel ]; then
  rm -rf KernelSU
  n=0
  until [ $n -ge 3 ]; do
    git clone --depth=1 --branch v3.3.1 https://github.com/tiann/KernelSU KernelSU && break
    n=$((n+1)); rm -rf KernelSU; sleep 5
  done
fi
[ -f KernelSU/kernel/Kconfig ] || fail "KernelSU clone missing kernel/Kconfig"
ls KernelSU/kernel | head -5

cd "$WS/common"
ln -sfn ../../KernelSU/kernel drivers/kernelsu
[ -f drivers/kernelsu/Kconfig ] || fail "drivers/kernelsu symlink broken"
grep -q 'drivers/kernelsu/Kconfig' drivers/Kconfig || echo 'source "drivers/kernelsu/Kconfig"' >> drivers/Kconfig
grep -q 'kernelsu/' drivers/Makefile || echo 'obj-$(CONFIG_KSU) += kernelsu/' >> drivers/Makefile
grep -n kernelsu drivers/Kconfig drivers/Makefile

say "FIX2: canonical defconfig with KSU (verified)"
CLANG_DIR=$(ls -d "$WS"/prebuilts/clang/host/linux-x86/clang-r*/bin 2>/dev/null | sort | tail -1)
[ -n "$CLANG_DIR" ] || fail "clang prebuilt not found"
export PATH="$CLANG_DIR:$PATH"
git checkout -- arch/arm64/configs/gki_defconfig || fail "restore defconfig"
rm -rf /tmp/kcfg
make ARCH=arm64 LLVM=1 O=/tmp/kcfg gki_defconfig || fail "gki_defconfig"
./scripts/config --file /tmp/kcfg/.config --enable KSU
make ARCH=arm64 LLVM=1 O=/tmp/kcfg olddefconfig || fail "olddefconfig"
grep -q "^CONFIG_KSU=y" /tmp/kcfg/.config || fail "CONFIG_KSU dropped by olddefconfig"
make ARCH=arm64 LLVM=1 O=/tmp/kcfg savedefconfig || fail "savedefconfig"
cp /tmp/kcfg/defconfig arch/arm64/configs/gki_defconfig
grep -q "^CONFIG_KSU=y" arch/arm64/configs/gki_defconfig || fail "CONFIG_KSU missing in final defconfig"
echo "CONFIG_KSU VERIFIED IN DEFCONFIG"

say "STEP 5/6 bazel build GKI kernel with KSU (long)"
cd "$WS"
tools/bazel run --jobs=10 //common:kernel_aarch64_dist -- --dist_dir="$WS/out/dist" || fail "bazel build"
[ -f "$WS/out/dist/Image" ] || fail "Image missing in out/dist"
strings "$WS/out/dist/Image" | grep -qi "kernelsu" || fail "KernelSU strings NOT found in Image"
strings "$WS/out/dist/Image" | grep -i "kernelsu" | head -3

say "BUILD DONE - KernelSU kernel ready in out/dist"
