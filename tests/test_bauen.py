"""Tests für bauen.py ohne Netz: Teil-Download per Bereichsanfragen und Versionsprüfung.

    python3 tests/test_bauen.py
"""

import io
import os
import sys
import tempfile
import threading
import unittest
import zipfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import bauen  # noqa: E402


class _Bereiche(BaseHTTPRequestHandler):
    """Kleiner Server, der wie GitHub Teilstücke (HTTP 206) liefert."""

    daten = b""
    anfragen = 0

    def do_GET(self):  # noqa: N802
        type(self).anfragen += 1
        von, bis = self.headers["Range"].split("=")[1].split("-")
        von, bis = int(von), min(int(bis), len(self.daten) - 1)
        stueck = self.daten[von:bis + 1]
        self.send_response(206)
        self.send_header("Content-Range", f"bytes {von}-{bis}/{len(self.daten)}")
        self.send_header("Content-Length", str(len(stueck)))
        self.end_headers()
        self.wfile.write(stueck)

    def log_message(self, *args):
        pass


class BauenTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        puffer = io.BytesIO()
        cls.vorlage = os.urandom(3 * 1024 * 1024) + b"ende"
        cls.windows = os.urandom(9 * 1024 * 1024)
        with zipfile.ZipFile(puffer, "w", zipfile.ZIP_DEFLATED) as z:
            z.writestr("templates/" + bauen.VORLAGE_WINDOWS, cls.windows)
            z.writestr("templates/" + bauen.VORLAGE, cls.vorlage)
            z.writestr("templates/version.txt", "4.7.2.stable")
        _Bereiche.daten = puffer.getvalue()
        cls.server = ThreadingHTTPServer(("127.0.0.1", 0), _Bereiche)
        threading.Thread(target=cls.server.serve_forever, daemon=True).start()
        cls.url = f"http://127.0.0.1:{cls.server.server_address[1]}/vorlagen.tpz"

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.alt = os.environ.get("XDG_DATA_HOME")
        os.environ["XDG_DATA_HOME"] = self.tmp.name

    def tearDown(self):
        if self.alt is None:
            os.environ.pop("XDG_DATA_HOME", None)
        else:
            os.environ["XDG_DATA_HOME"] = self.alt
        self.tmp.cleanup()

    def test_ferndatei_liest_wie_eine_datei(self):
        f = bauen.FernDatei(self.url)
        self.assertEqual(f.groesse, len(_Bereiche.daten))
        f.seek(-4, io.SEEK_END)
        self.assertEqual(f.read(4), _Bereiche.daten[-4:])
        f.seek(10)
        self.assertEqual(f.read(5), _Bereiche.daten[10:15])

    def test_vorlage_holt_nur_den_linux_teil(self):
        _Bereiche.anfragen = 0
        ziel = bauen.vorlage_holen(self.url)
        self.assertEqual(ziel.read_bytes(), self.vorlage)
        self.assertTrue(os.access(ziel, os.X_OK))
        self.assertEqual((ziel.parent / "version.txt").read_text(), "4.7.2.stable")
        # Das Archiv ist ~12 MB groß, geladen werden nur Verzeichnis und Linux-Vorlage in wenigen Blöcken.
        self.assertLess(_Bereiche.anfragen, 8)

    def test_windows_vorlage_nur_auf_wunsch(self):
        ziel = bauen.vorlage_holen(self.url, bauen.VORLAGE_WINDOWS)
        self.assertEqual(ziel.read_bytes(), self.windows)
        self.assertFalse((ziel.parent / bauen.VORLAGE).exists(), "Windows-Bau lädt die Linux-Vorlage nicht mit")

    def test_vorhandene_vorlage_wird_nicht_neu_geladen(self):
        ziel = bauen.vorlagen_ordner() / bauen.VORLAGE
        ziel.parent.mkdir(parents=True)
        ziel.write_bytes(b"schon da")
        _Bereiche.anfragen = 0
        bauen.vorlage_holen(self.url)
        self.assertEqual(_Bereiche.anfragen, 0)
        self.assertEqual(ziel.read_bytes(), b"schon da")

    def test_falsche_godot_version_zaehlt_nicht(self):
        skript = Path(self.tmp.name) / "godot"
        skript.write_text("#!/bin/sh\necho 4.3.stable.official.77dcf97d8\n")
        skript.chmod(0o755)
        self.assertFalse(bauen._passt(str(skript)))
        skript.write_text("#!/bin/sh\necho 4.7.2.stable.official.abc\n")
        self.assertTrue(bauen._passt(str(skript)))
        self.assertFalse(bauen._passt(None))
        self.assertFalse(bauen._passt(str(Path(self.tmp.name) / "gibts-nicht")))


