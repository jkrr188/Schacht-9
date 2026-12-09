class_name Atmo
extends RefCounted
## Geräusche des Bunkers aus der Ferne: ächzendes Metall, klopfende Rohre, Luftzug in den Schächten, fernes
## Rumpeln und der Grundton der Lüftung. Wie die Stimmen einmal gebacken (klang/backen.gd), die Klangregie
## spielt sie rund um den Spieler ab.

const RATE := 22050
const VARIANTEN := 3
## Art → Länge in Sekunden (Grundton ist eine nahtlose Schleife).
const ARTEN := {"aechzen": 2.6, "klopfen": 1.6, "luftzug": 3.2, "rumpeln": 2.2, "grundton": 6.0}


static func pfad(art: String, variante := 0) -> String:
	return Stimme.ORDNER + "atmo_%s_%d.wav" % [art, variante]


static func rechnen(art: String, variante := 0) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = hash(art) + variante * 104729
	var dauer: float = ARTEN[art] * z.randf_range(0.85, 1.15)
	var p: PackedFloat32Array
	match art:
		"aechzen":
			p = _aechzen(dauer, z)
		"klopfen":
			p = _klopfen(dauer, z)
		"luftzug":
			p = _luftzug(dauer, z)
		"rumpeln":
			p = _rumpeln(dauer, z)
		_:
			p = _grundton(ARTEN[art], z)
	var wav := Stimme._zu_wav(Stimme._normieren(p, 0.85) if art != "grundton" else _spitze(p, 0.85))
	if art == "grundton":
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = p.size()
	return wav


## Reibendes Metall: unregelmäßige Haft-Gleit-Stöße regen vier unharmonische Eigentöne an, die langsam verstimmen.
static func _aechzen(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	var grund := z.randf_range(380.0, 620.0)
	var moden := [grund, grund * 1.73, grund * 2.91, grund * 4.6]
	var y1 := PackedFloat32Array([0, 0, 0, 0])
	var y2 := PackedFloat32Array([0, 0, 0, 0])
	var takt := 0.0
	var biegen := z.randf_range(-0.25, 0.15)
	for i in n:
		var t := float(i) / RATE
		var u := t / dauer
		var huelle := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.7, 1.0, u))
		# Stöße: 15–55 pro Sekunde, schwankend
		var rate := lerpf(25.0, 70.0, 0.5 + 0.5 * sin(TAU * 0.6 * t + z.randf() * 0.2))
		takt += rate / RATE
		var stoss := 0.0
		if takt >= 1.0:
			takt -= 1.0
			stoss = z.randf_range(0.5, 1.0) * huelle
		var x := stoss + z.randf_range(-1.0, 1.0) * 0.03 * huelle
		var summe := 0.0
		for k in 4:
			var f: float = moden[k] * (1.0 + biegen * u)
			var r := 0.9993 - k * 0.0004
			var y := x * 0.05 + 2.0 * r * cos(TAU * f / RATE) * y1[k] - r * r * y2[k]
			y2[k] = y1[k]
			y1[k] = y
			summe += y / (1.0 + k * 0.25)
		p[i] = summe
	return p


## Rohr wird angeschlagen: zwei bis vier Schläge, jeder lässt das Rohr klingen.
static func _klopfen(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	var grund := z.randf_range(260.0, 420.0)
	var moden := [grund, grund * 2.76, grund * 5.4, grund * 8.9]
	var schlaege := []
	var zeit := 0.02
	for s in z.randi_range(2, 4):
		schlaege.append(int(zeit * RATE))
		zeit += z.randf_range(0.14, 0.38)
	var y1 := PackedFloat32Array([0, 0, 0, 0])
	var y2 := PackedFloat32Array([0, 0, 0, 0])
	for i in n:
		var x := 0.0
		for j in schlaege.size():
			var d: int = i - schlaege[j]
			if d >= 0 and d < 60:
				x += z.randf_range(-1.0, 1.0) * exp(-d / 12.0) * (1.0 - 0.18 * j)
		var summe := 0.0
		for k in 4:
			var r := 0.9996 - k * 0.0005
			var y := x * 0.08 + 2.0 * r * cos(TAU * moden[k] / RATE) * y1[k] - r * r * y2[k]
			y2[k] = y1[k]
			y1[k] = y
			summe += y / (1.0 + k * 0.8)
		p[i] = summe
	return p


## Luftzug im Schacht: Rauschen im wandernden Bandpass, schwillt an und ab.
static func _luftzug(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	var y1 := 0.0
	var y2 := 0.0
	var start := z.randf_range(250.0, 450.0)
	var ende := start * z.randf_range(1.6, 2.6)
	for i in n:
		var t := float(i) / RATE
		var u := t / dauer
		var f := lerpf(start, ende, sin(PI * u))
		var r := 0.985
		var y := z.randf_range(-1.0, 1.0) * (1.0 - r) + 2.0 * r * cos(TAU * f / RATE) * y1 - r * r * y2
		y2 = y1
		y1 = y
		p[i] = y * sin(PI * u) * (0.8 + 0.2 * sin(TAU * 3.1 * t))
	return p


## Fernes Poltern: tiefes, dumpfes Rauschen mit langem Ausklang.
static func _rumpeln(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	var tp := 0.0
	var tp2 := 0.0
	var stoesse := [0, int(RATE * z.randf_range(0.15, 0.4))]
	for i in n:
		var t := float(i) / RATE
		var anregung := 0.0
		for s in stoesse:
			var d: float = (i - s) / float(RATE)
			if d >= 0.0:
				anregung += exp(-d * 3.5) * (1.0 if s == 0 else 0.6)
		var r := z.randf_range(-1.0, 1.0)
		tp += (r - tp) * 0.02
		tp2 += (tp - tp2) * 0.02
		p[i] = (tp2 * 6.0 + sin(TAU * 52.0 * t) * 0.15) * anregung * smoothstep(0.0, 0.01, t)
	return p


## Grundton der Lüftung: tiefes Rauschen plus Netzbrummen, nahtlos als Schleife (Ende in den Anfang geblendet).
static func _grundton(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var blende := int(RATE * 0.8)
	var roh := PackedFloat32Array()
	roh.resize(n + blende)
	var tp := 0.0
	var tp2 := 0.0
	for i in roh.size():
		var t := float(i) / RATE
		tp += (z.randf_range(-1.0, 1.0) - tp) * 0.03
		tp2 += (tp - tp2) * 0.08
		var brumm := sin(TAU * 50.0 * t) * 0.03 + sin(TAU * 100.0 * t) * 0.015 + sin(TAU * 150.0 * t) * 0.006
		roh[i] = tp2 * 2.5 * (0.85 + 0.15 * sin(TAU * t / dauer * 2.0)) + brumm
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		p[i] = roh[i]
		if i < blende:
			var a := float(i) / blende
			p[i] = roh[i] * a + roh[n + i] * (1.0 - a)
	return p


static func _spitze(p: PackedFloat32Array, ziel: float) -> PackedFloat32Array:
	var s := 0.0001
	for v in p:
		s = maxf(s, absf(v))
	for i in p.size():
		p[i] *= ziel / s
	return p
