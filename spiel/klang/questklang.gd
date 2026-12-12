class_name Questklang
extends RefCounted
## Klänge der Geheimquest „Die letzte Schicht“, gebacken wie die Maschinenklänge (klang/gebacken/quest_<art>.wav):
## Tonbandgerät (Anlauf, Bandlauf mit Rauschen und einer Stimme hinter dem Rauschen, Abschalten), Stellrad und der
## Druck in den Rohren, die Klangstäbe (ein Ton, die Tonhöhe stellt der Spieler), Misston und die fertige Folge,
## Haspel, Schichtruf des Obersteigers, Kristallsaat, Pulswelle, Knoten und Herz der Mutterader und ihr Ende.
## Neu backen: godot --headless --path spiel --script res://klang/backen.gd -- quest, dann --import.

const RATE := 22050
## Art → Dauer in Sekunden
const ARTEN := {"band_start": 0.9, "band_lauf": 4.0, "band_ende": 0.8, "rad": 0.55, "druck": 2.6, "stab": 3.2,
	"misston": 2.2, "folge": 4.2, "haspel_lauf": 3.0, "haspel_ende": 3.0, "ruf": 2.6, "saat_warnung": 1.1, "saat": 1.1,
	"puls": 2.6, "knoten": 1.7, "herz": 2.6, "ader_tod": 6.5}
const SCHLEIFEN := ["band_lauf", "haspel_lauf"]


static func pfad(art: String) -> String:
	return Stimme.ORDNER + "quest_%s.wav" % art


static func rechnen(art: String) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = hash("quest_" + art)
	var dauer: float = ARTEN.get(art, 1.0)
	var p := PackedFloat32Array()
	p.resize(int(RATE * dauer))
	match art:
		"band_start":
			_band_start(p, z, dauer)
		"band_lauf":
			p = _band_lauf(z, dauer)
		"band_ende":
			_band_ende(p, z, dauer)
		"rad":
			_rad(p, z)
		"druck":
			_druck(p, z, dauer)
		"stab":
			_stab(p, dauer)
		"misston":
			_misston(p, dauer)
		"folge":
			_folge(p, dauer)
		"haspel_lauf":
			p = _haspel_lauf(z, dauer)
		"haspel_ende":
			_haspel_ende(p, z, dauer)
		"ruf":
			_ruf(p, z, dauer)
		"saat_warnung":
			_saat_warnung(p, z, dauer)
		"saat":
			_saat(p, z, dauer)
		"puls":
			_puls(p, z, dauer)
		"knoten":
			_knoten(p, z, dauer)
		"herz":
			_herz(p, dauer)
		_:
			_ader_tod(p, z, dauer)
	var wav := Stimme._zu_wav(Stimme._normieren(p, 0.85))
	if art in SCHLEIFEN:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = p.size()
	return wav


# --- Tonband -------------------------------------------------------------------------------------------------------

## Taste rastet, der Motor zieht an, das Band strafft sich.
static func _band_start(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._stoss(p, 0.0, 180.0, 0.8, 34.0, z)
	Bahnklang._blech(p, 0.004, 1900.0, 0.3, 70.0, [1.0, 1.7])
	var a := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var hoch := smoothstep(0.05, 0.7, t)
		a += (z.randf_range(-1.0, 1.0) - a) * 0.5
		p[i] += sin(TAU * (40.0 + 80.0 * hoch) * t) * 0.16 * hoch + a * 0.1 * hoch
	Maschinenklang._ausblenden(p, dauer, 0.08)


## Das Band läuft: Rauschen, Gleichlaufschwankung, und dahinter eine Stimme, von der nur der Tonfall bleibt (Silben
## aus dunklem, gefärbtem Rauschen; die Worte stehen im Untertitel).
static func _band_lauf(z: RandomNumberGenerator, dauer: float) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := Bahnklang._rauschband(n, z, 0.2, 0.75)
	for i in n:
		var t := float(i) / RATE
		p[i] = p[i] * (0.26 + 0.05 * sin(TAU * 0.5 * t)) + sin(TAU * 50.0 * t) * 0.03 + sin(TAU * 100.0 * t + 0.6) * 0.015
	# Stimme: Silben in zwei Sätzen, jeder Satz fällt zum Ende ab; nichts davon liegt nah an Anfang oder Ende
	for satz: Array in [[0.3, 1.55], [2.05, 3.55]]:
		var t0: float = satz[0]
		while t0 < float(satz[1]):
			var lang := z.randf_range(0.11, 0.24)
			var lage := (t0 - float(satz[0])) / (float(satz[1]) - float(satz[0]))
			var grund := 118.0 - 22.0 * lage + z.randf_range(-6.0, 6.0)
			var f1 := z.randf_range(380.0, 720.0)
			var start := int(t0 * RATE)
			var s1 := 0.0
			var s2 := 0.0
			var phase := 0.0
			for j in int(lang * RATE):
				if start + j >= n:
					break
				var u := float(j) / (lang * RATE)
				var huelle := smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.55, 1.0, u))
				phase += grund / RATE
				# Stimmbandimpulse, durch einen schwingenden Filter gefärbt
				var puls := 1.0 if fposmod(phase, 1.0) < 0.12 else -0.14
				var w := TAU * f1 / RATE
				s1 += w * s2
				s2 += w * (puls - s1 - 0.5 * s2)
				p[start + j] += s1 * huelle * 0.2
			t0 += lang + z.randf_range(0.02, 0.09)
	return p


