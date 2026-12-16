"""Build the complete Windows program folder dist/Murmel (input for murmel.iss).

Layout of dist/Murmel (= the installation folder {app}):
    Murmel.exe            pythonw.exe of the official python.org build, renamed (no console;
                          signed by the Python Software Foundation – renaming keeps the signature)
    python.exe            same interpreter with console, for diagnostics
    python312.dll, ...    embeddable Python from python.org
    python312._pth        search path: stdlib zip, Lib\\site-packages, app
    Lib\\site-packages     all dependencies as Windows wheels (no compiler, no internet at runtime)
    app\\                  Murmel itself (main.pyw, *.py, ui\\, assets\\)
    murmel.ico

Run on Windows with the same Python version that should be embedded (CI: 3.12.x):
    python packaging/windows/build.py
Afterwards optionally sign (sign.ps1), then compile murmel.iss.
"""
import compileall
import hashlib
import os
import shutil
import struct
import subprocess
import sys
import urllib.request
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
DIST = os.path.join(ROOT, "dist")
TARGET = os.path.join(DIST, "Murmel")
CACHE = os.path.join(HERE, "cache")
VERSION = open(os.path.join(ROOT, "VERSION"), encoding="utf-8").read().strip()

PY = "%d.%d.%d" % sys.version_info[:3]
PYXY = "%d%d" % sys.version_info[:2]
EMBED = f"python-{PY}-embed-amd64.zip"
EMBED_URL = f"https://www.python.org/ftp/python/{PY}/{EMBED}"
# Known checksums (downloaded over HTTPS from python.org). The binaries inside are additionally
# checked for a valid PSF signature in CI (verify-signatures.ps1). Add a line for a new version.
EMBED_SHA256 = {
    "python-3.12.10-embed-amd64.zip": "4acbed6dd1c744b0376e3b1cf57ce906f9dc9e95e68824584c8099a63025a3c3",
}

# App files that belong in the Windows installation (the Linux/macOS modules are left out).
APP_FILES = [
    "main.pyw", "app.py", "audio.py", "cleanup.py", "config.py", "hotkeys.py", "i18n.py",
    "inject.py", "llm.py", "logo.py", "osapi.py", "sounds.py", "storage.py", "stt.py",
    "stt_worker.py", "styles.py", "theme.py", "winutil.py", "selftest.py", "LICENSE", "VERSION",
]
APP_DIRS = ["ui", "assets"]
REQUIREMENTS = os.path.join(HERE, "requirements-windows.txt")


def log(*a):
    print("[build]", *a, flush=True)


def fetch_embed():
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, EMBED)
    if not os.path.exists(path):
        log("download", EMBED_URL)
        urllib.request.urlretrieve(EMBED_URL, path)
    digest = hashlib.sha256(open(path, "rb").read()).hexdigest()
    log("sha256", EMBED, digest)
    if EMBED in EMBED_SHA256 and EMBED_SHA256[EMBED] != digest:
        os.remove(path)
        sys.exit(f"Checksum mismatch for {EMBED}")
    return path


def install_python():
    with zipfile.ZipFile(fetch_embed()) as z:
        z.extractall(TARGET)
    # Murmel.exe = pythonw.exe (no console window). Same bytes -> PSF signature stays valid.
    shutil.copy2(os.path.join(TARGET, "pythonw.exe"), os.path.join(TARGET, "Murmel.exe"))
    os.remove(os.path.join(TARGET, "pythonw.exe"))
    # The ._pth file belongs to python3XX.dll and therefore applies to Murmel.exe too.
    pth = os.path.join(TARGET, f"python{PYXY}._pth")
    with open(pth, "w", encoding="ascii") as f:
        f.write(f"python{PYXY}.zip\n.\nLib\\site-packages\napp\n")


