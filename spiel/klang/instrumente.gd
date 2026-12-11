class_name Instrumente
extends RefCounted
## Klangerzeuger für den Soundtrack (Musikstueck). Jedes Instrument rechnet einen Ton und mischt ihn in einen Puffer
## (PackedFloat32Array mit RATE Proben je Sekunde, wird als Verweis übergeben; Start und Dauer in Sekunden).
## Reine Synthese: Sägezähne mit PolyBLEP gegen Aliasing, Filter als TPT-SVF (bleibt bei jeder Grenzfrequenz stabil),
## FM für E-Piano, Teiltöne für die Glocke, gefiltertes Rauschen für Trommeln und Atem.

const RATE := 32000
const AUSKLANG_MAX := 3.0   ## so lange darf ein Ton über sein Ende hinaus klingen (der Puffer hat dafür Platz)


static func hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


## Bandbegrenzter Sägezahn (PolyBLEP) bei Phase 0 … 1 und Schritt dt je Probe.
static func saege(phase: float, dt: float) -> float:
	var s := 2.0 * phase - 1.0
	if phase < dt:
		var x := phase / dt
		s -= x + x - x * x - 1.0
	elif phase > 1.0 - dt:
		var x := (phase - 1.0) / dt
		s -= x * x + x + x + 1.0
	return s


## Hüllkurve: weich hinein (anschlag), halten bis dauer, dann quadratisch auf null (ausklang).
static func huelle(t: float, anschlag: float, dauer: float, ausklang: float) -> float:
	if t < anschlag:
		var a := sin(t / anschlag * PI * 0.5)
		return a * a
	if t < dauer:
		return 1.0
	var u := clampf((t - dauer) / ausklang, 0.0, 1.0)
	return (1.0 - u) * (1.0 - u)


static func _bereich(p: PackedFloat32Array, start: float, laenge: float) -> Vector2i:
	var i0 := maxi(int(start * RATE), 0)
	return Vector2i(i0, clampi(int(laenge * RATE), 0, p.size() - i0))


## Koeffizienten eines TPT-Filters (Zavalishin) für Grenzfrequenz fc und Dämpfung k (= 1/Güte).
static func _svf(fc: float, k: float) -> Vector3:
	var g := tan(PI * clampf(fc, 20.0, RATE * 0.45) / RATE)
	var a1 := 1.0 / (1.0 + g * (g + k))
	return Vector3(a1, g * a1, g * g * a1)


## Fläche: drei leicht verstimmte Sägezähne durch einen weichen Tiefpass, der langsam atmet. hell 0 … 1 öffnet ihn.
static func flaeche(p: PackedFloat32Array, start: float, dauer: float, midi: float, staerke: float, hell := 0.4,
		anschlag := 1.2, ausklang := 1.8) -> void:
	var f := hz(midi)
	var b := _bereich(p, start, dauer + ausklang)
	var z := RandomNumberGenerator.new()
	z.seed = int(midi * 977.0 + start * 31.0)
	var d0 := f * 0.9954 / RATE
	var d1 := f / RATE
	var d2 := f * 1.0049 / RATE
	var ph0 := z.randf()
	var ph1 := z.randf()
	var ph2 := z.randf()
	var lfo := z.randf() * TAU
	var basis := minf(f * (1.4 + hell * 4.0) + 120.0, 9000.0)
	var c := Vector3.ZERO
	var ic1 := 0.0
	var ic2 := 0.0
	for i in b.y:
		var t := float(i) / RATE
		if i % 16 == 0:
			c = _svf(basis * (1.0 + 0.3 * sin(TAU * 0.09 * t + lfo)), 1.1)
		ph0 += d0
		if ph0 >= 1.0:
			ph0 -= 1.0
		ph1 += d1
		if ph1 >= 1.0:
			ph1 -= 1.0
		ph2 += d2
		if ph2 >= 1.0:
			ph2 -= 1.0
		var x := (saege(ph0, d0) + saege(ph1, d1) + saege(ph2, d2)) * 0.33
		var v3 := x - ic2
		var v1 := c.x * ic1 + c.y * v3
		var v2 := ic2 + c.y * ic1 + c.z * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		p[b.x + i] += v2 * huelle(t, anschlag, dauer, ausklang) * staerke


