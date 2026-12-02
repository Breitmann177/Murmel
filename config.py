"""Einstellungen als JSON (atomar gespeichert):
Windows: %APPDATA%\\Murmel\\settings.json   Linux: ~/.config/murmel/settings.json
macOS: ~/Library/Application Support/Murmel/settings.json"""
import json
import logging
import os
import sys
import time
from pathlib import Path

APP_NAME = "Murmel"
if sys.platform == "win32":
    APP_DIR = Path(os.environ.get("APPDATA", str(Path.home()))) / APP_NAME
elif sys.platform == "darwin":
    APP_DIR = Path.home() / "Library" / "Application Support" / APP_NAME
else:
    APP_DIR = Path(os.environ.get("XDG_CONFIG_HOME", str(Path.home() / ".config"))) / "murmel"
SETTINGS_PATH = APP_DIR / "settings.json"
LOG_PATH = APP_DIR / "murmel.log"

DEFAULTS = {
    "hotkey": ["ctrl", "win"],         # gedrückt halten = diktieren
    "language": "auto",                 # DICTATION language: auto (nur DE/EN) | de | en
    "ui_language": "auto",              # interface language: auto (system) | de | en – independent
    "model_gpu": "large-v3-turbo",
    "model_cpu": "small",
    "device": "auto",                   # auto (GPU wenn da, sonst CPU) | gpu | cpu
    "beam_size": 1,                     # Diktat = kurze Clips -> Tempo vor Breitensuche
    "cleanup": "normal",                # off | normal | strong
    "mic_device": None,                 # None = System-Standard
    "min_press_s": 0.3,                 # kürzer = Versehen
    "double_tap_s": 0.45,               # zweimal tippen = Freihand
    "handsfree_limit_min": 240,         # Freihand: Sicherheitsgrenze (4 h), reicht für jede Vorlesung
    "paste_restore_ms": 220,            # so lange bleibt der Text in der Zwischenablage
    "name": "",                         # für "Guten Morgen, …"
    "sounds": True,
    "theme": "system",                  # light | dark | system
    "command_hotkey": ["ctrl", "win", "alt"],   # Command Mode (braucht Ollama)
    "ollama_model": None,               # None = automatisch wählen
    "app_styles": {},                   # eigene Zuordnung App -> Stil
    "onboarded": False,
    "live_preview": True,               # Text-Blase beim Sprechen (nur mit GPU)
    "autostart": False,
    "rec_source": "mic",                # Aufnahme über ● in der Pille: mic | system | both
    "rec_dir": "",                      # Speicherort für Aufnahmen ("" = Desktop\1. Semester)
    "screen_off_s": 60,                 # Freihand: Bildschirm nach 1 min ohne Eingabe aus (OLED), 0 = aus
}


def ensure_dir() -> None:
    """Settings, history database and log are personal: keep the folder private (0700)."""
    APP_DIR.mkdir(parents=True, exist_ok=True)
    if os.name == "posix":
        try:
            os.chmod(APP_DIR, 0o700)
        except OSError:
            pass


def load() -> dict:
    cfg = dict(DEFAULTS)
    try:
        stored = json.loads(SETTINGS_PATH.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return cfg
    except (OSError, ValueError) as e:
        # A damaged file must not be overwritten silently by the next save: keep a copy.
        logging.getLogger("murmel").warning("settings.json unreadable (%s) – using defaults", e)
        try:
            SETTINGS_PATH.replace(SETTINGS_PATH.with_name(f"settings.broken-{int(time.time())}.json"))
        except OSError:
            pass
        return cfg
    if isinstance(stored, dict):
        cfg.update(stored)
    if cfg.get("ui_language") not in ("auto", "de", "en"):
        cfg["ui_language"] = "auto"
    return cfg


def save(cfg: dict) -> None:
    ensure_dir()
    tmp = SETTINGS_PATH.with_suffix(".tmp")
    tmp.write_text(json.dumps(cfg, indent=2, ensure_ascii=False), encoding="utf-8")
    tmp.replace(SETTINGS_PATH)   # atomar: nie eine halb geschriebene Datei
