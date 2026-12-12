#!/usr/bin/env python3
"""Schacht 9 als Linux-App exportieren und als Zip packen (nur Standardbibliothek).

    python3 bauen.py            exportiert nach build/schacht-9/ und packt build/schacht-9.zip (Linux, Standard)
    python3 bauen.py --windows  NUR für Freunde mit Windows: build/WINDOWS-fuer-Freunde/ und
                                build/WINDOWS-Schacht9-fuer-Freunde.zip (läuft nicht auf Ubuntu)

Gebraucht wird Godot 4.7.2 mit der Linux-Exportvorlage. Gesucht wird über $GODOT, dann `godot`/`godot4`
im Suchpfad (nur wenn die Version passt). Fehlt Godot, lädt das Skript es einmalig von den offiziellen
Godot-Releases auf GitHub nach ~/.cache/schacht-9/ (ca. 78 MB). Aus dem 1,3 GB großen Vorlagen-Paket
holt es per HTTP-Bereichsanfragen nur die Linux-Vorlage (ca. 30 MB) nach ~/.local/share/godot/export_templates/,
mit --windows nur die Windows-Vorlage.
"""

from __future__ import annotations

import argparse
import io
import os
import shutil
import stat
import subprocess
import sys
import urllib.error
import urllib.request
import zipfile
from pathlib import Path

HIER = Path(__file__).resolve().parent
SPIEL = HIER / "spiel"
AUSGABE = HIER / "build" / "schacht-9"
ZIP = HIER / "build" / "schacht-9.zip"

VERSION = "4.7.2"
RELEASE = f"https://github.com/godotengine/godot/releases/download/{VERSION}-stable"
GODOT_ZIP = f"{RELEASE}/Godot_v{VERSION}-stable_linux.x86_64.zip"
GODOT_DATEI = f"Godot_v{VERSION}-stable_linux.x86_64"
VORLAGEN_TPZ = f"{RELEASE}/Godot_v{VERSION}-stable_export_templates.tpz"
VORLAGE = "linux_release.x86_64"

# Exportprofile in spiel/export_presets.cfg. Linux ist das eigene (Standard), Windows nur zum Verschicken.
PROFIL_LINUX = "Linux (Ubuntu, eigenes)"
PROFIL_WINDOWS = "WINDOWS (für Freunde) – nicht für Ubuntu"
VORLAGE_WINDOWS = "windows_release_x86_64.exe"
# Bewusst nicht „schacht-9…“: installieren.py sucht schacht-9*.zip und soll die Windows-Zip nie nehmen.
AUSGABE_WINDOWS = HIER / "build" / "WINDOWS-fuer-Freunde"
ZIP_WINDOWS = HIER / "build" / "WINDOWS-Schacht9-fuer-Freunde.zip"

LIESMICH = """Schacht 9 – Installation

1. Diesen Ordner irgendwo entpacken.
2. Im Ordner ein Terminal öffnen und ausführen:  python3 installieren.py
3. Danach startet das Spiel über das App-Menü oder das Symbol auf dem Schreibtisch.

Entfernen:  python3 installieren.py --entfernen   (Spielstände bleiben erhalten)
Direkt starten ohne Installation:  ./Schacht9.x86_64
"""

LIESMICH_WINDOWS = """Schacht 9 – für Windows

1. Die Zip-Datei entpacken (Rechtsklick, „Alle extrahieren“), nicht direkt aus der Zip starten.
2. Schacht9.exe doppelklicken. Schacht9.pck muss im selben Ordner bleiben, sie enthält das Spiel.
3. Meldet Windows „Der Computer wurde durch Windows geschützt“: auf „Weitere Informationen“ und dann
   „Trotzdem ausführen“ klicken. Das Spiel ist nicht signiert, darum fragt Windows nach.

Gebraucht wird eine Grafikkarte mit Vulkan oder DirectX 12 und ein aktueller Grafiktreiber.
Spielstände und Einstellungen liegen in %APPDATA%\\schacht-9.
Sprache: im Hauptmenü unter Einstellungen auch Englisch.

---

Schacht 9 – for Windows

1. Extract the zip first (right click, "Extract All"), do not run it from inside the zip.
2. Double-click Schacht9.exe. Keep Schacht9.pck in the same folder, it holds the game.
3. If Windows says "Windows protected your PC": click "More info", then "Run anyway"
   (the game is not signed).

Needs a graphics card with Vulkan or DirectX 12 and an up-to-date driver.
Saves and settings live in %APPDATA%\\schacht-9. English can be chosen in the settings.
"""


def cache_ordner() -> Path:
    basis = os.environ.get("XDG_CACHE_HOME") or str(Path.home() / ".cache")
    return Path(basis) / "schacht-9"


def vorlagen_ordner() -> Path:
    basis = os.environ.get("XDG_DATA_HOME") or str(Path.home() / ".local" / "share")
    return Path(basis) / "godot" / "export_templates" / f"{VERSION}.stable"


