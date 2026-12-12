class_name Kleinklang
extends RefCounted
## Kleine Geräusche der Map, zur Laufzeit gerechnet und zwischengespeichert (wie die Bedienklänge in Klang):
## Tasten des Zahlenpads, Glas, Blech, Geräte. Abgespielt wird über Effekte.klang_bei (Bus „Raum“).

const RATE := Klang.RATE

static var _cache := {}


static func _hole(name: StringName, macher: Callable) -> AudioStreamWAV:
	if not _cache.has(name):
		_cache[name] = macher.call()
	return _cache[name]


## Taste am Zahlenpad: kurzer heller Piep, je Ziffer etwas anders.
static func taste(ziffer := 0) -> AudioStreamWAV:
	return _hole(StringName("taste%d" % ziffer), func(): return _piep(0.07, 880.0 + ziffer * 46.0, 0.22))


## Falscher Code: zwei tiefe Schnarrer.
static func falsch() -> AudioStreamWAV:
	return _hole(&"falsch", func(): return _schnarren(0.42, 120.0))


## Richtiger Code: drei aufsteigende Töne.
static func richtig() -> AudioStreamWAV:
	return _hole(&"richtig", func(): return _folge([660.0, 880.0, 1320.0], 0.11, 0.25))


static func _piep(dauer: float, frequenz: float, staerke: float) -> AudioStreamWAV:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		var t := float(i) / RATE
		var huelle := smoothstep(0.0, 0.004, t) * smoothstep(dauer, dauer - 0.012, t)
		# leicht eckig, wie ein billiger Piezo
		p[i] = signf(sin(TAU * frequenz * t)) * 0.35 * huelle * staerke + sin(TAU * frequenz * t) * 0.65 * huelle * staerke
	return Klang._zu_wav(p)


static func _schnarren(dauer: float, frequenz: float) -> AudioStreamWAV:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		var t := float(i) / RATE
		var an := 1.0 if (t < dauer * 0.42 or t > dauer * 0.55) else 0.0
		var saege := fposmod(t * frequenz, 1.0) * 2.0 - 1.0
		p[i] = saege * 0.28 * an * smoothstep(dauer, dauer - 0.02, t)
	return Klang._zu_wav(Klang._weich(p))


