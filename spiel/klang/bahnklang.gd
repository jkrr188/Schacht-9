class_name Bahnklang
extends RefCounted
## Klänge der Grubenbahn und der Kraterseilbahn, einmal gebacken (klang/backen.gd) wie das Stimmwerk.
## Schleifen (laufen rund, die Bahn stellt Tonhöhe und Lautstärke nach dem Tempo):
##   rollen    – Stahlräder auf Schienen: tiefes Rumpeln, dazu der doppelte Schlag am Schienenstoß
##   wippe     – Handdraisine: die Wippe quietscht auf und ab, das Gestänge klackt
##   motor     – Akkuantrieb: Summen des Fahrmotors mit leisem Getriebesingen
##   seilbahn  – Laufwerk der Gondel auf dem Tragseil: Surren, die Rollen rattern
##   kran      – Laufkatze des Krans: Motor und Kette
## Einzelne Geräusche:
##   anschlag  – die Bahn schlägt an Prellbock oder Schott an
##   ramm      – dumpfer Schlag: Die Bahn erfasst etwas Weiches
##   hebel     – der Fahrhebel rastet eine Raste weiter
##   glocke    – Messingglocke, zwei Schläge (Abfahrt)
##   bremse    – Bremsklötze kreischen kurz
##   weiche    – die Weiche wird umgelegt: Zungen schlagen an, das Stellgewicht fällt
##   einbau    – Schlagschrauber und zwei Hammerschläge (Ausbau am Kran)

const RATE := 22050
## Art → Länge in Sekunden (Schleifen: genau diese Länge läuft rund).
const ARTEN := {"rollen": 2.0, "wippe": 1.2, "motor": 1.5, "seilbahn": 2.0, "kran": 2.0, "anschlag": 0.8, "ramm": 0.5,
	"hebel": 0.22, "glocke": 1.7, "bremse": 0.9, "weiche": 0.9, "einbau": 1.3}
const SCHLEIFEN := ["rollen", "wippe", "motor", "seilbahn", "kran"]


static func pfad(art: String) -> String:
	return Stimme.ORDNER + "bahn_%s.wav" % art


static func rechnen(art: String) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = hash("bahn_" + art)
	var dauer: float = ARTEN.get(art, 1.0)
	var p: PackedFloat32Array
	match art:
		"rollen":
			p = _rollen(dauer, z)
		"wippe":
			p = _wippe(dauer, z)
		"motor":
			p = _motor(dauer)
		"seilbahn":
			p = _seilbahn(dauer, z)
		"kran":
			p = _kran(dauer, z)
		"anschlag":
			p = _anschlag(dauer, z)
		"ramm":
			p = _ramm(dauer, z)
		"hebel":
			p = _hebel(dauer, z)
		"glocke":
			p = _glocke(dauer)
		"bremse":
			p = _bremse(dauer, z)
		"weiche":
			p = _weiche(dauer, z)
		_:
			p = _einbau(dauer, z)
	var wav := Stimme._zu_wav(Stimme._normieren(p, 0.85))
	if art in SCHLEIFEN:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = p.size()
	return wav


# --- Bausteine -----------------------------------------------------------------------------------------------------

## Rauschen, das rund läuft: Das Ende blendet in den Anfang über. tief/hoch = Grenzen des Bands als Glättungsfaktoren
## (kleiner = dunkler).
static func _rauschband(n: int, z: RandomNumberGenerator, dunkel: float, hell: float) -> PackedFloat32Array:
	var blende := int(RATE * 0.12)
	var roh := PackedFloat32Array()
	roh.resize(n + blende)
	var a := 0.0
	var b := 0.0
	for i in n + blende:
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * hell       # Tiefpass oben
		b += (a - b) * dunkel     # Tiefpass unten; a − b ist das Band dazwischen
		roh[i] = a - b
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		p[i] = roh[i]
	for i in blende:
		var w := float(i) / blende
		p[i] = roh[i] * w + roh[n + i] * (1.0 - w)
	return p


## Metallischer Schlag bei t0: unharmonische Teiltöne über grund, klingen mit ab aus (höhere schneller).
static func _blech(p: PackedFloat32Array, t0: float, grund: float, staerke: float, ab: float, teile := [1.0, 2.76, 5.4, 8.93]) -> void:
	var start := int(t0 * RATE)
	var n := mini(p.size(), start + int(RATE * 6.0 / ab))
	for i in range(start, n):
		var t := float(i - start) / RATE
		var x := 0.0
		for k in teile.size():
			x += sin(TAU * grund * float(teile[k]) * t + k * 1.3) * exp(-t * ab * (1.0 + k * 0.6)) / (k + 1.0)
		p[i] += x * staerke * smoothstep(0.0, 0.0015, t)


