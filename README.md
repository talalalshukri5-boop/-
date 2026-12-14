# Alpine Lite (x86_64)

Lightweight Alpine Linux ISO + ready-to-run qcow2 with a Windows 11-style desktop
(Openbox + tint2 + Fluent theme), auto-login, Wine, Waydroid (Android apps),
VESA/VGA + AMD/Nouveau/VMware/QXL drivers, RTL8139 and Broadcom support,
`nomodeset` by default. Targets: Limbo PC Emulator (Android) and HP EliteBook 745 G2.

## Build on GitHub (no local setup)
1. **Actions → build-alpine-lite → Run workflow** (choose Alpine version / Firefox on/off).
2. Download `alpine-lite-iso` and `alpine-lite-qcow2` from the run's **Artifacts**.
3. Or push a tag: `git tag v0.1.0 && git push origin v0.1.0` → files are published in **Releases**.

## Build locally
```sh
sh build-iso.sh      # needs Docker  -> out/*.iso
sh build-qcow2.sh    # Debian/Ubuntu + sudo -> out/alpine-lite.qcow2
WITH_FIREFOX=0 sh build-iso.sh   # lighter (<=1GB RAM)
```

## Use
- Login is automatic (user `user`, password `alpine`; root password `alpine`) — change them with `passwd`.
- Limbo: x86_64, VGA/std, NIC `rtl8139`, >= 2 GB RAM with Firefox.
- USB: write the ISO with Rufus (DD mode) / Etcher / `dd`; disable Secure Boot.
- qcow2 -> raw for a real disk: `xz -d alpine-lite.qcow2.xz && qemu-img convert -O raw alpine-lite.qcow2 alpine.img`
- GPU: `lite-hp-fix --accel` (KMS) / `--safe` (nomodeset). Wi-Fi diagnosis: `lite-wifi-check`.
- Android: `waydroid-setup` once, then `droid-ui`, `droid-sync`, `droid-app <package>`.

Not tested on hardware by the author of this scaffold — open an issue/log with the failing step.