## Töne nacheinander (je „laenge“ Sekunden).
static func _folge(toene: Array, laenge: float, staerke: float) -> AudioStreamWAV:
	var je := int(RATE * laenge)
	var p := PackedFloat32Array()
	p.resize(je * toene.size() + int(RATE * 0.25))
	for k in toene.size():
		var f: float = toene[k]
		for i in je + int(RATE * 0.25):
			var t := float(i) / RATE
			var j := k * je + i
			if j >= p.size():
				break
			p[j] += (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * exp(-t * 9.0) * staerke * smoothstep(0.0, 0.003, t)
	return Klang._zu_wav(Klang._weich(p))


## Glas zerspringt: heller Knack, dann Scherben, die ausklimpern.
static func glas() -> AudioStreamWAV:
	return _hole(&"glas", func():
		var dauer := 0.55
		var n := int(RATE * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		var z := RandomNumberGenerator.new()
		z.seed = 77
		var scherben := []
		for i in 9:
			scherben.append([z.randf_range(0.0, 0.22), z.randf_range(2600.0, 7200.0), z.randf_range(0.25, 0.6)])
		var vor := 0.0
		for i in n:
			var t := float(i) / RATE
			var rausch := z.randf_range(-1.0, 1.0)
			var hoch := rausch - vor   # nur die Höhen des Rauschens
			vor = rausch
			var s := hoch * 0.5 * exp(-t * 38.0)
			for sch: Array in scherben:
				var ts: float = t - sch[0]
				if ts > 0.0:
					s += sin(TAU * sch[1] * ts) * exp(-ts * 26.0) * sch[2] * 0.22
			p[i] = s * smoothstep(0.0, 0.001, t)
		return Klang._zu_wav(p))


## Eine Fensterscheibe zerspringt: harter Knall, dann prasseln die Scherben in Wellen herab und klimpern lange aus.
static func scheibe() -> AudioStreamWAV:
	return _hole(&"scheibe", func():
		var dauer := 1.5
		var n := int(RATE * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		var z := RandomNumberGenerator.new()
		z.seed = 78
		var scherben := []
		for i in 34:
			var wann := z.randf_range(0.0, 0.25) if i < 12 else z.randf_range(0.25, 1.1) * z.randf_range(0.6, 1.0)
			scherben.append([wann, z.randf_range(2200.0, 8200.0), z.randf_range(0.15, 0.5) * (1.0 if i < 12 else 0.6), z.randf_range(18.0, 40.0)])
		var vor := 0.0
		var tief := 0.0
		for i in n:
			var t := float(i) / RATE
			var rausch := z.randf_range(-1.0, 1.0)
			var hoch := rausch - vor
			vor = rausch
			tief = lerpf(tief, rausch, 0.08)
			var s := hoch * 0.7 * exp(-t * 22.0) + tief * 0.9 * exp(-t * 30.0)
			s += hoch * 0.12 * exp(-absf(t - 0.35) * 6.0)          # Prasseln, wenn die Scherben aufschlagen
			for sch: Array in scherben:
				var ts: float = t - sch[0]
				if ts > 0.0 and ts < 0.32:   # danach ist die Scherbe verklungen
					s += sin(TAU * sch[1] * ts) * exp(-ts * sch[3]) * sch[2] * 0.2
			p[i] = clampf(s * smoothstep(0.0, 0.0008, t), -1.0, 1.0)
		return Klang._zu_wav(p))


## Blech scheppert: Dose, die getroffen wird oder aufschlägt.
static func blech() -> AudioStreamWAV:
	return _hole(&"blech", func():
		var dauer := 0.32
		var n := int(RATE * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		var z := RandomNumberGenerator.new()
		z.seed = 5
		for i in n:
			var t := float(i) / RATE
			var s := 0.0
			for f in [1180.0, 1730.0, 2890.0, 4310.0]:
				s += sin(TAU * f * t + sin(TAU * 90.0 * t) * 0.8) * exp(-t * (16.0 + f * 0.004))
			s = s * 0.16 + z.randf_range(-1.0, 1.0) * 0.3 * exp(-t * 90.0)
			p[i] = s * smoothstep(0.0, 0.001, t)
		return Klang._zu_wav(p))


## Glocke: tiefer Schlag mit langem Nachklang (ruft Zombies).
static func glocke() -> AudioStreamWAV:
	return _hole(&"glocke", func():
		var dauer := 2.6
		var rate := RATE / 2
		var n := int(rate * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		for i in n:
			var t := float(i) / rate
			var s := 0.0
			# Teiltöne einer Glocke: Unterton, Prime, Terz, Quinte, Oberton
			for teil: Array in [[0.5, 1.0, 1.1], [1.0, 0.9, 1.6], [1.19, 0.7, 2.2], [1.5, 0.5, 2.8], [2.0, 0.6, 3.4], [2.74, 0.3, 5.0]]:
				s += sin(TAU * 392.0 * teil[0] * t) * teil[1] * exp(-t * teil[2])
			p[i] = s * 0.12 * smoothstep(0.0, 0.002, t) * smoothstep(dauer, dauer - 0.2, t)
		return _halb(p))


## Der Grubenwichtel quiekt: kurzer Ton, der nach oben wegrutscht.
static func quiek() -> AudioStreamWAV:
	return _hole(&"quiek", func():
		var dauer := 0.28
		var n := int(RATE * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		var phase := 0.0
		for i in n:
			var t := float(i) / RATE
			var f := lerpf(900.0, 2300.0, pow(t / dauer, 0.6)) + sin(TAU * 31.0 * t) * 120.0
			phase += TAU * f / RATE
			p[i] = (sin(phase) + 0.35 * sin(phase * 2.0)) * 0.24 * smoothstep(0.0, 0.01, t) * smoothstep(dauer, dauer - 0.06, t)
		return Klang._zu_wav(p))


## Dumpfer Schlag gegen Stahl von innen (Isolierzelle, Spind, Leichensack).
static func schlag() -> AudioStreamWAV:
	return _hole(&"schlag", func():
		var dauer := 0.5
		var n := int(RATE * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		var z := RandomNumberGenerator.new()
		z.seed = 12
		var tief := 0.0
		for i in n:
			var t := float(i) / RATE
			tief = lerpf(tief, z.randf_range(-1.0, 1.0), 0.06)
			var s := sin(TAU * (62.0 + 40.0 * exp(-t * 30.0)) * t) * exp(-t * 11.0) * 0.6
			s += sin(TAU * 148.0 * t) * exp(-t * 16.0) * 0.25 + sin(TAU * 311.0 * t) * exp(-t * 24.0) * 0.12
			s += tief * 1.2 * exp(-t * 30.0)
			p[i] = s * 0.75 * smoothstep(0.0, 0.002, t)
		return Klang._zu_wav(p))


## Spindtür: Blech knarrt auf und schlägt an.
static func spind() -> AudioStreamWAV:
	return _hole(&"spind", func():
		var dauer := 0.6
		var n := int(RATE * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		var z := RandomNumberGenerator.new()
		z.seed = 3
		var phase := 0.0
		for i in n:
			var t := float(i) / RATE
			# Knarren: Sägezahn, dessen Tonhöhe stockend steigt
			var f := 140.0 + 260.0 * t / dauer + sin(TAU * 13.0 * t) * 40.0
			phase += f / RATE
			var knarr := (fposmod(phase, 1.0) * 2.0 - 1.0) * 0.16 * smoothstep(0.0, 0.03, t) * smoothstep(0.42, 0.3, t)
			var ts := t - 0.4
			var anschlag := 0.0
			if ts > 0.0:
				anschlag = (sin(TAU * 520.0 * ts) + sin(TAU * 1370.0 * ts) * 0.6) * exp(-ts * 30.0) * 0.3 + z.randf_range(-1.0, 1.0) * 0.25 * exp(-ts * 80.0)
			p[i] = knarr + anschlag
		return Klang._zu_wav(Klang._weich(p)))


## Schreck: zwei schrille Töne gegeneinander, schnell wieder weg.
static func schreck() -> AudioStreamWAV:
	return _hole(&"schreck", func():
		var dauer := 0.9
		var n := int(RATE * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		for i in n:
			var t := float(i) / RATE
			var s := 0.0
			for f in [587.0, 622.0, 1174.0, 1245.0, 1760.0]:
				s += sin(TAU * f * t + sin(TAU * 6.0 * t) * 0.6)
			p[i] = s * 0.07 * smoothstep(0.0, 0.004, t) * exp(-t * 3.2)
		return Klang._zu_wav(p))


## Dampf zischt (Schleife von einer Sekunde).
static func dampf() -> AudioStreamWAV:
	return _hole(&"dampf", func():
		var n := RATE
		var p := PackedFloat32Array()
		p.resize(n)
		var z := RandomNumberGenerator.new()
		z.seed = 21
		var vor := 0.0
		var band := 0.0
		for i in n:
			var rausch := z.randf_range(-1.0, 1.0)
			var hoch := rausch - vor * 0.85
			vor = rausch
			band = lerpf(band, hoch, 0.5)
			p[i] = band * 0.22 * (0.85 + 0.15 * sin(TAU * 7.0 * float(i) / RATE))
		# Anfang und Ende ineinander blenden, damit die Schleife nicht knackt
		var blende := int(RATE * 0.05)
		for i in blende:
			var f := float(i) / blende
			p[i] = p[i] * f + p[n - blende + i] * (1.0 - f)
		var w := Klang._zu_wav(p.slice(0, n - blende))
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n - blende
		return w)


## Radio: eigene kleine Melodie aus dem Kofferradio (Schleife), dünn und blechern, mit Rauschen darunter.
static func radio() -> AudioStreamWAV:
	return _hole(&"radio", func():
		# Halbtöne über A (220 Hz), -99 = Pause; je Note ein Achtel
		var melodie := [0, 4, 7, 12, 7, 4, 0, -99, 2, 5, 9, 14, 9, 5, 2, -99, 4, 7, 11, 16, 14, 11, 7, 4, 5, 9, 12, 9, 7, 4, 0, -99]
		var bass := [0, 0, -5, -5, 2, 2, -3, -3, 4, 4, -1, -1, 5, 5, 0, 0]
		var achtel := 0.19
		var rate := RATE / 2
		var je := int(rate * achtel)
		var n := je * melodie.size()
		var p := PackedFloat32Array()
		p.resize(n)
		var z := RandomNumberGenerator.new()
		z.seed = 9
		var tief := 0.0
		for i in n:
			var k := int(i / float(je))
			var t := float(i % je) / rate
			var s := 0.0
			var ton: int = melodie[k]
			if ton > -50:
				var f := 220.0 * pow(2.0, ton / 12.0)
				s += signf(sin(TAU * f * t)) * 0.1 * exp(-t * 7.0) + sin(TAU * f * 2.0 * t) * 0.06 * exp(-t * 9.0)
			var fb: float = 110.0 * pow(2.0, int(bass[int(k / 2.0)]) / 12.0)
			s += sin(TAU * fb * (float(i) / rate)) * 0.07
			# Mittelwellen-Klang: Tiefen weg, dazu Rauschen und ein langsames Schwanken des Empfangs
			var rausch := z.randf_range(-1.0, 1.0)
			tief = lerpf(tief, s, 0.02)
			var schwank := 0.75 + 0.25 * sin(TAU * 0.4 * float(i) / rate)
			p[i] = ((s - tief) * schwank + rausch * 0.018) * smoothstep(0.0, 0.002, t)
		var w := _halb(p)
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
		return w)


## Radio geht an oder aus: Knacken des Schalters.
static func knack() -> AudioStreamWAV:
	return _hole(&"knack", func():
		var n := int(RATE * 0.06)
		var p := PackedFloat32Array()
		p.resize(n)
		var z := RandomNumberGenerator.new()
		z.seed = 2
		for i in n:
			var t := float(i) / RATE
			p[i] = (z.randf_range(-1.0, 1.0) * 0.5 + sin(TAU * 1900.0 * t) * 0.4) * exp(-t * 160.0) * 0.6
		return Klang._zu_wav(p))


## Wie Klang._zu_wav, aber mit halber Abtastrate (lange, dumpfe Klänge: halbe Rechenzeit).
static func _halb(proben: PackedFloat32Array) -> AudioStreamWAV:
	var w := Klang._zu_wav(proben)
	w.mix_rate = RATE / 2
	return w


## Die langen Klänge einmal vorab rechnen (beim Laden der Map), damit der erste Glockenschlag nicht ruckelt.
static func vorwaermen() -> void:
	glocke()
	radio()
	dampf()
	glas()
	scheibe()


## Papier raschelt (Zettel aufheben).
static func papier() -> AudioStreamWAV:
	return _hole(&"papier", func():
		var dauer := 0.3
		var n := int(RATE * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		var z := RandomNumberGenerator.new()
		z.seed = 8
		var vor := 0.0
		for i in n:
			var t := float(i) / RATE
			var rausch := z.randf_range(-1.0, 1.0)
			var hoch := rausch - vor
			vor = rausch
			var huelle := (0.5 + 0.5 * sin(TAU * 11.0 * t)) * smoothstep(0.0, 0.03, t) * smoothstep(dauer, dauer - 0.1, t)
			p[i] = hoch * 0.16 * huelle * (1.0 if z.randf() > 0.3 else 0.2)
		return Klang._zu_wav(p))


## Hupe des Gabelstaplers: zwei raue Töne übereinander.
static func hupe() -> AudioStreamWAV:
	return _hole(&"hupe", func():
		var dauer := 0.55
		var n := int(RATE * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		for i in n:
			var t := float(i) / RATE
			var s := 0.0
			for f in [349.0, 440.0]:
				s += fposmod(t * f, 1.0) * 2.0 - 1.0
			p[i] = s * 0.16 * smoothstep(0.0, 0.01, t) * smoothstep(dauer, dauer - 0.04, t)
		return Klang._zu_wav(Klang._weich(p)))


## Dynamo der Kopflampe (Geisterschicht): surrendes Zahnrad mit Ratschen, Schleife von einer halben Sekunde.
static func kurbel() -> AudioStreamWAV:
	return _hole(&"kurbel", func():
		var n := int(RATE * 0.5)
		var p := PackedFloat32Array()
		p.resize(n)
		var z := RandomNumberGenerator.new()
		z.seed = 31
		var weich := 0.0
		for i in n:
			var t := float(i) / RATE
			# Grundton mit Obertönen (ganze Perioden in 0,5 s, damit die Schleife nicht knackt), dazu 24 Zähne je Sekunde
			var surren := sin(TAU * 140.0 * t) * 0.5 + signf(sin(TAU * 280.0 * t)) * 0.12 + sin(TAU * 420.0 * t) * 0.1
			var zahn := fposmod(t * 24.0, 1.0)
			var ratsche := z.randf_range(-1.0, 1.0) * exp(-zahn * 40.0) * 0.6
			weich = lerpf(weich, ratsche, 0.35)
			p[i] = (surren * (0.75 + 0.25 * sin(TAU * 2.0 * t)) * 0.16 + weich * 0.3)
		var w := Klang._zu_wav(p)
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
		return w)


## Flüstern aus dem Nichts (Geisterschicht): gehauchte Silben aus gefiltertem Rauschen, die kommen und gehen.
static func fluestern() -> AudioStreamWAV:
	return _hole(&"fluestern", func():
		var dauer := 1.6
		var rate := RATE / 2
		var n := int(rate * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		var z := RandomNumberGenerator.new()
		z.seed = 47
		var a := 0.0
		var b := 0.0
		# Silben: Beginn, Länge, „Vokal“ (Mittenfrequenz der Färbung)
		var silben := [[0.05, 0.22, 0.32], [0.3, 0.16, 0.18], [0.5, 0.3, 0.26], [0.92, 0.2, 0.14], [1.16, 0.34, 0.3]]
		for i in n:
			var t := float(i) / rate
			var huelle := 0.0
			var farbe := 0.2
			for s: Array in silben:
				var x: float = (t - float(s[0])) / float(s[1])
				if x > 0.0 and x < 1.0:
					huelle = maxf(huelle, sin(PI * x) * (0.6 + 0.4 * sin(PI * x * 3.0)))
					farbe = s[2]
			var r := z.randf_range(-1.0, 1.0)
			a = lerpf(a, r, farbe)          # zwei Tiefpässe: dazwischen bleibt ein gehauchtes Band
			b = lerpf(b, a, farbe * 0.5)
			p[i] = (a - b) * huelle * 0.55
		return _halb(p))


## Das Netz bricht zusammen (Geisterschicht): ein Brummen, das absackt, und ein dumpfer Schlag im Gemäuer.
static func abschalten() -> AudioStreamWAV:
	return _hole(&"abschalten", func():
		var dauer := 2.2
		var rate := RATE / 2
		var n := int(rate * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		var phase := 0.0
		for i in n:
			var t := float(i) / rate
			var f := lerpf(100.0, 24.0, pow(minf(t / 1.6, 1.0), 0.6))
			phase += TAU * f / rate
			var brumm := (sin(phase) * 0.6 + sin(phase * 2.0) * 0.25 + signf(sin(phase * 3.0)) * 0.05) * exp(-t * 1.1)
			var schlag := sin(TAU * 46.0 * t) * exp(-maxf(t - 0.05, 0.0) * 7.0) * smoothstep(0.0, 0.01, t)
			p[i] = (brumm * 0.32 + schlag * 0.4) * smoothstep(dauer, dauer - 0.3, t)
		return _halb(p))


## Prallschild fängt einen Schlag ab: heller Knack, gläsernes Klingen und ein kurzes Sirren, das abfällt.
static func schild_treffer() -> AudioStreamWAV:
	return _hole(&"schild_treffer", func():
		var dauer := 0.5
		var n := int(RATE * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		var z := RandomNumberGenerator.new()
		z.seed = 31
		var vor := 0.0
		var phase := 0.0
		var toene := PackedFloat32Array([1320.0, 1985.0, 2960.0])
		for i in n:
			var t := float(i) / RATE
			var rausch := z.randf_range(-1.0, 1.0)
			var knack := (rausch - vor) * 0.55 * exp(-t * 70.0)
			vor = rausch
			var klingen := 0.0
			for k in 3:
				var f: float = toene[k]
				klingen += sin(TAU * f * t + 0.6 * sin(TAU * 7.0 * t)) * exp(-t * (7.0 + k * 3.0)) / (1.0 + k)
			phase += TAU * lerpf(2400.0, 900.0, minf(t / 0.25, 1.0)) / RATE
			var sirren := sin(phase) * exp(-t * 10.0)
			var koerper := sin(TAU * 260.0 * t) * exp(-t * 22.0)
			p[i] = (knack + klingen * 0.2 + sirren * 0.16 + koerper * 0.22) * smoothstep(0.0, 0.0015, t)
		return Klang._zu_wav(p))


## Prallschild zerbricht: dumpfer Stoß, Scherben, die lange ausklimpern, und ein knisternder Entladungsbogen.
static func schild_bruch() -> AudioStreamWAV:
	return _hole(&"schild_bruch", func():
		var dauer := 1.0
		var n := int(RATE * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		var z := RandomNumberGenerator.new()
		z.seed = 404
		var scherben := []
		for i in 16:
			scherben.append([z.randf_range(0.0, 0.5), z.randf_range(2200.0, 7600.0), z.randf_range(0.2, 0.6)])
		var vor := 0.0
		var phase := 0.0
		var knistern := 0.0
		for i in n:
			var t := float(i) / RATE
			var rausch := z.randf_range(-1.0, 1.0)
			var hoch := rausch - vor
			vor = rausch
			var s := hoch * 0.6 * exp(-t * 20.0)
			for sch: Array in scherben:
				var ts: float = t - sch[0]
				if ts > 0.0:
					s += sin(TAU * sch[1] * ts) * exp(-ts * 18.0) * sch[2] * 0.2
			# Entladung: gleitet von hell nach mittel (nicht tiefer: kein Brummen), mit Knistern darin
			phase += TAU * lerpf(3200.0, 480.0, pow(minf(t / 0.6, 1.0), 0.7)) / RATE
			if z.randf() < 0.004:
				knistern = 1.0
			knistern *= 0.993
			s += sin(phase + 1.5 * sin(TAU * 61.0 * t)) * exp(-t * 3.5) * 0.12
			s += hoch * knistern * 0.35 * exp(-t * 2.5)
			s += sin(TAU * 110.0 * t) * exp(-t * 30.0) * 0.45
			p[i] = s * smoothstep(0.0, 0.001, t) * smoothstep(dauer, dauer - 0.1, t)
		return Klang._zu_wav(p))


## Prallschild lädt: ein Summen, das in Stufen hochsteigt, oben ein heller Doppelton.
static func schild_laden() -> AudioStreamWAV:
	return _hole(&"schild_laden", func():
		var dauer := 1.1
		var n := int(RATE * dauer)
		var p := PackedFloat32Array()
		p.resize(n)
		var phase := 0.0
		for i in n:
			var t := float(i) / RATE
			var steig := minf(t / 0.85, 1.0)
			var f := lerpf(330.0, 1250.0, steig * steig)
			phase += TAU * f / RATE
			var summen := (sin(phase) + 0.35 * sin(phase * 2.0) + 0.15 * sin(phase * 3.0)) * (0.7 + 0.3 * sin(TAU * 14.0 * t))
			var s := summen * smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.82, 0.9, t)) * 0.14
			var ts := t - 0.86
			if ts > 0.0:
				s += (sin(TAU * 1760.0 * ts) + 0.6 * sin(TAU * 2640.0 * ts)) * exp(-ts * 9.0) * 0.18
			p[i] = s
		return Klang._zu_wav(p))
