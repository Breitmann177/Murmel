"""Interface language: detection, independence from the dictation language, persistence, catalog."""
import ast
import importlib
import json
import os
import string
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import i18n  # noqa: E402

SOURCES = sorted(list(ROOT.glob("*.py")) + list(ROOT.glob("*.pyw")) + list(ROOT.glob("ui/*.py")))


def literal_calls(path, names=("_", "N_")):
    tree = ast.parse(path.read_text(encoding="utf-8"))
    out = []
    for node in ast.walk(tree):
        if (isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id in names
                and node.args and isinstance(node.args[0], ast.Constant) and isinstance(node.args[0].value, str)):
            out.append((node.args[0].value, node.lineno))
    return out


def fields(text):
    return sorted(f for _, f, _, _ in string.Formatter().parse(text) if f is not None)


class Detection(unittest.TestCase):
    def test_german_variants(self):
        for v in ("de", "de_DE.UTF-8", "de_AT.UTF-8", "de_CH.utf8", "de-DE", "de_LI"):
            self.assertEqual(i18n.detect_system_language({"LANG": v}), "de", v)

    def test_english_variants(self):
        for v in ("en", "en_US.UTF-8", "en_GB.UTF-8", "en-AU"):
            self.assertEqual(i18n.detect_system_language({"LANG": v}), "en", v)

    def test_unknown_or_missing_falls_back_to_english(self):
        for env, qt in (({"LANG": "tr_TR.UTF-8"}, ""), ({"LANG": "C"}, ""), ({"LANG": "POSIX"}, ""),
                        ({}, ""), ({}, "fr_FR"), ({}, "xx")):
            self.assertEqual(i18n.detect_system_language(env, fallback_locale=qt), "en", (env, qt))

    def test_windows_and_macos_use_the_system_locale(self):
        # no LANG variable -> Qt system locale
        self.assertEqual(i18n.detect_system_language({}, fallback_locale="de_DE"), "de")
        self.assertEqual(i18n.detect_system_language({}, fallback_locale="en_US"), "en")

    def test_precedence_and_language_list(self):
        self.assertEqual(i18n.detect_system_language({"LC_ALL": "de_DE.UTF-8", "LANG": "en_US.UTF-8"}), "de")
        self.assertEqual(i18n.detect_system_language({"LANG": "en_US.UTF-8", "LANGUAGE": "de:en"}), "de")
        self.assertEqual(i18n.detect_system_language({"LANG": "C", "LANGUAGE": "de"}), "en")

    def test_manual_choice(self):
        self.assertEqual(i18n.resolve("en", {"LANG": "de_DE.UTF-8"}), "en")
        self.assertEqual(i18n.resolve("de", {"LANG": "en_US.UTF-8"}), "de")
        self.assertEqual(i18n.resolve("auto", {"LANG": "de_AT.UTF-8"}), "de")
        self.assertEqual(i18n.resolve("nonsense", {"LANG": "en_GB.UTF-8"}), "en")

    def test_numbers_follow_the_interface_language(self):
        i18n.set_language("de")
        self.assertEqual(i18n.number(12345), "12.345")
        self.assertEqual(i18n.number(1.5, 1), "1,5")
        i18n.set_language("en")
        self.assertEqual(i18n.number(12345), "12,345")
        self.assertEqual(i18n.number(1.5, 1), "1.5")
        self.assertEqual(i18n._("Verlauf"), "History")


class Catalog(unittest.TestCase):
    def test_every_ui_string_has_an_english_translation(self):
        missing = [f"{p.name}:{line}: {t!r}" for p in SOURCES for t, line in literal_calls(p) if t not in i18n.EN]
        self.assertEqual(missing, [])

    def test_placeholders_match(self):
        self.assertEqual([k for k, v in i18n.EN.items() if fields(k) != fields(v)], [])

    def test_no_unused_entries(self):
        used = {t for p in SOURCES for t, _ in literal_calls(p)}
        self.assertEqual(sorted(set(i18n.EN) - used), [])

    def test_no_untranslated_german_in_the_interface(self):
        """Visible UI modules must not contain German text outside _()/N_(), comments or docstrings."""
        ui_files = [ROOT / "app.py", ROOT / "osapi.py", ROOT / "styles.py",
                    ROOT / "ui" / "main_window.py", ROOT / "ui" / "onboarding.py", ROOT / "ui" / "widget.py"]
        offenders = []
        for path in ui_files:
            tree = ast.parse(path.read_text(encoding="utf-8"))
            allowed = set()
            for node in ast.walk(tree):
                if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id in ("_", "N_"):
                    allowed |= {id(a) for a in node.args}
                if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) \
                        and node.func.attr in ("info", "warning", "error", "exception", "debug"):
                    allowed |= {id(a) for a in node.args}        # log lines (technical)
                if isinstance(node, (ast.Module, ast.FunctionDef, ast.ClassDef)) and node.body \
                        and isinstance(node.body[0], ast.Expr) and isinstance(node.body[0].value, ast.Constant):
                    allowed.add(id(node.body[0].value))
            for node in ast.walk(tree):
                if isinstance(node, ast.Constant) and isinstance(node.value, str) and id(node) not in allowed \
                        and any(c in node.value for c in "äöüÄÖÜß"):
                    offenders.append(f"{path.name}:{node.lineno}: {node.value[:60]!r}")
        self.assertEqual(offenders, [])


