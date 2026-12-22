class_name Kolonieklang
extends RefCounted
## Klänge der wandelnden Kolonie (maps/bunker/kolonie/), einmal gebacken (klang/backen.gd -- kolonie):
##   brand     – die Kneipe brennt: tiefes Fauchen, Holz knackt und prasselt (Schleife)
##   glut      – ausgebrannt: leises Glimmen, ab und zu ein Knacken (Schleife)
## Wenn hinter einer Tür der falsche Raum steht (Albtraum):
##   tuer_auf  – genietete Stahltür: Riegel, Druckluft, sie rollt auf und schlägt am Ende an
##   tuer_zu   – dieselbe Tür kracht zu, dumpfer Schlag, der Riegel fällt
##   schild    – ein Emailschild rutscht am Nagel herum und pendelt aus (leiser Hinweis auf den falschen Raum)
##   kippen    – die Wirklichkeit reißt: rückwärts anschwellender Sog, tiefer Schlag bei SCHLAG, Ohrenklingeln
##   traum     – Bett im falschen Raum: schwebender Mollklang, Herzschlag, leise eine Spieluhr rückwärts (Schleife)
##   aufwachen – Gegenstück zu kippen: Sog nach oben, bei SCHLAG ein heller Glockenton, Einatmen, Ruhe
## Stromfallen der Schaltwarte (stromfalle.gd, schaltanlage.gd):
##   strom     – Vorhang aus Lichtbögen: Netzbrummen, darüber knattern Überschläge (Schleife)
##   strom_an  – der Vorhang springt an: ein Knall, das Brummen fährt hoch
##   hebel     – großer Messerschalter schlägt ein, die Kontakte britzeln
##   brummen   – die Umspanner: tiefes Netzbrummen, schwebt langsam (Schleife)

const RATE := Bahnklang.RATE
const ARTEN := {"brand": 3.0, "glut": 3.0, "tuer_auf": 1.1, "tuer_zu": 0.9, "schild": 0.9, "kippen": 2.2, "traum": 10.0,
	"aufwachen": 2.0, "strom": 2.0, "strom_an": 1.3, "hebel": 0.8, "brummen": 4.0}
const SCHLEIFEN := ["brand", "glut", "traum", "strom", "brummen"]
const UEBERBLENDEN := 0.3   ## Sekunden, die eine Schleife am Ende in den Anfang blendet
const SCHLAG := 0.55        ## Sekunden bis zum Schlag in „kippen“ und zum Glockenton in „aufwachen“ (der Riss wird dann dunkel)
## Spitze je Art: Das Schild ist nur ein Hinweis, das Traumbett liegt unter allem.
const SPITZE := {"brand": 0.75, "glut": 0.5, "tuer_auf": 0.85, "tuer_zu": 0.92, "schild": 0.4, "kippen": 0.92, "traum": 0.5,
	"aufwachen": 0.7, "strom": 0.7, "strom_an": 0.9, "hebel": 0.8, "brummen": 0.45}
const TRAUM_SCHLAEGE := 9   ## Herzschläge je Durchlauf (54 je Minute)
## Spieluhr: [Schritt von 24 je Durchlauf, Ton in Hz], ein Walzer in a-Moll; jeder Ton schwillt an und reißt ab.
const SPIELUHR := [[0, 1318.5], [2, 1046.5], [3, 880.0], [5, 987.8], [6, 1046.5], [9, 1318.5], [11, 1174.7], [12, 1046.5],
	[14, 880.0], [15, 830.6], [18, 987.8], [20, 1046.5], [21, 880.0]]


static func pfad(art: String) -> String:
	return Stimme.ORDNER + "kolonie_%s.wav" % art


