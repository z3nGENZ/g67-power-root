# Boot / init_boot images (Moto G67 Power, portov)

| File | What it is |
|---|---|
| boot-stock.img | Factory stock boot image (contains the stock 6.6.118 kernel), from the official firmware package |
| gki-boot-15981388.img | Google official GKI boot image — its kernel is byte-identical (sha256) to stock |
| init_boot-stock.img | Factory stock init_boot (the ramdisk lives here on this device) |
| init_boot-ksu.img | **Current live root** — stock init_boot patched with KernelSU v3.3.1 (official ksud LKM patch) |
| init_boot-magisk.img | Magisk v31.1 patched init_boot — the rollback path to Magisk |

Flash rules: stock images flash from bootloader fastboot; **patched images must be
flashed from fastbootd** (fastboot reboot fastboot) — bootloader mode rejects them.

NOT here: the home-built custom kernels (boot-ksu / boot-ksu2 / pristine test) — they
were stored only on the wiped debian host, and per the verdict in ../NOTES.md they
bootloop anyway. Their build scripts survive in ../scripts/.