## Tiefer Grundton: Sinus mit etwas Oberton, schwillt langsam an.
static func tief(p: PackedFloat32Array, start: float, dauer: float, midi: float, staerke: float, anschlag := 0.8,
		ausklang := 1.5) -> void:
	var f := hz(midi)
	var b := _bereich(p, start, dauer + ausklang)
	for i in b.y:
		var t := float(i) / RATE
		var w := TAU * f * t
		p[b.x + i] += (sin(w) + 0.22 * sin(2.0 * w) + 0.06 * sin(3.0 * w)) * huelle(t, anschlag, dauer, ausklang) * staerke


## E-Piano (FM): runder Ton mit kurzem Glanz beim Anschlag, zwei leicht verstimmte Stimmen für etwas Breite.
static func epiano(p: PackedFloat32Array, start: float, dauer: float, midi: float, staerke: float) -> void:
	var f := hz(midi)
	var ausklang := 1.4
	var b := _bereich(p, start, dauer + ausklang)
	var glanz := 0.1 if f * 14.0 < RATE * 0.45 else 0.0
	for i in b.y:
		var t := float(i) / RATE
		var index := 2.0 * exp(-t * 4.5) + 0.3
		var w := TAU * f * t
		var w2 := w * 1.0021
		var ton := (sin(w + index * sin(w)) + sin(w2 + index * sin(w2))) * 0.5
		ton += sin(w * 14.0) * exp(-t * 28.0) * glanz
		var a := minf(t / 0.004, 1.0) * exp(-t * 0.9) * huelle(t, 0.0, dauer, ausklang)
		p[b.x + i] += ton * a * staerke


## Glocke: unharmonische Teiltöne (Summton, Prime, kleine Terz, Quinte, Oktave …), jeder Teilton als Paar mit
## leichter Schwebung, die hohen klingen schneller ab.
const GLOCKE := [[0.5, 0.4, 0.3], [1.0, 1.0, 0.55], [1.19, 0.55, 0.8], [1.5, 0.35, 1.1], [2.0, 0.6, 1.4],
	[2.52, 0.25, 2.0], [2.66, 0.22, 2.3], [3.01, 0.16, 3.0], [4.07, 0.1, 4.2]]


static func glocke(p: PackedFloat32Array, start: float, midi: float, staerke: float, laenge := 6.0) -> void:
	var f := hz(midi)
	var b := _bereich(p, start, laenge)
	var teile: Array[Vector3] = []
	for g: Array in GLOCKE:
		if f * float(g[0]) < RATE * 0.45:
			teile.append(Vector3(TAU * f * float(g[0]), float(g[1]), float(g[2])))
	for i in b.y:
		var t := float(i) / RATE
		var x := 0.0
		for v in teile:
			x += (sin(v.x * t) + sin(v.x * 1.0013 * t)) * v.y * exp(-t * v.z)
		var a := minf(t / 0.002, 1.0) * clampf((laenge - t) / 0.6, 0.0, 1.0)
		p[b.x + i] += x * 0.25 * a * staerke


## Bass: Sägezahn und Sinus durch einen Tiefpass, der beim Anschlag kurz aufgeht (Zupfen), leicht angezerrt.
static func bass(p: PackedFloat32Array, start: float, dauer: float, midi: float, staerke: float) -> void:
	var f := hz(midi)
	var ausklang := 0.06
	var b := _bereich(p, start, dauer + ausklang)
	var d := f / RATE
	var ph := 0.0
	var ic1 := 0.0
	var ic2 := 0.0
	var c := Vector3.ZERO
	for i in b.y:
		var t := float(i) / RATE
		if i % 8 == 0:
			c = _svf(f * 1.5 + 90.0 + 1300.0 * staerke * exp(-t * 16.0), 0.75)
		ph += d
		if ph >= 1.0:
			ph -= 1.0
		var x := saege(ph, d) * 0.7 + sin(TAU * ph) * 0.6
		var v3 := x - ic2
		var v1 := c.x * ic1 + c.y * v3
		var v2 := ic2 + c.y * ic1 + c.z * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		var a := minf(t / 0.003, 1.0) * huelle(t, 0.0, dauer, ausklang)
		p[b.x + i] += tanh(v2 * 1.8) * a * staerke