static func _band_ende(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var ab := 1.0 - smoothstep(0.0, 0.45, t)
		a += (z.randf_range(-1.0, 1.0) - a) * 0.5
		p[i] = sin(TAU * (30.0 + 90.0 * ab) * t) * 0.16 * ab + a * 0.12 * ab
	Bahnklang._stoss(p, 0.5, 170.0, 0.8, 36.0, z)
	Bahnklang._blech(p, 0.503, 2100.0, 0.3, 80.0, [1.0, 1.7])
	Maschinenklang._ausblenden(p, dauer, 0.05)


# --- Schieber und Klangstäbe -----------------------------------------------------------------------------------------

## Das Handrad dreht eine Stellung weiter: Quietschen der Spindel, dann rastet die Klinke.
static func _rad(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	for i in int(RATE * 0.34):
		var t := float(i) / RATE
		var u := t / 0.34
		p[i] += sin(TAU * (620.0 + 240.0 * sin(u * 9.0)) * t) * 0.1 * smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.7, 1.0, u)) \
			+ z.randf_range(-1.0, 1.0) * 0.04 * (1.0 - u)
	Bahnklang._stoss(p, 0.34, 120.0, 0.9, 26.0, z)
	Bahnklang._blech(p, 0.343, 760.0, 0.5, 30.0, [1.0, 2.76, 5.4])


