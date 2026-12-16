#!/usr/bin/env bash
# Murmel – installer for Linux (Fedora, Ubuntu/Debian, Arch, openSUSE; GNOME or KDE)
# Run as a normal user:  ./install.sh   (asks for sudo once)
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"
green() { printf '\e[1;32m==>\e[0m %s\n' "$*"; }
# Messages follow the system language: German for de*, English otherwise.
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in de*) MURMEL_DE=1 ;; *) MURMEL_DE=0 ;; esac
t() { if [[ $MURMEL_DE == 1 ]]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
warn()  { printf '\e[1;33m!! \e[0m %s\n' "$*"; }

if [[ $EUID -eq 0 ]]; then
    echo "$(t "Bitte als normaler Nutzer starten (nicht mit sudo) – das Skript fragt selbst nach sudo." "Please run as a normal user (not with sudo) – the script asks for sudo itself.")"
    exit 1
fi

# --- Systempakete: PortAudio (Mikrofon), XWayland-Bibliotheken für Qt, Compiler für evdev -------
green "$(t "Systempakete installieren" "Installing system packages")"
if command -v dnf >/dev/null; then
    sudo dnf install -y portaudio xcb-util-cursor gcc kernel-headers pipewire-utils curl uv
elif command -v apt-get >/dev/null; then
    sudo apt-get update
    sudo apt-get install -y libportaudio2 libxcb-cursor0 gcc linux-libc-dev pipewire-bin curl pipx
elif command -v pacman >/dev/null; then
    sudo pacman -S --needed --noconfirm portaudio xcb-util-cursor gcc linux-api-headers pipewire curl uv
elif command -v zypper >/dev/null; then
    sudo zypper install -y portaudio libxcb-cursor0 gcc linux-glibc-devel pipewire-tools curl
else
    warn "$(t "Unbekannter Paketmanager – bitte PortAudio, xcb-util-cursor und gcc selbst installieren." "Unknown package manager – please install PortAudio, xcb-util-cursor and gcc yourself.")"
fi

# --- Python 3.13 in eigener Umgebung (uv lädt es, egal welches Python das System hat) -----------
UV="$(command -v uv || true)"
if [[ -z "$UV" && -x "$HOME/.local/bin/uv" ]]; then UV="$HOME/.local/bin/uv"; fi
if [[ -z "$UV" ]]; then
    green "$(t "uv (Python-Paketmanager) installieren" "Installing uv (Python package manager)")"
    if command -v pipx >/dev/null; then
        pipx install uv
    else
        curl -LsSf https://astral.sh/uv/install.sh | sh
    fi
    # pipx puts uv into its PIPX_BIN_DIR, which is not always ~/.local/bin
    UV="$(command -v uv || true)"
    for c in "$HOME/.local/bin/uv" "$(pipx environment --value PIPX_BIN_DIR 2>/dev/null || true)/uv"; do
        if [[ -z "$UV" && -x "$c" ]]; then UV="$c"; fi
    done
    if [[ -z "$UV" ]]; then
        warn "$(t "uv wurde installiert, aber nicht gefunden." "uv was installed but cannot be found.")"
        exit 1
    fi
fi

green "$(t "Python-Umgebung anlegen (.venv, Python 3.13)" "Creating the Python environment (.venv, Python 3.13)")"
"$UV" venv --python 3.13 --allow-existing .venv
REQ=requirements.txt
if command -v nvidia-smi >/dev/null && nvidia-smi -L >/dev/null 2>&1; then
    green "$(t "NVIDIA-Grafikkarte gefunden: GPU-Pakete werden mitinstalliert" "NVIDIA GPU found: installing GPU packages as well")"
    REQ=requirements-gpu.txt
fi
"$UV" pip install --python .venv/bin/python -r "$REQ"

# --- Rechte: Tastatur lesen (Tastenkürzel) und virtuelle Tastatur (Einfügen) -------------------
# uaccess = nur der Nutzer, der gerade lokal am Bildschirm angemeldet ist, nicht andere Konten.
green "$(t "udev-Regel für Tastenkürzel und Einfügen" "udev rule for the shortcut and pasting")"
sudo tee /etc/udev/rules.d/70-murmel.rules >/dev/null <<'EOF'
# Murmel: Tastatur lesen (Push-to-Talk) und virtuelle Tastatur für Strg+V (Einfügen)
KERNEL=="uinput", SUBSYSTEM=="misc", TAG+="uaccess", OPTIONS+="static_node=uinput"
SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_INPUT_KEYBOARD}=="1", TAG+="uaccess"
EOF
sudo modprobe uinput || true
echo uinput | sudo tee /etc/modules-load.d/murmel-uinput.conf >/dev/null
sudo udevadm control --reload-rules
sudo udevadm trigger --subsystem-match=input --subsystem-match=misc || true

# --- Startmenü-Eintrag ---------------------------------------------------------------------------
green "$(t "Eintrag im App-Menü" "App menu entry")"
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
mkdir -p "$APPS"
cat > "$APPS/murmel.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Murmel
Comment=Local dictation: hold a shortcut, speak, release
Comment[de]=Lokales Diktieren: Tastenkürzel halten, sprechen, loslassen
Exec="$DIR/.venv/bin/python" "$DIR/main.pyw"
Icon=$DIR/assets/murmel.png
Terminal=false
Categories=Utility;Accessibility;
Keywords=diktat;sprache;whisper;dictation;speech;
EOF
update-desktop-database "$APPS" 2>/dev/null || true

if [[ "${XDG_CURRENT_DESKTOP:-}" == *GNOME* ]] && command -v gnome-extensions >/dev/null; then
    gnome-extensions enable appindicatorsupport@rgcjonas.gmail.com 2>/dev/null \
        || warn "$(t "Für das Tray-Symbol unter GNOME die Erweiterung „AppIndicator Support“ installieren." "For the tray icon on GNOME, install the “AppIndicator Support” extension.")"
fi

green "$(t "Fertig! Murmel startet jetzt (später: App-Menü → Murmel)." "Done! Murmel starts now (later: app menu → Murmel).")"
warn "$(t "Falls das Tastenkürzel nicht reagiert: einmal ab- und wieder anmelden (neue Rechte)." "If the shortcut does not respond: log out and back in once (new permissions).")"
nohup "$DIR/.venv/bin/python" "$DIR/main.pyw" >/dev/null 2>&1 &
