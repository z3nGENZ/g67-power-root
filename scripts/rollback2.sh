#!/bin/bash
# Catch the bootlooping phone (adb window or fastboot) and flash STOCK boot.img.
LOG=~/workspace/rollback2.log
SSH=~/workspace/tools/debian-ssh.sh
echo "rollback2 started $(date)" > "$LOG"
for i in $(seq 1 40); do
  # If already in fastboot, flash immediately.
  FB=$($SSH 'timeout 6 fastboot devices' 2>/dev/null)
  if echo "$FB" | grep -q "fastboot"; then
    echo "round $i: in fastboot already" >> "$LOG"
  else
    # Try to catch an adb window during the loop cycle and send it to the bootloader.
    $SSH 'timeout 20 adb wait-for-device 2>/dev/null && adb reboot bootloader' >> "$LOG" 2>&1
    sleep 8
    FB=$($SSH 'timeout 6 fastboot devices' 2>/dev/null)
  fi
  if echo "$FB" | grep -q "fastboot"; then
    echo "round $i: flashing stock" >> "$LOG"
    $SSH 'fastboot flash boot ~/muse-home/phone-g67power/boot.img' >> "$LOG" 2>&1
    $SSH 'fastboot reboot' >> "$LOG" 2>&1
    echo "STOCK FLASH + REBOOT SENT" >> "$LOG"
    sleep 55
    $SSH 'timeout 60 adb wait-for-device; adb shell getprop sys.boot_completed; adb shell uname -r' >> "$LOG" 2>&1
    echo "DONE" >> "$LOG"
    exit 0
  fi
  sleep 5
done
echo "TIMEOUT - could not catch the phone" >> "$LOG"