## Alle drei Schieber stehen: Druck schießt in die Rohre, ein Schlag läuft durch die Leitung, dann zischt es aus.
static func _druck(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._stoss(p, 0.05, 52.0, 1.0, 4.5, z)
	Bahnklang._blech(p, 0.06, 196.0, 0.4, 5.0, [1.0, 2.1, 3.3, 4.7])
	Bahnklang._blech(p, 0.42, 147.0, 0.25, 4.0, [1.0, 2.1, 3.3])
	var a := 0.0
	var b := 0.0
	for i in p.size():
		var t := float(i) / RATE
		a += (z.randf_range(-1.0, 1.0) - a) * 0.8
		b += (a - b) * 0.25
		p[i] += (a - b) * 0.5 * smoothstep(0.0, 0.12, t) * exp(-t * 1.3)
	Maschinenklang._ausblenden(p, dauer, 0.6)


## Ein Klangstab aus Kristall: gläserner Schlag, lange stehender Ton mit leichter Schwebung (Grundton 330 Hz; die vier
## Stäbe spielt das Spiel in verschiedenen Tonhöhen).
static func _stab(p: PackedFloat32Array, dauer: float) -> void:
	var teile := [[1.0, 1.0, 1.4], [1.003, 0.5, 1.2], [2.76, 0.42, 2.8], [5.4, 0.2, 5.0], [8.93, 0.08, 9.0]]
	for i in p.size():
		var t := float(i) / RATE
		var x := 0.0
		for teil: Array in teile:
			x += sin(TAU * 330.0 * float(teil[0]) * t) * float(teil[1]) * exp(-t * float(teil[2]))
		p[i] = x * smoothstep(0.0, 0.002, t) * 0.5
	Maschinenklang._ausblenden(p, dauer, 0.5)


## Falsche Folge: Die Stäbe schreien gegeneinander, die Schwebung wird schneller und reißt ab.
static func _misston(p: PackedFloat32Array, dauer: float) -> void:
	var toene := [247.5, 262.0, 349.0, 370.0, 466.0, 494.0]
	for i in p.size():
		var t := float(i) / RATE
		var x := 0.0
		for k in toene.size():
			x += sin(TAU * float(toene[k]) * (1.0 - 0.03 * t) * t + k) * (1.0 + 0.5 * sin(TAU * (5.0 + 3.0 * t + k) * t))
		p[i] = x * 0.14 * smoothstep(0.0, 0.01, t) * exp(-t * 1.5)
	Maschinenklang._ausblenden(p, dauer, 0.3)


## Die richtige Folge: Die vier Töne stehen als Akkord, schwellen an, dann reißt der Klang ab und es bleibt ein tiefer
## Ton, der wegsackt. Die Ader schweigt.
static func _folge(p: PackedFloat32Array, dauer: float) -> void:
	for i in p.size():
		var t := float(i) / RATE
		var x := 0.0
		for k in LetzteSchicht.STAB_TOENE.size():
			var hz := 330.0 * float(LetzteSchicht.STAB_TOENE[k])
			x += sin(TAU * hz * t + k) * 0.3 + sin(TAU * hz * 2.0 * t) * 0.08
		var an := smoothstep(0.0, 1.6, t) * (1.0 - smoothstep(2.2, 2.3, t))
		var tief := smoothstep(2.2, 2.3, t) * exp(-(t - 2.2) * 1.6)
		p[i] = x * an * 0.4 + sin(TAU * 55.0 * (1.0 - 0.12 * maxf(t - 2.2, 0.0)) * t) * tief * 0.8
	Maschinenklang._ausblenden(p, dauer, 0.4)


# --- Haspel und Obersteiger ------------------------------------------------------------------------------------------

## Die Haspel läuft (Schleife): schwerer Motor, Zahnräder, das Seil knarrt auf der Trommel.
static func _haspel_lauf(z: RandomNumberGenerator, dauer: float) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := Bahnklang._rauschband(n, z, 0.02, 0.16)
	for i in n:
		var t := float(i) / RATE
		var zahn := 0.5 + 0.5 * sin(TAU * 12.0 * t)
		p[i] = p[i] * (0.9 + 0.6 * zahn) + sin(TAU * 36.0 * t) * 0.3 + sin(TAU * 72.0 * t + 0.4) * 0.14 \
			+ sin(TAU * 108.0 * t) * 0.06 * zahn
	for k in 6:
		Bahnklang._blech_rund(p, k * dauer / 6.0 + 0.07, 520.0 + 40.0 * (k % 3), 0.07, 22.0)
	# Seil knarrt: zwei langsame, raue Züge
	for k in 2:
		var start := int((0.4 + k * 1.5) * RATE)
		for j in int(0.7 * RATE):
			var u := float(j) / (0.7 * RATE)
			var t := float(j) / RATE
			p[(start + j) % n] += sin(TAU * (170.0 + 60.0 * u) * t) * (0.5 + 0.5 * signf(sin(TAU * 38.0 * t))) * 0.09 \
				* smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.6, 1.0, u))
	return p


## Das Seil ist oben: Der Motor fällt ab, die Trommel schlägt an, die Schachtglocke gibt drei Schläge.
static func _haspel_ende(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	for i in int(RATE * 0.6):
		var t := float(i) / RATE
		p[i] += sin(TAU * (36.0 - 20.0 * t) * t) * 0.4 * (1.0 - t / 0.6)
	Bahnklang._stoss(p, 0.5, 48.0, 1.0, 5.0, z)
	Bahnklang._blech(p, 0.5, 210.0, 0.5, 6.0)
	for k in 3:
		Bahnklang._blech(p, 0.95 + k * 0.42, 880.0, 0.45, 3.2, [1.0, 2.0, 2.76, 5.4])
	Maschinenklang._ausblenden(p, dauer, 0.5)


## Schichtruf des Obersteigers: ein tiefes Signalhorn aus dem Berg, zwei Stöße, der zweite fällt ab.
static func _ruf(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var eins := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.75, 0.9, t))
		var zwei := smoothstep(1.0, 1.15, t) * (1.0 - smoothstep(1.9, 2.5, t))
		var hz := 98.0 if t < 0.95 else 98.0 * (1.0 - 0.1 * smoothstep(1.3, 2.5, t))
		var x := 0.0
		for k in range(1, 7):
			x += sin(TAU * hz * k * t + k * 0.5) / (k * (1.0 + 0.25 * k))
		a += (z.randf_range(-1.0, 1.0) - a) * 0.3
		p[i] = (x * 0.7 + a * 0.12) * (eins + zwei) * (1.0 + 0.08 * sin(TAU * 5.5 * t))
	Maschinenklang._ausblenden(p, dauer, 0.2)


# --- Mutterader --------------------------------------------------------------------------------------------------------

