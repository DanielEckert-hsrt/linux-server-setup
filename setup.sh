#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Home Server Setup Script for Xubuntu / Ubuntu 24.04 LTS (amd64)
# Installs: SSH, XRDP (Windows Remote Desktop), UFW, unattended-upgrades,
#           smartmontools, lm-sensors, Git, Go (latest), cloudflared,
#           Java 21 (Minecraft), Cockpit, Samba (/srv/backups), Restic, Docker.
#
# Usage:
#   sudo bash setup.sh
#   sudo bash setup.sh --no-docker
# ==============================================================================

INSTALL_DOCKER=true
for arg in "$@"; do
  case "$arg" in
    --no-docker) INSTALL_DOCKER=false ;;
    -h|--help)
      echo "Usage: sudo bash setup.sh [--no-docker]"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

if [[ "${EUID}" -ne 0 ]]; then
  echo "Bitte mit sudo ausfuehren: sudo bash setup.sh" >&2
  exit 1
fi

TARGET_USER="${SUDO_USER:-$(logname 2>/dev/null || echo root)}"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

echo "==> Starte Server-Setup fuer Benutzer: ${TARGET_USER} (${TARGET_HOME})"

export DEBIAN_FRONTEND=noninteractive

echo "==> [1/7] System aktualisieren..."
apt-get update -y
apt-get upgrade -y

echo "==> [2/7] Basis-, Remote-, Hardware-, Minecraft- & Backup-Pakete installieren..."
apt-get install -y \
  openssh-server \
  xrdp \
  ufw \
  unattended-upgrades \
  smartmontools \
  lm-sensors \
  htop \
  curl \
  wget \
  ca-certificates \
  gnupg \
  unzip \
  git \
  jq \
  openjdk-21-jre-headless \
  cockpit \
  samba \
  restic

if [[ "$INSTALL_DOCKER" == true ]]; then
  echo "==> Docker installieren..."
  apt-get install -y docker.io docker-compose-v2 || apt-get install -y docker.io
  systemctl enable --now docker
  if [[ "$TARGET_USER" != "root" ]]; then
    usermod -aG docker "$TARGET_USER"
  fi
fi

echo "==> [3/7] Aktuelles Go installieren..."
ARCH="$(dpkg --print-architecture)"
GO_VERSION="$(curl -fsSL 'https://go.dev/VERSION?m=text' | head -n 1 | tr -d '\r')"
GO_TARBALL="${GO_VERSION}.linux-${ARCH}.tar.gz"
echo "    Lade ${GO_TARBALL}..."
curl -fsSL "https://go.dev/dl/${GO_TARBALL}" -o "/tmp/${GO_TARBALL}"
rm -rf /usr/local/go
tar -C /usr/local -xzf "/tmp/${GO_TARBALL}"
rm -f "/tmp/${GO_TARBALL}"

cat >/etc/profile.d/go.sh <<'EOF'
export PATH="/usr/local/go/bin:$HOME/go/bin:$PATH"
EOF
chmod 644 /etc/profile.d/go.sh

echo "==> [4/7] Cloudflare Tunnel (cloudflared) installieren..."
mkdir -p --mode=0755 /usr/share/keyrings
curl -fsSL https://pkg.cloudflare.com/cloudflare-main.gpg | tee /usr/share/keyrings/cloudflare-main.gpg >/dev/null
echo 'deb [signed-by=/usr/share/keyrings/cloudflare-main.gpg] https://pkg.cloudflare.com/cloudflared any main' \
  >/etc/apt/sources.list.d/cloudflared.list
apt-get update -y
apt-get install -y cloudflared

echo "==> [5/7] XRDP (Windows Remote Desktop) & automatische Updates konfigurieren..."
adduser xrdp ssl-cert >/dev/null 2>&1 || true
if command -v xfce4-session >/dev/null 2>&1 && [[ "$TARGET_USER" != "root" ]]; then
  echo "xfce4-session" >"${TARGET_HOME}/.xsession"
  chown "${TARGET_USER}:${TARGET_USER}" "${TARGET_HOME}/.xsession"
fi

cat >/etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

echo "==> [6/7] Backup-Ordner & Samba-Freigabe (/srv/backups) anlegen..."
mkdir -p /srv/backups
chown "${TARGET_USER}:${TARGET_USER}" /srv/backups
chmod 750 /srv/backups

if ! grep -q '^\[backups\]' /etc/samba/smb.conf; then
  cat >>/etc/samba/smb.conf <<EOF

[backups]
   path = /srv/backups
   browseable = yes
   read only = no
   valid users = ${TARGET_USER}
   create mask = 0640
   directory mask = 0750
EOF
fi

echo "==> [7/7] Dienste aktivieren & Firewall (UFW) einrichten..."
systemctl enable --now ssh
systemctl enable --now xrdp
systemctl enable --now cockpit.socket
systemctl enable --now smbd

ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp comment 'SSH'
for net in 192.168.0.0/16 10.0.0.0/8 172.16.0.0/12; do
  ufw allow from "$net" to any port 3389 proto tcp comment 'XRDP LAN'
  ufw allow from "$net" to any port 9090 proto tcp comment 'Cockpit LAN'
  ufw allow from "$net" to any app Samba comment 'Samba LAN'
done
ufw --force enable

LOCAL_IP="$(hostname -I | awk '{print $1}')"

echo ""
echo "======================================================================"
echo " Setup erfolgreich abgeschlossen!"
echo "======================================================================"
echo " Lokale IP:       ${LOCAL_IP:-<IP pruefen mit: ip a>}"
echo " Remote Desktop:  Windows 'Remotedesktopverbindung' -> ${LOCAL_IP}"
echo " Cockpit Web-UI:  https://${LOCAL_IP}:9090"
echo " Backup-Ordner:   /srv/backups (SMB: \\\\${LOCAL_IP}\\backups)"
echo " Go-Version:      $(/usr/local/go/bin/go version)"
echo " Java-Version:    $(java -version 2>&1 | head -n 1)"
echo " cloudflared:     $(cloudflared --version)"
echo ""
echo " Naechste kurze Schritte:"
echo "  1. Samba-Passwort setzen (fuer Windows-Backups):"
echo "       sudo smbpasswd -a ${TARGET_USER}"
echo "  2. Einmal neu einloggen (oder neu starten), damit Go-PATH & Docker-Gruppe aktiv sind."
echo "  3. Hinweis XRDP: Bei aktiver lokaler Desktop-Sitzung am Monitor vorher ausloggen,"
echo "     damit Windows Remote Desktop sich sauber verbinden kann."
echo "======================================================================"
