class_name Kammerklang
extends RefCounted
## Klänge des Stimmwerks in der Resonanzkammer, einmal gebacken (klang/backen.gd) wie Stimmen und Atmo.
##   einzug         – Druckluft zischt, die Waffe rastet zwischen den Zinken ein
##   anschlag       – die Hämmer schlagen die Stimmgabel an: dumpfer Schlag, Blech, dann ein langer, reiner Ton mit Schwebung
##   einschwingen   – der Ton baut sich auf, wird heller und pulsiert schneller
##   ueberschwingen – Stufe II: tiefer Schlag, Ton als Akkord, Rauschen, langes Ausklingen
## Grundton A3 (220 Hz); jede Resonanz spielt ihn mit eigener Tonhöhe (Resonanzkammer.STIMMTON).

const RATE := 22050
const GRUND := 220.0
## Art → Länge in Sekunden.
const ARTEN := {"einzug": 0.8, "anschlag": 3.4, "einschwingen": 3.0, "ueberschwingen": 3.8}


static func pfad(art: String) -> String:
	return Stimme.ORDNER + "kammer_%s.wav" % art


static func rechnen(art: String) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = hash(art)
	var dauer: float = ARTEN.get(art, 1.0)
	var p: PackedFloat32Array
	match art:
		"einzug":
			p = _einzug(dauer, z)
		"anschlag":
			p = _anschlag(dauer, z, 1.0)
		"einschwingen":
			p = _einschwingen(dauer)
		_:
			p = _ueberschwingen(dauer, z)
	return Stimme._zu_wav(Stimme._normieren(p, 0.9))


## Zischen der Druckluft (gefiltertes Rauschen, das abfällt), am Ende ein satter Riegel.
static func _einzug(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	var tief := 0.0
	var riegel := dauer * 0.72
	for i in n:
		var t := float(i) / RATE
		var rausch := z.randf_range(-1.0, 1.0)
		tief += (rausch - tief) * lerpf(0.5, 0.12, t / dauer)
		var zisch := (rausch - tief) * smoothstep(0.0, 0.03, t) * exp(-t * 3.2) * 0.5
		var r := maxf(t - riegel, 0.0)
		var klack := 0.0
		if t >= riegel:
			klack = (sin(TAU * 95.0 * r) * 0.8 + sin(TAU * 610.0 * r) * 0.35 + sin(TAU * 1470.0 * r) * 0.2) * exp(-r * 38.0)
		p[i] = zisch + klack
	return p


## Hammer auf Stimmgabel: dumpfer Stoß, kurzes Blech (unharmonische Eigentöne), dann der reine Gabelton mit dem
## typischen hohen Anschlagston (6,27-facher Grundton, klingt schnell ab) und leichter Schwebung zwischen den Zinken.
static func _anschlag(dauer: float, z: RandomNumberGenerator, wucht: float) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	var blech := [GRUND * 1.91, GRUND * 5.13, GRUND * 10.04, GRUND * 16.1]
	for i in n:
		var t := float(i) / RATE
		var stoss := sin(TAU * 52.0 * t) * exp(-t * 14.0) * 0.9 * wucht + z.randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.5 * wucht
		var klirr := 0.0
		for k in blech.size():
			klirr += sin(TAU * blech[k] * t + k) * exp(-t * (22.0 + k * 9.0)) * (0.32 / (k + 1))
		var ein := smoothstep(0.0, 0.004, t)
		var gabel := (sin(TAU * GRUND * t) + sin(TAU * (GRUND + 1.3) * t) * 0.55) * exp(-t * 0.75) * 0.42
		var oberton := sin(TAU * GRUND * 6.27 * t) * exp(-t * 7.0) * 0.22
		var unter := sin(TAU * GRUND * 0.5 * t) * exp(-t * 1.6) * 0.18
		p[i] = (stoss + klirr + (gabel + oberton + unter) * ein) * (1.0 - smoothstep(dauer - 0.3, dauer, t))
	return p


## Aufbau: der Grundton schwillt an, bekommt Obertöne und ein Pulsieren, das immer schneller wird.
static func _einschwingen(dauer: float) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	var phase := 0.0
	var puls_phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / dauer
		var f := GRUND * lerpf(0.5, 1.0, ease(u, 0.6))
		phase += TAU * f / RATE
		puls_phase += TAU * lerpf(3.0, 16.0, u * u) / RATE
		var hell := lerpf(0.05, 0.55, u)
		var ton := sin(phase) + sin(phase * 2.0) * hell * 0.6 + sin(phase * 3.0) * hell * 0.35 + sin(phase * 5.0) * hell * hell * 0.2
		var puls := 0.65 + 0.35 * sin(puls_phase)
		var huelle := smoothstep(0.0, 0.5, u) * (1.0 - smoothstep(0.93, 1.0, u)) * lerpf(0.4, 1.0, u)
		p[i] = ton * puls * huelle * 0.4
	return p


## Stufe II: tiefer Absturz, Rauschen wie aufreißendes Blech, dann ein schwebender Akkord aus Grundton, Quinte und Oktave.
static func _ueberschwingen(dauer: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	var schlag := _anschlag(dauer, z, 1.6)
	var phase := 0.0
	var tief := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(130.0, 32.0, minf(t / 0.9, 1.0)) / RATE
		var absturz := sin(phase) * exp(-t * 2.2) * 0.9
		var rausch := z.randf_range(-1.0, 1.0)
		tief += (rausch - tief) * 0.08
		var reissen := tief * exp(-t * 3.0) * 1.3
		var akkord := 0.0
		for k in [[1.0, 0.0], [1.5, 0.7], [2.0, 1.1], [3.0, 2.3]]:
			akkord += sin(TAU * GRUND * float(k[0]) * t + float(k[1])) * (0.5 + 0.5 * sin(TAU * (0.8 + float(k[1])) * t))
		akkord *= smoothstep(0.05, 0.4, t) * exp(-t * 0.55) * 0.22
		p[i] = schlag[i] * 0.7 + absturz + reissen + akkord
	return p
