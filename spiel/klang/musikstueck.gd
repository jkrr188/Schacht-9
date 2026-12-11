class_name Musikstueck
extends RefCounted
## Der Soundtrack von Schacht 9, selbst komponiert und gerechnet (Instrumente), gebacken wie Stimmen und Schüsse
## (klang/backen.gd → klang/gebacken/musik_*.wav). Tonart d-Moll, düster, mit einem Leitmotiv.
##   menue:   Thema des Hauptmenüs, 64 Schläge je Minute, 16 Takte: Fläche, Grundton, E-Piano mit dem Leitmotiv, Glocke.
##   Spiel:   sechs Schichten mit 96 Schlägen je Minute, die gemeinsam als Schleifen laufen (Musik, AudioStreamSynchronized).
##            Ihre Längen sind ganze Takte, so bleiben sie im Takt. Spannung blendet zwischen ihnen über – die ruhigen
##            gehen, wenn es laut wird:
##              ruhe      ohne Takt: Dröhnen, Glas, gestrichenes Blech, ferne Glocke, einzelne tiefe Töne (16 Takte)
##              lauern    Herzschlag, Ticken, dumpfer Puls, glasige Streicher am Steg, Zupfer (8 Takte)
##              kampf     Action: galoppierender Bass, Trommeln mit Kick auf jedem Schlag, Staccato-Streicher (8 Takte)
##              hetze     obendrauf: Leitmotiv im Blech, schnelles Ostinato, Becken, Toms, Anlauf (8 Takte)
##              boss      Blech, Taiko und Chor (8 Takte) – Reaktorwesen, Bosswelle
##              herz      rasender Herzschlag und Pfeifen im Ohr (2 Takte) – wenig Leben
##   Einwürfe: welle (eine Welle beginnt, der Boss erwacht), ende (tot), sieg (Run geschafft) und vier Gruselmomente
##            (grusel_0 … 3: Glocken, Kreischen, Flüstern, Dröhnen), die Musik in der Ruhe ab und zu einstreut.
## Neu backen: godot --headless --path spiel --script res://klang/backen.gd -- musik

const RATE := Instrumente.RATE
const SPIEL_TEMPO := 96.0
const MENUE_TEMPO := 64.0
const SCHICHTEN := ["ruhe", "lauern", "kampf", "hetze", "boss", "herz"]
## Schleifen: Länge in Takten (4/4).
const TAKTE := {"menue": 16, "ruhe": 16, "lauern": 8, "kampf": 8, "hetze": 8, "boss": 8, "herz": 2}
## Einwürfe: Länge in Sekunden.
const EINWUERFE := {"welle": 5.0, "ende": 8.0, "sieg": 8.0, "grusel_0": 7.0, "grusel_1": 5.0, "grusel_2": 6.0, "grusel_3": 5.0}
const GRUSEL := ["grusel_0", "grusel_1", "grusel_2", "grusel_3"]
## Lautheit nach dem Backen: Effektivwert, gemessen wie ein Ohr ohne die tiefsten Bässe (Hochpass HOERGRENZE), damit
## Stücke mit viel Bass nicht leiser klingen. Spitzen über GRENZE werden weich abgerundet.
const ZIEL_RMS := {"menue": 0.085, "ruhe": 0.05, "lauern": 0.06, "kampf": 0.1, "hetze": 0.09, "boss": 0.1, "herz": 0.035,
	"welle": 0.08, "ende": 0.085, "sieg": 0.085, "grusel_0": 0.04, "grusel_1": 0.05, "grusel_2": 0.05, "grusel_3": 0.025}
const GRENZE := 0.7
const HOERGRENZE := 150.0
const RUMPELN := 32.0   ## darunter wird alles weggefiltert (frisst nur Reserve, hört man nicht)

