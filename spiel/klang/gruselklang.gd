class_name Gruselklang
extends RefCounted
## Klänge des Grusels in der Kristallgrube, gebacken wie die Maschinenklänge (klang/gebacken/grusel_<art>.wav):
## Schreckmomente (Atem im Nacken, Flüstern, Klopfzeichen aus dem Berg, der Sog nach der Stille) und die Ereignisse
## der Grube (Rieseln und Steinschlag, Grubengas, singende Kristalle, steigendes Wasser). Dazu der Verwaltungs-Grusel
## der Zeche (Telefonklingel, Gabel, Gong der Durchsage, Fernschreiber, Rauschen) und Stempel und Kasse der Gegner.
## Neu backen: godot --headless --path spiel --script res://klang/backen.gd -- grusel, dann --import.

const RATE := 22050
## Art → Dauer in Sekunden
const ARTEN := {"atem": 3.0, "fluestern": 3.2, "klopfen": 3.4, "sog": 1.5, "rieseln": 2.2, "steinschlag": 2.2,
	"gas": 2.4, "singen": 5.0, "wasser": 3.0, "schuetz": 1.6,
	# Verwaltungs-Grusel der Zeche (grusel/zechengrusel.gd) und der Betriebsführer
	"klingeln": 1.7, "gabel": 0.4, "gong": 2.8, "fernschreiber": 4.0, "rauschen": 1.4, "stempel": 1.2, "kasse": 1.0}


static func pfad(art: String) -> String:
	return Stimme.ORDNER + "grusel_%s.wav" % art


static func rechnen(art: String) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = hash("grusel_" + art)
	var dauer: float = ARTEN.get(art, 1.0)
	var p := PackedFloat32Array()
	p.resize(int(RATE * dauer))
	match art:
		"atem":
			_atem(p, z, dauer)
		"fluestern":
			_fluestern(p, z, dauer)
		"klopfen":
			_klopfen(p, z)
		"sog":
			_sog(p, z, dauer)
		"rieseln":
			_rieseln(p, z, dauer)
		"steinschlag":
			_steinschlag(p, z, dauer)
		"gas":
			_gas(p, z, dauer)
		"singen":
			_singen(p, dauer)
		"schuetz":
			_schuetz(p, z, dauer)
		"klingeln":
			_klingeln(p, z, dauer)
		"gabel":
			_gabel(p, z)
		"gong":
			_gong(p, dauer)
		"fernschreiber":
			_fernschreiber(p, z, dauer)
		"rauschen":
			_rauschen(p, z, dauer)
		"stempel":
			_stempel(p, z, dauer)
		"kasse":
			_kasse(p, z, dauer)
		_:
			_wasser(p, z, dauer)
	return Stimme._zu_wav(Stimme._normieren(p, 0.85))


