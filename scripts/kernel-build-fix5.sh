#!/bin/bash
# Fix 5: exact stock commit c901ea41aa32 (found in the 2026-01 GKI release line) + KernelSU. NO FLASHING.
WS=~/muse-home/kernel-build
cd "$WS"
exec > >(tee -a "$WS/build.log") 2>&1
set -x
say() { echo "=== $1 ==="; echo "$1" > "$WS/STATUS.txt"; }
fail() { echo "BUILD FAILED: $1" > "$WS/STATUS.txt"; echo "BUILD FAILED: $1"; exit 1; }

say "FIX5: checkout exact stock commit c901ea41aa32"
cd "$WS/common"
git cat-file -t c901ea41aa32 || fail "exact commit object missing"
git checkout -- drivers/Kconfig drivers/Makefile
rm -f drivers/kernelsu
git checkout c901ea41aa32 || fail "checkout exact commit"
git rev-parse HEAD
head -5 Makefile | grep -E "VERSION|PATCHLEVEL|SUBLEVEL"

say "FIX5: re-apply KernelSU wiring"
[ -d "$WS/KernelSU/kernel" ] || fail "KernelSU clone missing"
ln -sfn ../../KernelSU/kernel drivers/kernelsu
[ -f drivers/kernelsu/Kconfig ] || fail "drivers/kernelsu symlink broken"
grep -q 'drivers/kernelsu/Kconfig' drivers/Kconfig || echo 'source "drivers/kernelsu/Kconfig"' >> drivers/Kconfig
grep -q 'kernelsu/' drivers/Makefile || echo 'obj-$(CONFIG_KSU) += kernelsu/' >> drivers/Makefile
grep -n kernelsu drivers/Kconfig drivers/Makefile

say "FIX5: bazel build exact-commit KSU kernel (long)"
cd "$WS"
tools/bazel run --jobs=10 //common:kernel_aarch64_dist -- --dist_dir="$WS/out/dist2" || fail "bazel build"
[ -f "$WS/out/dist2/Image" ] || fail "Image missing in out/dist2"
strings "$WS/out/dist2/Image" | grep -m1 "Linux version"
strings "$WS/out/dist2/Image" | grep -m1 "Linux version" | grep -q "6.6.118" || fail "version is not 6.6.118"
strings "$WS/out/dist2/Image" | grep -m1 "Linux version" | grep -q "c901ea41aa32" || fail "version lacks exact commit hash"
strings "$WS/out/dist2/Image" | grep -qi "kernelsu" || fail "KernelSU strings NOT found in Image"
echo "KSU + EXACT 6.6.118 COMMIT VERIFIED IN IMAGE"

say "FIX5: repack boot-ksu2.img (no flashing)"
adb devices | grep -w device || fail "phone not on adb for repack"
adb push "$WS/out/dist2/Image" /data/local/tmp/Image-ksu2 >/dev/null
adb push ~/muse-home/phone-g67power/boot.img /data/local/tmp/boot.img >/dev/null
adb shell su -c "ls /data/local/tmp/magiskboot 2>/dev/null || cp /data/adb/magisk/magiskboot /data/local/tmp/magiskboot; rm -rf /data/local/tmp/kx4; mkdir /data/local/tmp/kx4; cd /data/local/tmp/kx4; /data/local/tmp/magiskboot unpack ../boot.img; cp ../Image-ksu2 kernel; /data/local/tmp/magiskboot repack ../boot.img; ls -la new-boot.img" || fail "repack"
adb pull /data/local/tmp/kx4/new-boot.img ~/muse-home/phone-g67power/kernel/boot-ksu2.img || fail "pull repacked"
ls -la ~/muse-home/phone-g67power/kernel/boot-ksu2.img

say "BUILD DONE - exact 6.6.118 KernelSU kernel + boot-ksu2.img ready"