def install_packages():
    site = os.path.join(TARGET, "Lib", "site-packages")
    os.makedirs(site)
    log("pip install ->", site)
    subprocess.check_call([
        sys.executable, "-m", "pip", "install", "--no-cache-dir", "--disable-pip-version-check",
        "--only-binary=:all:", "--no-compile", "--target", site, "-r", REQUIREMENTS,
    ])
    # Not needed at runtime: pip/setuptools leftovers, console launchers, tests, type stubs.
    for name in os.listdir(site):
        if name == "bin" or name.startswith(("pip", "setuptools", "_distutils_hack")):
            shutil.rmtree(os.path.join(site, name), ignore_errors=True)
    for dirpath, dirnames, _ in os.walk(site):
        for d in list(dirnames):
            if d in ("__pycache__",) or (d in ("tests", "testing") and "numpy" not in dirpath):
                shutil.rmtree(os.path.join(dirpath, d), ignore_errors=True)
                dirnames.remove(d)
    scripts = os.path.join(TARGET, "Scripts")
    shutil.rmtree(scripts, ignore_errors=True)
    # Qt developer files Murmel never uses: Designer/Linguist/uic & co., C++ headers and code
    # generator data, QML modules (Murmel uses Qt Widgets only). Saves well over 100 MB.
    pyside = os.path.join(site, "PySide6")
    for d in ("typesystems", "include", "glue", "doc", "examples", "qml", "scripts", "metatypes"):
        shutil.rmtree(os.path.join(pyside, d), ignore_errors=True)
    for name in os.listdir(pyside):
        if name.lower().endswith(".exe"):
            os.remove(os.path.join(pyside, name))
    # PortAudio for 32-bit and ARM Windows: never loaded by this x64 build
    pa = os.path.join(site, "_sounddevice_data", "portaudio-binaries")
    if os.path.isdir(pa):
        for name in os.listdir(pa):
            if "32bit" in name or "arm64" in name:
                os.remove(os.path.join(pa, name))


def install_app():
    app = os.path.join(TARGET, "app")
    os.makedirs(app)
    for name in APP_FILES:
        shutil.copy2(os.path.join(ROOT, name), app)
    for d in APP_DIRS:
        shutil.copytree(os.path.join(ROOT, d), os.path.join(app, d),
                        ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
    shutil.copy2(os.path.join(ROOT, "assets", "murmel.ico"), TARGET)


def precompile():
    # .pyc in advance: faster first start, and the program folder needs no write access.
    log("compileall")
    for d in (os.path.join(TARGET, "Lib", "site-packages"), os.path.join(TARGET, "app")):
        compileall.compile_dir(d, quiet=1, workers=0, legacy=False)


# ---------------------------------------------------------------- installer pictures
def _bmp24(path, w, h, pixels):
    """pixels: rows top to bottom, each a list of (r, g, b). Writes an uncompressed 24-bit BMP."""
    row_pad = (4 - (w * 3) % 4) % 4
    data = bytearray()
    for row in reversed(pixels):
        for r, g, b in row:
            data += bytes((b, g, r))
        data += b"\0" * row_pad
    header = struct.pack("<2sIHHI", b"BM", 54 + len(data), 0, 0, 54)
    info = struct.pack("<IiiHHIIiiII", 40, w, h, 1, 24, 0, len(data), 2835, 2835, 0, 0)
    with open(path, "wb") as f:
        f.write(header + info + data)


def _logo_on_white(w, h, logo_px, top=None):
    sys.path.insert(0, ROOT)
    # numpy comes from the freshly built bundle (same Python version), not from the build Python
    sys.path.insert(1, os.path.join(TARGET, "Lib", "site-packages"))
    import logo  # noqa: PLC0415 – the official Murmel logo, drawn as vector graphics
    rgba = logo.render_icon(logo_px)
    x0 = (w - logo_px) // 2
    y0 = (h - logo_px) // 2 if top is None else top
    rows = []
    for y in range(h):
        row = []
        for x in range(w):
            ly, lx = y - y0, x - x0
            if 0 <= ly < logo_px and 0 <= lx < logo_px:
                r, g, b, a = (int(v) for v in rgba[ly, lx])
                k = a / 255.0
                row.append((round(r * k + 255 * (1 - k)), round(g * k + 255 * (1 - k)),
                            round(b * k + 255 * (1 - k))))
            else:
                row.append((255, 255, 255))
        rows.append(row)
    return rows


def wizard_images():
    out = os.path.join(DIST, "wizard")
    os.makedirs(out, exist_ok=True)
    for s in (55, 69, 83, 110):                      # small picture top right (100-200 % DPI)
        _bmp24(os.path.join(out, f"small-{s}.bmp"), s, s, _logo_on_white(s, s, s - 4))
    for w, h in ((164, 314), (205, 393), (246, 471), (328, 628)):   # finish page, left
        px = int(w * 0.62)
        _bmp24(os.path.join(out, f"large-{w}.bmp"), w, h, _logo_on_white(w, h, px, top=int(h * 0.30)))


def main():
    if sys.platform != "win32":
        sys.exit("build.py must run on Windows (it installs the Windows wheels).")
    if sys.maxsize <= 2**32:
        sys.exit("64-bit Python required.")
    shutil.rmtree(TARGET, ignore_errors=True)
    os.makedirs(TARGET)
    log(f"Murmel {VERSION}, Python {PY}")
    install_python()
    install_packages()
    install_app()
    precompile()
    wizard_images()
    size = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(TARGET) for f in fs)
    log(f"done: {TARGET} ({size / 1e6:.0f} MB)")


if __name__ == "__main__":
    main()