## Herzschlag: zwei dumpfe Schläge kurz hintereinander.
static func herz(p: PackedFloat32Array, start: float, staerke: float) -> void:
	for schlag: Vector2 in [Vector2(0.0, 1.0), Vector2(0.22, 0.7)]:
		var b := _bereich(p, start + schlag.x, 0.4)
		var ph := 0.0
		for i in b.y:
			var t := float(i) / RATE
			ph += TAU * (46.0 + 40.0 * exp(-t * 24.0)) / RATE
			# Grundschlag plus ein kurzer, höherer Anteil (die Klappe), damit man ihn auch ohne Bassboxen hört
			var x := sin(ph) * exp(-t * 12.0) + 0.45 * sin(2.0 * ph) * exp(-t * 26.0) + 0.2 * sin(3.0 * ph) * exp(-t * 40.0)
			p[b.x + i] += x * minf(t / 0.004, 1.0) * schlag.y * staerke


## Ticken wie eine Uhr: kurzer, heller Klick (hz: Tonhöhe, Tick und Tack verschieden).
static func tick(p: PackedFloat32Array, start: float, staerke: float, hz := 2900.0) -> void:
	var b := _bereich(p, start, 0.05)
	var z := RandomNumberGenerator.new()
	z.seed = int(start * 1000.0)
	for i in b.y:
		var t := float(i) / RATE
		p[b.x + i] += (sin(TAU * hz * t) * exp(-t * 170.0) + z.randf_range(-1.0, 1.0) * exp(-t * 420.0) * 0.35) * staerke


## Kick: Sinus, der von oben in die Tiefe fällt, mit Klick am Anfang, angezerrt.
static func kick(p: PackedFloat32Array, start: float, staerke: float) -> void:
	var b := _bereich(p, start, 0.5)
	var z := RandomNumberGenerator.new()
	z.seed = 11
	var ph := 0.0
	for i in b.y:
		var t := float(i) / RATE
		ph += TAU * (52.0 + 110.0 * exp(-t * 32.0)) / RATE
		var x := sin(ph) * exp(-t * 9.0) + z.randf_range(-1.0, 1.0) * exp(-t * 420.0) * 0.15
		p[b.x + i] += tanh(x * 2.2) * 1.03 * clampf((0.5 - t) / 0.05, 0.0, 1.0) * staerke


## Metallschlag statt Snare: Rauschen im Bandpass, kurzer Körper und klingende Blechmoden (Industrie).
const BLECH_MODEN := [540.0, 811.0, 1187.0, 1690.0, 2410.0]


static func schlag(p: PackedFloat32Array, start: float, staerke: float) -> void:
	var b := _bereich(p, start, 0.55)
	var z := RandomNumberGenerator.new()
	z.seed = 23
	var c := _svf(1900.0, 1.3)
	var ic1 := 0.0
	var ic2 := 0.0
	for i in b.y:
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		var v3 := r - ic2
		var v1 := c.x * ic1 + c.y * v3
		var v2 := ic2 + c.y * ic1 + c.z * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		var x := v1 * 1.3 * exp(-t * 15.0) + sin(TAU * 185.0 * t) * exp(-t * 28.0) * 0.6
		var moden := 0.0
		for m: float in BLECH_MODEN:
			moden += sin(TAU * m * t)
		x += moden * exp(-t * 11.0) * 0.07 + r * exp(-t * 90.0) * 0.25
		p[b.x + i] += x * minf(t / 0.001, 1.0) * clampf((0.55 - t) / 0.05, 0.0, 1.0) * staerke


