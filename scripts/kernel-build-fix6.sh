#!/bin/bash
# Fix 6: ISOLATION TEST - exact stock commit, NO KernelSU (pristine build). NO FLASHING.
WS=~/muse-home/kernel-build
cd "$WS"
exec > >(tee -a "$WS/build.log") 2>&1
set -x
say() { echo "=== $1 ==="; echo "$1" > "$WS/STATUS.txt"; }
fail() { echo "BUILD FAILED: $1" > "$WS/STATUS.txt"; echo "BUILD FAILED: $1"; exit 1; }

say "FIX6: stash KernelSU wiring for a pristine build"
cd "$WS/common"
git rev-parse HEAD | grep -q "^c901ea41aa32" || fail "not on exact commit"
git stash push -m ksu-wiring drivers/Kconfig drivers/Makefile || fail "stash wiring"
rm -f drivers/kernelsu
git status --short | head -3

say "FIX6: bazel build pristine kernel (long)"
cd "$WS"
tools/bazel run --jobs=10 //common:kernel_aarch64_dist -- --dist_dir="$WS/out/dist3" || fail "bazel build"
[ -f "$WS/out/dist3/Image" ] || fail "Image missing in out/dist3"
strings "$WS/out/dist3/Image" | grep -m1 "Linux version"
strings "$WS/out/dist3/Image" | grep -m1 "Linux version" | grep -q "6.6.118" || fail "version is not 6.6.118"
N=$(strings "$WS/out/dist3/Image" | grep -ci "kernelsu")
echo "kernelsu strings in pristine Image: $N"
[ "$N" -lt 5 ] || fail "pristine Image unexpectedly contains KernelSU"

say "FIX6: restore KernelSU wiring in tree"
cd "$WS/common"
git stash pop || echo "WARN: stash pop failed - check tree manually"
ln -sfn ../../KernelSU/kernel drivers/kernelsu
ls -la drivers/kernelsu | head -1

say "FIX6: repack boot-test-noksu.img (no flashing)"
adb devices | grep -w device || fail "phone not on adb for repack"
adb push "$WS/out/dist3/Image" /data/local/tmp/Image-noksu >/dev/null
adb push ~/muse-home/phone-g67power/boot.img /data/local/tmp/boot.img >/dev/null
adb shell su -c "ls /data/local/tmp/magiskboot 2>/dev/null || cp /data/adb/magisk/magiskboot /data/local/tmp/magiskboot; rm -rf /data/local/tmp/kx6; mkdir /data/local/tmp/kx6; cd /data/local/tmp/kx6; /data/local/tmp/magiskboot unpack ../boot.img; cp ../Image-noksu kernel; /data/local/tmp/magiskboot repack ../boot.img; ls -la new-boot.img" || fail "repack"
adb pull /data/local/tmp/kx6/new-boot.img ~/muse-home/phone-g67power/kernel/boot-test-noksu.img || fail "pull repacked"
ls -la ~/muse-home/phone-g67power/kernel/boot-test-noksu.img

say "BUILD DONE - pristine no-KSU test kernel ready (boot-test-noksu.img)"
