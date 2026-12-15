class_name Schussklang
extends RefCounted
## Schussklänge aus Schichten: scharfer Knack (Kugel), Knall der Mündung (gefiltertes, übersteuertes Rauschen),
## tiefer Druck (fallender Sinus – die Wucht), Mechanik (Verschluss, Schlitten, Trommel als klingendes Metall),
## dazu die ersten Rückwürfe der Betonwände und ein Grollen. Den eigentlichen Raumhall legt der Bus „Schuss“
## darüber (Klang.schuss_bus, die Klangregie führt ihn Raum für Raum nach). Jede Waffenart hat eigene Werte.
##
## Das Rechnen ist zu teuer für den Start einer Map, deshalb wird gebacken (wie die Stimmen):
##   godot --headless --path spiel --script res://klang/backen.gd
## Die WAV liegen in klang/gebacken/schuss_<art>_<variante>.wav; Klang.schuss mischt die Varianten zufällig.

const RATE := 44100
const ORDNER := "res://klang/gebacken/"
const VARIANTEN := 3

## Werte je Waffenart.
##   knack: Stärke des ersten Knacks, knack_hz: ab hier aufwärts (Hochpass), knack_ab: Abklingen (1/s)
##   knall: Stärke des Mündungsknalls, knall_hz: Mitte seines Bands, knall_ab: Abklingen, biss: Übersteuern
##   druck: Stärke des tiefen Schlags, druck_hz: [Anfang, Ende], druck_ab: Abklingen
##   mechanik: [[Zeit s, Hz, Stärke, Abklingen], …] klingendes Metall nach dem Schuss
##   wand: Stärke der ersten Rückwürfe, grollen: Stärke des tiefen Ausklangs, dauer: Länge (s)
##   laut: Spitze der fertigen Datei (0–1)
##   optional – zisch: Druckluft, surren: [Hz von, Hz bis, Stärke] Motor, singen: [Hz von, Hz bis, Stärke] Ton
const ARTEN := {
	"pistole": {"knack": 0.9, "knack_hz": 2600.0, "knack_ab": 520.0, "knall": 1.0, "knall_hz": 1150.0, "knall_ab": 46.0, "biss": 2.4,
		"druck": 1.2, "druck_hz": [150.0, 62.0], "druck_ab": 24.0, "mechanik": [[0.034, 2900.0, 0.2, 95.0], [0.071, 2150.0, 0.14, 80.0]],
		"wand": 0.42, "grollen": 0.32, "dauer": 0.95, "laut": 0.84},
	"wachpistole": {"knack": 0.95, "knack_hz": 2100.0, "knack_ab": 420.0, "knall": 1.05, "knall_hz": 880.0, "knall_ab": 36.0, "biss": 2.8,
		"druck": 1.2, "druck_hz": [128.0, 56.0], "druck_ab": 19.0, "mechanik": [[0.04, 2300.0, 0.2, 80.0], [0.085, 1700.0, 0.15, 70.0]],
		"wand": 0.48, "grollen": 0.42, "dauer": 1.1, "laut": 0.9},
	"schnellfeuerpistole": {"knack": 0.85, "knack_hz": 3100.0, "knack_ab": 700.0, "knall": 0.95, "knall_hz": 1500.0, "knall_ab": 70.0, "biss": 2.2,
		"druck": 0.85, "druck_hz": [175.0, 80.0], "druck_ab": 36.0, "mechanik": [[0.024, 3400.0, 0.24, 130.0]],
		"wand": 0.34, "grollen": 0.2, "dauer": 0.5, "laut": 0.74},
	"revolver": {"knack": 1.1, "knack_hz": 1900.0, "knack_ab": 330.0, "knall": 1.1, "knall_hz": 760.0, "knall_ab": 28.0, "biss": 3.2,
		"druck": 1.4, "druck_hz": [120.0, 52.0], "druck_ab": 15.0, "mechanik": [[0.006, 3300.0, 0.16, 26.0], [0.012, 5150.0, 0.08, 34.0]],
		"wand": 0.55, "grollen": 0.55, "dauer": 1.35, "laut": 0.95},
	"mp": {"knack": 0.8, "knack_hz": 2900.0, "knack_ab": 640.0, "knall": 0.95, "knall_hz": 1350.0, "knall_ab": 62.0, "biss": 2.3,
		"druck": 1.0, "druck_hz": [165.0, 74.0], "druck_ab": 32.0, "mechanik": [[0.027, 1900.0, 0.3, 120.0], [0.052, 2600.0, 0.16, 140.0]],
		"wand": 0.36, "grollen": 0.22, "dauer": 0.55, "laut": 0.76},
	"gewehr": {"knack": 1.15, "knack_hz": 2300.0, "knack_ab": 460.0, "knall": 1.05, "knall_hz": 980.0, "knall_ab": 44.0, "biss": 3.0,
		"druck": 1.1, "druck_hz": [140.0, 56.0], "druck_ab": 24.0, "mechanik": [[0.03, 1500.0, 0.26, 100.0], [0.058, 2050.0, 0.15, 60.0]],
		"wand": 0.46, "grollen": 0.36, "dauer": 0.8, "laut": 0.86},
	"schrot": {"knack": 0.7, "knack_hz": 1500.0, "knack_ab": 260.0, "knall": 1.25, "knall_hz": 520.0, "knall_ab": 21.0, "biss": 3.8,
		"druck": 1.7, "druck_hz": [112.0, 48.0], "druck_ab": 12.0, "mechanik": [],
		"wand": 0.62, "grollen": 0.7, "dauer": 1.5, "laut": 0.98},
	"doppelflinte": {"knack": 0.75, "knack_hz": 1300.0, "knack_ab": 230.0, "knall": 1.3, "knall_hz": 430.0, "knall_ab": 18.0, "biss": 4.2,
		"druck": 1.9, "druck_hz": [102.0, 44.0], "druck_ab": 10.5, "mechanik": [[0.008, 610.0, 0.14, 16.0]],
		"wand": 0.66, "grollen": 0.8, "dauer": 1.65, "laut": 0.98},
	# Schalldämpfer: kaum Knall, dafür hört man das Zischen der Gase und den Verschluss arbeiten
	"gedaempft": {"knack": 0.16, "knack_hz": 3800.0, "knack_ab": 900.0, "knall": 0.75, "knall_hz": 620.0, "knall_ab": 95.0, "biss": 1.2,
		"druck": 0.4, "druck_hz": [150.0, 85.0], "druck_ab": 48.0, "mechanik": [[0.02, 2100.0, 0.5, 130.0], [0.047, 2900.0, 0.3, 150.0]],
		"wand": 0.14, "grollen": 0.05, "dauer": 0.32, "laut": 0.44, "zisch": 0.4},
	# Stufe III der Resonanzkammer: schwerer Schlag mit singendem Nachhall
	"resonanz": {"knack": 1.0, "knack_hz": 2000.0, "knack_ab": 380.0, "knall": 1.1, "knall_hz": 820.0, "knall_ab": 30.0, "biss": 3.0,
		"druck": 1.5, "druck_hz": [125.0, 48.0], "druck_ab": 13.0, "mechanik": [[0.03, 1700.0, 0.16, 60.0]],
		"wand": 0.5, "grollen": 0.5, "dauer": 1.5, "laut": 0.94, "singen": [1400.0, 300.0, 0.3]},
	# Zerleger: trockener, harter Schlag, danach sirrt die Ladung davon
	"zerleger": {"knack": 1.3, "knack_hz": 2800.0, "knack_ab": 360.0, "knall": 1.0, "knall_hz": 1250.0, "knall_ab": 34.0, "biss": 3.6,
		"druck": 1.5, "druck_hz": [135.0, 50.0], "druck_ab": 14.0, "mechanik": [[0.004, 4100.0, 0.2, 38.0], [0.05, 1250.0, 0.2, 55.0]],
		"wand": 0.5, "grollen": 0.45, "dauer": 1.1, "laut": 0.93, "singen": [2600.0, 950.0, 0.2]},
	# Nietkanone: Druckluft und ein schwerer Bolzen auf Stahl
	"nietkanone": {"knack": 0.5, "knack_hz": 3300.0, "knack_ab": 500.0, "knall": 0.7, "knall_hz": 1700.0, "knall_ab": 52.0, "biss": 1.8,
		"druck": 1.25, "druck_hz": [190.0, 70.0], "druck_ab": 26.0, "mechanik": [[0.003, 470.0, 0.55, 17.0], [0.003, 1190.0, 0.3, 24.0], [0.09, 2400.0, 0.18, 90.0]],
		"wand": 0.38, "grollen": 0.2, "dauer": 0.7, "laut": 0.88, "zisch": 0.75},
	# Bohrkopf: dumpfer Abschuss aus dem Rohr, der Bohrer dreht hoch
	"bohrkopf": {"knack": 0.4, "knack_hz": 1200.0, "knack_ab": 200.0, "knall": 1.0, "knall_hz": 360.0, "knall_ab": 20.0, "biss": 3.0,
		"druck": 1.8, "druck_hz": [94.0, 44.0], "druck_ab": 11.0, "mechanik": [[0.012, 840.0, 0.22, 22.0]],
		"wand": 0.5, "grollen": 0.6, "dauer": 1.3, "laut": 0.94, "surren": [130.0, 520.0, 0.3]},
	# Endbilder der Waffen (waffen/endbilder.gd): ab Stufe V schießt jede Waffe mit ihrem eigenen Klang.
	# Schrotorgel: der schwere Schrotschlag, dazu steht ein tiefer Pfeifenton im Raum
	"schrotorgel": {"knack": 0.7, "knack_hz": 1400.0, "knack_ab": 240.0, "knall": 1.3, "knall_hz": 480.0, "knall_ab": 19.0, "biss": 4.0,
		"druck": 1.9, "druck_hz": [104.0, 44.0], "druck_ab": 10.5, "mechanik": [[0.01, 392.0, 0.2, 9.0], [0.01, 587.0, 0.12, 12.0]],
		"wand": 0.66, "grollen": 0.8, "dauer": 1.7, "laut": 0.98, "singen": [262.0, 247.0, 0.34]},
	# Hornisse: kurz, hart und hell, darunter sirrt das Laufbündel
	"hornisse": {"knack": 0.95, "knack_hz": 3300.0, "knack_ab": 760.0, "knall": 0.95, "knall_hz": 1550.0, "knall_ab": 74.0, "biss": 2.6,
		"druck": 1.0, "druck_hz": [185.0, 82.0], "druck_ab": 36.0, "mechanik": [[0.02, 2400.0, 0.26, 130.0], [0.041, 3300.0, 0.16, 150.0]],
		"wand": 0.34, "grollen": 0.2, "dauer": 0.5, "laut": 0.78, "surren": [210.0, 330.0, 0.3]},
	# Schichtende: schwerer Gewehrschlag, danach stempelt die Uhr (zwei harte Schläge auf Blech)
	"schichtende": {"knack": 1.2, "knack_hz": 2100.0, "knack_ab": 420.0, "knall": 1.15, "knall_hz": 860.0, "knall_ab": 36.0, "biss": 3.3,
		"druck": 1.4, "druck_hz": [128.0, 50.0], "druck_ab": 18.0, "mechanik": [[0.045, 760.0, 0.42, 48.0], [0.085, 1140.0, 0.26, 70.0]],
		"wand": 0.5, "grollen": 0.45, "dauer": 0.95, "laut": 0.9},
	# Die Letzte Instanz: trockener Dienstknall, der Kompensator zischt kurz nach oben, hart ausklingendes Metall
	"instanz": {"knack": 1.0, "knack_hz": 2800.0, "knack_ab": 560.0, "knall": 1.05, "knall_hz": 1200.0, "knall_ab": 50.0, "biss": 2.7,
		"druck": 1.25, "druck_hz": [150.0, 60.0], "druck_ab": 22.0, "mechanik": [[0.03, 3100.0, 0.22, 100.0], [0.062, 2350.0, 0.16, 85.0]],
		"wand": 0.44, "grollen": 0.34, "dauer": 0.95, "laut": 0.86, "zisch": 0.35},
	# Der Nachtwächter: dumpfer, warmer Schlag, danach klirrt das Laternenglas leise nach
	"nachtwaechter": {"knack": 0.9, "knack_hz": 1900.0, "knack_ab": 380.0, "knall": 1.1, "knall_hz": 820.0, "knall_ab": 32.0, "biss": 3.0,
		"druck": 1.3, "druck_hz": [124.0, 52.0], "druck_ab": 17.0, "mechanik": [[0.05, 4200.0, 0.14, 24.0], [0.09, 5300.0, 0.08, 30.0]],
		"wand": 0.5, "grollen": 0.46, "dauer": 1.2, "laut": 0.9},
	# Die Näherin: kurz und spitz wie ein Nadelstich, darunter rattert die Spule
	"naeherin": {"knack": 0.9, "knack_hz": 3400.0, "knack_ab": 780.0, "knall": 0.9, "knall_hz": 1650.0, "knall_ab": 80.0, "biss": 2.3,
		"druck": 0.85, "druck_hz": [180.0, 84.0], "druck_ab": 38.0, "mechanik": [[0.018, 3600.0, 0.24, 140.0], [0.036, 2700.0, 0.14, 150.0]],
		"wand": 0.32, "grollen": 0.18, "dauer": 0.48, "laut": 0.75, "surren": [160.0, 190.0, 0.26]},
	# Der Richter: schwerer, tiefer Schlag wie ein Hammer aufs Pult, die Kristalltrommel singt tief nach
	"richter": {"knack": 1.15, "knack_hz": 1700.0, "knack_ab": 300.0, "knall": 1.2, "knall_hz": 640.0, "knall_ab": 24.0, "biss": 3.6,
		"druck": 1.6, "druck_hz": [110.0, 46.0], "druck_ab": 13.0, "mechanik": [[0.008, 3100.0, 0.16, 24.0], [0.11, 620.0, 0.3, 14.0]],
		"wand": 0.6, "grollen": 0.65, "dauer": 1.5, "laut": 0.97, "singen": [196.0, 185.0, 0.28]},
	# Der Zwillingsschlund: zwei Kehlen, ein Brüllen: breiter, tiefer Schrotschlag mit langem Grollen
	"zwillingsschlund": {"knack": 0.75, "knack_hz": 1300.0, "knack_ab": 220.0, "knall": 1.35, "knall_hz": 430.0, "knall_ab": 17.0, "biss": 4.2,
		"druck": 2.0, "druck_hz": [98.0, 40.0], "druck_ab": 9.5, "mechanik": [[0.06, 1800.0, 0.12, 40.0]],
		"wand": 0.7, "grollen": 0.9, "dauer": 1.8, "laut": 0.99},
	# Der Markscheider: sauberer, harter Schlag, danach klingt das Messgerät hell wie eine Stimmgabel
	"markscheider": {"knack": 1.1, "knack_hz": 2600.0, "knack_ab": 480.0, "knall": 1.1, "knall_hz": 900.0, "knall_ab": 34.0, "biss": 3.2,
		"druck": 1.5, "druck_hz": [118.0, 48.0], "druck_ab": 15.0, "mechanik": [[0.02, 3500.0, 0.12, 60.0]],
		"wand": 0.55, "grollen": 0.5, "dauer": 1.3, "laut": 0.94, "singen": [1760.0, 1740.0, 0.16]},
	# Der Vernieter: Pressluftstoß und Hammerschlag auf Blech
	"vernieter": {"knack": 0.7, "knack_hz": 1700.0, "knack_ab": 300.0, "knall": 1.0, "knall_hz": 620.0, "knall_ab": 30.0, "biss": 3.0,
		"druck": 1.4, "druck_hz": [110.0, 50.0], "druck_ab": 16.0, "mechanik": [[0.03, 980.0, 0.4, 36.0], [0.07, 1470.0, 0.22, 50.0]],
		"wand": 0.5, "grollen": 0.45, "dauer": 1.1, "laut": 0.92, "zisch": 0.5},
	# Der Schwarm: kurzes, hartes Knacken, darunter surrt ein Nest
	"schwarm": {"knack": 0.9, "knack_hz": 3500.0, "knack_ab": 800.0, "knall": 0.9, "knall_hz": 1700.0, "knall_ab": 82.0, "biss": 2.4,
		"druck": 0.9, "druck_hz": [190.0, 86.0], "druck_ab": 38.0, "mechanik": [[0.016, 2600.0, 0.2, 150.0]],
		"wand": 0.32, "grollen": 0.18, "dauer": 0.45, "laut": 0.74, "surren": [240.0, 260.0, 0.34]},
	# Grubenbrand: Fauchen und dumpfes Wummern wie eine Gasflamme, die zündet
	"grubenbrand": {"knack": 0.5, "knack_hz": 1100.0, "knack_ab": 180.0, "knall": 1.1, "knall_hz": 380.0, "knall_ab": 14.0, "biss": 3.4,
		"druck": 1.7, "druck_hz": [90.0, 40.0], "druck_ab": 10.0, "mechanik": [[0.04, 700.0, 0.16, 20.0]],
		"wand": 0.58, "grollen": 0.8, "dauer": 1.6, "laut": 0.95, "zisch": 0.9},
	# Die Teufe: Schlag, dann kreischt die Krone hoch und läuft aus
	"teufe": {"knack": 0.5, "knack_hz": 1300.0, "knack_ab": 220.0, "knall": 1.05, "knall_hz": 400.0, "knall_ab": 18.0, "biss": 3.2,
		"druck": 1.8, "druck_hz": [96.0, 42.0], "druck_ab": 10.0, "mechanik": [[0.014, 900.0, 0.24, 20.0]],
		"wand": 0.52, "grollen": 0.65, "dauer": 1.4, "laut": 0.95, "surren": [180.0, 760.0, 0.34]},
	# Handgranate (waffen/granate.gd): tiefer, breiter Schlag, Splitter klirren, langes Grollen im Beton
	"explosion": {"knack": 0.6, "knack_hz": 900.0, "knack_ab": 150.0, "knall": 1.4, "knall_hz": 240.0, "knall_ab": 8.0, "biss": 4.8,
		"druck": 2.4, "druck_hz": [72.0, 30.0], "druck_ab": 5.0, "mechanik": [[0.05, 3100.0, 0.08, 30.0], [0.09, 2300.0, 0.06, 26.0]],
		"wand": 0.72, "grollen": 1.1, "dauer": 2.6, "laut": 0.99},
}