## Hi-Hat: Rauschen durch einen Hochpass, geschlossen kurz, offen länger.
static func hut(p: PackedFloat32Array, start: float, staerke: float, offen := false) -> void:
	var laenge := 0.4 if offen else 0.08
	var abklingen := 10.0 if offen else 65.0
	var b := _bereich(p, start, laenge)
	var z := RandomNumberGenerator.new()
	z.seed = int(start * 7919.0)
	var c := _svf(7200.0, 1.2)
	var ic1 := 0.0
	var ic2 := 0.0
	for i in b.y:
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		var v3 := r - ic2
		var v1 := c.x * ic1 + c.y * v3
		var v2 := ic2 + c.y * ic1 + c.z * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		var hoch := r - 1.2 * v1 - v2
		p[b.x + i] += hoch * exp(-t * abklingen) * clampf((laenge - t) / 0.02, 0.0, 1.0) * staerke


## Große Trommel (Taiko, Tom): gestimmter Sinus mit Tonhöhenfall und dumpfem Fell.
static func trommel(p: PackedFloat32Array, start: float, grund_hz: float, staerke: float, laenge := 0.9) -> void:
	var b := _bereich(p, start, laenge)
	var z := RandomNumberGenerator.new()
	z.seed = int(grund_hz * 13.0)
	var ph := 0.0
	var fell := 0.0
	for i in b.y:
		var t := float(i) / RATE
		ph += TAU * grund_hz * (1.0 + 0.6 * exp(-t * 18.0)) / RATE
		fell += (z.randf_range(-1.0, 1.0) - fell) * 0.06
		var x := sin(ph) * exp(-t * 4.5) + fell * exp(-t * 22.0) * 1.6 + z.randf_range(-1.0, 1.0) * exp(-t * 140.0) * 0.15
		p[b.x + i] += tanh(x * 1.5) * clampf((laenge - t) / 0.08, 0.0, 1.0) * staerke


## Amboss: kurzer, heller Metallklang auf Nebenschlägen.
const AMBOSS_MODEN := [Vector3(1270.0, 1.0, 18.0), Vector3(1953.0, 0.7, 22.0), Vector3(2731.0, 0.5, 26.0), Vector3(3304.0, 0.35, 30.0)]


static func amboss(p: PackedFloat32Array, start: float, staerke: float) -> void:
	var b := _bereich(p, start, 0.3)
	var z := RandomNumberGenerator.new()
	z.seed = 31
	for i in b.y:
		var t := float(i) / RATE
		var x := z.randf_range(-1.0, 1.0) * exp(-t * 300.0) * 0.3
		for m: Vector3 in AMBOSS_MODEN:
			x += sin(TAU * m.x * t) * m.y * exp(-t * m.z)
		p[b.x + i] += x * 0.4 * clampf((0.3 - t) / 0.03, 0.0, 1.0) * staerke


