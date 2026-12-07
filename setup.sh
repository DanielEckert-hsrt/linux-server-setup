#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Slim Home Server Setup Script for Linux Mint 22 (XFCE Edition) / Ubuntu 24.04
#
# Installs & configures:
#   - Remote access:  xrdp (Windows Remote Desktop), openssh-server
#   - Security:       ufw (LAN-only firewall), unattended-upgrades
#   - Hardware check: smartmontools (SSD health), lm-sensors (CPU temps)
#   - Go server base: git, latest Go (/usr/local/go), cloudflared
#   - Minecraft prep: openjdk-21-jre-headless (Java 21)
#   - 24/7 operation: disables automatic system sleep/suspend
#
# Usage:
#   sudo bash setup.sh
# ==============================================================================

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  echo "Usage: sudo bash setup.sh"
  exit 0
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo "Bitte mit sudo ausfuehren: sudo bash setup.sh" >&2
  exit 1
fi

TARGET_USER="${SUDO_USER:-$(logname 2>/dev/null || echo root)}"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

echo "==> Starte schlankes Server-Setup fuer Benutzer: ${TARGET_USER} (${TARGET_HOME})"

export DEBIAN_FRONTEND=noninteractive

echo "==> [1/6] System aktualisieren..."
apt-get update -y
apt-get upgrade -y

echo "==> [2/6] Basis-, Remote-, Sicherheits-, Hardware- & Java-Pakete installieren..."
apt-get install -y \
  xrdp \
  xorgxrdp \
  openssh-server \
  ufw \
  unattended-upgrades \
  smartmontools \
  lm-sensors \
  curl \
  wget \
  ca-certificates \
  gnupg \
  git \
  openjdk-21-jre-headless

echo "==> [3/6] Aktuelles Go installieren..."
ARCH="$(dpkg --print-architecture)"
GO_VERSION="$(curl -fsSL 'https://go.dev/VERSION?m=text' | head -n 1 | tr -d '\r')"
GO_TARBALL="${GO_VERSION}.linux-${ARCH}.tar.gz"
echo "    Lade ${GO_TARBALL}..."
curl -fsSL "https://go.dev/dl/${GO_TARBALL}" -o "/tmp/${GO_TARBALL}"
rm -rf /usr/local/go
tar -C /usr/local -xzf "/tmp/${GO_TARBALL}"
rm -f "/tmp/${GO_TARBALL}"

ln -sf /usr/local/go/bin/go /usr/local/bin/go
ln -sf /usr/local/go/bin/gofmt /usr/local/bin/gofmt

cat >/etc/profile.d/go.sh <<'EOF'
export PATH="/usr/local/go/bin:$HOME/go/bin:$PATH"
EOF
chmod 644 /etc/profile.d/go.sh

echo "==> [4/6] Cloudflare Tunnel (cloudflared) installieren..."
mkdir -p --mode=0755 /usr/share/keyrings
curl -fsSL https://pkg.cloudflare.com/cloudflare-main.gpg | tee /usr/share/keyrings/cloudflare-main.gpg >/dev/null
echo 'deb [signed-by=/usr/share/keyrings/cloudflare-main.gpg] https://pkg.cloudflare.com/cloudflared any main' \
  >/etc/apt/sources.list.d/cloudflared.list
apt-get update -y
apt-get install -y cloudflared

echo "==> [5/6] XRDP (Windows Remote Desktop), Auto-Updates & 24/7-Betrieb konfigurieren..."
adduser xrdp ssl-cert >/dev/null 2>&1 || true

if command -v xfce4-session >/dev/null 2>&1 && [[ "$TARGET_USER" != "root" ]]; then
  echo "xfce4-session" >"${TARGET_HOME}/.xsession"
  chown "${TARGET_USER}:${TARGET_USER}" "${TARGET_HOME}/.xsession"
fi

# Prevent annoying "Authentication required to create a color managed device" popup over XRDP
mkdir -p /etc/polkit-1/rules.d
cat >/etc/polkit-1/rules.d/45-allow-colord.rules <<EOF
polkit.addRule(function(action, subject) {
  if ((action.id === "org.freedesktop.color-manager.create-device" ||
       action.id === "org.freedesktop.color-manager.create-profile" ||
       action.id === "org.freedesktop.color-manager.delete-device" ||
       action.id === "org.freedesktop.color-manager.delete-profile" ||
       action.id === "org.freedesktop.color-manager.modify-device" ||
       action.id === "org.freedesktop.color-manager.modify-profile") &&
      subject.user === "${TARGET_USER}") {
    return polkit.Result.YES;
  }
});
EOF

cat >/etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

# Prevent the desktop server from falling asleep when idle
systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target >/dev/null 2>&1 || true

echo "==> [6/6] Dienste aktivieren & Firewall (UFW) fuer lokales Netz einrichten..."
systemctl enable --now ssh
systemctl enable --now xrdp

ufw default deny incoming
ufw default allow outgoing
for net in 192.168.0.0/16 10.0.0.0/8 172.16.0.0/12; do
  ufw allow from "$net" to any port 22 proto tcp comment 'SSH LAN'
  ufw allow from "$net" to any port 3389 proto tcp comment 'XRDP LAN'
done
ufw --force enable

LOCAL_IP="$(hostname -I | awk '{print $1}')"

echo ""
echo "======================================================================"
echo " Setup erfolgreich abgeschlossen!"
echo "======================================================================"
echo " Lokale IP:       ${LOCAL_IP:-<IP pruefen mit: ip a>}"
echo " Remote Desktop:  Windows 'Remotedesktopverbindung' -> ${LOCAL_IP}"
echo " Go-Version:      $(/usr/local/go/bin/go version)"
echo " Java-Version:    $(java -version 2>&1 | head -n 1)"
echo " cloudflared:     $(cloudflared --version)"
echo ""
echo " Naechste Schritte:"
echo "  1. Einmal neu starten: sudo reboot"
echo "  2. Danach ohne Monitor laufen lassen und vom Windows-PC per"
echo "     'Remotedesktopverbindung' (mstsc) mit ${LOCAL_IP:-<IP>} verbinden."
echo "     (Wichtig: Am Monitor nicht gleichzeitig eingeloggt sein.)"
echo "  3. Optional Hardware-Check:"
echo "     - Temperaturen: sensors"
echo "     - SSD-Zustand:  sudo smartctl -H /dev/nvme0n1  (oder /dev/sda)"
echo "======================================================================"