const BAUCH := 0.8    ## Anteil des Bauchs am Knall
const DRUCK := 0.6    ## Gewicht des tiefen Schlags gegen den Rest
## Rückwürfe der Betonwände: [Verzögerung s, Stärke, Tiefpass Hz]
const WAENDE := [[0.011, 0.5, 5200.0], [0.019, -0.38, 4200.0], [0.031, 0.33, 3200.0], [0.047, -0.26, 2400.0],
	[0.068, 0.2, 1800.0], [0.097, -0.15, 1300.0], [0.139, 0.11, 950.0]]
## Obertöne von angeschlagenem Stahl (Vielfache des Grundtons) und ihre Stärken.
const METALL := [[1.0, 1.0], [2.32, 0.55], [4.25, 0.32], [6.63, 0.18]]


## Zweipoliges Filter (Tiefpass, Hochpass, Bandpass).
class Filter:
	var b0 := 1.0
	var b1 := 0.0
	var b2 := 0.0
	var a1 := 0.0
	var a2 := 0.0
	var z1 := 0.0
	var z2 := 0.0

	func _init(art: String, hz: float, guete := 0.707) -> void:
		var w := TAU * clampf(hz, 10.0, RATE * 0.45) / RATE
		var alpha := sin(w) / (2.0 * guete)
		var c := cos(w)
		var a0 := 1.0 + alpha
		match art:
			"tief":
				b0 = (1.0 - c) / 2.0
				b1 = 1.0 - c
				b2 = b0
			"hoch":
				b0 = (1.0 + c) / 2.0
				b1 = -(1.0 + c)
				b2 = b0
			"band":
				b0 = alpha
				b1 = 0.0
				b2 = -alpha
		b0 /= a0
		b1 /= a0
		b2 /= a0
		a1 = -2.0 * c / a0
		a2 = (1.0 - alpha) / a0

	func lauf(x: float) -> float:
		var y := b0 * x + z1
		z1 = b1 * x - a1 * y + z2
		z2 = b2 * x - a2 * y
		return y