## Zwei langsame, feuchte Atemzüge dicht am Ohr: gefiltertes Rauschen, ein beim Einatmen, tiefer beim Ausatmen.
static func _atem(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	var b := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var phase := fposmod(t, dauer / 2.0) / (dauer / 2.0)       # ein Atemzug
		var ein := smoothstep(0.0, 0.18, phase) * (1.0 - smoothstep(0.3, 0.42, phase))
		var aus := smoothstep(0.48, 0.6, phase) * (1.0 - smoothstep(0.7, 0.98, phase))
		var hell := 0.5 if phase < 0.45 else 0.22
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * hell
		b += (a - b) * 0.05
		var rasseln := 1.0 + 0.35 * sin(TAU * 31.0 * t) * aus
		p[i] = (a - b) * (ein * 0.55 + aus * 1.0) * rasseln


## Flüstern ohne Worte: Silben aus Rauschen, jede mit eigener Färbung (zwei wandernde Formanten), dazwischen Zischlaute.
static func _fluestern(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var t0 := 0.15
	while t0 < dauer - 0.45:
		var lang := z.randf_range(0.14, 0.3)
		var f1 := z.randf_range(500.0, 1100.0)
		var f2 := z.randf_range(1500.0, 2900.0)
		var zisch := z.randf() < 0.3
		var start := int(t0 * RATE)
		var s1 := 0.0
		var s2 := 0.0
		var v1 := 0.0
		var v2 := 0.0
		for j in int(lang * RATE):
			if start + j >= p.size():
				break
			var t := float(j) / RATE
			var r := z.randf_range(-1.0, 1.0)
			# zwei Resonatoren (Zustandsfilter) als Formanten
			var w1 := TAU * f1 * (1.0 + t * 0.6) / RATE
			var w2 := TAU * f2 / RATE
			v1 += w1 * (r - s1 - v1 * 0.25)
			s1 += w1 * v1
			v2 += w2 * (r - s2 - v2 * 0.2)
			s2 += w2 * v2
			var huelle := sin(PI * t / lang)
			var x := v1 * 0.5 + v2 * 0.35
			if zisch:
				x = r * 0.3 + v2 * 0.4
			p[start + j] += x * huelle * huelle * 0.6
		t0 += lang + z.randf_range(0.02, 0.2)
	Maschinenklang._ausblenden(p, dauer, 0.3)


## Klopfzeichen aus dem Berg: dreimal, Pause, dreimal – dumpf, wie durch Meter von Fels.
static func _klopfen(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	for gruppe in 2:
		for k in 3:
			var t0 := 0.2 + gruppe * 1.7 + k * 0.33 + z.randf_range(-0.015, 0.015)
			Bahnklang._stoss(p, t0, 96.0, 0.9, 16.0, z)
			Bahnklang._blech(p, t0, 240.0, 0.25, 22.0, [1.0, 2.3])
	# durch den Fels: dumpf
	var tief := 0.0
	for i in p.size():
		tief += (p[i] - tief) * 0.12
		p[i] = tief * 1.8


## Nach der Stille: ein Sog, der anschwillt und abreißt.
static func _sog(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var an := pow(t / dauer, 3.0)
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * (0.04 + 0.3 * an)
		var ab := 1.0 - smoothstep(dauer - 0.03, dauer, t)
		p[i] = (a * 1.4 + sin(TAU * (48.0 + 60.0 * an) * t) * 0.6) * an * ab


## Es rieselt von der Firste: feine Körner, dann einzelne Steinchen.
static func _rieseln(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * 0.8
		var koernig := 1.0 if z.randf() < 0.06 + 0.2 * t / dauer else 0.0
		p[i] = (r - a) * koernig * (0.25 + 0.6 * t / dauer)
	var t0 := 0.3
	while t0 < dauer - 0.1:
		Bahnklang._blech(p, t0, z.randf_range(900.0, 2400.0), 0.12, 70.0, [1.0, 1.7])
		t0 += z.randf_range(0.08, 0.3) * (1.2 - t0 / dauer)


## Brocken schlagen auf: ein tiefes Rumpeln, drei, vier harte Aufschläge, Geröll läuft nach.
static func _steinschlag(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	var b := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * 0.08
		b += (r - b) * 0.5
		p[i] = a * 2.2 * exp(-t * 1.6) + (b - a) * 0.35 * exp(-t * 2.4)
	for t0: float in [0.0, 0.16, 0.37, 0.7, 1.05]:
		Bahnklang._stoss(p, t0, z.randf_range(38.0, 70.0), 1.0 - t0 * 0.5, 9.0, z)
		Bahnklang._blech(p, t0 + 0.01, z.randf_range(300.0, 700.0), 0.18, 40.0, [1.0, 1.9, 3.3])
	Maschinenklang._ausblenden(p, dauer, 0.4)


## Grubengas strömt aus einer Kluft: ein hohes, unruhiges Zischen (Schleife).
static func _gas(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	var n := p.size()
	for i in n:
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * 0.55
		# ganze Perioden über die Länge, damit die Schleife nicht knackt
		var flattern := 0.75 + 0.25 * sin(TAU * round(3.0 * dauer) / dauer * t) * sin(TAU * round(11.0 * dauer) / dauer * t)
		p[i] = (r - a) * flattern * 0.6
	# Enden ineinander blenden
	var blende := int(RATE * 0.08)
	for i in blende:
		var k := float(i) / blende
		p[i] = p[i] * k + p[n - blende + i] * (1.0 - k)


## Die Kristalle singen: gläserne Töne dicht beieinander, die schweben, an- und abschwellen.
static func _singen(p: PackedFloat32Array, dauer: float) -> void:
	var toene := [523.3, 527.0, 784.9, 1046.5, 1054.0, 1568.0, 2093.0]
	for i in p.size():
		var t := float(i) / RATE
		var huelle := smoothstep(0.0, 1.2, t) * (1.0 - smoothstep(dauer - 1.6, dauer, t))
		var x := 0.0
		for k in toene.size():
			var atmet := 0.6 + 0.4 * sin(TAU * (0.31 + 0.11 * k) * t + k * 1.9)
			x += sin(TAU * float(toene[k]) * t + k * 0.7) * atmet / (1.0 + k * 0.55)
		p[i] = x * huelle * 0.3


## Ein Schütz zieht an: harter Schlag im Schaltschrank, dann schwillt der Netzbrumm der Station an und fällt auf Ruhe.
static func _schuetz(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._stoss(p, 0.0, 74.0, 1.0, 11.0, z)
	Bahnklang._blech(p, 0.005, 410.0, 0.5, 26.0, [1.0, 2.76, 5.4])
	Bahnklang._blech(p, 0.07, 1280.0, 0.16, 60.0, [1.0, 1.5])
	for i in p.size():
		var t := float(i) / RATE
		var an := smoothstep(0.02, 0.35, t) * (0.35 + 0.65 * exp(-t * 2.6))
		p[i] += (sin(TAU * 50.0 * t) * 0.5 + sin(TAU * 100.0 * t) * 0.32 + sin(TAU * 150.0 * t) * 0.12) * an * 0.55
	Maschinenklang._ausblenden(p, dauer, 0.5)


## Altes Telefon: zwei Glockenschalen, der Klöppel schlägt schnell hin und her (zwei Stöße, wie ein Doppelklingeln).
static func _klingeln(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	for stoss in 2:
		var ab := 0.05 + stoss * 0.85
		var t0 := ab
		var k := 0
		while t0 < ab + 0.62:
			Bahnklang._blech(p, t0, 1180.0 if k % 2 == 0 else 1255.0, 0.32, 9.0, [1.0, 2.42, 3.9])
			t0 += 1.0 / 22.0 + z.randf_range(-0.002, 0.002)
			k += 1
	Maschinenklang._ausblenden(p, dauer, 0.25)


## Gabel: Hörer wird abgenommen oder aufgelegt, ein trockenes Klacken mit kurzem Glockennachhall.
static func _gabel(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	Bahnklang._stoss(p, 0.0, 180.0, 0.7, 40.0, z)
	Bahnklang._blech(p, 0.002, 2400.0, 0.25, 70.0, [1.0, 1.7])
	Bahnklang._blech(p, 0.01, 1180.0, 0.06, 18.0, [1.0, 2.42])


## Gong der Werksdurchsage: drei Töne abwärts, weich, aus einem alten Lautsprecher (bandbegrenzt, etwas Brummen).
static func _gong(p: PackedFloat32Array, dauer: float) -> void:
	var toene := [[0.0, 784.0], [0.55, 659.0], [1.1, 523.0]]
	for paar: Array in toene:
		var start := int(float(paar[0]) * RATE)
		for i in range(start, p.size()):
			var t := float(i - start) / RATE
			var an := smoothstep(0.0, 0.01, t) * exp(-t * 1.6)
			var hz: float = paar[1]
			p[i] += (sin(TAU * hz * t) + sin(TAU * hz * 2.0 * t) * 0.25 + sin(TAU * hz * 3.01 * t) * 0.08) * an * 0.5
	var a := 0.0
	var b := 0.0
	for i in p.size():   # Trichterlautsprecher: unten und oben beschnitten, leicht verzerrt
		var t := float(i) / RATE
		a += (p[i] - a) * 0.35
		b += (a - b) * 0.04
		p[i] = clampf((a - b) * 1.6, -0.8, 0.8) + sin(TAU * 50.0 * t) * 0.02
	Maschinenklang._ausblenden(p, dauer, 0.4)


## Fernschreiber: rattert Zeile um Zeile, dazwischen der Wagenrücklauf und die Klingel am Zeilenende.
static func _fernschreiber(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var t0 := 0.08
	while t0 < dauer - 0.4:
		for k in 14:
			Bahnklang._stoss(p, t0, 900.0, 0.18, 120.0, z)
			Bahnklang._blech(p, t0, 2100.0 + z.randf_range(-200.0, 200.0), 0.08, 90.0, [1.0, 1.6])
			t0 += 1.0 / 10.0 * z.randf_range(0.8, 1.2) * 0.62
		Bahnklang._blech(p, t0, 2900.0, 0.2, 14.0, [1.0, 2.0])   # Klingel
		for i in int(RATE * 0.22):   # Wagenrücklauf: Schnarren
			var j := int(t0 * RATE) + i
			if j < p.size():
				p[j] += z.randf_range(-1.0, 1.0) * 0.18 * sin(PI * float(i) / (RATE * 0.22))
		t0 += 0.3
	var a := 0.0
	for i in p.size():
		a += (z.randf_range(-1.0, 1.0) - a) * 0.08
		p[i] += a * 0.06   # Motor
	Maschinenklang._ausblenden(p, dauer, 0.2)


## Rauschen in der Leitung: weißes Rauschen, das auf- und zuschwillt, mit Knistern.
static func _rauschen(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var an := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(dauer * 0.55, dauer, t))
		a += (z.randf_range(-1.0, 1.0) - a) * 0.6
		var knistern := z.randf_range(-1.0, 1.0) * 1.2 if z.randf() < 0.004 else 0.0
		p[i] = (a * 0.7 + knistern) * an * (0.75 + 0.25 * sin(TAU * 7.0 * t))


## Riesenstempel: dumpfer Schlag auf Holz, darin das Klappern der Mechanik.
static func _stempel(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._stoss(p, 0.0, 62.0, 1.0, 7.0, z)
	Bahnklang._stoss(p, 0.0, 140.0, 0.6, 18.0, z)
	Bahnklang._blech(p, 0.004, 520.0, 0.25, 30.0, [1.0, 2.1, 3.3])
	Bahnklang._blech(p, 0.09, 1600.0, 0.1, 50.0, [1.0, 1.5])
	Maschinenklang._ausblenden(p, dauer, 0.4)


## Ladenkasse: Schublade springt auf, eine helle Glocke, Münzen.
static func _kasse(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._stoss(p, 0.0, 210.0, 0.5, 30.0, z)
	Bahnklang._blech(p, 0.03, 2350.0, 0.45, 6.0, [1.0, 2.76])
	for k in 7:
		Bahnklang._blech(p, 0.12 + k * 0.06 + z.randf_range(0.0, 0.03), z.randf_range(3200.0, 4800.0), 0.12, 40.0, [1.0, 1.4])
	Maschinenklang._ausblenden(p, dauer, 0.3)


## Wasser steigt: Rauschen und Gluckern (Schleife).
static func _wasser(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	var b := 0.0
	var n := p.size()
	for i in n:
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * 0.22
		b += (a - b) * 0.03
		p[i] = (a - b) * 1.5
	var t0 := 0.1
	while t0 < dauer - 0.2:
		var hz := z.randf_range(180.0, 520.0)
		var start := int(t0 * RATE)
		for j in int(RATE * 0.09):
			var t := float(j) / RATE
			if start + j < n:
				p[start + j] += sin(TAU * hz * t * (1.0 + t * 5.0)) * exp(-t * 40.0) * 0.3
		t0 += z.randf_range(0.07, 0.28)
	var blende := int(RATE * 0.1)
	for i in blende:
		var k := float(i) / blende
		p[i] = p[i] * k + p[n - blende + i] * (1.0 - k)