## Akkorde als MIDI-Töne (Lage der Fläche) und ihr Bass.
const AKKORDE := {
	"Dm": [50, 57, 62, 65], "Bb": [53, 58, 62, 65], "Gm": [55, 58, 62, 67],
	"Eb": [55, 58, 63, 67], "A": [52, 57, 61, 64], "D": [50, 57, 62, 66],
}
const BASS := {"Dm": 38, "Bb": 34, "Gm": 31, "Eb": 39, "A": 33, "D": 38}
const MOLL := {"Dm": true, "Gm": true}
## Je Takt ein Akkord.
const FOLGE_SPIEL := ["Dm", "Dm", "Bb", "Gm", "Dm", "Eb", "Gm", "A"]
const FOLGE_MENUE := ["Dm", "Dm", "Bb", "Bb", "Gm", "Gm", "A", "A", "Dm", "Dm", "Eb", "Eb", "Gm", "Gm", "A", "A"]
## Leitmotiv: Takt, Schlag, Länge in Schlägen, Ton (MIDI).
const MOTIV := [
	[0, 0.0, 4.0, 62],
	[2, 0.0, 2.0, 74], [2, 2.0, 1.0, 72], [2, 3.0, 1.0, 70],
	[3, 0.0, 3.0, 69], [3, 3.0, 1.0, 65],
	[4, 0.0, 2.0, 67], [4, 2.0, 1.0, 69], [4, 3.0, 1.0, 70],
	[5, 0.0, 2.0, 69], [5, 2.0, 2.0, 62],
	[6, 0.0, 3.0, 64], [6, 3.0, 1.0, 65],
	[7, 0.0, 2.0, 64], [7, 2.0, 2.0, 61],
	[8, 0.0, 2.0, 69], [8, 2.0, 1.0, 74], [8, 3.0, 1.0, 77],
	[9, 0.0, 3.0, 76], [9, 3.0, 1.0, 74],
	[10, 0.0, 2.0, 75], [10, 2.0, 1.0, 74], [10, 3.0, 1.0, 70],
	[11, 0.0, 4.0, 67],
	[12, 0.0, 2.0, 70], [12, 2.0, 1.0, 69], [12, 3.0, 1.0, 67],
	[13, 0.0, 2.0, 65], [13, 2.0, 2.0, 62],
	[14, 0.0, 2.0, 64], [14, 2.0, 2.0, 69],
	[15, 0.0, 4.0, 61],
]
## Leitmotiv im Blech der Hetze (passend zu FOLGE_SPIEL): Takt, Schlag, Länge in Schlägen, Ton.
const MOTIV_HETZE := [
	[0, 0.0, 2.0, 69], [0, 2.0, 1.0, 74], [0, 3.0, 1.0, 77], [1, 0.0, 3.0, 76], [1, 3.0, 1.0, 74],
	[2, 0.0, 2.0, 74], [2, 2.0, 1.0, 72], [2, 3.0, 1.0, 70], [3, 0.0, 4.0, 69],
	[4, 0.0, 2.0, 69], [4, 2.0, 1.0, 74], [4, 3.0, 1.0, 77], [5, 0.0, 2.0, 75], [5, 2.0, 1.0, 74], [5, 3.0, 1.0, 70],
	[6, 0.0, 2.0, 67], [6, 2.0, 2.0, 70], [7, 0.0, 2.0, 69], [7, 2.0, 2.0, 73],
]


static func alle() -> Array:
	return TAKTE.keys() + EINWUERFE.keys()


static func pfad(name: String) -> String:
	return Stimme.ORDNER + "musik_%s.wav" % name


static func ist_schleife(name: String) -> bool:
	return TAKTE.has(name)


## Ein Schlag in Sekunden (Menü langsamer als das Spiel).
static func schlag(name: String) -> float:
	return 60.0 / (MENUE_TEMPO if name == "menue" else SPIEL_TEMPO)


## Ein Takt in Proben (ganze Zahl, damit Schleifen verschiedener Länge im Takt bleiben).
static func takt_proben(name: String) -> int:
	return roundi(4.0 * schlag(name) * RATE)


## Länge in Proben: ganze Takte bei Schleifen, sonst die Länge des Einwurfs.
static func proben(name: String) -> int:
	if TAKTE.has(name):
		return int(TAKTE[name]) * takt_proben(name)
	return roundi(float(EINWUERFE.get(name, 1.0)) * RATE)