## Pfad der gebackenen Datei.
static func pfad(art: String, variante: int) -> String:
	return ORDNER + "schuss_%s_%d.wav" % [art, variante]


## Rechnet einen Schuss. variante verschiebt Zufall, Tonhöhe und Mechanik ein wenig, damit Dauerfeuer nicht
## wie ein Stempel klingt.
static func rechnen(art: String, variante := 0) -> AudioStreamWAV:
	var w: Dictionary = ARTEN.get(art, ARTEN["pistole"])
	var z := RandomNumberGenerator.new()
	z.seed = hash(art) + variante * 7919
	var p := _trocken(w, z)
	p = _waende(p, float(w.wand))
	_grollen(p, w, z)
	return _zu_wav(_fertig(p, float(w.laut)))


## Die Schichten ohne Raum: Knack, Knall, Druck, Mechanik und die Besonderheiten.
static func _trocken(w: Dictionary, z: RandomNumberGenerator) -> PackedFloat32Array:
	var dauer: float = w.dauer
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	var hoehe := z.randf_range(0.96, 1.04)
	# Knack: sehr kurzes, helles Rauschen
	var knack: float = w.knack
	var knack_ab: float = w.knack_ab
	var knack_filter := Filter.new("hoch", float(w.knack_hz) * hoehe)
	# Knall: Rauschen im Band der Waffe, hart übersteuert
	var knall: float = w.knall * z.randf_range(0.92, 1.08)
	var knall_ab: float = w.knall_ab
	var biss: float = w.biss
	var knall_band := Filter.new("band", float(w.knall_hz) * hoehe, 0.55)
	var knall_tief := Filter.new("tief", float(w.knall_hz) * 5.0)
	# Bauch: dasselbe Rauschen eine gute Oktave tiefer, klingt etwas länger – der Schlag in der Brust
	var bauch_band := Filter.new("band", float(w.knall_hz) * 0.3 * hoehe, 0.7)
	# Druck: Sinus, der schnell in die Tiefe fällt
	var druck: float = w.druck
	var druck_ab: float = w.druck_ab
	var hz: Array = w.druck_hz
	var f_anfang: float = float(hz[0]) * hoehe
	var f_ende: float = float(hz[1]) * hoehe
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		var s := knack_filter.lauf(r) * exp(-t * knack_ab) * knack
		var k := knall_tief.lauf(knall_band.lauf(r)) * 3.2
		# Hülle: schlägt in einer halben Millisekunde an, fällt erst schnell, dann als Fahne langsamer
		var huelle := (0.75 * exp(-t * knall_ab) + 0.25 * exp(-t * knall_ab * 0.3)) * smoothstep(0.0, 0.0005, t)
		s += tanh(k * biss) / tanh(biss) * huelle * knall
		s += tanh(bauch_band.lauf(r) * 4.0 * biss) / tanh(biss) * exp(-t * knall_ab * 0.55) * smoothstep(0.0, 0.001, t) * knall * BAUCH
		phase += TAU * (f_ende + (f_anfang - f_ende) * exp(-t * 34.0)) / RATE
		var schlag := sin(phase)
		s += (schlag * 0.6 + 0.4 * tanh(schlag * 3.0)) * exp(-t * druck_ab) * druck * DRUCK * smoothstep(0.0, 0.0012, t)
		p[i] = s
	for m in w.mechanik:
		_metall(p, float(m[0]) * z.randf_range(0.9, 1.1), float(m[1]) * z.randf_range(0.97, 1.03), float(m[2]), float(m[3]), z)
	if w.has("zisch"):
		_zisch(p, float(w.zisch), z)
	if w.has("surren"):
		_surren(p, w.surren, z)
	if w.has("singen"):
		_singen(p, w.singen)
	return p