## Der Boden knistert, bevor die Saat aufgeht: Knacken, das dichter und heller wird.
static func _saat_warnung(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var t0 := 0.0
	while t0 < dauer - 0.05:
		var u := t0 / dauer
		Bahnklang._blech(p, t0, z.randf_range(1400.0, 2200.0) * (1.0 + u), 0.18 + 0.3 * u, 90.0, [1.0, 1.9])
		t0 += lerpf(0.14, 0.03, u) * z.randf_range(0.7, 1.3)
	for i in p.size():
		var t := float(i) / RATE
		p[i] += sin(TAU * (160.0 + 500.0 * (t / dauer) * (t / dauer)) * t) * 0.1 * (t / dauer)


## Die Saat geht auf: Kristall bricht durch den Boden.
static func _saat(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._stoss(p, 0.0, 70.0, 0.9, 9.0, z)
	for k in 9:
		Bahnklang._blech(p, z.randf_range(0.0, 0.16), z.randf_range(1500.0, 4200.0), z.randf_range(0.12, 0.3), z.randf_range(9.0, 22.0), [1.0, 2.3, 3.9])
	Maschinenklang._ausblenden(p, dauer, 0.3)


## Pulswelle der Ader: ein tiefer Schlag, der wegsackt, und eine Wand aus Luft, die über den Grund fegt.
static func _puls(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._stoss(p, 0.0, 46.0, 1.0, 2.6, z)
	var a := 0.0
	var b := 0.0
	for i in p.size():
		var t := float(i) / RATE
		a += (z.randf_range(-1.0, 1.0) - a) * (0.08 + 0.3 * exp(-t * 2.0))
		b += (a - b) * 0.02
		p[i] += (a - b) * smoothstep(0.0, 0.25, t) * exp(-t * 1.6) * 0.9 + sin(TAU * 523.0 * t) * 0.05 * exp(-t * 2.4)
	Maschinenklang._ausblenden(p, dauer, 0.5)


## Ein Adernknoten zerspringt.
static func _knoten(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._stoss(p, 0.0, 60.0, 1.0, 6.0, z)
	for k in 14:
		Bahnklang._blech(p, z.randf_range(0.0, 0.5) * z.randf(), z.randf_range(1200.0, 5200.0), z.randf_range(0.1, 0.32), z.randf_range(6.0, 20.0), [1.0, 2.3, 3.9])
	Maschinenklang._ausblenden(p, dauer, 0.4)


## Das Herz liegt frei: Ein gläserner Akkord steigt auf und bleibt stehen.
static func _herz(p: PackedFloat32Array, dauer: float) -> void:
	var toene := [261.6, 392.0, 523.3, 784.0, 1046.5]
	for i in p.size():
		var t := float(i) / RATE
		var x := 0.0
		for k in toene.size():
			var ein := smoothstep(k * 0.22, k * 0.22 + 0.5, t)
			x += sin(TAU * float(toene[k]) * t + k) * ein / (1.0 + k * 0.4) * (0.8 + 0.2 * sin(TAU * (3.0 + k) * t))
		p[i] = x * 0.3
	Maschinenklang._ausblenden(p, dauer, 0.6)


## Die Mutterader stirbt: Ihr Ton kippt, fällt über Sekunden in die Tiefe, Kristall springt, der Berg grollt, dann Stille.
static func _ader_tod(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var toene := [523.3, 527.0, 784.9, 1054.0]
	var phasen := [0.0, 0.0, 0.0, 0.0]
	var a := 0.0
	var b := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var fall := pow(2.0, -3.2 * smoothstep(0.3, 4.6, t))
		var x := 0.0
		for k in toene.size():
			phasen[k] = float(phasen[k]) + float(toene[k]) * fall / RATE
			x += sin(TAU * float(phasen[k])) / (1.0 + k * 0.5)
		var zittern := 1.0 + 0.5 * sin(TAU * (4.0 + 14.0 * smoothstep(0.0, 4.0, t)) * t)
		a += (z.randf_range(-1.0, 1.0) - a) * 0.06
		b += (a - b) * 0.01
		var grollen := (a - b) * 2.2 * smoothstep(1.0, 3.0, t) * (1.0 - smoothstep(4.8, dauer, t))
		p[i] = x * 0.3 * zittern * (1.0 - smoothstep(3.6, 5.0, t)) + grollen
	for k in 22:
		var t0 := 0.4 + 4.2 * z.randf()
		Bahnklang._blech(p, t0, z.randf_range(1100.0, 4800.0), z.randf_range(0.08, 0.26), z.randf_range(6.0, 18.0), [1.0, 2.3, 3.9])
	Bahnklang._stoss(p, 4.6, 38.0, 1.0, 2.2, z)
	Maschinenklang._ausblenden(p, dauer, 0.8)