## Streicher: vier verstimmte Sägezähne mit spätem Vibrato, Tief- und Hochpass; tremolo (Hz) lässt den Bogen
## schnell wechseln (0 = gestrichen).
## glanz hebt den Tiefpass (am Steg gestrichen: glasig), tief_hz ist der Hochpass.
static func streicher(p: PackedFloat32Array, start: float, dauer: float, midi: float, staerke: float, tremolo := 12.8,
		anschlag := 0.25, ausklang := 0.5, glanz := 5.0, tief_hz := 180.0) -> void:
	var f := hz(midi)
	var b := _bereich(p, start, dauer + ausklang)
	var z := RandomNumberGenerator.new()
	z.seed = int(midi * 131.0 + start * 17.0)
	var verstimmt := [0.9973, 0.9991, 1.0009, 1.0027]
	var ph := [z.randf(), z.randf(), z.randf(), z.randf()]
	var c := _svf(minf(f * glanz + 400.0, 9000.0), 1.0)
	var ic1 := 0.0
	var ic2 := 0.0
	var tief_a := 1.0 - exp(-TAU * tief_hz / RATE)
	var tiefpass := 0.0
	var p0: float = ph[0]
	var p1: float = ph[1]
	var p2: float = ph[2]
	var p3: float = ph[3]
	var v0: float = verstimmt[0]
	var vv1: float = verstimmt[1]
	var vv2: float = verstimmt[2]
	var vv3: float = verstimmt[3]
	for i in b.y:
		var t := float(i) / RATE
		var vib := 1.0 + 0.003 * sin(TAU * 5.3 * t) * smoothstep(0.2, 0.7, t)
		var d := f * vib / RATE
		p0 = fposmod(p0 + d * v0, 1.0)
		p1 = fposmod(p1 + d * vv1, 1.0)
		p2 = fposmod(p2 + d * vv2, 1.0)
		p3 = fposmod(p3 + d * vv3, 1.0)
		var x := (saege(p0, d) + saege(p1, d) + saege(p2, d) + saege(p3, d)) * 0.25
		var v3 := x - ic2
		var v1 := c.x * ic1 + c.y * v3
		var v2 := ic2 + c.y * ic1 + c.z * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		tiefpass += (v2 - tiefpass) * tief_a
		var bogen := 1.0
		if tremolo > 0.0:
			bogen = 0.45 + 0.55 * pow(absf(sin(PI * tremolo * t)), 0.6)
		p[b.x + i] += (v2 - tiefpass) * bogen * huelle(t, anschlag, dauer, ausklang) * staerke


## Gezupfter hoher Ton (Ostinato): Sägezahn, Filter schließt schnell.
static func zupf(p: PackedFloat32Array, start: float, midi: float, staerke: float, laenge := 0.22) -> void:
	var f := hz(midi)
	var b := _bereich(p, start, laenge)
	var d := f / RATE
	var ph := 0.0
	var ic1 := 0.0
	var ic2 := 0.0
	var c := Vector3.ZERO
	for i in b.y:
		var t := float(i) / RATE
		if i % 8 == 0:
			c = _svf(f * 1.2 + 3200.0 * exp(-t * 32.0), 0.9)
		ph += d
		if ph >= 1.0:
			ph -= 1.0
		var x := saege(ph, d)
		var v3 := x - ic2
		var v1 := c.x * ic1 + c.y * v3
		var v2 := ic2 + c.y * ic1 + c.z * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		p[b.x + i] += v2 * minf(t / 0.002, 1.0) * exp(-t * 13.0) * clampf((laenge - t) / 0.03, 0.0, 1.0) * staerke


## Blech: Stoß aus drei Sägezähnen, der Filter reißt auf und schließt wieder, angezerrt wie ein schweres Horn.
static func blech(p: PackedFloat32Array, start: float, dauer: float, midi: float, staerke: float) -> void:
	var f := hz(midi)
	var ausklang := 0.2
	var b := _bereich(p, start, dauer + ausklang)
	var d0 := f * 0.996 / RATE
	var d1 := f / RATE
	var d2 := f * 1.004 / RATE
	var ph0 := 0.1
	var ph1 := 0.5
	var ph2 := 0.8
	var ic1 := 0.0
	var ic2 := 0.0
	var c := Vector3.ZERO
	for i in b.y:
		var t := float(i) / RATE
		if i % 8 == 0:
			c = _svf(f + 2600.0 * (1.0 - exp(-t * 45.0)) * (0.3 + 0.7 * exp(-t * 3.0)), 0.9)
		ph0 += d0
		if ph0 >= 1.0:
			ph0 -= 1.0
		ph1 += d1
		if ph1 >= 1.0:
			ph1 -= 1.0
		ph2 += d2
		if ph2 >= 1.0:
			ph2 -= 1.0
		var x := (saege(ph0, d0) + saege(ph1, d1) + saege(ph2, d2)) * 0.33
		var v3 := x - ic2
		var v1 := c.x * ic1 + c.y * v3
		var v2 := ic2 + c.y * ic1 + c.z * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		p[b.x + i] += tanh(v2 * 2.5) * huelle(t, 0.025, dauer, ausklang) * staerke


