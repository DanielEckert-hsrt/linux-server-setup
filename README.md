# Linux Home Server Setup (Linux Mint 22 XFCE Edition)

Schlankes Ein-Befehl-Setup-Skript fuer einen lautlosen Linux-Heimserver (Basis fuer `go-server` + Minecraft-Vorbereitung, mit grafischem Windows Remote Desktop).

## 1. Linux installieren (einmalig per USB-Stick)

1. **Linux Mint 22 (XFCE Edition)** herunterladen: https://linuxmint.com/edition.php?id=317
2. Mit **Rufus** oder **BalenaEtcher** auf einen USB-Stick schreiben.
3. Vom USB-Stick booten und Linux Mint grafisch installieren.

## 2. Setup-Skript ausfuehren

Nach der Installation auf dem Server das Terminal oeffnen und diesen einen Befehl ausfuehren:

```bash
curl -fsSL https://raw.githubusercontent.com/DanielEckert-hsrt/linux-server-setup/main/setup.sh -o setup.sh && sudo bash setup.sh
```

## Was wird installiert & eingerichtet?

- **Grafischer Fernzugriff:** `xrdp` (fuer Windows *Remotedesktopverbindung* / `mstsc`) + `openssh-server` als kleiner Fallback
- **Sicherheit:** `ufw` (Firewall – Remote Desktop & SSH nur aus dem lokalen Heimnetz erlaubt), `unattended-upgrades` (automatische Sicherheitsupdates)
- **Hardware-Check (luefterloser Mini-PC):** `smartmontools` (SSD-Gesundheit), `lm-sensors` (CPU-Temperaturen)
- **Go-Server-Basis:** `git`, aktuelles **Go** (`/usr/local/go`), `cloudflared` (Cloudflare Tunnel)
- **Minecraft-Vorbereitung:** `openjdk-21-jre-headless` (Java 21)
- **24/7-Betrieb:** Automatischer Ruhezustand/Standby wird deaktiviert, damit der Server nicht einschlaeft

## 3. Nach dem Skript

1. **Einmal neu starten:**
   ```bash
   sudo reboot
   ```
2. **Per Windows Remote Desktop verbinden:**
   - Auf dem Windows-PC **Remotedesktopverbindung** (`mstsc`) oeffnen und die lokale IP des Servers eingeben.
   - **Wichtig:** Wenn noch ein Monitor angeschlossen ist, dort vorher ausloggen (XRDP kann sich nicht mit demselben Benutzer verbinden, der lokal schon am Bildschirm angemeldet ist).
3. **Optional Hardware pruefen:**
   ```bash
   sensors
   sudo smartctl -H /dev/nvme0n1   # bzw. /dev/sda bei SATA-SSD
   ```