## Dumpfer Stoß bei t0 (tiefer Sinus, der abfällt, mit etwas Rauschen am Anfang).
static func _stoss(p: PackedFloat32Array, t0: float, hz: float, staerke: float, ab: float, z: RandomNumberGenerator) -> void:
	var start := int(t0 * RATE)
	var n := mini(p.size(), start + int(RATE * 5.0 / ab))
	for i in range(start, n):
		var t := float(i - start) / RATE
		p[i] += (sin(TAU * hz * t * (1.0 - t * 0.8)) * exp(-t * ab) + z.randf_range(-1.0, 1.0) * exp(-t * ab * 5.0) * 0.5) * staerke


## Schlag, der über das Schleifenende hinaus in den Anfang weiterklingt (für Schleifen).
static func _blech_rund(p: PackedFloat32Array, t0: float, grund: float, staerke: float, ab: float) -> void:
	var n := p.size()
	var start := int(t0 * RATE)
	var lang := int(RATE * 5.0 / ab)
	for j in lang:
		var t := float(j) / RATE
		var x := sin(TAU * grund * t) * exp(-t * ab) + sin(TAU * grund * 2.76 * t + 1.3) * exp(-t * ab * 1.6) * 0.5 \
			+ sin(TAU * grund * 5.4 * t + 2.6) * exp(-t * ab * 2.2) * 0.33
		p[(start + j) % n] += x * staerke * smoothstep(0.0, 0.0015, t)


# --- Schleifen -----------------------------------------------------------------------------------------------------

