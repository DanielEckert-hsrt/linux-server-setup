# Linux Home Server Setup für Linux Mint 22.x mit Xfce

Das Skript bereitet einen Heimserver für `go-server` und Minecraft vor und richtet den grafischen Zugriff von Windows aus ein.

## 1. Linux installieren (einmalig per USB-Stick)

1. **Linux Mint 22 (XFCE Edition)** herunterladen: https://linuxmint.com/edition.php?id=317
2. Mit **Rufus** oder **BalenaEtcher** auf einen USB-Stick schreiben.
3. Vom USB-Stick booten und Linux Mint grafisch installieren.

## 2. Setup ausführen

Melde dich mit dem Desktop-Konto an, das du später per Remotedesktop nutzen willst. Du brauchst `sudo` und eine Internetverbindung. Vor der ersten Paketänderung prüft das Skript Linux Mint 22.x, die Architektur `amd64`, `xfce4-session` und das Benutzerkonto. Ubuntu wird nicht unterstützt.

Öffne im Ordner mit der lokalen Kopie von `setup.sh` ein Terminal und starte das Skript.

```bash
sudo bash setup.sh
```

Sobald der Tag `v1.0.0` auf GitHub veröffentlicht ist, kannst du diesen festen Stand auch direkt mit `curl` laden und starten.

```bash
curl -fsSL https://raw.githubusercontent.com/DanielEckert-hsrt/linux-server-setup/refs/tags/v1.0.0/setup.sh -o setup-v1.0.0.sh && sudo bash setup-v1.0.0.sh
```

## Was wird installiert & eingerichtet?

- **Grafischer Fernzugriff:** `xrdp` (fuer Windows *Remotedesktopverbindung* / `mstsc`) + `openssh-server` als kleiner Fallback
- **Sicherheit:** `ufw` (Firewall – Remote Desktop & SSH nur aus dem lokalen Heimnetz erlaubt), `unattended-upgrades` (automatische Sicherheitsupdates)
- **Hardware-Check (luefterloser Mini-PC):** `smartmontools` (SSD-Gesundheit), `lm-sensors` (CPU-Temperaturen)
- **Go-Server-Basis:** `git`, **Go 1.27.5** (`/usr/local/go`), `cloudflared` (Cloudflare Tunnel)
- **Minecraft-Vorbereitung:** `openjdk-21-jre-headless` (Java 21)
- **24/7-Betrieb:** Automatischer Ruhezustand/Standby wird deaktiviert, damit der Server nicht einschlaeft

### Was passiert bei einem erneuten Lauf?

- Das Skript überspringt den Go-Download, wenn Go 1.27.5 und `gofmt` bereits unter `/usr/local/go` installiert sind. Andere Versionen, auch neuere, ersetzt es erst nach SHA-256-Prüfung und Entpacken des Archivs. Für Versionswechsel müssen `GO_VERSION` und `GO_SHA256` in `setup.sh` zusammen mit den [offiziellen Go-Downloads](https://go.dev/dl/) abgeglichen werden.
- Eine bestehende `~/.xsession` bleibt erhalten, auch als symbolischer Link. Fehlt sie, legt das Skript sie mit `xfce4-session` an. Bei einer eigenen Konfiguration bestimmt diese weiterhin die Sitzung.
- Der Tag legt Skript und Go-Version fest. APT aktualisiert bei jedem Lauf die Systempakete einschließlich bereits installiertem `cloudflared` aus den eingerichteten Paketquellen. Das Skript schreibt seine Systemkonfiguration erneut.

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