static func rechnen(name: String) -> AudioStreamWAV:
	var n := proben(name)
	var p := PackedFloat32Array()
	p.resize(n + int(Instrumente.AUSKLANG_MAX * RATE))
	match name:
		"menue":
			_menue(p)
		"ruhe":
			_ruhe(p, n)
		"lauern":
			_lauern(p)
		"kampf":
			_kampf(p)
		"hetze":
			_hetze(p)
		"boss":
			_boss(p)
		"herz":
			_herz(p, n)
		"welle":
			_welle(p)
		"ende":
			_ende(p)
		"sieg":
			_sieg(p)
		"grusel_0", "grusel_1", "grusel_2", "grusel_3":
			_grusel(p, int(name.right(1)))
	# Schleife: was über das Ende hinaus klingt, läuft in den Anfang weiter, damit man die Naht nicht hört
	if ist_schleife(name):
		for i in p.size() - n:
			p[i] += p[n + i]
	p.resize(n)
	_hochpass(p, RUMPELN, ist_schleife(name))
	_angleichen(p, float(ZIEL_RMS.get(name, 0.1)))
	var wav := _zu_wav(p)
	if ist_schleife(name):
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


## Effektivwert einer Aufnahme; mit hoergrenze (Hz) erst durch einen Hochpass (so laut, wie es klingt).
static func effektivwert(p: PackedFloat32Array, hoergrenze := 0.0) -> float:
	var q := p
	if hoergrenze > 0.0:
		q = p.duplicate()
		_hochpass(q, hoergrenze, false)
	var s := 0.0
	for v in q:
		s += v * v
	return sqrt(s / maxf(q.size(), 1.0))


# --- Stücke ---------------------------------------------------------------------------------------

static func _menue(p: PackedFloat32Array) -> void:
	var s := schlag("menue")
	var takt := 4.0 * s
	_flaechen(p, FOLGE_MENUE, takt, 0.15, func(t: int) -> float: return 0.35 if t < 8 else 0.55)
	for m: Array in MOTIV:
		var start := (float(m[0]) * 4.0 + float(m[1])) * s
		var dauer := float(m[2]) * s * 0.95
		Instrumente.epiano(p, start, dauer, float(m[3]), 0.75)
		Instrumente.epiano(p, start + 0.01, dauer, float(m[3]) + 12.0, 0.13)   # Schimmer eine Oktave höher
	Instrumente.glocke(p, 0.0, 50.0, 0.4, 7.0)
	Instrumente.glocke(p, 8.0 * takt, 50.0, 0.32, 7.0)
	Instrumente.glocke(p, 12.0 * takt + 2.0 * s, 57.0, 0.16, 6.0)
	Instrumente.atem(p, 3.0 * takt, 4.0 * takt, 0.05, 260.0, 900.0)
	Instrumente.atem(p, 11.0 * takt, 4.0 * takt, 0.06, 300.0, 1100.0)


## Ruhe: kein Takt, nur Raum. Ein Dröhnen auf D und A, hohe Glastöne in kleinen Sekunden, gestrichenes Blech, eine
## ferne Glocke und ab und zu ein einzelner tiefer Ton.
static func _ruhe(p: PackedFloat32Array, n: int) -> void:
	var takt := 4.0 * schlag("ruhe")
	Instrumente.dauerton(p, n, Instrumente.hz(38.0), 0.2, 0.11, 0.35, 0.7)
	Instrumente.dauerton(p, n, Instrumente.hz(45.0), 0.11, 0.07, 0.5, 0.5)
	Instrumente.dauerton(p, n, Instrumente.hz(50.0), 0.07, 0.15, 0.6, 0.3)
	for g: Array in [[1.0, 86.0, 87.0], [8.5, 81.0, 82.0], [12.5, 89.0, 88.0]]:
		Instrumente.glas(p, float(g[0]) * takt, 7.5, float(g[1]), 0.14)
		Instrumente.glas(p, float(g[0]) * takt + 0.7, 7.0, float(g[2]), 0.11)
	Instrumente.blechstreichen(p, 4.0 * takt, 6.0, 170.0, 0.8)
	Instrumente.blechstreichen(p, 11.0 * takt, 5.0, 233.0, 0.65, 1.06)
	Instrumente.glocke(p, 0.3, 50.0, 0.26, 9.0)
	Instrumente.glocke(p, 9.0 * takt, 57.0, 0.18, 9.0)
	Instrumente.atem(p, 6.0 * takt, 10.0, 0.06, 200.0, 650.0)
	Instrumente.atem(p, 14.0 * takt, 5.0, 0.04, 300.0, 900.0)
	for t: Array in [[3.0, 50.0], [7.25, 51.0], [14.5, 45.0]]:
		Instrumente.epiano(p, float(t[0]) * takt, 3.0, float(t[1]), 0.45)