static func rechnen(art: String) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = hash("kolonie_" + art)
	var dauer: float = ARTEN.get(art, 1.0)
	var p: PackedFloat32Array
	match art:
		"brand", "glut":
			p = _feuer(art == "brand", dauer, z)
		"traum":
			p = _traum(dauer, z)
		"strom", "brummen":
			p = _strom(art == "strom", dauer, z)
		_:
			p.resize(int(RATE * dauer))
			match art:
				"tuer_auf":
					_tuer_auf(p, z)
				"tuer_zu":
					_tuer_zu(p, z)
				"schild":
					_schild(p, z)
				"kippen":
					_kippen(p, z, dauer)
				"aufwachen":
					_aufwachen(p, z, dauer)
				"strom_an":
					_strom_an(p, z, dauer)
				"hebel":
					_hebel(p, z)
	var spitze: float = SPITZE.get(art, 0.85)
	# Traumbett und Netzbrummen laufen rund, ohne Ausblenden an den Enden (sonst atmet es an der Naht)
	var wav := Stimme._zu_wav(_pegeln(p, spitze) if art in ["traum", "strom", "brummen"] else Stimme._normieren(p, spitze))
	if art in SCHLEIFEN:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = int(RATE * dauer)
	return wav


## Auf die Spitze bringen, ohne die Enden auszublenden.
static func _pegeln(p: PackedFloat32Array, ziel: float) -> PackedFloat32Array:
	var spitze := 0.0001
	for v in p:
		spitze = maxf(spitze, absf(v))
	for i in p.size():
		p[i] *= ziel / spitze
	return p


