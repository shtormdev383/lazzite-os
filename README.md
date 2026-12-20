<div align="center">

# LAZZITE OS

### FAST. CLEAN. YOURS.

A Linux distribution project focused on a clean desktop experience, thoughtful defaults, and transparent development.

![Debian](https://img.shields.io/badge/Debian-13%20Trixie-A81D33?style=flat-square&logo=debian&logoColor=white)
![Arch](https://img.shields.io/badge/Arch-Edition%20Beta-1793D1?style=flat-square&logo=archlinux&logoColor=white)
![KDE Plasma](https://img.shields.io/badge/Desktop-KDE%20Plasma-1D99F3?style=flat-square&logo=kde&logoColor=white)
![Architecture](https://img.shields.io/badge/Architecture-x86__64-informational?style=flat-square)

</div>

---

## Editions

| Edition | Base | Desktop | Status |
|---|---|---|---|
| **Debian Edition** | Debian 13 (Trixie) | KDE Plasma 6 | Active development |
| **Arch Edition** | Arch Linux | KDE Plasma 6, X11 | Experimental beta |

The editions are maintained separately. The Arch edition lives in [`arch/`](arch/) and does not replace the Debian build.

## What is LAZZITE?

LAZZITE is an independent Linux distribution project built around a simple idea: keep the system clean, make the desktop feel cohesive, and be clear about what is ready and what still needs testing.

The project currently focuses on:
- Branded boot, login, and desktop artwork.
- KDE Plasma desktop experience.
- A small selection of everyday applications.
- Hybrid boot media and documented build workflows.
- An installer experience that remains experimental until thoroughly tested.

## Build

### Debian Edition

Build on Debian 13 with the dependencies listed in the project documentation:

```sh
sudo bash build/build-iso.sh
```

The script creates the ISO in `dist/`. GitHub Actions can also build the image.

### Arch Edition

See the [Arch Edition README](arch/README.md) for its profile, build requirements, and current limitations.

## Testing status

**Important:** the installer is experimental. Automatic and manual partitioning, UEFI/BIOS installation, Secure Boot, Windows dual-boot behavior, and post-install boot have not all been verified. Do not use an experimental image to install on a computer containing important data.

An ISO should be considered verified only after the exact build has been successfully boot-tested. Hardware coverage is limited; results may vary.

## Releases and checksums

Build artifacts include SHA-256 checksums. Verify an image before using it. Release preparation is a deliberate manual step after a successful build and test; an untested build is not automatically published as a release.

## Project principles

- **Fast** — avoid unnecessary components.
- **Clean** — consistent design and sensible defaults.
- **Yours** — customization and user choice matter.
- **Honest** — experimental features and limitations are documented.

<div align="center">

**LAZZITE OS — FAST. CLEAN. YOURS.**

</div>
