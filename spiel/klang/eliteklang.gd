class_name Eliteklang
extends RefCounted
## Klänge der Elite-Zombies mit Kristallpanzer (gegner/elite/), gebacken wie die Gruselklänge
## (klang/gebacken/elite_<art>.wav): das gläserne Klirren, wenn eine Kugel am Panzer abprallt, das Knacken, wenn sie
## durchschlägt, das Bersten des ganzen Panzers, ihr Ruf (ein Knurren, in dem der Kristall mitsingt), das Klirren der
## Schuppen beim Laufen und der Auftritt der ersten ihrer Art.
## Neu backen: godot --headless --path spiel --script res://klang/backen.gd -- elite, dann --import.

const RATE := 22050
## Art → Dauer in Sekunden
const ARTEN := {"abprall": 0.55, "durchschlag": 0.7, "bruch": 1.8, "ruf": 1.9, "schritt": 0.3, "auftritt": 2.6}
const GLAS := [1.0, 1.52, 2.31, 3.43]      ## Teiltöne eines Kristalls (unharmonisch, heller als Blech)


static func pfad(art: String) -> String:
	return Stimme.ORDNER + "elite_%s.wav" % art


static func rechnen(art: String) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = hash("elite_" + art)
	var dauer: float = ARTEN.get(art, 1.0)
	var p := PackedFloat32Array()
	p.resize(int(RATE * dauer))
	match art:
		"abprall":
			_abprall(p, z)
		"durchschlag":
			_durchschlag(p, z)
		"bruch":
			_bruch(p, z, dauer)
		"ruf":
			_ruf(p, z, dauer)
		"schritt":
			_schritt(p, z)
		_:
			_auftritt(p, z, dauer)
	Maschinenklang._ausblenden(p, dauer, 0.06)
	return Stimme._zu_wav(Stimme._normieren(p, 0.85))


## Kurzes hartes Rauschen bei t0 (der Schlag selbst), hell gefiltert.
static func _knack(p: PackedFloat32Array, t0: float, staerke: float, ab: float, z: RandomNumberGenerator) -> void:
	var start := int(t0 * RATE)
	var n := mini(p.size(), start + int(RATE * 5.0 / ab))
	var tief := 0.0
	for i in range(start, n):
		var t := float(i - start) / RATE
		var r := z.randf_range(-1.0, 1.0)
		tief += (r - tief) * 0.35
		p[i] += (r - tief) * exp(-t * ab) * staerke


