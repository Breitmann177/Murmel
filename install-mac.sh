#!/usr/bin/env bash
# Murmel – Installer für macOS (Apple Silicon und Intel, macOS 12 oder neuer)
# Im Terminal ausführen:   bash install-mac.sh
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"
green() { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
# Messages follow the system language: German for de*, English otherwise.
MURMEL_LOCALE="${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}"
if [[ -z "$MURMEL_LOCALE" || "$MURMEL_LOCALE" == C* || "$MURMEL_LOCALE" == POSIX* ]]; then
    # Terminal without locale variables: use the first macOS system language
    MURMEL_LOCALE="$(defaults read -g AppleLanguages 2>/dev/null | sed -n '2s/[^a-zA-Z_-]//gp')"
fi
case "$MURMEL_LOCALE" in de*) MURMEL_DE=1 ;; *) MURMEL_DE=0 ;; esac
t() { if [[ $MURMEL_DE == 1 ]]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
warn()  { printf '\033[1;33m!! \033[0m %s\n' "$*"; }

# --- uv: lädt ein passendes Python herunter, egal was auf dem Mac installiert ist ---------------
UV="$(command -v uv || true)"
[[ -z "$UV" && -x "$HOME/.local/bin/uv" ]] && UV="$HOME/.local/bin/uv"
if [[ -z "$UV" ]]; then
    green "$(t "uv (Python-Paketmanager) installieren" "Installing uv (Python package manager)")"
    curl -LsSf https://astral.sh/uv/install.sh | sh
    UV="$HOME/.local/bin/uv"
fi

green "$(t "Python-Umgebung anlegen" "Creating the Python environment")"
"$UV" venv --python 3.12 --allow-existing .venv
green "$(t "Pakete installieren (beim ersten Mal ein paar Minuten)" "Installing packages (a few minutes the first time)")"
"$UV" pip install --python .venv/bin/python -r requirements.txt

# --- Murmel.app bauen: eigenes App-Paket, damit macOS die Erlaubnisse "Murmel" zuordnet ----------
APP="$HOME/Applications/Murmel.app"
green "$(t "App anlegen:" "Creating the app:") $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cat > "$APP/Contents/MacOS/Murmel" <<EOF
#!/bin/bash
cd "$DIR"
exec "$DIR/.venv/bin/python" "$DIR/main.pyw"
EOF
chmod +x "$APP/Contents/MacOS/Murmel"

cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Murmel</string>
  <key>CFBundleDisplayName</key><string>Murmel</string>
  <key>CFBundleIdentifier</key><string>de.murmel.app</string>
  <key>CFBundleExecutable</key><string>Murmel</string>
  <key>CFBundleIconFile</key><string>murmel</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSUIElement</key><true/>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array><string>en</string><string>de</string></array>
  <key>NSMicrophoneUsageDescription</key>
  <string>Murmel only listens while you hold the shortcut or start a recording. Everything stays on this Mac.</string>
</dict></plist>
EOF
# macOS shows the microphone question in the system language: German text from de.lproj
mkdir -p "$APP/Contents/Resources/de.lproj" "$APP/Contents/Resources/en.lproj"
cat > "$APP/Contents/Resources/de.lproj/InfoPlist.strings" <<'EOF'
"NSMicrophoneUsageDescription" = "Murmel hört nur zu, während du die Tastenkombination hältst oder eine Aufnahme startest. Alles bleibt auf diesem Mac.";
EOF
cat > "$APP/Contents/Resources/en.lproj/InfoPlist.strings" <<'EOF'
"NSMicrophoneUsageDescription" = "Murmel only listens while you hold the shortcut or start a recording. Everything stays on this Mac.";
EOF

if [[ -f VERSION ]]; then
    plutil -replace CFBundleShortVersionString -string "$(tr -d '[:space:]' < VERSION)" "$APP/Contents/Info.plist" || true
fi

# Symbol aus dem Ring-Logo erzeugen (.icns)
ICONSET="$(mktemp -d)/murmel.iconset"
mkdir -p "$ICONSET"
.venv/bin/python - "$ICONSET" <<'PY'
import sys, logo
out = sys.argv[1]
for s in (16, 32, 64, 128, 256, 512, 1024):
    data = logo.png_bytes(logo.render_icon(s))
    names = {16: ["icon_16x16"], 32: ["icon_16x16@2x", "icon_32x32"], 64: ["icon_32x32@2x"],
             128: ["icon_128x128"], 256: ["icon_128x128@2x", "icon_256x256"],
             512: ["icon_256x256@2x", "icon_512x512"], 1024: ["icon_512x512@2x"]}[s]
    for n in names:
        open(f"{out}/{n}.png", "wb").write(data)
PY
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/murmel.icns" || warn "$(t "Symbol konnte nicht erzeugt werden" "The icon could not be created")"

green "$(t "Fertig! Murmel startet jetzt." "Done! Murmel starts now.")"
if [[ $MURMEL_DE == 1 ]]; then
cat <<'TXT'

  Zwei Erlaubnisse braucht Murmel (einmalig):

  1. MIKROFON – macOS fragt beim ersten Diktat selbst nach. "Erlauben" klicken.
  2. BEDIENUNGSHILFEN – für das Tastenkürzel (Ctrl + Cmd halten) und das Einfügen:
     Systemeinstellungen → Datenschutz & Sicherheit → Bedienungshilfen → "Murmel" einschalten.
     (Das Fenster öffnet sich gleich automatisch.) Danach Murmel einmal neu starten.

  Murmel findest du danach unter Programme (~/Applications) und oben in der Menüleiste.
  Laptop-Ton (z. B. Zoom-Vorlesung) aufnehmen: kostenloses "BlackHole 2ch" installieren.

TXT
else
cat <<'TXT'

  Murmel needs two permissions (once):

  1. MICROPHONE – macOS asks by itself at the first dictation. Click "Allow".
  2. ACCESSIBILITY – for the shortcut (hold Ctrl + Cmd) and for pasting:
     System Settings → Privacy & Security → Accessibility → turn on "Murmel".
     (The window opens automatically in a moment.) Then restart Murmel once.

  You will find Murmel in Applications (~/Applications) and in the menu bar.
  To record system audio (e.g. a Zoom lecture), install the free "BlackHole 2ch".

TXT
fi
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility" || true
open "$APP"