class FernDatei(io.RawIOBase):
    """Eine Datei im Netz, die sich wie eine lokale lesen und springen lässt (HTTP-Bereichsanfragen).

    So kann zipfile aus einem großen Archiv einzelne Dateien holen, ohne alles herunterzuladen.
    Gelesen wird in Blöcken von mindestens BLOCK Bytes, damit nicht jeder kleine Lesezugriff
    eine eigene Anfrage braucht.
    """

    BLOCK = 4 * 1024 * 1024

    def __init__(self, url: str, zeitlimit: float = 60.0):
        super().__init__()
        self.url = url
        self.zeitlimit = zeitlimit
        self.anfragen = 0
        self._pos = 0
        self._puffer = b""
        self._puffer_start = 0
        with self._hole(0, 0) as antwort:
            bereich = antwort.headers.get("Content-Range", "")
            if antwort.status != 206 or "/" not in bereich:
                raise OSError(f"Server kann keine Teilstücke liefern: {url}")
            self.groesse = int(bereich.rsplit("/", 1)[1])

    def _hole(self, von: int, bis: int):
        anfrage = urllib.request.Request(self.url, headers={"Range": f"bytes={von}-{bis}",
                                                            "User-Agent": "schacht-9-bauen"})
        self.anfragen += 1
        return urllib.request.urlopen(anfrage, timeout=self.zeitlimit)  # noqa: S310 – feste https-Adresse

    def readable(self) -> bool:
        return True

    def seekable(self) -> bool:
        return True

    def tell(self) -> int:
        return self._pos

    def seek(self, versatz: int, woher: int = io.SEEK_SET) -> int:
        if woher == io.SEEK_SET:
            self._pos = versatz
        elif woher == io.SEEK_CUR:
            self._pos += versatz
        elif woher == io.SEEK_END:
            self._pos = self.groesse + versatz
        self._pos = max(0, min(self._pos, self.groesse))
        return self._pos

    def readinto(self, ziel) -> int:
        n = min(len(ziel), self.groesse - self._pos)
        if n <= 0:
            return 0
        ende = self._puffer_start + len(self._puffer)
        if not (self._puffer_start <= self._pos and self._pos + n <= ende):
            bis = min(self.groesse, self._pos + max(n, self.BLOCK)) - 1
            with self._hole(self._pos, bis) as antwort:
                self._puffer = antwort.read()
            self._puffer_start = self._pos
        start = self._pos - self._puffer_start
        stueck = self._puffer[start:start + n]
        ziel[:len(stueck)] = stueck
        self._pos += len(stueck)
        return len(stueck)


def _version(programm: str) -> str:
    try:
        return subprocess.run([programm, "--version"], capture_output=True, text=True, timeout=30).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def _passt(programm: str | None) -> bool:
    return bool(programm) and _version(programm).startswith(VERSION + ".")


def _herunterladen(url: str, ziel: Path, text: str) -> None:
    ziel.parent.mkdir(parents=True, exist_ok=True)
    teil = ziel.with_suffix(ziel.suffix + ".teil")
    anfrage = urllib.request.Request(url, headers={"User-Agent": "schacht-9-bauen"})
    with urllib.request.urlopen(anfrage, timeout=60) as antwort, open(teil, "wb") as f:  # noqa: S310
        gesamt = int(antwort.headers.get("Content-Length") or 0)
        geladen = 0
        while block := antwort.read(1024 * 1024):
            f.write(block)
            geladen += len(block)
            if gesamt:
                print(f"\r{text}: {geladen // 1_000_000} von {gesamt // 1_000_000} MB", end="", flush=True)
    print()
    teil.replace(ziel)


def godot_laden() -> Path:
    """Lädt Godot 4.7.2 nach ~/.cache/schacht-9/ (einmalig) und gibt den Pfad zurück."""
    programm = cache_ordner() / GODOT_DATEI
    if programm.is_file():
        return programm
    archiv = cache_ordner() / (GODOT_DATEI + ".zip")
    _herunterladen(GODOT_ZIP, archiv, f"Godot {VERSION} laden")
    with zipfile.ZipFile(archiv) as z:
        name = next(n for n in z.namelist() if n.endswith(GODOT_DATEI))
        with z.open(name) as quelle, open(programm, "wb") as ziel:
            shutil.copyfileobj(quelle, ziel)
    programm.chmod(programm.stat().st_mode | stat.S_IXUSR)
    archiv.unlink()
    return programm


def godot() -> str:
    for kandidat in (os.environ.get("GODOT"), shutil.which("godot"), shutil.which("godot4")):
        if _passt(kandidat):
            return kandidat
    if os.environ.get("GODOT"):
        print(f"Hinweis: $GODOT ist nicht Godot {VERSION}, nehme eine eigene Kopie.")
    return str(godot_laden())