## Lauern: Es ist etwas da. Herzschlag in halben Takten, Uhr, dumpfer Puls auf D, glasige Streicher am Steg in kleinen
## Sekunden, tiefe Zupfer auf der Nachzeit.
static func _lauern(p: PackedFloat32Array) -> void:
	var s := schlag("lauern")
	var takt := 4.0 * s
	for t in TAKTE["lauern"]:
		var b := float(t) * takt
		Instrumente.herz(p, b, 0.5)
		Instrumente.herz(p, b + 2.0 * s, 0.36)
		for k in 4:
			Instrumente.tick(p, b + k * s, 0.24 if k % 2 == 0 else 0.16, 2900.0 if k % 2 == 0 else 2350.0)
		Instrumente.bass(p, b, s * 1.5, 38.0, 0.24)
		if t % 2 == 1:
			Instrumente.zupf(p, b + 3.5 * s, 50.0 if t % 4 == 1 else 51.0, 0.3, 0.5)
	for paar: Array in [[0.0, 74.0, 75.0], [4.0, 69.0, 70.0]]:
		for ton in [float(paar[1]), float(paar[2])]:
			Instrumente.streicher(p, float(paar[0]) * takt, 4.0 * takt - 0.8, ton, 0.18, 14.0, 1.5, 1.5, 12.0, 400.0)
	Instrumente.atem(p, 6.0 * takt, 2.0 * takt, 0.08, 300.0, 2400.0, true)


## Kampf: Action. Bass galoppiert (Achtel und zwei Sechzehntel) mit der Akkordfolge, Kick auf jedem Schlag, Metallschlag
## auf 2 und 4, Hi-Hat in Sechzehnteln, Staccato-Streicher in Achteln, Stoß im Blech auf der Eins.
static func _kampf(p: PackedFloat32Array) -> void:
	var s := schlag("kampf")
	var sech := s * 0.25
	var takt := 4.0 * s
	for t in TAKTE["kampf"]:
		var akkord: String = FOLGE_SPIEL[t % FOLGE_SPIEL.size()]
		var grund: int = BASS[akkord]
		var b := float(t) * takt
		var wirbel := t == TAKTE["kampf"] - 1
		for k in 4:
			var x := b + k * s
			Instrumente.bass(p, x, sech * 1.6, grund, 0.5)
			Instrumente.bass(p, x + 2.0 * sech, sech * 0.8, grund, 0.3)
			Instrumente.bass(p, x + 3.0 * sech, sech * 0.8, grund + (12 if k == 3 else 0), 0.35)
			Instrumente.kick(p, x, 0.62 if k % 2 == 0 else 0.5)
			if k % 2 == 1 and not (wirbel and k == 3):
				Instrumente.schlag(p, x, 0.9)
		if t % 2 == 1:
			Instrumente.kick(p, b + 10.0 * sech, 0.38)
		for k in 16:
			if wirbel and k >= 8:
				Instrumente.trommel(p, b + k * sech, [160.0, 140.0, 120.0, 100.0][k % 4] * (1.0 if k < 12 else 0.8), 0.35 + 0.03 * (k - 8), 0.4)
			else:
				Instrumente.hut(p, b + k * sech, 0.55 if k % 4 == 2 else (0.32 if k % 2 == 0 else 0.2))
		for k in 8:
			for ton in [grund + 24, grund + 31, grund + 36]:
				Instrumente.streicher(p, b + k * s * 0.5, 0.11, ton, 0.3 if k % 2 == 0 else 0.22, 0.0, 0.006, 0.07, 6.0, 90.0)
		for ton in [grund + 12, grund + 19]:
			Instrumente.blech(p, b, 0.35, ton, 0.24)
	Instrumente.becken(p, 0.0, 0.35)


