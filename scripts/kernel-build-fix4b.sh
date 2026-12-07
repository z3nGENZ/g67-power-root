#!/bin/bash
# Fix 4b: same as fix4, but the full-history fetch retries with stall detection.
WS=~/muse-home/kernel-build
cd "$WS"
exec > >(tee -a "$WS/build.log") 2>&1
set -x
say() { echo "=== $1 ==="; echo "$1" > "$WS/STATUS.txt"; }
fail() { echo "BUILD FAILED: $1" > "$WS/STATUS.txt"; echo "BUILD FAILED: $1"; exit 1; }

say "FIX4B: fetch full history (retry loop) and checkout exact stock commit"
cd "$WS/common"
git config http.lowSpeedLimit 1000
git config http.lowSpeedTime 120
ok=0
for try in 1 2 3 4; do
  echo "fetch attempt $try"
  if timeout 1800 git fetch --unshallow aosp android15-6.6; then ok=1; break; fi
  echo "attempt $try failed/stalled, retrying after 10s"
  sleep 10
done
[ "$ok" = 1 ] || fail "unshallow fetch after retries"
git checkout c901ea41aa32 || fail "checkout exact commit"
git rev-parse HEAD
head -5 Makefile | grep -E "VERSION|PATCHLEVEL|SUBLEVEL"

say "FIX4B: re-apply KernelSU wiring"
[ -d "$WS/KernelSU/kernel" ] || fail "KernelSU clone missing"
ln -sfn ../../KernelSU/kernel drivers/kernelsu
[ -f drivers/kernelsu/Kconfig ] || fail "drivers/kernelsu symlink broken"
grep -q 'drivers/kernelsu/Kconfig' drivers/Kconfig || echo 'source "drivers/kernelsu/Kconfig"' >> drivers/Kconfig
grep -q 'kernelsu/' drivers/Makefile || echo 'obj-$(CONFIG_KSU) += kernelsu/' >> drivers/Makefile
grep -n kernelsu drivers/Kconfig drivers/Makefile

say "FIX4B: bazel build exact-commit KSU kernel (long)"
cd "$WS"
tools/bazel run --jobs=10 //common:kernel_aarch64_dist -- --dist_dir="$WS/out/dist2" || fail "bazel build"
[ -f "$WS/out/dist2/Image" ] || fail "Image missing in out/dist2"
strings "$WS/out/dist2/Image" | grep -m1 "Linux version"
strings "$WS/out/dist2/Image" | grep -m1 "Linux version" | grep -q "6.6.118" || fail "version is not 6.6.118"
strings "$WS/out/dist2/Image" | grep -qi "kernelsu" || fail "KernelSU strings NOT found in Image"
echo "KSU + 6.6.118 VERIFIED IN IMAGE"

say "FIX4B: repack boot-ksu2.img (no flashing)"
adb devices | grep -w device || fail "phone not on adb for repack"
adb push "$WS/out/dist2/Image" /data/local/tmp/Image-ksu2 >/dev/null
adb push ~/muse-home/phone-g67power/boot.img /data/local/tmp/boot.img >/dev/null
adb shell su -c "ls /data/local/tmp/magiskboot 2>/dev/null || cp /data/adb/magisk/magiskboot /data/local/tmp/magiskboot; rm -rf /data/local/tmp/kx4; mkdir /data/local/tmp/kx4; cd /data/local/tmp/kx4; /data/local/tmp/magiskboot unpack ../boot.img; cp ../Image-ksu2 kernel; /data/local/tmp/magiskboot repack ../boot.img; ls -la new-boot.img" || fail "repack"
adb pull /data/local/tmp/kx4/new-boot.img ~/muse-home/phone-g67power/kernel/boot-ksu2.img || fail "pull repacked"
ls -la ~/muse-home/phone-g67power/kernel/boot-ksu2.img

say "BUILD DONE - exact 6.6.118 KernelSU kernel + boot-ksu2.img ready"