## Angeschlagenes Metall: kurzer Anschlag aus Rauschen, darunter klingen unharmonische Obertöne aus.
static func _metall(p: PackedFloat32Array, start: float, hz: float, staerke: float, abklingen: float, z: RandomNumberGenerator) -> void:
	var i0 := int(start * RATE)
	var n := mini(p.size() - i0, int(RATE * 7.0 / abklingen))
	var anschlag := Filter.new("band", hz * 1.6, 1.2)
	for i in n:
		var t := float(i) / RATE
		var s := anschlag.lauf(z.randf_range(-1.0, 1.0)) * exp(-t * abklingen * 5.0) * 1.6
		for o in METALL:
			var f: float = hz * float(o[0])
			if f < RATE * 0.45:
				s += sin(TAU * f * t) * float(o[1]) * exp(-t * abklingen * (0.7 + 0.3 * float(o[0])))
		p[i0 + i] += s * staerke * smoothstep(0.0, 0.0004, t)


## Druckluft bzw. Gase aus dem Dämpfer: helles Rauschen, das rasch verpufft.
static func _zisch(p: PackedFloat32Array, staerke: float, z: RandomNumberGenerator) -> void:
	var hoch := Filter.new("hoch", 2400.0)
	var band := Filter.new("band", 5200.0, 0.6)
	var n := mini(p.size(), int(RATE * 0.3))
	for i in n:
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		p[i] += (hoch.lauf(r) * 0.5 + band.lauf(r)) * smoothstep(0.0, 0.003, t) * (0.7 * exp(-t * 30.0) + 0.3 * exp(-t * 11.0)) * staerke