def vorlage_holen(url: str = VORLAGEN_TPZ, vorlage: str = VORLAGE) -> Path:
    """Holt nur eine Exportvorlage (Standard: Linux) aus dem großen Vorlagen-Paket (falls sie fehlt)."""
    ziel = vorlagen_ordner() / vorlage
    if ziel.is_file():
        return ziel
    art = "Windows" if vorlage == VORLAGE_WINDOWS else "Linux"
    print(f"Lade die {art}-Exportvorlage für Godot {VERSION} (nur dieser Teil des Pakets) …")
    ziel.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(FernDatei(url)) as z:
        name = next(n for n in z.namelist() if n.endswith("/" + vorlage))
        teil = ziel.with_suffix(".teil")
        with z.open(name) as quelle, open(teil, "wb") as datei:
            shutil.copyfileobj(quelle, datei, 1024 * 1024)
        teil.chmod(0o755)
        teil.replace(ziel)
        version = next((n for n in z.namelist() if n.endswith("/version.txt")), None)
        if version and not (ziel.parent / "version.txt").exists():
            (ziel.parent / "version.txt").write_bytes(z.read(version))
    return ziel


def packen(ordner: Path, ziel: Path, wurzel: str) -> None:
    """Packt alle Dateien von ordner in die Zip ziel, im Archiv unter wurzel/."""
    with zipfile.ZipFile(ziel, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for datei in sorted(ordner.iterdir()):
            info = zipfile.ZipInfo.from_file(datei, f"{wurzel}/{datei.name}")
            info.compress_type = zipfile.ZIP_DEFLATED
            with open(datei, "rb") as f:
                z.writestr(info, f.read())


def exportieren(g: str, profil: str, ausgabe: Path, programm: str) -> Path:
    """Importiert die Assets und exportiert ein Profil aus export_presets.cfg in einen leeren Ordner."""
    if ausgabe.exists():
        shutil.rmtree(ausgabe)
    ausgabe.mkdir(parents=True)
    print("Importiere Modelle und Texturen …")
    subprocess.run([g, "--headless", "--path", str(SPIEL), "--import"], check=False,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print(f"Exportiere „{profil}“ …")
    subprocess.run([g, "--headless", "--path", str(SPIEL), "--export-release", profil], check=True,
                   stdout=subprocess.DEVNULL)
    datei = ausgabe / programm
    if not datei.is_file():
        raise SystemExit("Export fehlgeschlagen: keine Programmdatei erzeugt.")
    return datei


def windows(g: str) -> None:
    """Windows-Fassung zum Verschicken: Schacht9.exe + Schacht9.pck in einer Zip (läuft nicht auf Ubuntu)."""
    exportieren(g, PROFIL_WINDOWS, AUSGABE_WINDOWS, "Schacht9.exe")
    if not (AUSGABE_WINDOWS / "Schacht9.pck").is_file():
        raise SystemExit("Export fehlgeschlagen: Schacht9.pck fehlt.")
    shutil.copy2(SPIEL / "CREDITS.md", AUSGABE_WINDOWS / "CREDITS.md")
    (AUSGABE_WINDOWS / "LIESMICH.txt").write_text(LIESMICH_WINDOWS.replace("\n", "\r\n"), encoding="utf-8-sig")
    packen(AUSGABE_WINDOWS, ZIP_WINDOWS, "Schacht9-Windows")
    print(f"Fertig (WINDOWS, für Freunde – nicht für Ubuntu): {ZIP_WINDOWS} ({ZIP_WINDOWS.stat().st_size // 1_000_000} MB)")
    print("Diese Zip verschicken. Für dich selbst: python3 bauen.py (ohne --windows).")


def main(argv: list[str] | None = None) -> int:
    """argv None = Standard (Linux), so ruft installieren.py --bauen das ohne eigene Argumente auf."""
    teiler = argparse.ArgumentParser(description="Schacht 9 exportieren (Standard: Linux-App für dich).")
    teiler.add_argument("--windows", action="store_true",
                        help="Windows-Fassung zum Verschicken an Freunde bauen (läuft nicht auf Ubuntu)")
    wahl = teiler.parse_args(argv or [])
    try:
        g = godot()
        vorlage_holen(vorlage=VORLAGE_WINDOWS if wahl.windows else VORLAGE)
    except (OSError, urllib.error.URLError) as fehler:
        raise SystemExit(f"Godot konnte nicht geladen werden ({fehler}). Internet prüfen oder GODOT=/pfad/zu/godot setzen.")
    if wahl.windows:
        windows(g)
        return 0
    exportieren(g, PROFIL_LINUX, AUSGABE, "Schacht9.x86_64")
    shutil.copy2(SPIEL / "icon.svg", AUSGABE / "symbol.svg")
    shutil.copy2(HIER / "installieren.py", AUSGABE / "installieren.py")
    shutil.copy2(SPIEL / "CREDITS.md", AUSGABE / "CREDITS.md")
    (AUSGABE / "LIESMICH.txt").write_text(LIESMICH, encoding="utf-8")
    packen(AUSGABE, ZIP, "schacht-9")
    print(f"Fertig: {ZIP} ({ZIP.stat().st_size // 1_000_000} MB)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