## Chor auf „Aah“: zwei Stimmen mit eigenem Vibrato durch drei Formantfilter.
const FORMANTEN := [Vector3(720.0, 1.0, 0.16), Vector3(1150.0, 0.55, 0.11), Vector3(2750.0, 0.25, 0.08)]   ## Hz, Anteil, k


static func chor(p: PackedFloat32Array, start: float, dauer: float, midi: float, staerke: float) -> void:
	var f := hz(midi)
	var ausklang := 0.9
	var b := _bereich(p, start, dauer + ausklang)
	var cs: Array[Vector3] = []
	for fo: Vector3 in FORMANTEN:
		cs.append(_svf(fo.x, fo.z))
	var c0 := cs[0]
	var c1 := cs[1]
	var c2 := cs[2]
	var k0: float = FORMANTEN[0].z
	var k1: float = FORMANTEN[1].z
	var k2: float = FORMANTEN[2].z
	var a0: float = FORMANTEN[0].y
	var a1: float = FORMANTEN[1].y
	var a2: float = FORMANTEN[2].y
	var s0 := 0.0
	var s1 := 0.0
	var s2 := 0.0
	var s3 := 0.0
	var s4 := 0.0
	var s5 := 0.0
	var ph0 := 0.0
	var ph1 := 0.37
	for i in b.y:
		var t := float(i) / RATE
		var d0 := f * 0.9975 * (1.0 + 0.004 * sin(TAU * 5.1 * t)) / RATE
		var d1 := f * 1.0025 * (1.0 + 0.004 * sin(TAU * 5.7 * t + 1.3)) / RATE
		ph0 += d0
		if ph0 >= 1.0:
			ph0 -= 1.0
		ph1 += d1
		if ph1 >= 1.0:
			ph1 -= 1.0
		var x := (saege(ph0, d0) + saege(ph1, d1)) * 0.5
		# drei Bandpässe (TPT, Bandausgang mal k = Verstärkung 1 in der Mitte)
		var v3 := x - s1
		var v1 := c0.x * s0 + c0.y * v3
		var v2 := s1 + c0.y * s0 + c0.z * v3
		s0 = 2.0 * v1 - s0
		s1 = 2.0 * v2 - s1
		var y := v1 * k0 * a0
		v3 = x - s3
		v1 = c1.x * s2 + c1.y * v3
		v2 = s3 + c1.y * s2 + c1.z * v3
		s2 = 2.0 * v1 - s2
		s3 = 2.0 * v2 - s3
		y += v1 * k1 * a1
		v3 = x - s5
		v1 = c2.x * s4 + c2.y * v3
		v2 = s5 + c2.y * s4 + c2.z * v3
		s4 = 2.0 * v1 - s4
		s5 = 2.0 * v2 - s5
		y += v1 * k2 * a2
		p[b.x + i] += y * huelle(t, 0.5, dauer, ausklang) * staerke


## Atem des Bunkers: Rauschen im wandernden Bandpass, schwillt an und ab (von_hz → bis_hz in der Mitte → von_hz).
## steigend: der Filter läuft nur nach oben und es wird bis zum Ende lauter (Anlauf auf den nächsten Takt).
static func atem(p: PackedFloat32Array, start: float, dauer: float, staerke: float, von_hz: float, bis_hz: float,
		steigend := false) -> void:
	var b := _bereich(p, start, dauer)
	var z := RandomNumberGenerator.new()
	z.seed = int(start * 101.0 + von_hz)
	var ic1 := 0.0
	var ic2 := 0.0
	var c := Vector3.ZERO
	for i in b.y:
		var t := float(i) / RATE
		var u := t / dauer
		var form := u * u * u if steigend else sin(PI * u)
		if i % 16 == 0:
			c = _svf(lerpf(von_hz, bis_hz, form if not steigend else u * u), 0.5)
		var v3 := z.randf_range(-1.0, 1.0) - ic2
		var v1 := c.x * ic1 + c.y * v3
		var v2 := ic2 + c.y * ic1 + c.z * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		var a := form * form if not steigend else form * clampf((dauer - t) / 0.03, 0.0, 1.0)
		p[b.x + i] += v1 * 0.5 * a * staerke


