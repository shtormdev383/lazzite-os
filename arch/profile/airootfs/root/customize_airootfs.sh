#!/usr/bin/env bash
set -euo pipefail

systemctl enable NetworkManager.service
systemctl enable bluetooth.service
systemctl enable sddm.service
systemctl enable systemd-timesyncd.service

if ! getent passwd liveuser >/dev/null; then
  useradd --create-home --shell /bin/bash --groups wheel liveuser
fi
passwd -d liveuser
passwd -l root

mkdir -p /etc/sudoers.d
cat > /etc/sudoers.d/10-lazzite-live <<'EOF'
Defaults env_keep += "QT_QPA_PLATFORMTHEME"
liveuser ALL=(ALL) NOPASSWD: /usr/bin/calamares
liveuser ALL=(ALL) NOPASSWD: /usr/local/bin/calamares-install-lazzite
%wheel ALL=(ALL) ALL
EOF
chmod 0440 /etc/sudoers.d/10-lazzite-live

mkdir -p /etc/systemd/system/display-manager.service.d
cat > /etc/systemd/system/display-manager.service.d/lazzite.conf <<'EOF'
[Unit]
Conflicts=getty@tty1.service
EOF

sed -i 's/^#ParallelDownloads/ParallelDownloads/' /etc/pacman.conf
