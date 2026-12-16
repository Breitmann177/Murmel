<p align="center"><img src="assets/murmel.png" width="88" alt="Murmel"></p>

<h1 align="center">Murmel</h1>

<p align="center"><a href="README.md">English</a> | <b>Deutsch</b></p>

Taste halten, sprechen, loslassen – der Text erscheint am Cursor. Die Spracherkennung läuft lokal mit [faster-whisper](https://github.com/SYSTRAN/faster-whisper); ein Cloud-Konto oder API-Schlüssel ist nicht nötig. Murmel läuft unter Windows, macOS und Linux.

## Downloads

[![Download für Windows](https://img.shields.io/badge/Download_f%C3%BCr_Windows-Murmel--Setup.exe-14513F?style=for-the-badge)](https://github.com/Breitmann177/Murmel/releases/latest/download/Murmel-Setup.exe) [![Download für Linux](https://img.shields.io/badge/Download_f%C3%BCr_Linux-333333?style=for-the-badge)](https://github.com/Breitmann177/Murmel/releases/latest/download/Murmel-Linux.tar.gz) [![Download für macOS](https://img.shields.io/badge/Download_f%C3%BCr_macOS-333333?style=for-the-badge)](https://github.com/Breitmann177/Murmel/releases/latest/download/Murmel-macOS.zip)

Beim ersten Start wird das Sprachmodell einmalig heruntergeladen.

## Bedienung

| Aktion | Windows | macOS | Linux |
| --- | --- | --- | --- |
| Diktieren, solange gedrückt | Strg + Win | Ctrl + Cmd | Strg + Super |
| Freihand-Diktat | Doppelt tippen | Doppelt tippen | Doppelt tippen |
| KI-Befehl (braucht Ollama) | Strg + Win + Alt | Ctrl + Cmd + Option | Strg + Super + Alt |
| Abbrechen | Esc | Esc | Esc |

Mit der Maus über die kleine Pille unten am Bildschirm fahren, um die Optionen zu sehen. Der Aufnahmeknopf startet eine längere Aufnahme, die als Textdatei gespeichert wird; der kleine Pfeil daneben wählt Mikrofon, Systemton oder beides. Das Fenster (über das Tray-Symbol oder den Einstellungsknopf der Pille) enthält Home, Verlauf, Wörterbuch, Snippets, Stile und Einstellungen.

## Funktionen

- Push-to-Talk und Freihand-Diktat mit Pause sowie lange Aufnahmen bis vier Stunden (fortlaufend gespeichert)
- Live-Vorschau beim Sprechen mit einer unterstützten NVIDIA-GPU
- Bereinigung von Füllwörtern, Selbstkorrekturen, gesprochenen Zeilenumbrüchen, Listen und Satzzeichen
- Eigenes Wörterbuch, Snippets und Schreibstile je App
- Optional lokales [Ollama](https://ollama.com) für stärkere Glättung und gesprochene Bearbeitungsbefehle
- Verlauf mit Suche, Statistik, helles und dunkles Design sowie Bildschirm-aus-Modus für lange Aufnahmen
- Automatische CPU/GPU-Wahl mit manueller Einstellung
- Oberfläche auf Deutsch und Englisch mit automatischer Spracherkennung

## Installation

### Windows

**Murmel-Setup.exe** herunterladen, öffnen, Ordner wählen und auf **Installieren** klicken. Alles, was Murmel braucht, ist enthalten – kein Python, kein Terminal, keine Administratorrechte. Das Setup spricht Deutsch oder Englisch (je nach Windows), legt einen Startmenü-Eintrag und auf Wunsch eine Desktop-Verknüpfung an und kann Murmel direkt starten. Standardordner ist `%LOCALAPPDATA%\Programs\Murmel` (nur für deinen Benutzer).

- **Updates:** einfach die neuere `Murmel-Setup.exe` ausführen. Einstellungen, Verlauf, Wörterbuch und Textbausteine bleiben erhalten.
- **Deinstallation:** Windows-Einstellungen → Apps → Murmel. Dabei wirst du gefragt, ob auch Einstellungen und Verlauf gelöscht werden sollen.
- **Spracherkennung** läuft in der Setup-Version auf der CPU (Modell `small`). Für NVIDIA-GPU-Beschleunigung (`large-v3-turbo`, Live-Vorschau) die Skript-Installation nutzen: 64-Bit-Python 3.12 von [python.org](https://www.python.org/downloads/) installieren, den Quellcode des Releases herunterladen und `install.bat` ausführen.
- **Codesignatur:** Releases werden erst signiert, wenn ein Code-Signing-Zertifikat eingerichtet ist (siehe [docs/WINDOWS-SIGNING.md](docs/WINDOWS-SIGNING.md)); die Release-Notizen sagen, ob ein Setup signiert ist. Unsignierte Versionen blockiert die Intelligente App-Steuerung (Smart App Control).

Autostart lässt sich in den Einstellungen einschalten.

### macOS

Das macOS-Archiv entpacken und ausführen:

```bash
cd ~/Downloads/Murmel
bash install-mac.sh
```

Der Installer besorgt Python, installiert die Abhängigkeiten und erstellt `~/Applications/Murmel.app`. Den Mikrofonzugriff erlauben, wenn danach gefragt wird. Murmel unter Systemeinstellungen → Datenschutz & Sicherheit → Bedienungshilfen freigeben und neu starten, damit Tastenkürzel und Einfügen funktionieren.

Murmel läuft in der Menüleiste. Auf Apple Silicon erkennt Murmel über die CPU. Für Systemton-Aufnahmen braucht es ein Loopback-Gerät wie [BlackHole 2ch](https://existential.audio/blackhole/).

### Linux

Entwickelt und getestet unter Fedora mit GNOME/Wayland. Der Installer enthält auch Wege für Ubuntu/Debian, Arch und openSUSE.

```bash
tar xzf Murmel-Linux.tar.gz
cd Murmel
./install.sh
```

Der Installer installiert Systempakete, legt mit `uv` eine Python-Umgebung an (fehlt `uv`, wird es mit `pipx` oder sonst mit dem offiziellen Skript von astral.sh installiert), richtet die Eingaberechte ein und erstellt einen Eintrag im App-Menü. Danach einmal ab- und wieder anmelden.

Unter Wayland liest Murmel das Tastenkürzel über evdev und fügt Text über eine virtuelle uinput-Tastatur ein (Strg+V, in Terminals Strg+Umschalt+V). Der Installer legt `/etc/udev/rules.d/70-murmel.rules` und `/etc/modules-load.d/murmel-uinput.conf` an.

## Sprache

Murmel hat zwei voneinander unabhängige Spracheinstellungen:

- **Sprache der Oberfläche** (Einstellungen → Allgemein): **Automatisch**, **Deutsch** oder **English**. Automatisch folgt der Systemsprache – Deutsch für `de`, `de_DE`, `de_AT`, `de_CH` und andere deutsche Locales, Englisch für `en`, `en_US`, `en_GB` usw. und Englisch bei unbekannter, nicht unterstützter oder fehlender Locale. Unter Linux zählt die wirksame Locale aus `LC_ALL`, `LC_MESSAGES` oder `LANG` (eine `LANGUAGE`-Liste wird berücksichtigt), unter Windows und macOS die von Qt gemeldete Systemlocale. Die Wahl wird als `ui_language` gespeichert und bleibt nach einem Neustart erhalten. Eine Änderung wirkt sofort: Fenster und Tray-Menü werden neu aufgebaut.
- **Diktiersprache** (Einstellungen → Diktieren sowie das Tray-Menü): Auto (DE/EN), Deutsch oder Englisch für die Spracherkennung. Sie wird wie bisher als `language` gespeichert.

Eine Änderung der Oberflächensprache verändert nie Erkennung, Transkripte, gespeicherte Aufnahmen oder den Verlauf. Für die Oberfläche gibt es keinen Netzwerkzugriff und keinen Übersetzungsdienst. Die Installer folgen der Systemsprache: `Murmel-Setup.exe` und `install.bat` der Windows-Anzeigesprache, `install-mac.sh` (samt Mikrofon-Abfrage) und `install.sh` der Systemlocale – Deutsch bei Deutsch, sonst Englisch. Gespeicherte Aufnahmen heißen je nach Oberflächensprache `… Aufnahme.txt` oder `… Recording.txt`.

## Konfiguration und Daten

| System | Ordner |
| --- | --- |
| Windows | `%APPDATA%\Murmel` |
| macOS | `~/Library/Application Support/Murmel` |
| Linux | `~/.config/murmel` |

Der Ordner enthält `settings.json`, die Verlaufsdatenbank `murmel.db` (Roh- und bereinigter Text jedes Diktats sowie Wörterbuch und Snippets), `murmel.log` und die Start-/Stopp-Töne. Aufnahmen über den Aufnahmeknopf werden als Textdateien in einem Ordner gespeichert, der sich in den Einstellungen wählen lässt (Standard: `Documents/Murmel`). Lässt sich `settings.json` nicht lesen, behält Murmel eine Kopie als `settings.broken-<Zeit>.json` und startet mit Standardwerten, statt die Datei zu überschreiben.

## Datenschutz und Sicherheit

- Spracherkennung, Bereinigung und die optionale Ollama-Verarbeitung laufen auf deinem Rechner. Netzwerkzugriff gibt es beim ersten Start für den Download des Sprachmodells von Hugging Face, durch die Installer und – nur mit Ollama – zu `127.0.0.1:11434`.
- Audio wird im Arbeitsspeicher verarbeitet; Murmel schreibt keine Audiodateien.
- Der Verlauf speichert den diktierten Text. Einzelne Einträge oder der ganze Verlauf lassen sich unter „Verlauf“ löschen. Unter Linux und macOS ist der Datenordner auf deinen Nutzer beschränkt (`0700`), die Verlaufsdatenbank auf `0600`.
- Das Protokoll enthält Zeiten, Längen, Sprachen und App-Namen, nicht den diktierten Text.
- Nach dem Einfügen stellt Murmel den vorherigen Inhalt der Zwischenablage wieder her. Wo das System es unterstützt, wird der Eintrag als vorübergehend markiert.
- Unter Linux gibt die udev-Regel dem lokal am Bildschirm angemeldeten Nutzer (`uaccess`) Lesezugriff auf Tastatur-Eingabegeräte und Zugriff auf `/dev/uinput`. Murmel braucht das für das globale Tastenkürzel und das Einfügen unter Wayland; es bedeutet aber auch, dass Programme dieses Nutzers Tastatureingaben lesen und virtuelle Eingabegeräte anlegen können. Bei einer Deinstallation die Regel wieder entfernen.

## Bekannte Grenzen

- Das globale Tastenkürzel unter Linux braucht die udev-Regel und eine neue Anmeldung.
- Live-Vorschau und schnelle Erkennung brauchen eine unterstützte NVIDIA-GPU; auf der CPU dauert ein kurzes Diktat etwa zwei Sekunden.
- Systemton-Aufnahmen unter macOS brauchen ein Loopback-Gerät.
- Windows und macOS wurden für diese Version nicht erneut getestet; die Sprachänderungen wurden dort nur über den gemeinsamen Code und die automatischen Tests geprüft.

## Entwicklung und Tests

```bash
python -m unittest discover tests
```

Die Tests prüfen Textbereinigung, Stile, Snippets und Wörterbuch, die Tastenlogik unter Linux und macOS, den Erkennungshelfer sowie die Oberflächensprache (Locale-Erkennung und Englisch-Rückfall, Unabhängigkeit von der Diktiersprache, Speicherung, beschädigte Einstellungsdateien, privater Datenordner, Vollständigkeit des Katalogs). Der Absturztest des Workers braucht `MURMEL_SLOW_TESTS=1` und ein echtes Sprachmodell; plattformspezifische Tests werden auf anderen Systemen übersprungen.

Sichtbare Texte werden auf Deutsch in `_("…")` (bzw. `N_("…")` für Tabellen) geschrieben und brauchen einen englischen Eintrag in `i18n.py`; sonst schlagen die Tests fehl.

## Deinstallation

- **Windows (Setup):** Einstellungen → Apps → Murmel → Deinstallieren. Heruntergeladene Sprachmodelle liegen in `%USERPROFILE%\.cache\huggingface` und können dort gelöscht werden.
- **Windows (`install.bat`):** Startmenü-Verknüpfung `Murmel`, den entpackten Ordner und `%APPDATA%\Murmel` löschen.
- **macOS:** `~/Applications/Murmel.app`, den entpackten Ordner und `~/Library/Application Support/Murmel` löschen; Murmel aus den Bedienungshilfen entfernen.
- **Linux:** `~/.local/share/applications/murmel.desktop`, den entpackten Ordner und `~/.config/murmel` löschen und die Eingaberechte entfernen mit
  `sudo rm /etc/udev/rules.d/70-murmel.rules /etc/modules-load.d/murmel-uinput.conf && sudo udevadm control --reload-rules`.

Als Textdateien gespeicherte Aufnahmen bleiben an ihrem Speicherort.

## Lizenz

MIT. Siehe [LICENSE](LICENSE). Instrument Serif und Inter stehen unter der SIL Open Font License, die Lucide-Symbole unter der ISC-Lizenz. Die Lizenzhinweise liegen unter `assets/`.
