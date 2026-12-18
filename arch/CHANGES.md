# LAZZITE Arch Edition Beta 0.1

## Added

- Separate Archiso `arch/profile` with x86_64 BIOS/UEFI boot entries.
- KDE Plasma 6 package profile with X11 selected as the default live session.
- SDDM, network, Bluetooth, PipeWire, firmware, and basic desktop applications.
- LAZZITE Welcome application and first-run launcher.
- LAZZITE SDDM, Plymouth, wallpaper, and Calamares branding assets.
- Beta Calamares configuration for locale, keyboard, partitioning, users,
  unpackfs, initcpio, display manager, system services, and GRUB.
- Reusable Arch package build metadata for LAZZITE metapackages.
- Safe ISO build script that refuses to overwrite an existing ISO.
- SHA-256 generation and GitHub Actions build workflow.
- Explicit beta safety warnings against modifying Windows or physical disks.
- Live user autologin, passwordless Calamares launcher, and X11 Plasma SDDM session.
- Calamares unpackfs, partition, bootloader, initcpio, network, service, and cleanup configuration.
- Static profile validation and required-package/boot-mode checks.
- LAZZITE wallpaper and text-only Plymouth script.
- Arch Linux Archive snapshot pin to the last package set with Plasma X11 session.

## Known issues

- ISO build is not yet executable from this Windows environment.
- Calamares and Plymouth AUR availability must be validated in an Arch CI container.
- Calamares module schemas vary by upstream version and need VM validation.
- Live X11/Wayland session defaults need hardware validation.
- BIOS and UEFI boot entries require boot testing.
- Secure Boot, dual boot, LUKS, and post-install reboot remain unverified.
