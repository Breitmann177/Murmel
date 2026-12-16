"""Self-test of an installed Murmel: `Murmel.exe app\\main.pyw --selftest result.json`.

Checks that the bundled interpreter finds every dependency (including the native libraries:
PortAudio, CTranslate2, ONNX Runtime, FFmpeg/av, Qt), that the window code can be built
offscreen, and that the speech worker can be started as a separate process ("spawn"), exactly
as Murmel does it. Touches neither the settings nor the history and loads no speech model.
Used by the release workflow after installing the setup; the result is written as JSON
because Murmel.exe has no console.
"""
import importlib
import json
import os
import sys
import time
import traceback

MODULES = [
    "numpy", "ctranslate2", "faster_whisper", "faster_whisper.vad", "onnxruntime", "av",
    "tokenizers", "huggingface_hub", "sounddevice", "psutil", "sqlite3", "ctypes",
    "PySide6.QtCore", "PySide6.QtGui", "PySide6.QtWidgets", "PySide6.QtSvg",
    # Murmel's own modules (import chain of the real app)
    "config", "i18n", "cleanup", "styles", "storage", "logo", "theme", "sounds", "llm", "audio",
    "stt", "stt_worker", "osapi", "app", "ui.widget", "ui.main_window", "ui.onboarding",
]
if sys.platform == "win32":
    MODULES += ["pyaudiowpatch", "winsound", "winreg", "winutil", "hotkeys", "inject"]


def _probe(conn):
    """Runs in the spawned child process (same path as the speech worker)."""
    try:
        import ctranslate2
        conn.send(("ok", sys.executable, ctranslate2.__version__,
                   ctranslate2.get_cuda_device_count(),
                   sorted(ctranslate2.get_supported_compute_types("cpu"))))
    except Exception:  # noqa: BLE001
        conn.send(("error", traceback.format_exc()))
    conn.close()


def run(out_path):
    os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
    result = {"python": sys.version, "executable": sys.executable, "modules": {}, "ok": True}
    t0 = time.time()
    for name in MODULES:
        try:
            importlib.import_module(name)
            result["modules"][name] = "ok"
        except Exception:  # noqa: BLE001
            result["modules"][name] = traceback.format_exc(limit=3)
            result["ok"] = False

    # Qt: application object, icon and the pill window, offscreen
    try:
        from PySide6.QtGui import QIcon
        from PySide6.QtWidgets import QApplication
        import theme
        qapp = QApplication.instance() or QApplication([sys.argv[0]])
        icon = QIcon(os.path.join(theme.ASSETS, "murmel.png"))
        result["qt"] = {"platform": qapp.platformName(), "icon_ok": not icon.isNull()}
        if icon.isNull():
            result["ok"] = False
    except Exception:  # noqa: BLE001
        result["qt"] = traceback.format_exc(limit=3)
        result["ok"] = False

    # Speech worker path: spawn a child process with the bundled interpreter
    try:
        import multiprocessing as mp
        ctx = mp.get_context("spawn")
        a, b = ctx.Pipe()
        p = ctx.Process(target=_probe, args=(b,), daemon=True)
        p.start()
        b.close()
        if a.poll(120):
            msg = a.recv()
        else:
            msg = ("error", "timeout")
        p.join(10)
        result["spawn"] = list(msg)
        if msg[0] != "ok":
            result["ok"] = False
    except Exception:  # noqa: BLE001
        result["spawn"] = traceback.format_exc(limit=3)
        result["ok"] = False

    result["seconds"] = round(time.time() - t0, 1)
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(result, f, indent=2, ensure_ascii=False)
    return 0 if result["ok"] else 1
