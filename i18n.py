"""Language of the user interface (German / English).

Strictly separate from the dictation language (settings key "language"): the interface
language never changes what is recognised, transcribed or saved.

Source strings in the code are German. ``_()`` returns them unchanged for German and looks
up ``EN`` otherwise. Placeholders use ``str.format`` names and must match in both languages
(checked by tests/test_i18n.py).

Settings key ``ui_language``:
  "auto" – effective system locale (LC_ALL > LC_MESSAGES > LANG, LANGUAGE list; on Windows
           and macOS the Qt/system locale): de* -> German, everything else -> English.
  "de" / "en" – explicit choice that survives restarts.
No network access, no location lookup, no translation service.
"""
import os

SUPPORTED = ("de", "en")
CHOICES = ("auto", "de", "en")
FALLBACK = "en"

_lang = FALLBACK


def _code(value):
    """'de_AT.UTF-8' / 'de-AT' -> 'de'; 'C'/'POSIX'/'' -> ''."""
    if not value:
        return ""
    base = value.split(".", 1)[0].split("@", 1)[0]
    if base in ("C", "POSIX"):
        return ""
    return base.replace("-", "_").split("_", 1)[0].lower()


def _system_locale_name():
    """Windows/macOS have no LANG variable; ask Qt for the system locale there."""
    try:
        from PySide6.QtCore import QLocale
        return QLocale.system().name()          # e.g. "de_DE"
    except Exception:  # noqa: BLE001 – Qt missing (tests) or not initialised
        return ""


def detect_system_language(env=None, fallback_locale=None):
    """Language of the effective system locale, English if unknown or unsupported."""
    env = os.environ if env is None else env
    locale_value = ""
    for var in ("LC_ALL", "LC_MESSAGES", "LANG"):
        if env.get(var):
            locale_value = env[var]
            break
    if _code(locale_value):
        # GNU gettext ignores LANGUAGE when the locale is C/POSIX.
        for item in (env.get("LANGUAGE") or "").split(":"):
            code = _code(item)
            if code in SUPPORTED:
                return code
    elif not locale_value:
        locale_value = _system_locale_name() if fallback_locale is None else fallback_locale
    code = _code(locale_value)
    return code if code in SUPPORTED else FALLBACK


def resolve(preference, env=None, fallback_locale=None):
    """'auto' | 'de' | 'en' (anything else counts as 'auto') -> 'de' | 'en'."""
    if preference in SUPPORTED:
        return preference
    return detect_system_language(env, fallback_locale)


def set_language(preference, env=None):
    global _lang
    _lang = resolve(preference, env)
    return _lang


def current():
    return _lang


def _(text):
    if _lang == "de":
        return text
    return EN.get(text, text)


def N_(text):
    """Marks a German source string for the catalog; translated where it is shown."""
    return text


def number(value, digits=0):
    """Thousands separator and decimal mark of the interface language: 1.234,5 / 1,234.5"""
    s = f"{value:,.{digits}f}"
    if _lang == "de":
        s = s.replace(",", "\0").replace(".", ",").replace("\0", ".")
    return s


