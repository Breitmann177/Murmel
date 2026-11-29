<p align="center"><img src="assets/murmel.png" width="88" alt="Murmel"></p>

<h1 align="center">Murmel</h1>

Hold a key, speak, and release. Your words appear at the cursor. Speech recognition runs locally, without a cloud account or API key.

## Downloads

[![Download for Linux](https://img.shields.io/badge/Download_for_Linux-333333?style=for-the-badge)](https://github.com/Breitmann177/Murmel/releases/latest/download/Murmel-Linux.tar.gz) [![Download for Windows](https://img.shields.io/badge/Download_for_Windows-333333?style=for-the-badge)](https://github.com/Breitmann177/Murmel/releases/latest/download/Murmel-Windows.zip) [![Download for macOS](https://img.shields.io/badge/Download_for_macOS-333333?style=for-the-badge)](https://github.com/Breitmann177/Murmel/releases/latest/download/Murmel-macOS.zip)

Private releases require a GitHub account with repository access. The first launch downloads the speech model.

## Usage

| Action | Windows | macOS | Linux |
| --- | --- | --- | --- |
| Dictate while holding | Ctrl + Win | Ctrl + Cmd | Ctrl + Super |
| Hands-free dictation | Double tap | Double tap | Double tap |
| AI command | Ctrl + Win + Alt | Ctrl + Cmd + Option | Ctrl + Super + Alt |
| Cancel | Esc | Esc | Esc |

Hover over the small control at the bottom of the screen. The recording button starts a longer recording, saved as text. The adjacent arrow selects microphone audio, system audio, or both.

## Features

- Push-to-talk and hands-free dictation, pauses, and long recordings up to four hours.
- Live transcription previews with a supported NVIDIA GPU.
- Recordings saved incrementally.
- Cleanup of filler words, corrections, spoken line breaks, lists, and punctuation.
- Custom dictionary, snippets, and application-specific writing styles.
- Optional local Ollama integration for stronger cleanup and AI commands.
- History, statistics, light and dark themes, and a screen-off mode for long recordings.
- Automatic device selection with manual CPU/GPU preferences.

## Installation

### Windows

Install 64-bit Python 3.12 and enable its PATH option. Extract the Windows archive and run `install.bat`. It creates a Python environment, installs dependencies, adds a Start menu entry, and launches Murmel. Python is available from [python.org](https://www.python.org/downloads/).

With a compatible NVIDIA GPU, the installer includes CUDA packages and uses `large-v3-turbo`. CPU mode uses `small`. Autostart is available in Settings.

### macOS

Extract the macOS archive, then run

```bash
cd ~/Downloads/Murmel
bash install-mac.sh
```

The installer obtains Python, installs dependencies, and creates `~/Applications/Murmel.app`. Grant microphone permission when prompted. Enable Murmel under System Settings → Privacy & Security → Accessibility, then restart it to enable hotkeys and text insertion.

Murmel runs in the menu bar. Recognition on Apple silicon uses the CPU. System-audio recording requires an audio loopback device such as [BlackHole 2ch](https://existential.audio/blackhole/).

### Linux

Developed and tested on Fedora with GNOME/Wayland. The installer also includes paths for Ubuntu/Debian, Arch, and openSUSE.

```bash
tar xzf Murmel-Linux.tar.gz
cd Murmel
./install.sh
```

The installer adds system dependencies, creates a Python environment using `uv`, configures input permissions, and adds an application-menu entry. Log out and back in afterward.

Wayland hotkeys use evdev. Text insertion uses a uinput keyboard with Ctrl+V, or Ctrl+Shift+V in terminals. The installer creates `/etc/udev/rules.d/70-murmel.rules`, granting the logged-in user access to keyboard devices and a virtual keyboard.

## Privacy

Model downloads use Hugging Face. Optional AI processing uses local Ollama. History, dictionary, and settings stay in the platform's configuration directory.

| Platform | Directory |
| --- | --- |
| Windows | `%APPDATA%\Murmel` |
| macOS | `~/Library/Application Support/Murmel` |
| Linux | `~/.config/murmel` |

The application restores the previous clipboard after insertion. Hotkey handling watches the configured combinations. Logs record timing and length metadata rather than dictated text.

## Development

```bash
python -m unittest discover tests
```

The worker crash test requires `MURMEL_SLOW_TESTS=1` and an actual speech model. Platform-specific tests may be skipped on other systems.

## License

MIT. See [LICENSE](LICENSE). Instrument Serif and Inter use the SIL Open Font License. Lucide icons use the ISC license. Their notices are included under `assets/`.
