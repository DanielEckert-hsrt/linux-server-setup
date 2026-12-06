# Linux Home Server Setup (Xubuntu / Ubuntu 24.04 LTS)

Ein-Befehl-Setup-Skript fuer einen lautlosen Linux-Heimserver (Go-Server, Minecraft-Server, Remote Desktop & Netzwerk-Backups).

## Was wird installiert & eingerichtet?

- **Fernzugriff & Sicherheit:** `xrdp` (Windows Remote Desktop), `openssh-server`, `ufw` (Firewall auf lokales Netz beschraenkt), `unattended-upgrades`
- **Hardware-Checks:** `smartmontools` (SSD-Gesundheit), `lm-sensors` (Temperaturen), `htop`
- **Go-Server & Tunnel:** `git`, aktuelles **Go** (`/usr/local/go`), `cloudflared`
- **Minecraft:** `openjdk-21-jre-headless` (Java 21)
- **Backups & Verwaltung:** `samba` (Freigabe `/srv/backups`), `restic`, `cockpit` (Web-Dashboard auf Port 9090), `docker.io` (optional mit `--no-docker` ueberspringbar)

## Ausfuehren (nach frischer Xubuntu/Ubuntu-Installation)

```bash
curl -fsSL https://raw.githubusercontent.com/DanielEckert-hsrt/linux-server-setup/main/setup.sh -o setup.sh && sudo bash setup.sh
```

Ohne Docker:

```bash
curl -fsSL https://raw.githubusercontent.com/DanielEckert-hsrt/linux-server-setup/main/setup.sh -o setup.sh && sudo bash setup.sh --no-docker
```

## Nach dem Skript

1. **Samba-Passwort setzen** (fuer Windows-Netzlaufwerk `\\<server-ip>\backups`):
   ```bash
   sudo smbpasswd -a $USER
   ```
2. **Neustart** (`sudo reboot`), damit `PATH` fuer Go, Docker-Gruppe und XRDP sauber aktiv sind.
3. **Verbinden:**
   - **Windows Remote Desktop (`mstsc`):** `<server-ip>`
   - **Cockpit Web-Dashboard:** `https://<server-ip>:9090`