## Die Kugel prallt ab: ein Schlag, ein heller Ton, der kurz nachsingt, und ein Querschläger, der wegzieht.
static func _abprall(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	_knack(p, 0.0, 0.9, 260.0, z)
	Bahnklang._blech(p, 0.0, 2850.0, 0.8, 16.0, GLAS)
	Bahnklang._blech(p, 0.004, 4270.0, 0.35, 24.0, GLAS)
	for i in p.size():
		var t := float(i) / RATE
		p[i] += sin(TAU * (5200.0 * t - 5200.0 * t * t)) * exp(-t * 14.0) * 0.16 * smoothstep(0.0, 0.01, t)


## Die Kugel schlägt durch: Knacken, drei fallende Töne dicht hintereinander, darunter ein kurzer dumpfer Schlag.
static func _durchschlag(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	_knack(p, 0.0, 1.2, 120.0, z)
	Bahnklang._stoss(p, 0.0, 150.0, 0.6, 26.0, z)
	for k in 3:
		Bahnklang._blech(p, 0.012 + k * 0.028, 3300.0 - k * 620.0, 0.55 - k * 0.1, 20.0, GLAS)
	for k in 6:
		Bahnklang._blech(p, 0.1 + z.randf() * 0.28, z.randf_range(3800.0, 6400.0), 0.12, 46.0, [1.0, 1.52])   # Splitter fallen


## Der ganze Panzer birst: ein tiefer Schlag, dann ein Schauer aus Scherben, der ausläuft.
static func _bruch(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	_knack(p, 0.0, 1.4, 70.0, z)
	Bahnklang._stoss(p, 0.0, 78.0, 1.1, 9.0, z)
	Bahnklang._blech(p, 0.0, 1180.0, 0.7, 7.0, GLAS)
	Bahnklang._blech(p, 0.015, 1770.0, 0.5, 9.0, GLAS)
	var t0 := 0.02
	while t0 < dauer - 0.35:
		var fern := t0 / dauer
		Bahnklang._blech(p, t0, z.randf_range(2200.0, 6800.0), z.randf_range(0.1, 0.34) * (1.0 - fern * 0.7), z.randf_range(26.0, 60.0), [1.0, 1.52, 2.31])
		t0 += z.randf_range(0.004, 0.03) + fern * fern * 0.12
	var a := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * 0.6
		p[i] += (r - a) * exp(-t * 5.0) * 0.22


## Ihr Ruf: ein tiefes, raues Knurren aus der Brust, und darüber singt der Kristall mit – zwei gläserne Töne, die
## gegeneinander schweben und am Ende hochziehen.
static func _ruf(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var phase := 0.0
	var f1 := 0.0
	var v1 := 0.0
	var rauh := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var u := t / dauer
		var huelle := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.7, 1.0, u))
		var hz := 74.0 + 22.0 * sin(PI * u) + 3.0 * sin(TAU * 11.0 * t)
		phase += hz / RATE
		var saege := 2.0 * fposmod(phase, 1.0) - 1.0
		rauh += (z.randf_range(-1.0, 1.0) - rauh) * 0.08
		var roh := saege * (0.8 + 0.5 * rauh) + rauh * 0.5
		# Rachen: ein Formant, der sich öffnet
		var w := TAU * (420.0 + 380.0 * sin(PI * u)) / RATE
		v1 += w * (roh - f1 - v1 * 0.35)
		f1 += w * v1
		var knurren := (f1 * 0.7 + roh * 0.25) * (0.75 + 0.25 * sin(TAU * 23.0 * t))
		# der Kristall singt mit
		var zug := 1.0 + 0.12 * smoothstep(0.55, 1.0, u)
		var glas := sin(TAU * 1870.0 * zug * t) + 0.7 * sin(TAU * 1883.0 * zug * t + 0.6) + 0.45 * sin(TAU * 2842.0 * zug * t)
		p[i] = (knurren * 0.9 + glas * 0.16 * smoothstep(0.15, 0.5, u)) * huelle
	Bahnklang._blech(p, dauer * 0.12, 3400.0, 0.12, 30.0, [1.0, 1.52])


## Schuppen schlagen beim Schritt aneinander: zwei leise, helle Klicks.
static func _schritt(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	Bahnklang._blech(p, 0.0, z.randf_range(3100.0, 3700.0), 0.5, 55.0, [1.0, 1.52, 2.31])
	Bahnklang._blech(p, 0.045, z.randf_range(4200.0, 5200.0), 0.35, 70.0, [1.0, 1.52])
	_knack(p, 0.0, 0.25, 400.0, z)


## Auftritt der ersten ihrer Art: Aus der Tiefe schwillt ein gläserner Akkord an, bricht mit einem Schlag ab und
## klingt kalt nach.
static func _auftritt(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var schlag := dauer * 0.55
	for i in p.size():
		var t := float(i) / RATE
		var an := clampf(t / schlag, 0.0, 1.0)
		var vor := an * an * (1.0 if t < schlag else exp(-(t - schlag) * 3.0))
		var x := 0.0
		for k in 3:
			var hz: float = [466.0, 699.0, 1048.0][k] * (0.94 + 0.06 * an)
			x += sin(TAU * hz * t + k) * (1.0 + 0.3 * sin(TAU * (5.0 + k) * t)) / (k + 1.0)
		p[i] = x * vor * 0.4 + sin(TAU * 52.0 * t) * vor * 0.5
	Bahnklang._stoss(p, schlag, 64.0, 1.2, 6.0, z)
	_knack(p, schlag, 0.8, 90.0, z)
	Bahnklang._blech(p, schlag, 1397.0, 0.6, 3.2, GLAS)
	Bahnklang._blech(p, schlag + 0.02, 2096.0, 0.35, 4.5, GLAS)