## Feuer in der Kneipe (brand) und die Glut danach.
static func _feuer(brand: bool, dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var extra := int(RATE * UEBERBLENDEN)
	var p := PackedFloat32Array()
	p.resize(n + extra)
	var tief := 0.0
	var tiefer := 0.0
	var band := 0.0
	var knack := 0.0
	var knack_ton := 0.0
	var phase := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		tief += (r - tief) * 0.02
		tiefer += (tief - tiefer) * 0.05
		band += (r - band) * 0.35
		# Knacken: kurze, harte Impulse mit Nachklang, beim Brand dicht, bei der Glut selten
		if z.randf() < (0.0016 if brand else 0.00012):
			knack = z.randf_range(0.5, 1.0)
			knack_ton = z.randf_range(900.0, 2600.0)
		knack *= 0.992 if brand else 0.996
		phase += TAU * knack_ton / RATE
		var prassel := (band - tief) * knack * 1.4 + sin(phase) * knack * 0.25
		var x := 0.0
		if brand:
			var atem := 0.75 + 0.25 * sin(TAU * 0.33 * t) * sin(TAU * 0.71 * t + 1.0)
			x = tiefer * 9.0 * atem + tief * 1.6 * atem + prassel
		else:
			x = tiefer * 3.0 + prassel * 0.9 + (band - tief) * 0.03
		p[i] = x
	for i in extra:
		var a := float(i) / extra
		p[i] = p[i] * a + p[n + i] * (1.0 - a)
	p.resize(n)
	return p


# --- Strom ----------------------------------------------------------------------------------------------------------

## Netzbrummen aus ganzen Schwingungen (100 Hz und Vielfache, läuft darum rund). bogen: dazu Überschläge, die mit dem
## Netz knattern, jeder ein kurzer Riss mit hellem Rauschen.
static func _strom(bogen: bool, dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		var t := float(i) / RATE
		var schweben := 0.82 + 0.18 * sin(TAU * t / dauer * 2.0)
		var x := sin(TAU * 50.0 * t) * 0.35 + sin(TAU * 100.0 * t) * 0.8 + sin(TAU * 200.0 * t + 0.7) * 0.34 \
			+ sin(TAU * 300.0 * t + 1.9) * 0.2 + sin(TAU * 600.0 * t + 0.4) * 0.07
		if bogen:   # gesägt: Der Bogen zündet in jeder Halbwelle neu
			x = x * 0.45 + (fposmod(100.0 * t, 1.0) - 0.5) * 0.5
		p[i] = x * schweben
	if not bogen:
		return p
	var hell := 0.0
	for k in int(dauer * 34.0):
		var start := int(float(z.randi_range(0, int(dauer * 100.0) - 1)) / 100.0 * RATE)   # Überschläge sitzen auf der Halbwelle
		var kraft := z.randf_range(0.25, 1.0)
		var lang := int(RATE * z.randf_range(0.006, 0.03))
		for j in lang:
			var r := z.randf_range(-1.0, 1.0)
			hell += (r - hell) * 0.55
			p[(start + j) % n] += (r - hell * 0.6) * kraft * exp(-4.0 * j / lang) * 1.5
	return p


static func _strom_an(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._stoss(p, 0.0, 62.0, 1.3, 9.0, z)
	Bahnklang._blech(p, 0.004, 512.0, 0.3, 14.0)
	var hell := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		hell += (r - hell) * 0.5
		var auf := smoothstep(0.0, 0.5, t)
		var ton := 100.0 * (0.55 + 0.45 * auf)
		p[i] += (r - hell * 0.5) * exp(-t * 16.0) * 1.1                                  # der Riss
		p[i] += (fposmod(ton * t, 1.0) - 0.5) * 0.7 * smoothstep(0.02, 0.25, t)            # das Netz fährt hoch
		if z.randf() < 0.0012:
			Bahnklang._blech(p, t, z.randf_range(2200.0, 4200.0), 0.22, 90.0)
	Maschinenklang._ausblenden(p, dauer, 0.35)


static func _hebel(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	Bahnklang._blech(p, 0.0, 640.0, 0.18, 30.0)                                          # aus der Raste
	Bahnklang._stoss(p, 0.12, 96.0, 1.0, 22.0, z)                                        # Messer in die Backen
	Bahnklang._blech(p, 0.12, 388.0, 0.5, 16.0, [1.0, 2.3, 4.1, 6.6])
	Bahnklang._blech(p, 0.125, 1460.0, 0.2, 24.0)
	for i in range(int(0.12 * RATE), int(0.42 * RATE)):                                    # die Kontakte britzeln
		var u := (float(i) / RATE - 0.12) / 0.3
		if fposmod(u * 30.0, 1.0) < 0.4:
			p[i] += z.randf_range(-1.0, 1.0) * 0.4 * (1.0 - u)
	Maschinenklang._ausblenden(p, 0.8, 0.12)


# --- Tür und Schild ------------------------------------------------------------------------------------------------

## Rollen der schweren Tür von t0 bis t1: Rumpeln der Laufschiene, die Nieten laufen über die Rollen, etwas Reibung.
## tempo_a/tempo_b = Nieten je Sekunde am Anfang und am Ende.
static func _rollen(p: PackedFloat32Array, t0: float, t1: float, tempo_a: float, tempo_b: float, staerke: float, z: RandomNumberGenerator) -> void:
	var hell := 0.0
	var dunkel := 0.0
	var reib := 0.0
	var reib_v := 0.0
	for i in range(int(t0 * RATE), mini(int(t1 * RATE), p.size())):
		var u := (float(i) / RATE - t0) / (t1 - t0)
		var r := z.randf_range(-1.0, 1.0)
		hell += (r - hell) * 0.16
		dunkel += (hell - dunkel) * 0.03
		var w := TAU * lerpf(1250.0, 1700.0, u) / RATE        # Stahl reibt an Stahl: schmales Band, das mit dem Tempo steigt
		reib_v += w * (r - reib - reib_v * 0.12)
		reib += w * reib_v
		p[i] += ((hell - dunkel) * 1.5 + reib_v * 0.03) * staerke * smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.9, 1.0, u))
	var t := t0 + 0.02
	while t < t1 - 0.02:
		var u := (t - t0) / (t1 - t0)
		Bahnklang._blech(p, t, z.randf_range(640.0, 820.0), 0.5 * staerke * (0.6 + 0.4 * u), 46.0)
		t += z.randf_range(0.8, 1.2) / lerpf(tempo_a, tempo_b, u)   # ungleichmäßig, sonst wird aus den Nieten ein Schnarren


## Druckluft: helles Zischen, das schnell nachlässt (kein tiefer Anteil).
static func _druckluft(p: PackedFloat32Array, t0: float, staerke: float, ab: float, z: RandomNumberGenerator) -> void:
	var a := 0.0
	var b := 0.0
	for i in range(int(t0 * RATE), p.size()):
		var t := float(i) / RATE - t0
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * 0.75
		b += (a - b) * 0.3
		p[i] += (a - b) * staerke * smoothstep(0.0, 0.012, t) * exp(-t * ab)


static func _tuer_auf(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	Bahnklang._stoss(p, 0.0, 128.0, 0.7, 34.0, z)          # Riegel springt
	Bahnklang._blech(p, 0.0, 840.0, 0.34, 26.0)
	_druckluft(p, 0.04, 1.5, 6.5, z)
	_rollen(p, 0.12, 0.84, 8.0, 17.0, 1.1, z)
	Bahnklang._stoss(p, 0.84, 58.0, 1.15, 15.0, z)         # Anschlag am Ende der Schiene
	Bahnklang._blech(p, 0.84, 206.0, 0.55, 13.0)
	Bahnklang._blech(p, 0.845, 517.0, 0.3, 20.0)
	Bahnklang._blech(p, 0.92, 1240.0, 0.08, 34.0)
	Maschinenklang._ausblenden(p, 1.1, 0.12)


static func _tuer_zu(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	_rollen(p, 0.0, 0.27, 14.0, 22.0, 0.9, z)
	Bahnklang._stoss(p, 0.27, 47.0, 1.5, 12.0, z)          # Stahl auf Stahl, die Wand antwortet
	Bahnklang._stoss(p, 0.272, 104.0, 0.8, 20.0, z)
	Bahnklang._blech(p, 0.27, 171.0, 0.6, 11.0)
	Bahnklang._blech(p, 0.273, 433.0, 0.34, 17.0)
	Bahnklang._stoss(p, 0.58, 142.0, 0.55, 36.0, z)        # Riegel: zwei harte Schläge
	Bahnklang._blech(p, 0.58, 905.0, 0.26, 28.0)
	Bahnklang._stoss(p, 0.665, 118.0, 0.65, 34.0, z)
	Bahnklang._blech(p, 0.665, 742.0, 0.3, 24.0)
	Maschinenklang._ausblenden(p, 0.9, 0.12)


static func _schild(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	# Der Nagel quietscht im Loch: Haftgleiten, der Ton steigt und zittert
	var phase := 0.0
	var zittern := 0.0
	for i in int(0.21 * RATE):
		var u := float(i) / (0.21 * RATE)
		zittern += (z.randf_range(-1.0, 1.0) - zittern) * 0.05
		phase += TAU * (1720.0 + 760.0 * u * u) * (1.0 + 0.09 * zittern) / RATE
		var x := sin(phase) * 0.6 + sin(phase * 2.0 + 0.5) * 0.28 + sin(phase * 3.0) * 0.13
		p[i] += x * (0.8 + 0.6 * zittern) * smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.62, 1.0, u)) * 0.5
	# Dann pendelt das Blech aus: Die Kante schlägt an die Wand, jedes Mal schwächer und schneller
	var t := 0.2
	var kraft := 0.5
	var seite := 0
	while t < 0.8:
		Bahnklang._blech(p, t, 1180.0 if seite % 2 == 0 else 1310.0, kraft, 15.0, [1.0, 1.53, 2.31, 3.4])
		Bahnklang._blech(p, t, 455.0, kraft * 0.3, 24.0, [1.0, 2.2])
		t += 0.17 * pow(0.86, seite)
		kraft *= 0.62
		seite += 1
	Maschinenklang._ausblenden(p, 0.9, 0.2)


# --- Kippen und Aufwachen ------------------------------------------------------------------------------------------

static func _kippen(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	var b := 0.0
	var dumpf := 0.0
	var phase := 0.0
	var fall := 0.0
	var ende := SCHLAG - 0.018        # ein Wimpernschlag Stille vor dem Schlag
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		var x := 0.0
		if t < SCHLAG:
			# Sog: Rauschen reißt auf, dazu rückwärts klingendes Metall und ein Ton, der hochzieht
			var u := clampf(t / ende, 0.0, 1.0)
			a += (r - a) * (0.02 + 0.5 * u * u)
			b += (a - b) * 0.015
			phase += TAU * (46.0 + 74.0 * u * u) / RATE
			var an := pow(u, 2.4) * (1.0 - smoothstep(ende - 0.006, ende, t))
			x = ((a - b) * 1.5 + sin(phase) * 0.34 + sin(phase * 2.0) * 0.16) * an
			for ton: float in [277.2, 415.3, 587.3, 830.6, 1244.5]:
				x += sin(TAU * ton * t) * exp((t - ende) * (4.0 + ton * 0.005)) * 0.15 * an
		else:
			# Schlag wie auf eine riesige Trommel: ein sehr tiefer Ton fällt, darüber reine Teiltöne, die auch kleine
			# Lautsprecher zeigen (nicht übersteuern: ein verzerrter 30-Hz-Ton knattert); der Raum grollt nach
			var s := t - SCHLAG
			fall += TAU * (33.0 + 52.0 * exp(-s * 15.0)) / RATE
			dumpf += (r - dumpf) * 0.06
			x = sin(fall) * 0.8 * exp(-s * 3.0) + dumpf * 2.6 * exp(-s * 6.0) + r * 0.45 * exp(-s * 70.0)
			for teil: Array in [[73.0, 0.42, 5.0], [118.0, 0.34, 7.0], [187.0, 0.26, 10.0], [291.0, 0.16, 15.0]]:
				x += sin(TAU * float(teil[0]) * s) * float(teil[1]) * exp(-s * float(teil[2]))
			x *= smoothstep(0.0, 0.002, s)
			# Ohrenklingeln: zwei Töne dicht beieinander, kommen erst, wenn der Schlag nachlässt
			var klingeln := smoothstep(0.08, 0.35, s) * exp(-s * 1.7)
			x += (sin(TAU * 3140.0 * t) + sin(TAU * 3147.0 * t) * 0.7 + sin(TAU * 4710.0 * t) * 0.18) * 0.14 * klingeln
		p[i] = x
	Bahnklang._blech(p, SCHLAG, 233.0, 0.16, 6.0, [1.0, 1.51, 2.27, 3.6])
	Maschinenklang._ausblenden(p, dauer, 0.45)


static func _aufwachen(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	var b := 0.0
	var phase := 0.0
	var v1 := 0.0
	var s1 := 0.0
	var v2 := 0.0
	var s2 := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		# Sog nach oben: Band und Ton steigen zwei Oktaven und reißen im Glockenton ab
		var u := clampf(t / SCHLAG, 0.0, 1.0)
		a += (r - a) * (0.08 + 0.6 * u)
		b += (a - b) * (0.02 + 0.3 * u)
		phase += TAU * 165.0 * pow(4.0, u) / RATE
		var an := pow(u, 1.8) * (1.0 - smoothstep(SCHLAG - 0.01, SCHLAG + 0.03, t))
		p[i] = ((a - b) * 0.9 + sin(phase) * 0.2 + sin(phase * 1.498) * 0.12) * an
		# Einatmen: Luft durch den Mund, der Ton der Kehle steigt, kurz vor dem Ende bricht er ab
		var e := clampf((t - 0.86) / 0.62, 0.0, 1.0)
		var atem := smoothstep(0.0, 0.55, e) * (1.0 - smoothstep(0.8, 1.0, e))
		var w1 := TAU * (780.0 + 420.0 * e) / RATE
		var w2 := TAU * (2050.0 + 500.0 * e) / RATE
		v1 += w1 * (r - s1 - v1 * 0.55)
		s1 += w1 * v1
		v2 += w2 * (r - s2 - v2 * 0.5)
		s2 += w2 * v2
		p[i] += (v1 * 0.16 + v2 * 0.12 + (r - a) * 0.05) * atem
	Bahnklang._blech(p, SCHLAG, 1318.5, 0.5, 2.7, [1.0, 2.0, 3.01, 4.76])
	Bahnklang._blech(p, SCHLAG, 659.25, 0.2, 2.2, [1.0, 1.5])
	Maschinenklang._ausblenden(p, dauer, 0.35)


# --- Bett im falschen Raum -----------------------------------------------------------------------------------------

## Läuft ohne Naht: Alle Töne und Schwebungen sind Vielfache von 1/dauer, Schläge und Spieluhr laufen über das Ende
## in den Anfang weiter, der Hauch ist ein rundes Rauschband.
static func _traum(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var hauch := Bahnklang._rauschband(n, z, 0.01, 0.07)
	var p := PackedFloat32Array()
	p.resize(n)
	var takt := TAU / dauer
	# a-Moll, jeder Ton doppelt und leicht verstimmt; die Oktave darüber atmet je Ton in eigenem Takt
	var tief := [[55.0, 0.5], [55.3, 0.38], [65.4, 0.27], [65.1, 0.2], [82.4, 0.24], [82.9, 0.17]]
	var hoch := [[110.2, 0.3, 1.0], [130.7, 0.24, 2.0], [164.5, 0.22, 3.0], [220.7, 0.11, 2.0], [261.9, 0.07, 1.0]]
	for i in n:
		var t := float(i) / RATE
		# langsames Schweben der Tonhöhe (gut ein halbes Prozent)
		var tt := t + 0.055 * sin(takt * t) + 0.02 * sin(takt * 3.0 * t + 1.0)
		var x := 0.0
		for ton: Array in tief:
			x += sin(TAU * float(ton[0]) * t + TAU * float(ton[0]) * (tt - t)) * float(ton[1])
		for ton: Array in hoch:
			x += sin(TAU * float(ton[0]) * t + TAU * float(ton[0]) * (tt - t) + 0.7) * float(ton[1]) * (0.55 + 0.45 * sin(takt * float(ton[2]) * t + float(ton[0])))
		p[i] = tanh(x * 0.9) * 0.46 + hauch[i] * 0.55 * (0.6 + 0.4 * sin(takt * 2.0 * t))
	for k in TRAUM_SCHLAEGE:
		var t0 := dauer * k / TRAUM_SCHLAEGE
		_herz(p, t0, 0.62)
		_herz(p, t0 + 0.31, 0.4)
	for note: Array in SPIELUHR:
		var schritt: int = note[0]
		_rueckwaerts(p, dauer * schritt / 24.0 + 0.04 * sin(schritt * 1.7), float(note[1]), 0.055, dauer)
	return p


## Ein Herzton: weicher tiefer Stoß ohne Rauschen, läuft rund.
static func _herz(p: PackedFloat32Array, t0: float, staerke: float) -> void:
	var n := p.size()
	var start := int(t0 * RATE)
	for j in int(0.4 * RATE):
		var t := float(j) / RATE
		p[(start + j) % n] += sin(TAU * (49.0 * t + 0.7 * (1.0 - exp(-t * 34.0)))) * exp(-t * 15.0) * smoothstep(0.0, 0.006, t) * staerke


## Ein Ton der Spieluhr rückwärts: Er schwillt an und reißt bei t1 ab. Die Tonhöhe leiert (Schwankung läuft rund).
static func _rueckwaerts(p: PackedFloat32Array, t1: float, hz: float, staerke: float, dauer: float) -> void:
	var n := p.size()
	var lang := int(1.3 * RATE)
	var takt := TAU / dauer
	var ende := int(t1 * RATE)
	for j in lang:
		var vor := float(j) / RATE                  # Sekunden vor dem Abriss
		var t := t1 - vor
		var ph := TAU * hz * (t + 0.0062 * sin(takt * 3.0 * t) + 0.0021 * sin(takt * 8.0 * t + 0.6))
		var x := sin(ph) * exp(-vor * 3.4) + sin(ph * 2.0) * 0.22 * exp(-vor * 5.0) + sin(ph * 5.4) * 0.12 * exp(-vor * 11.0)
		p[posmod(ende - j, n)] += x * staerke * smoothstep(0.0, 0.008, vor) * (1.0 - smoothstep(1.0, 1.3, vor))