## Motor, der hochdreht (Bohrkopf): rauer Ton mit Zittern.
static func _surren(p: PackedFloat32Array, werte: Array, z: RandomNumberGenerator) -> void:
	var von: float = werte[0]
	var bis: float = werte[1]
	var staerke: float = werte[2]
	var tief := Filter.new("tief", 2600.0)
	var n := mini(p.size(), int(RATE * 0.75))
	var phase := 0.0
	var versatz := z.randf() * TAU
	for i in n:
		var t := float(i) / RATE
		var lauf := t / 0.75
		phase += TAU * lerpf(von, bis, 1.0 - (1.0 - lauf) * (1.0 - lauf)) / RATE
		var saege := fposmod(phase / TAU, 1.0) * 2.0 - 1.0
		var zittern := 0.75 + 0.25 * sin(TAU * 37.0 * t + versatz)
		var huelle := smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.35, 0.75, t))
		p[i] += tief.lauf(saege + 0.4 * sin(phase * 0.5)) * zittern * huelle * staerke


## Singender, gleitender Ton über dem Ausklang (Resonanz, Zerleger).
static func _singen(p: PackedFloat32Array, werte: Array) -> void:
	var von: float = werte[0]
	var bis: float = werte[1]
	var staerke: float = werte[2]
	var dauer := float(p.size()) / RATE
	var phase := 0.0
	for i in p.size():
		var t := float(i) / RATE
		phase += TAU * lerpf(von, bis, sqrt(t / dauer)) / RATE
		var huelle := smoothstep(0.0, 0.015, t) * exp(-t * 3.2 / dauer) * (1.0 - smoothstep(dauer * 0.6, dauer, t))
		p[i] += (sin(phase) * 0.7 + sin(phase * 2.01) * 0.2 + sin(phase * 0.5) * 0.25) * huelle * staerke


