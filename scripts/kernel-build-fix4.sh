#!/bin/bash
# Fix 4: rebuild from the EXACT stock commit gc901ea41aa32 (6.6.118) + KernelSU, repack boot-ksu2.img. NO FLASHING.
WS=~/muse-home/kernel-build
cd "$WS"
exec > >(tee -a "$WS/build.log") 2>&1
set -x
say() { echo "=== $1 ==="; echo "$1" > "$WS/STATUS.txt"; }
fail() { echo "BUILD FAILED: $1" > "$WS/STATUS.txt"; echo "BUILD FAILED: $1"; exit 1; }

say "FIX4: fetch full history and checkout exact stock commit"
df -h / | tail -1
cd "$WS/common"
git fetch --unshallow origin android15-6.6 || fail "unshallow fetch"
git checkout c901ea41aa32 || fail "checkout exact commit"
git rev-parse HEAD
head -5 Makefile | grep -E "VERSION|PATCHLEVEL|SUBLEVEL"

say "FIX4: re-apply KernelSU wiring"
[ -d "$WS/KernelSU/kernel" ] || fail "KernelSU clone missing"
ln -sfn ../../KernelSU/kernel drivers/kernelsu
[ -f drivers/kernelsu/Kconfig ] || fail "drivers/kernelsu symlink broken"
grep -q 'drivers/kernelsu/Kconfig' drivers/Kconfig || echo 'source "drivers/kernelsu/Kconfig"' >> drivers/Kconfig
grep -q 'kernelsu/' drivers/Makefile || echo 'obj-$(CONFIG_KSU) += kernelsu/' >> drivers/Makefile
grep -n kernelsu drivers/Kconfig drivers/Makefile

say "FIX4: bazel build exact-commit KSU kernel (long)"
cd "$WS"
tools/bazel run --jobs=10 //common:kernel_aarch64_dist -- --dist_dir="$WS/out/dist2" || fail "bazel build"
[ -f "$WS/out/dist2/Image" ] || fail "Image missing in out/dist2"
strings "$WS/out/dist2/Image" | grep -m1 "Linux version"
strings "$WS/out/dist2/Image" | grep -m1 "Linux version" | grep -q "6.6.118" || fail "version is not 6.6.118"
strings "$WS/out/dist2/Image" | grep -qi "kernelsu" || fail "KernelSU strings NOT found in Image"
echo "KSU + 6.6.118 VERIFIED IN IMAGE"

say "FIX4: repack boot-ksu2.img (no flashing)"
adb devices | grep -w device || fail "phone not on adb for repack"
adb push "$WS/out/dist2/Image" /data/local/tmp/Image-ksu2 >/dev/null
adb push ~/muse-home/phone-g67power/boot.img /data/local/tmp/boot.img >/dev/null
adb shell su -c "ls /data/local/tmp/magiskboot 2>/dev/null || cp /data/adb/magisk/magiskboot /data/local/tmp/magiskboot; rm -rf /data/local/tmp/kx4; mkdir /data/local/tmp/kx4; cd /data/local/tmp/kx4; /data/local/tmp/magiskboot unpack ../boot.img; cp ../Image-ksu2 kernel; /data/local/tmp/magiskboot repack ../boot.img; ls -la new-boot.img" || fail "repack"
adb pull /data/local/tmp/kx4/new-boot.img ~/muse-home/phone-g67power/kernel/boot-ksu2.img || fail "pull repacked"
ls -la ~/muse-home/phone-g67power/kernel/boot-ksu2.img

say "BUILD DONE - exact 6.6.118 KernelSU kernel + boot-ksu2.img ready"
