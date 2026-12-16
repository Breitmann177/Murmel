# Windows: Smart App Control, Signierung und Installer

Stand: 16.12.2026

## 1. Was blockiert Murmel?

Windows hat vier Schutzmechanismen, die oft verwechselt werden:

| Mechanismus | Wann greift er? | Wie sieht es aus? | Lässt sich das umgehen? |
|---|---|---|---|
| **Smart App Control (SAC, „Intelligente App-Steuerung“)** | bei **jeder** ausführbaren Datei (.exe, .dll, .pyd, .msi, Skripte), nicht nur bei Downloads | „Teil dieser App wurde blockiert“ / „Smart App Control hat eine App blockiert“, **ohne** „Trotzdem ausführen“ | nein, keine Ausnahme pro App. Erlaubt wird, was Microsofts Cloud als vertrauenswürdig kennt **oder eine gültige Signatur einer vertrauenswürdigen Zertifizierungsstelle trägt** |
| **Microsoft Defender SmartScreen** | beim Start heruntergeladener Dateien (mit „Mark of the Web“) | blauer Dialog „Der Computer wurde durch Windows geschützt“ mit *Weitere Informationen → Trotzdem ausführen* | ja, per Klick. Verschwindet mit Reputation: Downloads einer signierten Datei bauen sie für den Herausgeber auf |
| **Microsoft Defender Antivirus** | Signaturen/Verhalten von Schadsoftware | „Bedrohung gefunden“, Datei in Quarantäne | Fehlalarme bei Microsoft melden (https://www.microsoft.com/wdsi/filesubmission) |
| **UAC (Benutzerkontensteuerung)** | wenn ein Programm Administratorrechte anfordert | „Möchten Sie zulassen, dass…“ – bei unsignierten Programmen gelb mit „Unbekannter Herausgeber“ | das neue Setup fordert **keine** Administratorrechte an, UAC erscheint gar nicht |

### Ursache bei Murmel (gemessen)

Bisheriger Windows-Weg: `Murmel-Windows.zip` entpacken → `install.bat` → Python + pip-Pakete → `pythonw.exe main.pyw`.

Signaturprüfung aller Windows-Binärdateien, die Murmel lädt (Python 3.12.10 embeddable + die Windows-Wheels aus `packaging/windows/requirements-windows.txt`):

| Anzahl | Signatur |
|---:|---|
| 29 + 2 | Python Software Foundation / Microsoft (Python selbst) |
| 254 | The Qt Company Oy (PySide6) |
| 4 / 1 / 1 | Microsoft (ONNX Runtime), Intel, NVIDIA |
| **63** | **unsigniert** – u. a. `av` (28, FFmpeg), `numpy` (20), `sounddevice`/PortAudio (6), `ctranslate2` (2), `pyaudiowpatch`, `tokenizers`, `psutil`, `protobuf`, `hf_xet`, `cffi`, `pyyaml` |

Smart App Control lässt Python selbst laufen (PSF-signiert), blockiert aber unsignierte Bibliotheken, die die Microsoft-Cloud nicht kennt – typisch die selteneren wie `_portaudiowpatch.pyd` oder `ctranslate2.dll`. Dazu kommt, dass Murmel **gar keine eigene Signatur** hat: weder Skripte noch ein Installer. Welche Datei auf deinem Rechner konkret blockiert wurde, steht in der Ereignisanzeige unter *Anwendungs- und Dienstprotokolle → Microsoft → Windows → CodeIntegrity → Operational* (Ereignis-ID 3077/3033) – bitte dort nachsehen, wenn du die genaue Datei wissen willst.

**Folge:** Mit SAC hilft nur eine echte Signatur – für den Installer, den Uninstaller **und alle unsignierten DLL/PYD-Dateien**. Genau das ist jetzt vorbereitet (`packaging/windows/sign.ps1 -Folder … -OnlyUnsigned` signiert nur, was noch keine gültige Signatur hat; Python-, Qt-, Microsoft- und NVIDIA-Dateien behalten ihre Originalsignatur).

Ein **selbstsigniertes** Zertifikat hilft gegen SAC und SmartScreen **nicht** – nur Zertifikate aus Microsofts Trusted-Root-Programm zählen.

## 2. Welches Zertifikat? (für eine Privatperson in Deutschland)

| Weg | Kosten (ca.) | Für dich möglich? | GitHub Actions | Bemerkung |
|---|---|---|---|---|
| **Azure Artifact Signing** (früher Trusted Signing) | 9,99 $/Monat (Basic) | **Als Privatperson nein** – Einzelentwickler derzeit nur USA/Kanada. Mit eingetragenem Gewerbe/Firma in der EU über den Organisations-Weg | **ja, voll automatisch** (ist eingebaut) | Microsoft-eigene CA, schnellste Reputation |
| **Certum Open Source Code Signing** (SimplySign, Cloud) | ab ca. 69 € (+ ggf. Lesegerät-Set 359 €) | **ja** – für Open-Source-Entwickler (Murmel: öffentlich, MIT) | nur eingeschränkt: SimplySign braucht die SimplySign-Desktop-App + Einmalcode → **lokal signieren** mit `build-local.ps1` | Zertifikat zeigt „Open Source Developer, <Name>“. Seit 27.02.2026 max. 459 Tage Laufzeit |
| **SignPath Foundation** | kostenlos | evtl. – für öffentliche OSS-Projekte, Antrag + Prüfung nötig | ja (eigene Action) | Herausgeber im Zertifikat ist „SignPath Foundation“, nicht du. Nicht eingebaut |
| Klassisches OV-Zertifikat (Sectigo, SSL.com …) mit Cloud-HSM | 200–400 €/Jahr | ja | ja (z. B. SSL.com eSigner) | teurer; nicht eingebaut, `sign.ps1` müsste erweitert werden |

**Empfehlung:**
1. Hast du ein Gewerbe/Kleingewerbe? → **Azure Artifact Signing**, Organisations-Validierung. Dann signiert GitHub jede Version automatisch.
2. Sonst → **Certum Open Source (SimplySign)**, günstigster Weg für eine Privatperson. Releases werden dann auf deinem Windows-PC mit `packaging\windows\build-local.ps1` signiert gebaut und ins GitHub-Release hochgeladen.

EV-Zertifikate bringen seit 2024 keinen SmartScreen-Vorteil mehr und sind nicht nötig.

## 3. Was du tun musst

### Weg A: Azure Artifact Signing (automatisch in GitHub Actions)

1. Azure-Konto anlegen (https://portal.azure.com), Abonnement mit Zahlungsmethode.
2. Ressource **Artifact Signing Account** anlegen (Region z. B. *West Europe*, Endpunkt dann `https://weu.codesigning.azure.net/`), Tarif *Basic*.
3. Im Account: **Identity validation → Public → Organization**. Nachweise hochladen (Gewerberegister/Handelsregister, Ausweis). Die Prüfung dauert einige Tage.
4. Danach **Certificate profile** vom Typ *Public Trust* anlegen.
5. In Microsoft Entra ID eine **App-Registrierung** anlegen, darin unter *Certificates & secrets → Federated credentials* „GitHub Actions“ für `Breitmann177/Murmel`, Entität *Tag* bzw. *Branch* eintragen (kein Passwort nötig).
6. Der App-Registrierung im Artifact Signing Account die Rolle **Artifact Signing Certificate Profile Signer** geben (ältere Bezeichnung: *Trusted Signing Certificate Profile Signer*).
7. In GitHub → Repository → Settings → Secrets and variables → Actions:
   - Secrets: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`
   - Variables: `MURMEL_SIGN_MODE` = `artifact`, `MURMEL_SIGN_ENDPOINT`, `MURMEL_SIGN_ACCOUNT`, `MURMEL_SIGN_PROFILE`
8. Workflow manuell starten (Actions → Build and release → Run workflow). Der Schritt *Sign unsigned program files* muss grün sein und `verify-signatures.ps1 -RequireAll` meldet dann 0 unsignierte Dateien.

### Weg B: Certum Open Source (lokal signieren)

1. Bei https://shop.certum.eu „Open Source Code Signing“ (SimplySign/Cloud) kaufen.
2. Identitätsprüfung: Ausweis + Nachweis, dass du das Projekt betreust (Link auf https://github.com/Breitmann177/Murmel). Certum führt dich durch die Aktivierung (Video-/Dokumentenprüfung).
3. SimplySign-App auf dem Handy und **SimplySign Desktop** unter Windows installieren, verbinden – das Zertifikat erscheint dann im Windows-Zertifikatspeicher.
4. Fingerabdruck (SHA-1) des Zertifikats ermitteln:
   `Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert | Format-List Subject, Thumbprint`
5. Einmalig installieren: Python 3.12.10 (64 Bit), Inno Setup 6, Windows SDK (nur „Signing Tools“).
6. Signiert bauen und testen:
   ```powershell
   $env:MURMEL_SIGN_MODE = 'certstore'
   $env:MURMEL_SIGN_THUMBPRINT = '<Fingerabdruck>'
   powershell -ExecutionPolicy Bypass -File packaging\windows\build-local.ps1 -Test
   ```
7. `dist\Murmel-Setup.exe` im GitHub-Release ersetzen (die von GitHub gebaute, unsignierte Datei löschen und deine hochladen).

## 4. Prüfen mit Smart App Control

Smart App Control lässt sich nur auf einer **frisch installierten** Windows-11-Installation einschalten (einmal aus = bleibt aus, außer nach Neuinstallation/Zurücksetzen). Zum Testen also:

1. Windows-11-VM (z. B. VirtualBox/Hyper-V, Evaluation-ISO von Microsoft) neu installieren, beim Einrichten Smart App Control **an** lassen (Windows-Sicherheit → App- & Browsersteuerung → Smart App Control → *Ein*).
2. `Murmel-Setup.exe` im Browser aus dem GitHub-Release herunterladen (damit das Mark of the Web gesetzt ist).
3. Setup starten, installieren, Murmel starten, ein Diktat ausprobieren, Murmel über die Einstellungen deinstallieren.
4. Ergebnis inkl. eventueller Meldung aus *CodeIntegrity → Operational* notieren.

Erst wenn das mit dem signierten Setup klappt, ist belegt, dass die Blockierung behoben ist. Ohne Zertifikat bleibt Murmel unter Smart App Control blockiert – das ist Absicht von Windows und wird hier nicht umgangen.