## Erste Rückwürfe: der trockene Schuss kommt ein paarmal leiser und dumpfer von den Wänden zurück.
static func _waende(p: PackedFloat32Array, staerke: float) -> PackedFloat32Array:
	var aus := p.duplicate()
	for wand in WAENDE:
		var versatz := int(float(wand[0]) * RATE)
		var tief := Filter.new("tief", float(wand[2]))
		var g: float = float(wand[1]) * staerke
		for i in p.size() - versatz:
			aus[i + versatz] += tief.lauf(p[i]) * g
	return aus


## Grollen: tiefes Rauschen, das über die ganze Länge ausrollt – der Druck, der durch den Bunker läuft.
static func _grollen(p: PackedFloat32Array, w: Dictionary, z: RandomNumberGenerator) -> void:
	var staerke: float = w.grollen
	var dauer: float = w.dauer
	var hz: Array = w.druck_hz
	var tief := Filter.new("tief", float(hz[0]) * 2.6)
	var tief2 := Filter.new("tief", float(hz[0]) * 4.0)
	var mitte := Filter.new("band", float(w.knall_hz) * 0.7, 0.5)
	var ab := 4.6 / dauer
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		var huelle := smoothstep(0.0, 0.025, t) * exp(-t * ab)
		p[i] += (tief2.lauf(tief.lauf(r)) * 5.5 + mitte.lauf(r) * 0.35 * exp(-t * ab * 2.0)) * huelle * staerke