## Hetze: obendrauf, wenn es richtig brennt. Leitmotiv im Blech (mit Unteroktave), schnelles Ostinato mit kleiner
## Sekunde, Becken auf jedem vierten Takt, Toms als Auftakt und ein Anlauf im letzten Takt.
static func _hetze(p: PackedFloat32Array) -> void:
	var s := schlag("hetze")
	var sech := s * 0.25
	var takt := 4.0 * s
	for m: Array in MOTIV_HETZE:
		var start := (float(m[0]) * 4.0 + float(m[1])) * s
		var dauer := float(m[2]) * s * 0.9
		Instrumente.blech(p, start, dauer, float(m[3]), 0.26)
		Instrumente.blech(p, start, dauer, float(m[3]) - 12.0, 0.16)
	for t in TAKTE["hetze"]:
		var akkord: String = FOLGE_SPIEL[t % FOLGE_SPIEL.size()]
		var b := float(t) * takt
		var grund: int = BASS[akkord] + 36
		var terz := 3 if MOLL.has(akkord) else 4
		var muster := [0, 7, 12, 7, 0, 7, terz + 12, 1]
		for k in 16:
			Instrumente.zupf(p, b + k * sech, float(grund + muster[k % 8]), 0.3 if k % 4 == 0 else 0.2)
		Instrumente.trommel(p, b + 14.0 * sech, 130.0, 0.4, 0.4)
		Instrumente.trommel(p, b + 15.0 * sech, 105.0, 0.45, 0.4)
		if t % 4 == 0:
			Instrumente.becken(p, b, 0.45)
	Instrumente.atem(p, 7.0 * takt, takt, 0.25, 500.0, 7000.0, true)


## Herz: wenig Leben. Der Herzschlag rast (auf jedem Schlag), dazu ein leises Pfeifen im Ohr.
static func _herz(p: PackedFloat32Array, n: int) -> void:
	var s := schlag("herz")
	for k in TAKTE["herz"] * 4:
		Instrumente.herz(p, k * s, 1.0)
	Instrumente.dauerton(p, n, 3150.0, 0.02, 1.4, 0.5)


## Gruselmomente für die Ruhe: 0 Glocke mit Halbton daneben, 1 kreischendes Blech, 2 Flüstern über Glas, 3 Dröhnen.
static func _grusel(p: PackedFloat32Array, art: int) -> void:
	match art:
		0:
			Instrumente.glocke(p, 0.0, 38.0, 0.6, 6.8)
			Instrumente.glocke(p, 0.03, 39.0, 0.3, 6.8)
		1:
			Instrumente.blechstreichen(p, 0.0, 4.8, 610.0, 1.0, 1.35)
			Instrumente.glas(p, 1.2, 3.6, 93.0, 0.05)
			Instrumente.glas(p, 1.4, 3.4, 94.0, 0.04)
		2:
			Instrumente.fluestern(p, 0.0, 5.8, 1.0)
			Instrumente.glas(p, 0.5, 5.0, 86.0, 0.03)
			Instrumente.glas(p, 0.8, 4.8, 87.0, 0.025)
		_:
			Instrumente.einschlag(p, 0.2, 0.7, 4.6)
			Instrumente.atem(p, 0.0, 4.8, 0.3, 60.0, 220.0)
			Instrumente.tief(p, 0.0, 2.6, 27.0, 0.3, 0.6, 1.8)


static func _boss(p: PackedFloat32Array) -> void:
	var s := schlag("boss")
	var achtel := s * 0.5
	for takt in TAKTE["boss"]:
		var akkord: String = FOLGE_SPIEL[takt % FOLGE_SPIEL.size()]
		var grund: int = BASS[akkord]
		var toene: Array = AKKORDE[akkord]
		var b := float(takt) * 4.0 * s
		var blech := [grund + 12, grund + 19, grund + 24]
		if takt % 4 == 3:
			# gehaltener Akkord mit Terz, darunter ein Trommelwirbel, der anschwillt
			blech.append(grund + 24 + (3 if MOLL.has(akkord) else 4))
			for ton: int in blech:
				Instrumente.blech(p, b, 4.0 * s * 0.95, ton, 0.3)
			for k in 8:
				Instrumente.trommel(p, b + (8 + k) * s * 0.25, 70.0, 0.25 + 0.06 * k, 0.5)
		else:
			for k: int in [0, 3, 6]:
				for ton: int in blech:
					Instrumente.blech(p, b + k * achtel, achtel * 1.4, ton, 0.3 if k == 0 else 0.24)
				Instrumente.trommel(p, b + k * achtel, 58.0, 0.85 if k == 0 else 0.6, 0.9)
			Instrumente.trommel(p, b + 7 * achtel, 64.0, 0.35, 0.5)
		for j in range(1, 4):
			Instrumente.chor(p, b, 4.0 * s, float(toene[j]), 0.16)
		if takt % 4 == 0:
			Instrumente.einschlag(p, b, 0.3, 2.5)