static func _rollen(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var rumpeln := _rauschband(n, z, 0.012, 0.06)
	var singen := _rauschband(n, z, 0.18, 0.32)
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		var t := float(i) / RATE
		p[i] = rumpeln[i] * 2.6 * (0.8 + 0.2 * sin(TAU * 3.0 * t)) + singen[i] * 0.22
	# Schienenstoß: erst die vordere, dann die hintere Achse, einmal je Sekunde
	for k in int(dauer):
		for versatz: float in [0.0, 0.17]:
			var t0: float = k + 0.25 + versatz
			_blech_rund(p, t0, 310.0, 0.5, 30.0)
			var start := int(t0 * RATE)
			for j in int(RATE * 0.08):
				var t := float(j) / RATE
				p[(start + j) % n] += sin(TAU * 74.0 * t) * exp(-t * 45.0) * 0.9
	return p


static func _wippe(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	var halb := dauer / 2.0
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := fposmod(t, halb) / halb                  # 0..1 je Hub
		var auf := t < halb
		# Quietschen des trockenen Lagers: Ton steigt beim Aufwärtshub, fällt beim Abwärtshub, zittert
		var f := lerpf(980.0, 1480.0, u) if auf else lerpf(1380.0, 900.0, u)
		f *= 1.0 + 0.02 * sin(TAU * 31.0 * t)
		phase += TAU * f / RATE
		var huelle := smoothstep(0.08, 0.2, u) * (1.0 - smoothstep(0.5, 0.72, u))
		p[i] = (sin(phase) * 0.6 + sin(phase * 2.01) * 0.25 + sin(phase * 3.02) * 0.12) * huelle * 0.3
	# Klacken des Gestänges am Ende jedes Hubs, Holz auf Eisen
	for k in 2:
		var t0 := halb * k + halb * 0.82
		_stoss(p, t0, 180.0, 0.55, 60.0, z)
		_blech(p, t0 + 0.004, 640.0, 0.2, 70.0)
	return p


static func _motor(dauer: float) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	# alle Töne sind Vielfache von 1/dauer: läuft ohne Naht rund
	for i in n:
		var t := float(i) / RATE
		var brumm := sin(TAU * 100.0 * t) * 0.5 + sin(TAU * 200.0 * t + 0.4) * 0.32 + sin(TAU * 300.0 * t + 1.1) * 0.2 \
			+ sin(TAU * 500.0 * t + 2.0) * 0.08
		var schweben := 0.82 + 0.18 * sin(TAU * 4.0 * t)
		var singen := sin(TAU * 1240.0 * t + sin(TAU * 8.0 * t) * 0.6) * 0.07 + sin(TAU * 620.0 * t) * 0.06
		p[i] = brumm * schweben + singen
	return p


static func _seilbahn(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var surren := _rauschband(n, z, 0.05, 0.16)
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		var t := float(i) / RATE
		var seil := sin(TAU * 62.0 * t) * 0.35 + sin(TAU * 124.0 * t + 0.7) * 0.18 + sin(TAU * 186.5 * t) * 0.08
		p[i] = surren[i] * 1.5 * (0.7 + 0.3 * sin(TAU * 6.0 * t)) + seil * (0.85 + 0.15 * sin(TAU * 1.0 * t))
	# die Rollen laufen über die Litzen: feines Rattern
	for k in int(dauer * 8.0):
		_blech_rund(p, k / 8.0 + 0.03, 1150.0 + (k % 3) * 90.0, 0.07, 90.0)
	return p


static func _kran(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var rauschen := _rauschband(n, z, 0.03, 0.2)
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		var t := float(i) / RATE
		var motor := sin(TAU * 150.0 * t) * 0.4 + sin(TAU * 300.0 * t + 0.5) * 0.22 + sin(TAU * 450.0 * t) * 0.1
		p[i] = motor * (0.85 + 0.15 * sin(TAU * 5.0 * t)) + rauschen[i] * 0.5
	# Kettenglieder über das Ritzel
	for k in int(dauer * 10.0):
		_blech_rund(p, k / 10.0, 820.0 + (k % 4) * 60.0, 0.11, 110.0)
	return p


# --- Einzelne Geräusche --------------------------------------------------------------------------------------------

static func _anschlag(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var p := PackedFloat32Array()
	p.resize(int(RATE * dauer))
	_stoss(p, 0.0, 58.0, 1.0, 11.0, z)
	_blech(p, 0.0, 212.0, 0.55, 9.0)
	_blech(p, 0.012, 498.0, 0.3, 16.0)
	# die Kupplung klirrt nach
	_blech(p, 0.16, 1330.0, 0.1, 22.0)
	_blech(p, 0.24, 1510.0, 0.06, 26.0)
	return p


static func _ramm(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var p := PackedFloat32Array()
	p.resize(int(RATE * dauer))
	_stoss(p, 0.0, 86.0, 1.0, 20.0, z)
	_blech(p, 0.004, 265.0, 0.22, 24.0)
	var tief := 0.0
	for i in p.size():
		var t := float(i) / RATE
		tief += (z.randf_range(-1.0, 1.0) - tief) * 0.18
		p[i] += tief * exp(-t * 26.0) * 0.8
	return p


static func _hebel(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var p := PackedFloat32Array()
	p.resize(int(RATE * dauer))
	for k in 3:
		var t0 := 0.01 + k * 0.045
		_blech(p, t0, 1900.0 + k * 240.0, 0.3 + (0.35 if k == 2 else 0.0), 120.0)
		_stoss(p, t0, 240.0, 0.25 + (0.3 if k == 2 else 0.0), 90.0, z)
	return p


static func _glocke(dauer: float) -> PackedFloat32Array:
	var p := PackedFloat32Array()
	p.resize(int(RATE * dauer))
	for t0: float in [0.0, 0.42]:
		_blech(p, t0, 1046.0, 0.5, 4.5, [1.0, 2.0, 2.76, 4.07, 5.4])
		_blech(p, t0, 523.0, 0.16, 3.0, [1.0])
	var n := p.size()
	for i in n:
		p[i] *= 1.0 - smoothstep(dauer - 0.25, dauer, float(i) / RATE)
	return p


static func _bremse(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	var phase := 0.0
	var band := 0.0
	var band2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / dauer
		var f := lerpf(2650.0, 2250.0, u) * (1.0 + 0.012 * sin(TAU * 43.0 * t))
		phase += TAU * f / RATE
		var r := z.randf_range(-1.0, 1.0)
		band += (r - band) * 0.5
		band2 += (band - band2) * 0.25
		var huelle := smoothstep(0.0, 0.05, t) * pow(1.0 - u, 1.4)
		p[i] = (sin(phase) * 0.5 + sin(phase * 1.31) * 0.2 + (band - band2) * 0.5) * huelle
	return p


static func _weiche(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var p := PackedFloat32Array()
	p.resize(int(RATE * dauer))
	# Hebel wird herumgeworfen (Rasseln), die Zungen schlagen an, das Gewicht fällt in die Lage
	for k in 4:
		_blech(p, 0.02 + k * 0.05, 1500.0 + k * 130.0, 0.1, 95.0)
	_stoss(p, 0.26, 70.0, 0.9, 16.0, z)
	_blech(p, 0.262, 330.0, 0.5, 13.0)
	_stoss(p, 0.5, 96.0, 0.5, 26.0, z)
	_blech(p, 0.5, 880.0, 0.12, 30.0)
	return p


static func _einbau(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	# Schlagschrauber: schnelle Folge harter Klicks, die langsamer wird
	var t0 := 0.0
	var abstand := 0.028
	while t0 < 0.62:
		_blech(p, t0, 2300.0, 0.16, 160.0)
		_stoss(p, t0, 320.0, 0.16, 120.0, z)
		abstand *= 1.06
		t0 += abstand
	# zwei Hammerschläge auf Stahl
	for t1: float in [0.78, 1.0]:
		_stoss(p, t1, 120.0, 0.7, 30.0, z)
		_blech(p, t1, 740.0, 0.45, 14.0)
	return p
