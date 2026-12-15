class_name Anzugklang
extends RefCounted
## Klänge des Anzugraums (Anzuggerüst, Drohnen-Dock, Prüfstrecke), einmal gebacken (klang/backen.gd -- anzug) wie die
## Klänge der Stationsmaschinen. Kurze Bausteine, aus denen das Gerüst seine Show zusammensetzt:
##   servo      – ein Werkzeugarm fährt aus: Getriebe läuft hoch, hält, läuft aus
##   schweissen – Lichtbogen: es brät und knistert, hell und trocken
##   schrauber  – Schlagschrauber: kurzes Rattern, das Moment schlägt an
##   riegel     – Klammer greift: Schlag auf Stahl, Druckluft entweicht
##   fertig     – Freigabe: Riegel fällt, zwei helle Töne
##   erkannt    – jemand tritt ins Gerüst: ein leiser, steigender Ton
##   schub      – Probelauf der Schubdüsen: Zündschlag, dann faucht der Strahl und reißt ab
##   drohne     – die Schulterdrohne hebt ab: zwei Rotoren laufen hoch und pendeln sich ein
##   duese      – Schubdüsen am Anzug (Mark II): kurzer Zündschlag, ein heller Strahl reißt sofort wieder ab
##   stampfer   – Landung mit Schubdüsen: schwerer Schlag in den Boden, Blech scheppert, Druck rollt aus
##   drohnenschuss – Schuss der Schulterdrohne (Mark III): trockener, heller Schlag mit kurzem Zischen
##   drohnenbefehl – sie nimmt den Angriffsbefehl an: zwei schnelle steigende Töne, die Rotoren heulen auf
##   kuppel     – Schildkuppel (Mark IV): ein Feld schlägt auf, summt fünf Sekunden und bricht mit einem Knacken zusammen
##   ueberladung – Überladung (Mark V): ein Heulen steigt, dann schlägt es dumpf durch und brennt nach
##   ueberladung_ende – sie reißt ab: fallender Ton, Relais klackt
##   tor        – Lichtschranke: ein kurzer Ton
##   ziel       – Zeit gestoppt: zwei helle Töne, der zweite höher

const RATE := Bahnklang.RATE
## Art → Länge in Sekunden
const ARTEN := {"servo": 0.9, "schweissen": 0.55, "schrauber": 0.5, "riegel": 0.7, "fertig": 1.1, "erkannt": 0.5,
	"schub": 2.2, "drohne": 1.6, "duese": 0.55, "stampfer": 1.2, "kuppel": 5.3, "ueberladung": 2.4, "ueberladung_ende": 0.9, "drohnenschuss": 0.22, "drohnenbefehl": 0.7, "tor": 0.18, "ziel": 0.6,
	"schild_auf": 0.4, "schild_treffer": 0.35, "schild_perfekt": 0.9, "schild_leer": 1.3}


static func pfad(art: String) -> String:
	return Stimme.ORDNER + "anzug_%s.wav" % art


## Gebacken; fehlt die Datei, wird der Klang hier gerechnet.
static func klang(art: String) -> AudioStream:
	var strom := Klang.datei_unter(pfad(art))
	if strom == null:
		strom = Klang._hole(StringName("anzug_" + art), func(): return rechnen(art))
	return strom