static func _welle(p: PackedFloat32Array) -> void:
	Instrumente.einschlag(p, 0.0, 0.9, 4.0)
	Instrumente.trommel(p, 0.0, 48.0, 1.0, 2.0)
	Instrumente.glocke(p, 0.0, 38.0, 0.55, 4.8)
	for ton in [62.0, 63.0, 69.0]:
		Instrumente.streicher(p, 0.25, 2.8, ton, 0.16, 12.8, 1.2, 1.2)


static func _ende(p: PackedFloat32Array) -> void:
	for ton: int in AKKORDE["Dm"]:
		Instrumente.flaeche(p, 0.0, 4.0, ton, 0.15, 0.25, 0.8, 3.0)
	Instrumente.tief(p, 0.0, 4.0, 38.0, 0.4, 0.5, 3.0)
	Instrumente.glocke(p, 0.0, 50.0, 0.4, 7.8)
	var zeit := 0.4
	for ton in [74.0, 72.0, 70.0, 69.0]:
		var dauer := 1.6 if ton == 69.0 else 0.7
		Instrumente.epiano(p, zeit, dauer, ton, 0.4)
		zeit += 0.75


static func _sieg(p: PackedFloat32Array) -> void:
	for ton: int in AKKORDE["D"]:
		Instrumente.flaeche(p, 0.0, 4.2, ton, 0.15, 0.5, 1.0, 2.8)
	Instrumente.tief(p, 0.0, 4.2, 38.0, 0.4, 0.8, 2.8)
	var zeit := 0.3
	for ton in [69.0, 74.0, 78.0, 81.0]:
		Instrumente.epiano(p, zeit, 2.0 if ton == 81.0 else 0.6, ton, 0.38)
		Instrumente.glocke(p, zeit, ton - 12.0, 0.1, 7.5 - zeit)
		zeit += 0.45


## Flächen und Grundton einer Akkordfolge: gleiche Akkorde hintereinander klingen als ein langer Ton.
static func _flaechen(p: PackedFloat32Array, folge: Array, takt: float, staerke: float, hell: Callable) -> void:
	var i := 0
	while i < folge.size():
		var j := i
		while j + 1 < folge.size() and folge[j + 1] == folge[i]:
			j += 1
		var start := float(i) * takt
		var dauer := float(j - i + 1) * takt
		var akkord: String = folge[i]
		for ton: int in AKKORDE[akkord]:
			Instrumente.flaeche(p, start, dauer, ton, staerke, float(hell.call(i)))
		Instrumente.tief(p, start, dauer, BASS[akkord], 0.1)
		i = j + 1


## Auf den Ziel-Effektivwert (gehört, siehe HOERGRENZE) bringen, Spitzen über GRENZE weich abrunden (bleiben unter 0,95).
static func _angleichen(p: PackedFloat32Array, ziel: float) -> void:
	var g := ziel / maxf(effektivwert(p, HOERGRENZE), 0.00001)
	for i in p.size():
		var x := p[i] * g
		var b := absf(x)
		if b > GRENZE:
			x = signf(x) * (GRENZE + 0.25 * tanh((b - GRENZE) / 0.25))
		p[i] = x


## Hochpass zweiter Ordnung (TPT). Bei einer Schleife läuft das Filter erst einmal über die letzte Sekunde, so passt
## sein Zustand am Anfang zu dem am Ende und die Naht bleibt sauber.
static func _hochpass(p: PackedFloat32Array, grenze: float, schleife: bool) -> void:
	var c := Instrumente._svf(grenze, 1.4)
	var ic1 := 0.0
	var ic2 := 0.0
	if schleife:
		for i in range(maxi(p.size() - RATE, 0), p.size()):
			var v3 := p[i] - ic2
			var v1 := c.x * ic1 + c.y * v3
			var v2 := ic2 + c.y * ic1 + c.z * v3
			ic1 = 2.0 * v1 - ic1
			ic2 = 2.0 * v2 - ic2
	for i in p.size():
		var x := p[i]
		var v3 := x - ic2
		var v1 := c.x * ic1 + c.y * v3
		var v2 := ic2 + c.y * ic1 + c.z * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		p[i] = x - 1.4 * v1 - v2


static func _zu_wav(p: PackedFloat32Array) -> AudioStreamWAV:
	var daten := PackedByteArray()
	daten.resize(p.size() * 2)
	for i in p.size():
		daten.encode_s16(i * 2, int(clampf(p[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = daten
	return wav