## Tiefer Einschlag: Sinus, der weit nach unten fällt, mit Druck.
static func einschlag(p: PackedFloat32Array, start: float, staerke: float, laenge := 3.0) -> void:
	var b := _bereich(p, start, laenge)
	var ph := 0.0
	for i in b.y:
		var t := float(i) / RATE
		ph += TAU * (28.0 + 55.0 * exp(-t * 3.0)) / RATE
		var x := sin(ph) * exp(-t * 1.6) * minf(t / 0.003, 1.0)
		p[b.x + i] += tanh(x * 2.0) * clampf((laenge - t) / 0.3, 0.0, 1.0) * staerke


## Glas: hoher, reiner Ton, der langsam an- und abschwillt und leicht zittert (unheimlich, zu zweit eine kleine Sekunde).
static func glas(p: PackedFloat32Array, start: float, dauer: float, midi: float, staerke: float) -> void:
	var f := hz(midi)
	var b := _bereich(p, start, dauer)
	var ph := 0.0
	for i in b.y:
		var t := float(i) / RATE
		var u := t / dauer
		ph += TAU * f * (1.0 + 0.002 * sin(TAU * 4.7 * t)) / RATE
		var a := sin(PI * u)
		p[b.x + i] += (sin(ph) + 0.08 * sin(3.0 * ph)) * a * a * staerke


## Gestrichenes Blech: Rauschen regt fünf unharmonische Eigentöne an, schwillt an und ab (wie ein Bogen am Geländer).
## gleiten: so viel steigt die Tonhöhe bis zum Ende (Faktor, 1 = gar nicht).
static func blechstreichen(p: PackedFloat32Array, start: float, dauer: float, grund_hz: float, staerke: float, gleiten := 1.0) -> void:
	var b := _bereich(p, start, dauer)
	var z := RandomNumberGenerator.new()
	z.seed = int(grund_hz * 7.0 + start * 3.0)
	var moden := [1.0, 1.47, 2.09, 2.83, 3.71]
	var s1 := PackedFloat32Array([0, 0, 0, 0, 0])
	var s2 := PackedFloat32Array([0, 0, 0, 0, 0])
	var cs: Array[Vector3] = []
	cs.resize(5)
	var rau := 0.0
	for i in b.y:
		var t := float(i) / RATE
		var u := t / dauer
		if i % 32 == 0:
			for k in 5:
				cs[k] = _svf(grund_hz * float(moden[k]) * lerpf(1.0, gleiten, u), 0.012 + 0.004 * k)
		rau += (z.randf_range(-1.0, 1.0) - rau) * 0.3
		var y := 0.0
		for k in 5:
			var c := cs[k]
			var v3 := rau - s2[k]
			var v1 := c.x * s1[k] + c.y * v3
			var v2 := s2[k] + c.y * s1[k] + c.z * v3
			s1[k] = 2.0 * v1 - s1[k]
			s2[k] = 2.0 * v2 - s2[k]
			y += v1 / (1.0 + k * 0.5)
		var a := sin(PI * u)
		p[b.x + i] += y * 0.02 * a * a * staerke


