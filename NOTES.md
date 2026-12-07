# Moto G67 Power — Root Journey Notes

Device: **Moto G67 Power 5G (XT2533-3)**, codename `portov`, Snapdragon 7s Gen 2,
7000 mAh, Android 16, build `W1VTS36H.22-20-3-2-6`, patch 2026-10-01,
bootloader MBM-3.0, cid 0x0032 (unlock-eligible). No IMEIs/serials in this repo, by design.

## Final state (2026-12-06)
- Bootloader UNLOCKED (official Motorola key; the key is NOT stored anywhere in this repo)
- **KernelSU v3.3.1 (LKM mode) LIVE** on the stock kernel: stock `init_boot.img` patched
  with the official `ksud boot-patch` (lkm-aarch64-android15-6.6, --kmi android15-6.6),
  flashed from fastbootd. Verified: boot_completed=1, `kernelsu ... Live` in /proc/modules,
  /dev/snd complete.
- Magisk is REPLACED (inactive). Rollback to Magisk = flash the saved Magisk-patched
  init_boot from fastbootd. The patched images live on the Ventoy USB backup drive
  (folder `muse-gki/`), not in this repo.

## Key technical facts
- On this device the **ramdisk is in init_boot.img** (boot.img ramdisk_size = 0) —
  root solutions patch init_boot, never boot.img.
- Bootloader-mode fastboot REJECTS modified images ("Preflash validation failed");
  patched images must be flashed from **fastbootd** (`fastboot reboot fastboot`).
  Stock images flash fine from bootloader mode.
- Stock kernel: Linux 6.6.118-android15-8-gc901ea41aa32-ab15981388-4k.
  Google's official GKI boot image for build 15981388 has a kernel **byte-identical**
  (sha256) to stock.

## The custom-kernel verdict (do not repeat blindly)
Two home-built kernels (6.6.144 branch tip, and 6.6.118 exact stock commit — both with
KernelSU) and one pristine no-KSU build ALL failed identically: boot never completes.
Root cause proven from logs: the Qualcomm ASoC machine driver probe fails
(`msm_asoc_machine_probe: does not support wsa881x, ret = -22`) -> no sound card ->
audio HAL stalls -> system_server watchdog-killed waiting for SoundTrigger -> loop.
Config diff vs stock showed ONLY KernelSU lines. **KernelSU was exonerated** — the home
kleaf build itself differs from Google's factory build in the audio/SoundWire path.
Do NOT flash another home-built kernel without a new hypothesis.
The `scripts/kernel-build-fix*.sh` files are the full build history (fix6 = pristine build).

## Modules (KernelSU era)
Install order matters: meta-overlayfs (metamodule) FIRST, then Zygisk-Next, then Vector.
Stack: Zygisk-Next 1.5.3, Vector 2.2 (LSPosed successor — original LSPosed is dead and
does not support Android 16), PlayIntegrityFork v19, TrickyStore 1.4.1,
Zygisk-Assistant 2.1.4, playcurlNEXT 1.19, D3V Performance Mode v1.2-ksu, Iconify 8.0.0.
- Iconify fix: its Vector scope must be exactly {system, com.android.systemui,
  com.drdisagree.iconify}; DisableFlagSecure scope = {system}. Set via the Vector CLI
  (`/data/adb/lspd/cli scope add ...`); the CLI view is authoritative (DB pulls can be WAL-stale).
- Shamiko does NOT work on KernelSU (Magisk-bound) — use Zygisk-Assistant instead.
- Boot animations: install YetAnotherBootloopProtector first, then ONE animation module
  at a time (ROG Phone 5 / Cyberpunk 2077 / Pixel 2 Dark zips were prepared).

## Debloat (uninstalled for user 0, recoverable via pm install-existing)
Chrome, Drive, Google One, GPay, Google Home, Google Wallpapers, Find Hub,
Moto Gametime, Motorola Live Wallpapers.

_Reconstructed 2026-12-07 from working records after the original host (debian) was
wiped — the same laptop was reinstalled as "rex". Binary images and credentials were
never kept in this repo._