EN = {
    # --- app.py --------------------------------------------------------------
    "lädt …": "loading …",
    "Kein Mikrofon": "No microphone",
    "Murmel – lädt …": "Murmel – loading …",
    "Murmel öffnen": "Open Murmel",
    "Pausieren": "Pause",
    "Diktiersprache": "Dictation language",
    "Auto (DE/EN)": "Auto (DE/EN)",
    "Deutsch": "German",
    "Englisch": "English",
    "Beenden": "Quit",
    "Modell lädt …": "Model loading …",
    "Autostart nicht gesetzt": "Autostart not set",
    "Modell nicht ladbar": "Model could not be loaded",
    "Murmel – bereit ({info})": "Murmel – ready ({info})",
    "wechselt …": "switching …",
    "Modell lädt noch …": "Model is still loading …",
    "Erst Text markieren": "Select text first",
    "Nichts verstanden": "Nothing understood",
    "Ollama startet nicht": "Ollama does not start",
    "Kein Ollama-Modell": "No Ollama model",
    "Keine Antwort": "No answer",
    "Befehl fehlgeschlagen": "Command failed",
    "Zu kurz – nicht gespeichert": "Too short – not saved",
    "Fehler beim Erkennen": "Recognition failed",
    "Fehler": "Error",
    "Aufnahme gespeichert": "Recording saved",
    "In der Zwischenablage": "In the clipboard",
    "Aufnahme": "Recording",

    # --- osapi.py ------------------------------------------------------------
    "Strg": "Ctrl",
    "Rechte Strg": "Right Ctrl",
    "Rechte Ctrl": "Right Ctrl",
    "Windows-Standard": "Windows default",
    "Systemstandard": "System default",
    "Mit Windows starten": "Start with Windows",
    "Bei der Anmeldung starten": "Start at login",
    "Beim Anmelden starten": "Start at login",
    "Bedienungshilfen für Murmel erlauben": "Allow accessibility access for Murmel",
    "Tastatur-Hook fehlgeschlagen": "Keyboard hook failed",
    "Keine Tastaturrechte (install.sh)": "No keyboard permission (install.sh)",

    # --- ui/widget.py --------------------------------------------------------
    "Mikrofon": "Microphone",
    "Laptop-Ton": "Laptop audio",
    "Beides": "Both",
    "Pausiert": "Paused",

    # --- styles.py -----------------------------------------------------------
    "Standard": "Default",
    "Formell": "Formal",
    "Locker": "Casual",
    "Code": "Code",

    # --- ui/main_window.py ---------------------------------------------------
    "Home": "Home",
    "Verlauf": "History",
    "Wörterbuch": "Dictionary",
    "Snippets": "Snippets",
    "Stile": "Styles",
    "Einstellungen": "Settings",
    "Wörter heute": "Words today",
    "Wörter pro Minute": "Words per minute",
    "Gesparte Zeit": "Time saved",
    "Zuletzt": "Recent",
    "Guten Morgen": "Good morning",
    "Hallo": "Hello",
    "Guten Abend": "Good evening",
    "{greeting}, {name}": "{greeting}, {name}",
    "{count} diese Woche": "{count} this week",
    "beim Sprechen": "while speaking",
    "{n} s": "{n} s",
    "{n} min": "{n} min",
    "{n} h": "{n} h",
    "Streak: {n} Tag": "Streak: {n} day",
    "Streak: {n} Tage": "Streak: {n} days",
    "Noch nichts diktiert.": "Nothing dictated yet.",
    "Heute": "Today",
    "Gestern": "Yesterday",
    "{day}, {time}": "{day}, {time}",
    "{n} Wörter": "{n} words",
    "Text kopieren": "Copy text",
    "Text anzeigen": "Show text",
    "Löschen": "Delete",
    "Alles löschen": "Delete all",
    "Suchen …": "Search …",
    "Nichts gefunden für „{query}“.": "Nothing found for “{query}”.",
    "Den ganzen Verlauf löschen? Das kann man nicht rückgängig machen.":
        "Delete the entire history? This cannot be undone.",
    "Namen und Fachwörter, die Murmel richtig schreiben soll. Optional: wie es oft falsch erkannt wird – "
    "das wird dann automatisch ersetzt.":
        "Names and technical terms that Murmel should spell correctly. Optionally: how they are often "
        "misrecognised – that is then replaced automatically.",
    "Richtig, z. B. ein Name": "Correct spelling, e.g. a name",
    "Wird erkannt als … (optional)": "Recognised as … (optional)",
    "Hinzufügen": "Add",
    "wird ersetzt, wenn erkannt als „{heard}“": "replaced when recognised as “{heard}”",
    "hilft der Erkennung": "helps recognition",
    "Noch leer. Trag oben Namen oder Fachwörter ein, die Murmel falsch schreibt.":
        "Still empty. Add names or technical terms above that Murmel gets wrong.",
    "Sag nur das Kürzel – Murmel fügt den ganzen Text ein. Greift nur, wenn das Kürzel die komplette "
    "Aufnahme ist.":
        "Just say the shortcut – Murmel inserts the whole text. It only applies when the shortcut is the "
        "entire recording.",
    "Kürzel, z. B. meine Signatur": "Shortcut, e.g. my signature",
    "Text, der eingefügt wird …": "Text to insert …",
    "„{trigger}“": "“{trigger}”",
    "Noch keine Snippets. Beispiel: Kürzel „meine Adresse“ → deine komplette Anschrift.":
        "No snippets yet. Example: shortcut “my address” → your full postal address.",
    "Murmel passt den Text an die App an, in die du diktierst.":
        "Murmel adapts the text to the app you are dictating into.",
    "Mail & Dokumente – sauberes Satzende.": "Mail & documents – clean sentence endings.",
    "Chats – kein Punkt am Ende kurzer Nachrichten.": "Chats – no period at the end of short messages.",
    "Editor & Terminal – keine Großschreibung am Anfang.": "Editor & terminal – no capital letter at the start.",
    "Alles andere – so wie gesprochen.": "Everything else – as spoken.",
    "Deine Apps": "Your apps",
    "Weitere App, z. B. notion.exe": "Another app, e.g. notion.exe",
    "Diktieren": "Dictation",
    "Eingabegerät": "Input device",
    "Pegel": "Level",
    "Sprich etwas – der Balken sollte sich bewegen.": "Say something – the bar should move.",
    "Tastenkürzel": "Shortcut",
    "Halten zum Sprechen, doppelt tippen für Freihand.": "Hold to speak, double-tap for hands-free.",
    "Sprache, in der du diktierst. Ändert nichts an der Oberfläche.":
        "The language you dictate in. Does not change the interface.",
    "Aus": "Off",
    "Normal": "Normal",
    "Stark": "Strong",
    "Regeln + lokale KI (Ollama) glättet die Sätze": "Rules + local AI (Ollama) smooth the sentences",
    "Braucht Ollama (ollama.com) – ist nicht installiert": "Needs Ollama (ollama.com) – not installed",
    "Auto-Edit": "Auto-edit",
    "Füllwörter, Selbstkorrekturen, „neue Zeile“, Listen. Stark = zusätzlich lokale KI (langsamer).":
        "Filler words, self-corrections, “new line”, lists. Strong = additionally local AI (slower).",
    "Automatisch": "Automatic",
    "GPU": "GPU",
    "CPU": "CPU",
    "Grafikkarte, wenn vorhanden – sonst Prozessor": "Graphics card if available – otherwise processor",
    "Immer die NVIDIA-Grafikkarte (ohne GPU: Prozessor)": "Always the NVIDIA graphics card (without GPU: processor)",
    "Immer der Prozessor – spart Akku, dafür langsamer": "Always the processor – saves battery, but slower",
    "Rechnen auf": "Compute on",
    "Wechsel lädt das Modell neu (ein paar Sekunden).": "Switching reloads the model (a few seconds).",
    "Erkennung": "Recognition",
    "Allgemein": "General",
    "Sprache der Oberfläche": "Interface language",
    "Folgt der Systemsprache; Englisch, wenn sie nicht unterstützt wird.":
        "Follows the system language; English if it is not supported.",
    "Nur Menüs und Texte von Murmel. Die Diktiersprache bleibt unverändert.":
        "Only Murmel's menus and texts. The dictation language stays unchanged.",
    "Dein Name": "Your name",
    "Name": "Name",
    "Für die Begrüßung auf Home.": "For the greeting on Home.",
    "Sounds": "Sounds",
    "Leiser Ton beim Start und Ende der Aufnahme.": "Soft sound when recording starts and ends.",
    "Murmel startet beim Anmelden im Tray.": "Murmel starts in the tray when you log in.",
    "Bildschirm automatisch aus": "Turn off screen automatically",
    "Bei Aufnahme nach 1 Min. – schont OLED.": "During recordings after 1 min – protects OLED.",
    "Ändern": "Change",
    "Speicherort für Aufnahmen": "Folder for recordings",
    "Hell": "Light",
    "Dunkel": "Dark",
    "System": "System",
    "Design": "Appearance",
    "Einführung zeigen": "Show introduction",
    "Einführung": "Introduction",
    "Die 5 Schritte vom ersten Start noch mal.": "The 5 steps from the first start again.",
    "Lokale KI (Ollama)": "Local AI (Ollama)",
    "prüfe …": "checking …",
    "Status": "Status",
    "Nur auf diesem Rechner (localhost). Ohne Ollama geht alles außer „Stark“ und dem Command Mode.":
        "Only on this computer (localhost). Without Ollama everything works except “Strong” and Command Mode.",
    "Modell": "Model",
    "Command Mode": "Command Mode",
    "Text markieren, {keys} halten, Anweisung sprechen („mach das formeller“, „übersetz ins Englische“).":
        "Select text, hold {keys}, speak an instruction (“make this more formal”, “translate into German”).",
    "nicht installiert": "not installed",
    "installiert · startet bei Bedarf": "installed · starts when needed",
    "läuft · {n} Modelle": "running · {n} models",
    "Läuft auf der Grafikkarte – schnell.": "Running on the graphics card – fast.",
    "Läuft auf dem Prozessor (so eingestellt).": "Running on the processor (as configured).",
    "Läuft auf dem Prozessor. Schneller geht es mit einer aktiven NVIDIA-GPU (ASUS: GPU-Modus „Standard“ "
    "in Armoury Crate bzw. G-Helper).":
        "Running on the processor. It is faster with an active NVIDIA GPU (ASUS: GPU mode “Standard” in "
        "Armoury Crate or G-Helper).",

    # --- ui/onboarding.py ----------------------------------------------------
    "Willkommen bei Murmel": "Welcome to Murmel",
    "Zurück": "Back",
    "Weiter": "Next",
    "Diktieren in jeder App – Taste halten, sprechen, loslassen. Die Spracherkennung läuft lokal auf "
    "deinem Rechner; nur das Sprachmodell wird beim ersten Start einmal heruntergeladen.":
        "Dictate in any app – hold a key, speak, release. Speech recognition runs locally on your computer; "
        "only the speech model is downloaded once on the first start.",
    "Mikrofon testen": "Test microphone",
    "Sag etwas – der Balken sollte sich bewegen.": "Say something – the bar should move.",
    "Sprachmodell": "Speech model",
    "Probier's aus": "Try it",
    "Klick ins Feld, halte {keys} und sag zum Beispiel: „Hallo Murmel, das ist mein erstes Diktat.“":
        "Click into the field, hold {keys} and say for example: “Hello Murmel, this is my first dictation.”",
    "Hier landet dein Text …": "Your text appears here …",
    "Fertig!": "Done!",
    "Die kleine Pille unten wartet auf dich. Fahr mit der Maus drüber für Optionen, zweimal {keys} tippen "
    "startet den Freihand-Modus. Murmel läuft im Tray weiter.":
        "The small pill at the bottom is waiting for you. Hover over it for options; tapping {keys} twice "
        "starts hands-free mode. Murmel keeps running in the tray.",
    "✓ Perfekt – genau so funktioniert's überall.": "✓ Perfect – it works like this everywhere.",
    "Los geht's": "Let's go",
    "Bereit: {engine}": "Ready: {engine}",
    "Läuft auf dem Prozessor (~2 s pro Diktat). Mit der Grafikkarte wird's deutlich schneller.":
        "Running on the processor (~2 s per dictation). It is much faster with the graphics card.",
    "Wird geladen … beim allerersten Mal auch heruntergeladen.": "Loading … downloaded as well the very first time.",
    "Kein Gerät für Laptop-Ton gefunden (macOS: BlackHole installieren)":
        "No device for system audio found (macOS: install BlackHole)",
    "Murmel ist abgestürzt.": "Murmel has crashed.",
    "Aufnahme läuft": "Recording in progress",
}
