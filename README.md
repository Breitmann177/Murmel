<p align="center"><img src="assets/murmel.png" width="88" alt="Murmel"></p>

<h1 align="center">Murmel</h1>

<p align="center"><b>English</b> | <a href="README.de.md">Deutsch</a></p>

Hold a key, speak, and release – your words appear at the cursor. Speech recognition runs locally with [faster-whisper](https://github.com/SYSTRAN/faster-whisper); no cloud account or API key is needed. Murmel runs on Windows, macOS and Linux.

## Downloads

[![Download for Windows](https://img.shields.io/badge/Download_for_Windows-Murmel--Setup.exe-14513F?style=for-the-badge)](https://github.com/Breitmann177/Murmel/releases/latest/download/Murmel-Setup.exe) [![Download for Linux](https://img.shields.io/badge/Download_for_Linux-333333?style=for-the-badge)](https://github.com/Breitmann177/Murmel/releases/latest/download/Murmel-Linux.tar.gz) [![Download for macOS](https://img.shields.io/badge/Download_for_macOS-333333?style=for-the-badge)](https://github.com/Breitmann177/Murmel/releases/latest/download/Murmel-macOS.zip)

The first start downloads the speech model once.

## Usage

| Action | Windows | macOS | Linux |
| --- | --- | --- | --- |
| Dictate while holding | Ctrl + Win | Ctrl + Cmd | Ctrl + Super |
| Hands-free dictation | Double tap | Double tap | Double tap |
| AI command (needs Ollama) | Ctrl + Win + Alt | Ctrl + Cmd + Option | Ctrl + Super + Alt |
| Cancel | Esc | Esc | Esc |

Hover over the small pill at the bottom of the screen for options. The record button starts a longer recording that is saved as a text file; the small arrow next to it selects microphone audio, system audio or both. The window (tray icon or the pill's settings button) has Home, History, Dictionary, Snippets, Styles and Settings.

## Features

- Push-to-talk and hands-free dictation with pause, and long recordings up to four hours (saved incrementally)
- Live preview while speaking when a supported NVIDIA GPU is used
- Cleanup of filler words, self-corrections, spoken line breaks, lists and punctuation
- Custom dictionary, snippets and app-specific writing styles
- Optional local [Ollama](https://ollama.com) for stronger cleanup and spoken edit commands
- History with search, statistics, light and dark themes, and a screen-off mode for long recordings
- Automatic CPU/GPU selection with manual override
- Interface in German and English with automatic language detection

## Installation

### Windows

Download **Murmel-Setup.exe**, open it, choose the folder and click **Install**. Everything Murmel needs is included – no Python, no terminal and no administrator rights. The setup speaks German or English (following Windows), adds a Start menu entry and optionally a desktop shortcut, and can start Murmel right away. Murmel is installed for your user in `%LOCALAPPDATA%\Programs\Murmel` by default.

- **Updates:** run the newer `Murmel-Setup.exe`. Settings, history, dictionary and snippets are kept.
- **Uninstall:** Windows Settings → Apps → Murmel. You are asked whether your settings and history should be deleted too.
- **Speech recognition** in the setup version runs on the CPU (`small` model). For NVIDIA GPU acceleration (`large-v3-turbo`, live preview) use the script installation: install 64-bit Python 3.12 from [python.org](https://www.python.org/downloads/), download the source code of the release and run `install.bat`.
- **Code signing:** releases are only signed once a code-signing certificate is set up (see [docs/WINDOWS-SIGNING.md](docs/WINDOWS-SIGNING.md)); the release notes say whether a setup is signed. Unsigned versions are blocked by Smart App Control.

Autostart can be switched on in Settings.

### macOS

Extract the macOS archive, then run

```bash
cd ~/Downloads/Murmel
bash install-mac.sh
```

The installer obtains Python, installs the dependencies and creates `~/Applications/Murmel.app`. Grant microphone access when asked. Enable Murmel under System Settings → Privacy & Security → Accessibility and restart it so that the shortcuts and text insertion work.

Murmel runs in the menu bar. Recognition on Apple silicon uses the CPU. Recording system audio needs a loopback device such as [BlackHole 2ch](https://existential.audio/blackhole/).

### Linux

Developed and tested on Fedora with GNOME/Wayland. The installer also has paths for Ubuntu/Debian, Arch and openSUSE.

```bash
tar xzf Murmel-Linux.tar.gz
cd Murmel
./install.sh
```

The installer adds system packages, creates a Python environment with `uv` (if `uv` is missing it is installed with `pipx`, or otherwise with the official script from astral.sh), sets up input permissions and adds an app-menu entry. Log out and back in afterwards.

On Wayland the shortcut is read through evdev, and text is inserted with a virtual uinput keyboard (Ctrl+V, or Ctrl+Shift+V in terminals). The installer creates `/etc/udev/rules.d/70-murmel.rules` and `/etc/modules-load.d/murmel-uinput.conf`.

## Language

Murmel has two independent language settings:

- **Interface language** (Settings → General): **Automatic**, **Deutsch** or **English**. Automatic follows the system language – German for `de`, `de_DE`, `de_AT`, `de_CH` and other German locales, English for `en`, `en_US`, `en_GB` and so on, and English for unknown, unsupported or missing locales. On Linux the effective locale comes from `LC_ALL`, `LC_MESSAGES` or `LANG` (a `LANGUAGE` list is respected); on Windows and macOS from the system locale reported by Qt. The choice is saved as `ui_language` and survives restarts. A change applies immediately: the window and the tray menu are rebuilt.
- **Dictation language** (Settings → Dictation, and the tray menu): Auto (DE/EN), German or English for speech recognition. It is saved as `language`, as before.

Changing the interface language never changes recognition, transcripts, saved recordings or the history. No network access or translation service is used for the interface. The installers follow the system language: `Murmel-Setup.exe` and `install.bat` the Windows display language, `install-mac.sh` (including the microphone prompt) and `install.sh` the system locale – German for German, English otherwise. Saved recordings are named after the interface language (`… Aufnahme.txt` / `… Recording.txt`).

## Configuration and data

| Platform | Directory |
| --- | --- |
| Windows | `%APPDATA%\Murmel` |
| macOS | `~/Library/Application Support/Murmel` |
| Linux | `~/.config/murmel` |

The directory contains `settings.json`, the history database `murmel.db` (raw and cleaned text of every dictation, plus dictionary and snippets), `murmel.log` and the start/stop sounds. Recordings made with the record button are saved as text files in a folder you can choose in Settings (default: `Documents/Murmel`). If `settings.json` cannot be read, Murmel keeps a copy as `settings.broken-<time>.json` and starts with the defaults instead of overwriting it.

## Privacy and security

- Speech recognition, cleanup and the optional Ollama processing run on your computer. Network access is used to download the speech model from Hugging Face on the first start, by the installers, and – only with Ollama – to `127.0.0.1:11434`.
- Audio is processed in memory; Murmel does not write audio files.
- The history stores the dictated text. Single entries or the whole history can be deleted in History. On Linux and macOS the data directory is restricted to your user (`0700`) and the history database to `0600`.
- Logs record timings, lengths, languages and app names, not the dictated text.
- After inserting text, Murmel restores the previous clipboard content. The clipboard entry is marked as transient where the platform supports it.
- On Linux the udev rule gives the user who is logged in at the screen (`uaccess`) read access to keyboard input devices and access to `/dev/uinput`. Murmel needs this for the global shortcut and for pasting on Wayland, but it also means that programs started by that user can read keyboard input and create virtual input devices. Remove the rule if you uninstall Murmel.

## Known limitations

- The global shortcut on Linux depends on the udev rule and a new login.
- Live preview and fast recognition need a supported NVIDIA GPU; CPU recognition takes about two seconds per short dictation.
- System-audio recording on macOS needs a loopback device.
- Windows and macOS were not retested for this release; the language changes there were checked through the shared code and automated tests only.

## Development and tests

```bash
python -m unittest discover tests
```

Releases: set `VERSION`, commit and push the tag `v<VERSION>`. GitHub Actions (`.github/workflows/release.yml`) builds `Murmel-Setup.exe` (embedded python.org Python + all wheels, Inno Setup), signs it when a certificate is configured, installs, starts, updates and uninstalls it on a fresh Windows runner, runs the tests on Linux and publishes the release. Windows build files are in `packaging/windows/`; signing is described in [docs/WINDOWS-SIGNING.md](docs/WINDOWS-SIGNING.md).

The tests cover text cleanup, styles, snippets and dictionary, the Linux and macOS hotkey logic, the recognition helper, and the interface language (locale detection and fallback, independence from the dictation language, persistence, damaged settings files, private data directory, catalog completeness). The worker crash test needs `MURMEL_SLOW_TESTS=1` and a real speech model; platform-specific tests are skipped on other systems.

User-visible text is written in German inside `_("…")` (or `N_("…")` for tables) and needs an English entry in `i18n.py`; the tests fail otherwise.

## Uninstallation

- **Windows (setup):** Settings → Apps → Murmel → Uninstall. Downloaded speech models stay in `%USERPROFILE%\.cache\huggingface` and can be deleted there.
- **Windows (`install.bat`):** delete the Start menu shortcut `Murmel`, the extracted folder and `%APPDATA%\Murmel`.
- **macOS:** delete `~/Applications/Murmel.app`, the extracted folder and `~/Library/Application Support/Murmel`; remove Murmel from Accessibility.
- **Linux:** delete `~/.local/share/applications/murmel.desktop`, the extracted folder and `~/.config/murmel`, then remove the input permissions with
  `sudo rm /etc/udev/rules.d/70-murmel.rules /etc/modules-load.d/murmel-uinput.conf && sudo udevadm control --reload-rules`.

Recordings saved as text files stay where they were saved.

## License

MIT. See [LICENSE](LICENSE). Instrument Serif and Inter use the SIL Open Font License; Lucide icons use the ISC license. Their notices are included under `assets/`.