## Fertigmachen: Tiefstes abschneiden (kein Gleichanteil), sanft begrenzen, auf die Spitze bringen, Ränder weich.
static func _fertig(p: PackedFloat32Array, laut: float) -> PackedFloat32Array:
	var hoch := Filter.new("hoch", 30.0)
	var spitze := 0.0001
	for i in p.size():
		p[i] = hoch.lauf(p[i])
		spitze = maxf(spitze, absf(p[i]))
	# Begrenzer: Spitzen werden zusammengedrückt, der Körper rückt nach vorn – das macht den Schuss dicht
	var schub := 2.2 / spitze
	spitze = 0.0001
	for i in p.size():
		p[i] = tanh(p[i] * schub)
		spitze = maxf(spitze, absf(p[i]))
	var rand := mini(int(RATE * 0.03), p.size() / 4)
	for i in p.size():
		p[i] *= laut / spitze
	for i in rand:
		p[p.size() - 1 - i] *= float(i) / rand
	return p


## Anteil der Energie unter grenze Hz (0–1) – misst, wie viel Wucht im Schuss steckt.
static func anteil_tief(wav: AudioStreamWAV, grenze := 160.0) -> float:
	var tief := Filter.new("tief", grenze)
	var tief2 := Filter.new("tief", grenze)
	var gesamt := 0.0
	var unten := 0.0
	for i in wav.data.size() / 2:
		var x := wav.data.decode_s16(i * 2) / 32767.0
		var y := tief2.lauf(tief.lauf(x))
		gesamt += x * x
		unten += y * y
	return unten / maxf(gesamt, 0.000001)


## Mittlere Lautstärke (Effektivwert, 0–1) der ersten sekunden s.
static func dichte(wav: AudioStreamWAV, sekunden := 0.12) -> float:
	var n := mini(wav.data.size() / 2, int(sekunden * wav.mix_rate))
	var summe := 0.0
	for i in n:
		var x := wav.data.decode_s16(i * 2) / 32767.0
		summe += x * x
	return sqrt(summe / maxi(n, 1))


static func _zu_wav(proben: PackedFloat32Array) -> AudioStreamWAV:
	var daten := PackedByteArray()
	daten.resize(proben.size() * 2)
	for i in proben.size():
		daten.encode_s16(i * 2, int(clampf(proben[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = daten
	return wav