static func rechnen(art: String) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = hash("anzug_" + art)
	var dauer: float = ARTEN.get(art, 0.5)
	var p := PackedFloat32Array()
	p.resize(int(RATE * dauer))
	match art:
		"servo":
			_servo(p, z, dauer)
		"schweissen":
			_schweissen(p, z, dauer)
		"schrauber":
			_schrauber(p, z, dauer)
		"riegel":
			_riegel(p, z, dauer)
		"fertig":
			_fertig(p, z, dauer)
		"erkannt":
			_erkannt(p, dauer)
		"schub":
			_schub(p, z, dauer)
		"drohne":
			_drohne(p, dauer)
		"drohnenschuss":
			Bahnklang._stoss(p, 0.0, 240.0, 0.9, 60.0, z)
			Bahnklang._blech(p, 0.0, 2100.0, 0.25, 55.0)
			var a := 0.0
			for i in p.size():
				var t := float(i) / RATE
				a += (z.randf_range(-1.0, 1.0) - a) * 0.9
				p[i] += a * 0.5 * exp(-t * 38.0)
		"drohnenbefehl":
			_ton(p, 0.0, 1318.5, 0.09)
			_ton(p, 0.1, 1760.0, 0.12)
			var phase := 0.0
			for i in p.size():
				var t := float(i) / RATE
				phase += lerpf(180.0, 420.0, smoothstep(0.15, dauer, t)) / RATE
				p[i] += (sin(TAU * phase) * 0.3 + sin(TAU * phase * 2.02) * 0.2) * smoothstep(0.15, 0.3, t) * (1.0 - smoothstep(dauer - 0.2, dauer, t))
		"kuppel":
			Bahnklang._stoss(p, 0.0, 60.0, 1.0, 9.0, z)
			var ph := 0.0
			var rausch := 0.0
			for i in p.size():
				var t := float(i) / RATE
				var auf := smoothstep(0.0, 0.3, t)
				ph += lerpf(40.0, 118.0, auf) / RATE
				var steht := auf * (1.0 - smoothstep(4.9, 5.1, t))
				var zittern := 1.0 if t < 4.0 else 0.7 + 0.3 * signf(sin(TAU * 19.0 * t))
				rausch += (z.randf_range(-1.0, 1.0) - rausch) * 0.5
				p[i] += (sin(TAU * ph) * 0.4 + sin(TAU * ph * 2.01) * 0.22 + sin(TAU * ph * 5.03) * 0.08 * (0.6 + 0.4 * sin(TAU * 3.1 * t))
					+ rausch * 0.05 + sin(TAU * lerpf(300.0, 1500.0, auf) * t) * 0.3 * (1.0 - smoothstep(0.0, 0.35, t))) * steht * zittern
			Bahnklang._stoss(p, 5.0, 180.0, 0.7, 40.0, z)
			Bahnklang._blech(p, 5.0, 1700.0, 0.2, 30.0)
		"ueberladung":
			var ph := 0.0
			var r := 0.0
			var r2 := 0.0
			for i in p.size():
				var t := float(i) / RATE
				ph += lerpf(90.0, 880.0, pow(clampf(t / 0.7, 0.0, 1.0), 2.0)) / RATE
				var heulen := (sin(TAU * ph) * 0.4 + sin(TAU * ph * 1.5) * 0.2) * smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.66, 0.74, t))
				r += (z.randf_range(-1.0, 1.0) - r) * 0.5
				r2 += (r - r2) * 0.03
				var feuer := (r - r2) * 0.5 * smoothstep(0.7, 0.8, t) * pow(maxf(1.0 - (t - 0.7) / (dauer - 0.7), 0.0), 1.5)
				p[i] += heulen + feuer + r2 * 2.0 * smoothstep(0.7, 0.75, t) * exp(-(t - 0.7) * 3.0)
			Bahnklang._stoss(p, 0.7, 48.0, 1.2, 6.0, z)
			Bahnklang._blech(p, 0.72, 230.0, 0.3, 8.0)
		"ueberladung_ende":
			var ph2 := 0.0
			for i in p.size():
				var t := float(i) / RATE
				ph2 += lerpf(620.0, 70.0, smoothstep(0.0, 0.6, t)) / RATE
				p[i] += (sin(TAU * ph2) * 0.45 + sin(TAU * ph2 * 2.0) * 0.15) * (1.0 - smoothstep(0.4, 0.62, t)) * smoothstep(0.0, 0.01, t)
			Bahnklang._stoss(p, 0.64, 300.0, 0.6, 60.0, z)
		"schild_auf":   # Platten fächern auf (fünf Klicks), das Feld summt an
			for k in 5:
				Bahnklang._blech(p, 0.02 + k * 0.035, 1500.0 + k * 260.0, 0.3, 70.0)
				Bahnklang._stoss(p, 0.02 + k * 0.035, 320.0, 0.25, 90.0, z)
			var pa := 0.0
			for i in p.size():
				var t := float(i) / RATE
				pa += lerpf(140.0, 330.0, smoothstep(0.1, 0.35, t)) / RATE
				p[i] += (sin(TAU * pa) * 0.25 + sin(TAU * pa * 2.01) * 0.12) * smoothstep(0.1, 0.22, t) * (1.0 - smoothstep(0.3, dauer, t))
		"schild_treffer":   # dumpfer Schlag auf die Platten, das Feld knistert
			Bahnklang._stoss(p, 0.0, 110.0, 1.0, 26.0, z)
			Bahnklang._blech(p, 0.0, 720.0, 0.35, 24.0)
			var rt := 0.0
			for i in p.size():
				var t := float(i) / RATE
				rt += (z.randf_range(-1.0, 1.0) - rt) * 0.8
				p[i] += rt * 0.3 * exp(-t * 16.0) * (0.5 + 0.5 * signf(sin(TAU * 90.0 * t)))
		"schild_perfekt":   # heller Kristallschlag mit Nachklang und Druckstoß
			Bahnklang._stoss(p, 0.0, 70.0, 1.1, 12.0, z)
			for f: float in [1568.0, 2349.3, 3136.0, 4186.0]:
				Bahnklang._blech(p, 0.0, f, 0.3, 6.0)
			var rp := 0.0
			for i in p.size():
				var t := float(i) / RATE
				rp += (z.randf_range(-1.0, 1.0) - rp) * 0.9
				p[i] += rp * 0.35 * exp(-t * 30.0)
		"schild_leer":   # das Feld bricht zusammen, die Platten klappen zu, Funken
			var pl := 0.0
			var rl := 0.0
			for i in p.size():
				var t := float(i) / RATE
				pl += lerpf(360.0, 55.0, smoothstep(0.0, 0.5, t)) / RATE
				rl += (z.randf_range(-1.0, 1.0) - rl) * 0.9
				var funken := rl * 0.4 * (1.0 if fposmod(t * 13.0 + sin(t * 31.0), 1.0) < 0.18 else 0.0) * (1.0 - smoothstep(0.9, dauer, t))
				p[i] += (sin(TAU * pl) * 0.45 + sin(TAU * pl * 1.5) * 0.2) * (1.0 - smoothstep(0.35, 0.55, t)) + funken
			for k in 5:
				Bahnklang._blech(p, 0.42 + k * 0.03, 1900.0 - k * 220.0, 0.3, 60.0)
			Bahnklang._stoss(p, 0.58, 150.0, 0.8, 30.0, z)
		"duese":
			_duese(p, z, dauer)
		"stampfer":
			_stampfer(p, z, dauer)
		"ziel":
			_ton(p, 0.0, 880.0, 0.22)
			_ton(p, 0.26, 1318.5, 0.3)
		_:
			_ton(p, 0.0, 1046.5, 0.16)
	return Stimme._zu_wav(Stimme._normieren(p, 0.85))