## Flüstern: Rauschen durch Formantfilter, der Vokal wandert von „u“ nach „a“ und zurück (Chor ohne Ton).
static func fluestern(p: PackedFloat32Array, start: float, dauer: float, staerke: float) -> void:
	var b := _bereich(p, start, dauer)
	var z := RandomNumberGenerator.new()
	z.seed = int(start * 13.0) + 5
	var s := PackedFloat32Array([0, 0, 0, 0, 0, 0])
	var c0 := Vector3.ZERO
	var c1 := Vector3.ZERO
	for i in b.y:
		var t := float(i) / RATE
		var u := t / dauer
		var vokal := sin(PI * u)
		if i % 32 == 0:
			c0 = _svf(lerpf(320.0, 750.0, vokal), 0.15)
			c1 = _svf(lerpf(800.0, 1200.0, vokal), 0.12)
		var x := z.randf_range(-1.0, 1.0) * (0.7 + 0.3 * sin(TAU * 7.0 * t))
		var v3 := x - s[1]
		var v1 := c0.x * s[0] + c0.y * v3
		var v2 := s[1] + c0.y * s[0] + c0.z * v3
		s[0] = 2.0 * v1 - s[0]
		s[1] = 2.0 * v2 - s[1]
		var y := v1 * 0.15
		v3 = x - s[3]
		v1 = c1.x * s[2] + c1.y * v3
		v2 = s[3] + c1.y * s[2] + c1.z * v3
		s[2] = 2.0 * v1 - s[2]
		s[3] = 2.0 * v2 - s[3]
		y += v1 * 0.1
		var a := sin(PI * u)
		p[b.x + i] += y * a * a * staerke


## Becken: langes, helles Rauschen mit Metallglanz (Crash auf der Eins).
static func becken(p: PackedFloat32Array, start: float, staerke: float, laenge := 2.2) -> void:
	var b := _bereich(p, start, laenge)
	var z := RandomNumberGenerator.new()
	z.seed = int(start * 977.0) + 3
	var c := _svf(5200.0, 1.0)
	var ic1 := 0.0
	var ic2 := 0.0
	for i in b.y:
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		var v3 := r - ic2
		var v1 := c.x * ic1 + c.y * v3
		var v2 := ic2 + c.y * ic1 + c.z * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		var hoch := r - v1 - v2
		var glanz := sin(TAU * 3170.0 * t) * 0.15 + sin(TAU * 4630.0 * t) * 0.1
		p[b.x + i] += (hoch + glanz * exp(-t * 3.0)) * exp(-t * 2.2) * minf(t / 0.001, 1.0) \
			* clampf((laenge - t) / 0.2, 0.0, 1.0) * staerke


## Dauerton für Schleifen: Sinus (mit etwas Oberton) über den ganzen Puffer, Frequenz und Schwebung auf die Länge
## gerundet, damit die Schleife ohne Naht weiterläuft. schweben: Hz zwischen den beiden Stimmen (ungefähr).
## obertoene: Anteil der 2. bis 5. Teiltöne (0 = fast reiner Sinus, 1 = wie eine Orgel, hörbar auch auf kleinen Boxen).
static func dauerton(p: PackedFloat32Array, n: int, ton_hz: float, staerke: float, schweben := 0.1, atmen := 0.3,
		obertoene := 0.0) -> void:
	var laenge := float(n) / RATE
	var f := maxf(roundf(ton_hz * laenge), 1.0) / laenge
	var f2 := f + maxf(roundf(schweben * laenge), 1.0) / laenge
	var welle := maxf(roundf(laenge / 20.0), 1.0) / laenge   # ein Atemzug etwa alle 20 s
	for i in mini(n, p.size()):
		var t := float(i) / RATE
		var a := (1.0 - atmen) + atmen * sin(TAU * welle * t + ton_hz)
		var w := TAU * f * t
		var x := sin(w) + 0.7 * sin(TAU * f2 * t) + 0.2 * sin(2.0 * w)
		if obertoene > 0.0:
			x += obertoene * (0.5 * sin(2.0 * w) + 0.32 * sin(3.0 * w) + 0.18 * sin(4.0 * w) + 0.1 * sin(5.0 * w))
		p[i] += x * 0.5 * a * staerke