class Exportprofile(unittest.TestCase):
    """Linux bleibt das eigene Standardprofil, Windows ist klar markiert und kommt dem Installer nie in die Quere."""

    @staticmethod
    def profile() -> list[dict[str, str]]:
        text = (Path(__file__).resolve().parent.parent / "spiel" / "export_presets.cfg").read_text(encoding="utf-8")
        liste: list[dict[str, str]] = []
        for zeile in text.splitlines():
            if zeile.startswith("[preset.") and not zeile.endswith(".options]"):
                liste.append({})
            elif "=" in zeile and liste:
                schluessel, wert = zeile.split("=", 1)
                liste[-1].setdefault(schluessel, wert.strip('"'))
        return liste

    def test_linux_zuerst_windows_markiert(self):
        linux, windows = self.profile()
        self.assertEqual((linux["name"], linux["platform"]), (bauen.PROFIL_LINUX, "Linux"))
        self.assertEqual((windows["name"], windows["platform"]), (bauen.PROFIL_WINDOWS, "Windows Desktop"))
        self.assertIn("WINDOWS", windows["name"])
        self.assertIn("nicht für Ubuntu", windows["name"])
        self.assertEqual(windows["runnable"], "false", "Ein-Klick-Start im Editor bleibt bei Linux")
        self.assertEqual(linux["exclude_filter"], windows["exclude_filter"], "beide lassen dasselbe weg")

    def test_ausgaben_getrennt(self):
        linux, windows = self.profile()
        hier = Path(bauen.__file__).resolve().parent
        self.assertEqual((bauen.SPIEL / linux["export_path"]).resolve(), (bauen.AUSGABE / "Schacht9.x86_64").resolve())
        self.assertEqual((bauen.SPIEL / windows["export_path"]).resolve(), (bauen.AUSGABE_WINDOWS / "Schacht9.exe").resolve())
        self.assertEqual(bauen.AUSGABE_WINDOWS.parent, hier / "build", "build/ steht in .gitignore")
        # installieren.py sucht schacht-9*.zip und Schacht9.x86_64: beides darf die Windows-Fassung nie treffen.
        self.assertFalse(bauen.ZIP_WINDOWS.match("schacht-9*.zip"))
        self.assertFalse(bauen.AUSGABE_WINDOWS.match("schacht-9*"))


class ExportFilter(unittest.TestCase):
    """Was der Export weglässt, darf kein Modell oder keine Szene brauchen (sonst fehlen Waffen in der App)."""

    def test_ausgelassenes_braucht_niemand(self):
        spiel = Path(__file__).resolve().parent.parent / "spiel"
        zeile = next(z for z in (spiel / "export_presets.cfg").read_text().splitlines() if z.startswith("exclude_filter="))
        muster = [m.strip() for m in zeile.split("=", 1)[1].strip('"').split(",") if m.strip()]
        dateien = [p for m in muster if m != "tests/*" for p in spiel.glob(m)]
        quellen = [p for p in spiel.rglob("*") if p.suffix in (".glb", ".gltf", ".tscn", ".tres") and ".godot" not in p.parts]
        for datei in dateien:
            for quelle in quellen:
                self.assertNotIn(datei.name.encode(), quelle.read_bytes(), f"{quelle.name} braucht {datei.name}, der Export lässt es aber weg")


if __name__ == "__main__":
    unittest.main()