## Schubdüse am Anzug: Zündschlag, dann ein heller Strahl (gefiltertes Rauschen, dessen Farbe schnell fällt) über
## einem kurzen tiefen Druck. Alles in einer halben Sekunde vorbei.
static func _duese(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._stoss(p, 0.0, 95.0, 0.8, 30.0, z)
	var a := 0.0
	var b := 0.0
	var phase := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var huelle := smoothstep(0.0, 0.012, t) * pow(maxf(1.0 - t / dauer, 0.0), 1.7)
		var hell := lerpf(0.85, 0.18, smoothstep(0.0, dauer * 0.8, t))
		a += (z.randf_range(-1.0, 1.0) - a) * hell
		b += (a - b) * 0.06
		phase += lerpf(210.0, 70.0, smoothstep(0.0, dauer, t)) / RATE
		p[i] += ((a - b) * 0.9 + sin(TAU * phase) * 0.35 * (1.0 - smoothstep(0.0, 0.3, t))) * huelle


## Stampfer: ein tiefer Schlag (Sinus, der schnell fällt), Geröll und Blech darüber, dann rollt der Druck aus.
static func _stampfer(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var phase := 0.0
	var a := 0.0
	var b := 0.0
	for i in p.size():
		var t := float(i) / RATE
		phase += lerpf(120.0, 34.0, smoothstep(0.0, 0.22, t)) / RATE
		var schlag := sin(TAU * phase) * exp(-t * 5.5)
		a += (z.randf_range(-1.0, 1.0) - a) * 0.35
		b += (a - b) * 0.04
		var geroell := (a - b) * exp(-t * 9.0) * 0.7 + b * exp(-t * 3.2) * 1.4
		p[i] += (schlag * 1.1 + geroell) * smoothstep(0.0, 0.004, t) * (1.0 - smoothstep(dauer - 0.2, dauer, t))
	Bahnklang._stoss(p, 0.0, 70.0, 1.0, 14.0, z)
	Bahnklang._blech(p, 0.02, 310.0, 0.3, 16.0)
	Bahnklang._blech(p, 0.09, 760.0, 0.14, 22.0)


## Reiner Signalton mit weichem Ein- und Ausklang (Lichtschranke, Zeittafel).
static func _ton(p: PackedFloat32Array, t0: float, hz: float, dauer: float) -> void:
	var start := int(t0 * RATE)
	for i in range(start, mini(p.size(), start + int(dauer * RATE))):
		var t := float(i - start) / RATE
		var huelle := smoothstep(0.0, 0.006, t) * (1.0 - smoothstep(dauer * 0.55, dauer, t))
		p[i] += (sin(TAU * hz * t) * 0.7 + sin(TAU * hz * 2.0 * t) * 0.18 + sin(TAU * hz * 3.0 * t) * 0.07) * huelle


## Getriebemotor: Die Drehzahl steigt, hält und fällt; Zahneingriff als Obertonreihe, darunter etwas Rauschen.
static func _servo(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var phase := 0.0
	var a := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var lauf := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(dauer - 0.3, dauer, t))
		var hz := 150.0 + 330.0 * lauf
		phase += hz / RATE
		var x := sin(TAU * phase) * 0.5 + sin(TAU * phase * 2.0) * 0.28 + sin(TAU * phase * 7.0 + 0.4) * 0.16 + sin(TAU * phase * 13.0) * 0.07
		a += (z.randf_range(-1.0, 1.0) - a) * 0.3
		p[i] = (x * (0.75 + 0.25 * sin(TAU * 23.0 * t)) + a * 0.25) * lauf
	Bahnklang._blech(p, dauer - 0.16, 620.0, 0.25, 40.0)


## Lichtbogen: Knistern aus vielen kurzen Stößen über einem 100-Hz-Brummen, oben scharfes Rauschen.
static func _schweissen(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	var b := 0.0
	var knack := 0.0
	for i in p.size():
		var t := float(i) / RATE
		if z.randf() < 0.012:
			knack = z.randf_range(0.5, 1.0)
		knack *= 0.93
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * 0.9
		b += (a - b) * 0.25
		var huelle := smoothstep(0.0, 0.01, t) * (1.0 - smoothstep(dauer - 0.12, dauer, t))
		var brumm := signf(sin(TAU * 100.0 * t)) * 0.18
		p[i] = ((a - b) * (0.45 + knack) + brumm * (0.6 + knack)) * huelle


## Schlagschrauber: Der Motor läuft kurz, darüber acht harte Schläge, der letzte sitzt.
static func _schrauber(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var phase := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var lauf := smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(dauer - 0.14, dauer - 0.06, t))
		phase += (260.0 + 380.0 * lauf) / RATE
		p[i] = (sin(TAU * phase) * 0.3 + sin(TAU * phase * 3.0) * 0.2 + z.randf_range(-1.0, 1.0) * 0.12) * lauf
	for k in 8:
		Bahnklang._stoss(p, 0.06 + k * 0.042, 210.0, 0.5, 70.0, z)
	Bahnklang._blech(p, dauer - 0.1, 1480.0, 0.5, 34.0)


## Klammer: dumpfer Schlag auf Stahl, dann zischt die Druckluft ab.
static func _riegel(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._stoss(p, 0.0, 120.0, 0.9, 26.0, z)
	Bahnklang._blech(p, 0.0, 410.0, 0.5, 22.0)
	var a := 0.0
	var b := 0.0
	for i in p.size():
		var t := float(i) / RATE
		a += (z.randf_range(-1.0, 1.0) - a) * 0.8
		b += (a - b) * 0.2
		p[i] += (a - b) * smoothstep(0.06, 0.1, t) * pow(maxf(1.0 - t / dauer, 0.0), 2.2) * 0.6


## Freigabe: Riegel, dann zwei Töne (Quinte) mit etwas Blech dahinter.
static func _fertig(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._stoss(p, 0.0, 140.0, 0.7, 30.0, z)
	Bahnklang._blech(p, 0.0, 520.0, 0.3, 26.0)
	_ton(p, 0.18, 659.3, 0.34)
	_ton(p, 0.46, 987.8, dauer - 0.5)
	Bahnklang._blech(p, 0.46, 1975.5, 0.12, 9.0)


## Ein leiser Ton, der eine Quarte steigt.
static func _erkannt(p: PackedFloat32Array, dauer: float) -> void:
	var phase := 0.0
	for i in p.size():
		var t := float(i) / RATE
		phase += lerpf(392.0, 523.3, smoothstep(0.0, dauer * 0.7, t)) / RATE
		p[i] = (sin(TAU * phase) * 0.6 + sin(TAU * phase * 2.0) * 0.15) * smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(dauer * 0.5, dauer, t))


## Schubdüse: Zündschlag, dann ein breites Fauchen mit tiefem Grollen, das flattert und hart abreißt.
static func _schub(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	var b := 0.0
	var c := 0.0
	var ende := dauer - 0.5
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * 0.55
		b += (a - b) * 0.03
		c += (r - c) * 0.012
		var strahl := smoothstep(0.03, 0.16, t) * (1.0 - smoothstep(ende, ende + 0.12, t))
		var flattern := 0.8 + 0.2 * sin(TAU * 31.0 * t + sin(TAU * 7.0 * t))
		var nach := smoothstep(ende, ende + 0.1, t) * pow(maxf(1.0 - (t - ende) / 0.5, 0.0), 2.0)
		p[i] = ((a - b) * 0.75 + c * 3.2) * strahl * flattern + (a - b) * nach * 0.2
	Bahnklang._stoss(p, 0.02, 70.0, 1.1, 14.0, z)
	Bahnklang._blech(p, ende + 0.08, 330.0, 0.2, 12.0)


## Zwei Rotoren laufen hoch (leicht verstimmt, das schwebt) und pendeln sich ein.
static func _drohne(p: PackedFloat32Array, dauer: float) -> void:
	var ph1 := 0.0
	var ph2 := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var lauf := smoothstep(0.0, 0.7, t)
		var hz := 70.0 + 190.0 * lauf + 14.0 * sin(TAU * 1.7 * t) * lauf
		ph1 += hz / RATE
		ph2 += hz * 1.031 / RATE
		var x := 0.0
		for k in range(1, 7):
			x += (sin(TAU * ph1 * k) + sin(TAU * ph2 * k + 0.7)) / (k * 1.3)
		p[i] = x * 0.3 * smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(dauer - 0.45, dauer, t))