class Settings(unittest.TestCase):
    def _config(self, tmp):
        # Redirect the data folder on every platform (Linux: XDG_CONFIG_HOME, Windows: APPDATA,
        # macOS: home) – otherwise the tests would write into the user's real Murmel settings.
        with mock.patch.dict(os.environ, {"XDG_CONFIG_HOME": tmp, "APPDATA": tmp, "HOME": tmp}):
            import config
            return importlib.reload(config)

    def test_interface_language_is_separate_from_dictation_language(self):
        with tempfile.TemporaryDirectory() as tmp:
            config = self._config(tmp)
            cfg = config.load()
            self.assertEqual(cfg["ui_language"], "auto")
            self.assertEqual(cfg["language"], "auto")
            cfg["ui_language"] = "en"
            config.save(cfg)
            again = config.load()
            self.assertEqual(again["ui_language"], "en")       # survives a restart
            self.assertEqual(again["language"], "auto")         # dictation language untouched
            again["language"] = "de"
            config.save(again)
            third = config.load()
            self.assertEqual((third["ui_language"], third["language"]), ("en", "de"))
            third["ui_language"] = "auto"                        # back to automatic
            config.save(third)
            self.assertEqual(config.load()["ui_language"], "auto")

    def test_existing_settings_are_kept_and_invalid_value_reset(self):
        with tempfile.TemporaryDirectory() as tmp:
            config = self._config(tmp)
            config.APP_DIR.mkdir(parents=True)
            config.SETTINGS_PATH.write_text(json.dumps({"language": "en", "name": "X", "ui_language": "fr",
                                                        "cleanup": "strong"}), encoding="utf-8")
            cfg = config.load()
            self.assertEqual((cfg["language"], cfg["name"], cfg["cleanup"]), ("en", "X", "strong"))
            self.assertEqual(cfg["ui_language"], "auto")

    def test_damaged_settings_file_is_kept_not_overwritten(self):
        with tempfile.TemporaryDirectory() as tmp:
            config = self._config(tmp)
            config.APP_DIR.mkdir(parents=True)
            config.SETTINGS_PATH.write_text("{ this is not json", encoding="utf-8")
            cfg = config.load()
            self.assertEqual(cfg["ui_language"], "auto")
            backups = list(config.APP_DIR.glob("settings.broken-*.json"))
            self.assertEqual(len(backups), 1)
            self.assertEqual(backups[0].read_text(encoding="utf-8"), "{ this is not json")

    @unittest.skipUnless(os.name == "posix", "POSIX permissions")
    def test_data_folder_is_private(self):
        with tempfile.TemporaryDirectory() as tmp:
            config = self._config(tmp)
            config.save(config.load())
            self.assertEqual(config.APP_DIR.stat().st_mode & 0o777, 0o700)


class PlatformTexts(unittest.TestCase):
    def test_key_names_and_labels_follow_the_language(self):
        import osapi
        i18n.set_language("de")
        # macOS keyboards say "ctrl" in German too; Windows and Linux use "Strg"
        self.assertIn("Ctrl" if sys.platform == "darwin" else "Strg", osapi.combo_text(["ctrl", "win"]))
        german = osapi.system_default_mic()
        i18n.set_language("en")
        self.assertIn("Ctrl", osapi.combo_text(["ctrl", "win"]))
        self.assertNotEqual(osapi.system_default_mic(), german)
        self.assertTrue(osapi.hook_failed())
        self.assertTrue(osapi.autostart_label())


if __name__ == "__main__":
    unittest.main()
