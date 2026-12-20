# LAZZITE OS Arch Edition Beta 0.1 — Installation

## Try the Live ISO

1. Download `LAZZITE-ARCH-BETA-0.1-x86_64.iso` from the LAZZITE Arch GitHub
   Actions build artifact and verify its `.sha256` file.
2. Attach the ISO to a disposable VirtualBox VM. Use at least 4 GB RAM, 2 CPU
   cores, and a 40 GB virtual disk. Enable EFI if testing the UEFI boot entry;
   leave EFI disabled to test legacy BIOS.
3. Boot the LAZZITE ISO. SDDM automatically signs in to the desktop as
   `liveuser` using the Plasma X11 session.

### Live account and authorization

- **Live username:** `liveuser`
- **Live password:** none is set. The boot service creates `liveuser` as a
  regular UID 1000 account with its password locked; SDDM signs in
  automatically, so no password should be guessed or supplied.
- **Root password:** no shared root password is configured. The Live boot
  service locks the root account before SDDM starts, disabling root password
  login.
- **Live user groups:** primary `liveuser` (GID 1000), supplementary `wheel`.
- **Calamares:** no Live-user password is required. Start it from the LAZZITE
  installer icon or run `calamares-install-lazzite`. The launcher uses
  passwordless `sudo` only for `/usr/bin/calamares`; other `sudo` commands
  still require authentication.
- **Polkit:** the ISO uses the distribution's default polkit policy and KDE
  authentication agent; it does not add a blanket passwordless polkit rule.
  Other administrative desktop actions may request a password that the Live
  account does not have.

## Install in a disposable VM

> **Safety:** use only a newly created virtual disk. Do not select or attach a
> physical disk, and do not test installation on the developer's Windows
> computer.

1. Confirm the VM sees its virtual disk in Calamares' **Partitions** page.
   If it does not, power off the VM and check that a virtual disk is attached.
2. Choose the virtual disk and partitioning method appropriate for that VM.
   Erasing a disk destroys its contents; only erase the disposable VM disk.
3. Enter the new system's hostname, username, and password in **Users**.
   Calamares requires a password for the installed user. Live credentials are
   not copied. The image's pre-seeded Live home contains only desktop defaults;
   the same LAZZITE defaults are also provided through `/etc/skel`.
   Automatic login is disabled and the root account remains disabled by
   default; use the installed user's password with `sudo`.
4. Choose the bootloader/boot target, review the summary, and confirm the
   installation only after verifying that the selected target is the VM's
   virtual disk.
5. When Calamares reports success, shut down the VM, detach the ISO, and boot
   from its virtual disk.

## Check that Plasma uses X11

The Live SDDM configuration selects `plasmax11` and lists only X11
sessions. On an installed system, Calamares selects `/usr/bin/startplasma-x11`
as the desktop executable. The installed SDDM config retains the X11-only
session directories and disables remembering a different session.

After signing in, check from Konsole:

```sh
echo "$XDG_SESSION_TYPE"
loginctl show-session "$XDG_SESSION_ID" -p Type
```

Both should report `x11` / `Type=x11`. If SDDM shows no session, verify that
`plasma-x11-session`, `xorg-server`, and `xorg-xinit` are installed and that
`/usr/share/xsessions/plasmax11.desktop` exists. The pinned Arch package snapshot (2026-10-02, retaining Plasma 6.7 X11 support)
is required because newer Plasma snapshots may no longer include the separate
X11 session package.

## Authorization troubleshooting

- If the Live desktop does not appear, switch to a VM console and inspect
  `systemctl status sddm` and `journalctl -b -u sddm`.
- If Calamares is not visible in the menu, run
  `/usr/local/bin/calamares-install-lazzite` from Konsole. Do not run
  `sudo calamares` with a different executable path.
- If the launcher reports that authentication is required, check
  `sudo -n -l` and confirm that `/etc/sudoers.d/10-lazzite-live` authorizes
  `/usr/bin/calamares`. Do not add a blanket `NOPASSWD: ALL` rule.
- If another desktop action asks for a password, that is the default polkit
  policy; the Live account has no configured password. Use only the dedicated
  Calamares launcher for installation.
- If an installed system asks for a password, use the password created in
  Calamares. There is no shared LAZZITE installation password.

## Verification status

The build checks that the image contains Xorg, `startplasma-x11`, the X11
session desktop file, SDDM's X11 defaults, and Calamares configuration.
It also checks the installed Calamares package record and files, the
Calamares executable's linked libraries, and the Qt XCB platform plugin.
The build verifier does not launch Calamares from its headless chroot because
the application initializes Qt's GUI before processing command-line options.
Boot the ISO into the Live Plasma X11 session in a disposable VirtualBox VM
and launch `/usr/local/bin/calamares-install-lazzite` to verify the real GUI
startup. Successful ISO creation does not prove that SDDM, Calamares,
partition detection, or bootloader installation works on real hardware.
Perform installation checks only in disposable BIOS and UEFI VMs before
treating this beta as ready for general installation.
