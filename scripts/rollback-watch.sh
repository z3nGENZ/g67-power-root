#!/bin/bash
# Watch for Deva's phone in fastboot (via debian) and flash STOCK boot.img, then reboot + verify.
LOG=~/workspace/rollback.log
SSH=~/workspace/tools/debian-ssh.sh
echo "watch started $(date)" > "$LOG"
for i in $(seq 1 40); do
  OUT=$($SSH 'timeout 6 fastboot devices' 2>/dev/null)
  if echo "$OUT" | grep -q "fastboot"; then
    echo "device seen at attempt $i: $OUT" >> "$LOG"
    $SSH 'fastboot getvar is-userspace' >> "$LOG" 2>&1
    $SSH 'fastboot flash boot ~/muse-home/phone-g67power/boot.img' >> "$LOG" 2>&1
    $SSH 'fastboot reboot' >> "$LOG" 2>&1
    echo "STOCK FLASH + REBOOT SENT" >> "$LOG"
    sleep 55
    $SSH 'timeout 60 adb wait-for-device; adb shell getprop sys.boot_completed; adb shell uname -r' >> "$LOG" 2>&1
    echo "DONE" >> "$LOG"
    exit 0
  fi
  sleep 15
done
echo "TIMEOUT - device never appeared in fastboot" >> "$LOG"
