class_name Maschinenklang
extends RefCounted
## Klänge der Stationsmaschinen und der Markentafel (schicht/), einmal gebacken (klang/backen.gd -- maschinen) wie die
## Klänge der Grubenbahn. Kurze Bausteine, aus denen jede Maschine ihre Show zusammensetzt:
##   hammer    – Fallhammer: der Bär schlägt auf, der Amboss singt nach
##   dampf     – Dampfstoß (Hubzylinder, Ventil)
##   schale    – Klangbad: die Kupferschale singt an, zwei Töne schweben gegeneinander
##   tauchen   – der Kristall taucht ins Bad: es zischt und gluckst
##   pumpe     – Blutwäsche: ein Hub des Blasebalgs, das Ventil schlägt
##   raste     – Sperrklinke: ein Zahn weiter (Handrad, Karussell)
##   funke     – Überschlag an der Funkenstrecke
##   zuendung  – Zündkammer: dumpfer Schlag hinter Guss, dann faucht es durch den Abzug
##   hochlauf  – Umformer: der Läufer läuft an, das Summen steigt
##   birne     – ein Relais zieht an, die Birne glimmt auf
##   klappe    – Klappe der Ausgabe springt auf: Riegel, Blech
##   nehmen    – Ausbau genommen: Riegel, ein heller Dreiklang
##   marke     – Messingmarke vom Haken: zwei helle Schläge
##   druse     – Schuss oder Schlag auf eine Kristalldruse: heller Glaston, es knistert im Kristall
##   bruch     – die Druse bricht: Kristall splittert, Brocken fallen auf Fels
##   trichter  – Rohkristalle rutschen durch den Blechtrichter ins Pult
##   kristall  – ein Rohkristall eingesammelt: zwei klare, schwebende Töne
##   sirene    – Motorsirene des Werkschutzes: läuft heulend hoch, hält, sinkt (Alarm der Wachanlage)
##   wecker    – elektrische Alarmglocke der Warte: der Klöppel rattert auf die Schale (Schlagwetter-Warnung)
##   stellmotor – Stellmotor der Selbstschussanlage: kurzes Surren, Anschlag
##   kriechen  – ein Knie auf dem Blech des Wetterkanals: dumpfer Schlag, das Blech dröhnt kurz, es schabt

const RATE := Bahnklang.RATE
## Art → Länge in Sekunden
const ARTEN := {"hammer": 1.5, "dampf": 0.9, "schale": 3.2, "tauchen": 1.0, "pumpe": 0.7, "raste": 0.16, "funke": 0.45,
	"zuendung": 1.6, "hochlauf": 2.6, "birne": 0.35, "klappe": 0.5, "nehmen": 1.3, "marke": 0.7,
	"druse": 0.9, "bruch": 1.4, "trichter": 1.1, "kristall": 0.8, "sirene": 3.2, "wecker": 1.4, "stellmotor": 0.6, "kriechen": 0.5}


static func pfad(art: String) -> String:
	return Stimme.ORDNER + "maschine_%s.wav" % art


static func rechnen(art: String) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = hash("maschine_" + art)
	var dauer: float = ARTEN.get(art, 1.0)
	var p := PackedFloat32Array()
	p.resize(int(RATE * dauer))
	match art:
		"hammer":
			_hammer(p, z)
		"dampf":
			_dampf(p, z, dauer)
		"schale":
			_schale(p, dauer)
		"tauchen":
			_tauchen(p, z, dauer)
		"pumpe":
			_pumpe(p, z, dauer)
		"raste":
			_raste(p, z)
		"funke":
			_funke(p, z, dauer)
		"zuendung":
			_zuendung(p, z, dauer)
		"hochlauf":
			_hochlauf(p, dauer)
		"birne":
			_birne(p, z)
		"klappe":
			_klappe(p, z)
		"nehmen":
			_nehmen(p, z, dauer)
		"druse":
			_druse(p, z, dauer)
		"bruch":
			_bruch(p, z, dauer)
		"trichter":
			_trichter(p, z, dauer)
		"kristall":
			_kristall(p, dauer)
		"sirene":
			_sirene(p, dauer)
		"wecker":
			_wecker(p, z, dauer)
		"stellmotor":
			_stellmotor(p, z, dauer)
		"kriechen":
			_kriechen(p, z, dauer)
		_:
			_marke(p)
	return Stimme._zu_wav(Stimme._normieren(p, 0.85))


static func _ausblenden(p: PackedFloat32Array, dauer: float, ende := 0.12) -> void:
	for i in p.size():
		p[i] *= 1.0 - smoothstep(dauer - ende, dauer, float(i) / RATE)


static func _hammer(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	# Aufschlag: tiefer Stoß durch das Fundament, hartes Stahl-auf-Stahl, der Amboss klingt lange nach
	Bahnklang._stoss(p, 0.0, 44.0, 1.2, 7.0, z)
	Bahnklang._stoss(p, 0.0, 92.0, 0.7, 14.0, z)
	Bahnklang._blech(p, 0.0, 386.0, 0.5, 5.0, [1.0, 2.41, 3.9, 6.3])
	Bahnklang._blech(p, 0.004, 1180.0, 0.22, 9.0)
	# Zunder rieselt, die Führungen klirren nach
	Bahnklang._blech(p, 0.11, 2100.0, 0.05, 30.0)
	Bahnklang._blech(p, 0.19, 1730.0, 0.04, 34.0)
	var tief := 0.0
	for i in p.size():
		var t := float(i) / RATE
		tief += (z.randf_range(-1.0, 1.0) - tief) * 0.35
		p[i] += tief * exp(-t * 18.0) * 0.5
	_ausblenden(p, 1.5, 0.3)


static func _dampf(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	var b := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * 0.75
		b += (a - b) * 0.12
		var huelle := smoothstep(0.0, 0.03, t) * pow(1.0 - t / dauer, 1.6)
		p[i] = (a - b) * huelle * (0.85 + 0.15 * sin(TAU * 37.0 * t))
	Bahnklang._blech(p, 0.0, 940.0, 0.12, 60.0)


static func _schale(p: PackedFloat32Array, dauer: float) -> void:
	# zwei Töne dicht beieinander: Die Schale schwebt, dazu Oktave und eine hohe Quinte
	for i in p.size():
		var t := float(i) / RATE
		var an := smoothstep(0.0, 0.5, t)
		var ab := 1.0 - smoothstep(dauer - 1.3, dauer, t)
		var schweben := 0.7 + 0.3 * sin(TAU * 2.6 * t)
		var x := sin(TAU * 293.7 * t) * 0.5 + sin(TAU * 296.1 * t + 0.6) * 0.4 + sin(TAU * 587.3 * t + 1.1) * 0.2 * schweben \
			+ sin(TAU * 881.0 * t + 2.0) * 0.1 * schweben + sin(TAU * 1483.0 * t) * 0.035
		p[i] = x * an * ab
	# Anschlag am Rand
	Bahnklang._blech(p, 0.0, 587.3, 0.25, 6.0, [1.0, 2.0, 3.01])


static func _tauchen(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	var a := 0.0
	var b := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * 0.6
		b += (a - b) * 0.2
		p[i] = (a - b) * smoothstep(0.0, 0.04, t) * exp(-t * 4.5) * 0.9
	# Blasen: kurze Töne, die nach oben wegziehen
	var t0 := 0.12
	while t0 < dauer - 0.2:
		var hz := z.randf_range(320.0, 760.0)
		var start := int(t0 * RATE)
		for j in int(RATE * 0.07):
			var t := float(j) / RATE
			if start + j < p.size():
				p[start + j] += sin(TAU * hz * t * (1.0 + t * 7.0)) * exp(-t * 55.0) * 0.35
		t0 += z.randf_range(0.05, 0.16)
	_ausblenden(p, dauer)


static func _pumpe(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	# der Balg drückt Luft durch das Ventil: dunkles Fauchen, am Ende schlägt die Klappe
	var a := 0.0
	var b := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * 0.22
		b += (a - b) * 0.03
		var huelle := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.3, 0.46, t))
		p[i] = (a - b) * huelle * 1.6 + sin(TAU * 58.0 * t) * huelle * 0.25
	Bahnklang._stoss(p, 0.46, 150.0, 0.6, 50.0, z)
	Bahnklang._blech(p, 0.462, 1250.0, 0.14, 70.0)
	_ausblenden(p, dauer, 0.05)


static func _raste(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	Bahnklang._blech(p, 0.004, 2250.0, 0.45, 130.0)
	Bahnklang._blech(p, 0.004, 3400.0, 0.2, 170.0)
	Bahnklang._stoss(p, 0.004, 310.0, 0.35, 100.0, z)


static func _funke(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	# harter Knall, dann das Brummen des stehenden Bogens, das zerfasert
	var a := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		a += (r - a) * 0.8
		var knall := a * exp(-t * 70.0) * 1.2
		var saege := fposmod(t * 100.0, 1.0) * 2.0 - 1.0
		var bogen := (saege * 0.5 + a * 0.6) * smoothstep(0.0, 0.02, t) * exp(-t * 9.0) * (0.6 + 0.4 * z.randf())
		p[i] = knall + bogen * 0.7
	_ausblenden(p, dauer, 0.06)


static func _zuendung(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._stoss(p, 0.0, 38.0, 1.3, 5.0, z)
	Bahnklang._stoss(p, 0.0, 71.0, 0.8, 9.0, z)
	Bahnklang._blech(p, 0.01, 168.0, 0.3, 7.0, [1.0, 2.2, 3.7])
	# das Fauchen im Abzug: Rauschen, das heller wird und abreißt
	var a := 0.0
	var b := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		var hell := lerpf(0.06, 0.5, smoothstep(0.05, 0.7, t))
		a += (r - a) * hell
		b += (a - b) * 0.02
		p[i] += (a - b) * smoothstep(0.03, 0.2, t) * exp(-maxf(t - 0.3, 0.0) * 3.2) * 1.1
	_ausblenden(p, dauer, 0.25)


static func _hochlauf(p: PackedFloat32Array, dauer: float) -> void:
	var phase := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var u := t / dauer
		var f := lerpf(28.0, 120.0, 1.0 - pow(1.0 - u, 2.2))
		phase += TAU * f / RATE
		var brumm := sin(phase) * 0.5 + sin(phase * 2.0 + 0.4) * 0.3 + sin(phase * 3.0 + 1.1) * 0.2 + sin(phase * 5.0) * 0.08
		var singen := sin(phase * 12.0 + sin(TAU * 7.0 * t) * 0.5) * 0.06 * u
		p[i] = (brumm * (0.8 + 0.2 * sin(phase / 6.0)) + singen) * smoothstep(0.0, 0.15, t) * (0.45 + 0.55 * u)
	_ausblenden(p, dauer, 0.35)


static func _birne(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	Bahnklang._stoss(p, 0.0, 420.0, 0.5, 110.0, z)
	Bahnklang._blech(p, 0.002, 2900.0, 0.22, 140.0)
	Bahnklang._blech(p, 0.03, 1318.0, 0.12, 14.0, [1.0, 2.0])


static func _klappe(p: PackedFloat32Array, z: RandomNumberGenerator) -> void:
	Bahnklang._blech(p, 0.0, 2600.0, 0.3, 150.0)
	Bahnklang._stoss(p, 0.05, 130.0, 0.7, 34.0, z)
	Bahnklang._blech(p, 0.052, 520.0, 0.4, 20.0, [1.0, 2.3, 4.1, 6.8])
	Bahnklang._blech(p, 0.2, 610.0, 0.1, 30.0)


static func _nehmen(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	Bahnklang._blech(p, 0.0, 2400.0, 0.25, 150.0)
	Bahnklang._stoss(p, 0.0, 180.0, 0.5, 60.0, z)
	# drei Glockentöne nacheinander (D, A, d): etwas ist eingerastet
	var toene := [587.3, 880.0, 1174.7]
	for k in toene.size():
		Bahnklang._blech(p, 0.06 + k * 0.09, toene[k], 0.3, 4.5, [1.0, 2.0, 3.0])
	_ausblenden(p, dauer, 0.3)


static func _marke(p: PackedFloat32Array) -> void:
	Bahnklang._blech(p, 0.0, 2637.0, 0.5, 14.0, [1.0, 2.32, 3.9])
	Bahnklang._blech(p, 0.11, 2349.0, 0.35, 12.0, [1.0, 2.32, 3.9])
	Bahnklang._blech(p, 0.16, 3136.0, 0.15, 18.0)
	_ausblenden(p, 0.7, 0.15)


static func _druse(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	# harter Anschlag, dann singt der Kristall in unharmonischen Teiltönen nach; feines Knistern im Inneren
	Bahnklang._stoss(p, 0.0, 240.0, 0.4, 70.0, z)
	Bahnklang._blech(p, 0.0, 1480.0, 0.45, 6.0, [1.0, 2.63, 4.11, 5.97])
	Bahnklang._blech(p, 0.002, 2210.0, 0.25, 9.0, [1.0, 1.51, 3.2])
	for k in 9:
		Bahnklang._blech(p, 0.05 + z.randf() * 0.35, 3000.0 + z.randf() * 2500.0, 0.05, 120.0, [1.0])
	_ausblenden(p, dauer, 0.25)


static func _bruch(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	# Knacks durch den ganzen Kristall, helles Splittern, dann fallen Brocken klirrend auf den Fels
	Bahnklang._stoss(p, 0.0, 70.0, 0.9, 12.0, z)
	Bahnklang._blech(p, 0.0, 980.0, 0.5, 8.0, [1.0, 2.63, 4.11, 5.97])
	for k in 22:
		var t := z.randf() * 0.25
		Bahnklang._blech(p, t, 1800.0 + z.randf() * 4200.0, 0.12 + z.randf() * 0.1, 60.0 + z.randf() * 60.0, [1.0, 2.4])
	for k in 6:
		var t := 0.35 + k * 0.12 + z.randf() * 0.05
		Bahnklang._stoss(p, t, 160.0 + z.randf() * 80.0, 0.3 - k * 0.03, 50.0, z)
		Bahnklang._blech(p, t, 1300.0 + z.randf() * 1500.0, 0.12 - k * 0.012, 30.0, [1.0, 2.9])
	_ausblenden(p, dauer, 0.3)


static func _trichter(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	# Kristalle prasseln in das Blech, rutschen den Hals hinunter, die Klappe unten schlägt zu
	for k in 26:
		var t := 0.02 + pow(z.randf(), 1.6) * 0.6
		Bahnklang._blech(p, t, 1600.0 + z.randf() * 2600.0, 0.1 + z.randf() * 0.08, 40.0 + z.randf() * 50.0, [1.0, 2.2])
		Bahnklang._blech(p, t, 420.0 + z.randf() * 200.0, 0.05, 25.0, [1.0, 2.76, 5.4])
	Bahnklang._stoss(p, 0.72, 120.0, 0.6, 30.0, z)
	Bahnklang._blech(p, 0.722, 560.0, 0.3, 18.0, [1.0, 2.3, 4.1, 6.8])
	_ausblenden(p, dauer, 0.2)


static func _kristall(p: PackedFloat32Array, dauer: float) -> void:
	# zwei klare Töne (e'' und h''), leicht gegeneinander verstimmt, damit es schwebt
	Bahnklang._blech(p, 0.0, 1318.5, 0.35, 5.0, [1.0, 3.01])
	Bahnklang._blech(p, 0.0, 1322.0, 0.2, 5.5, [1.0])
	Bahnklang._blech(p, 0.08, 1975.5, 0.3, 6.0, [1.0, 2.98])
	_ausblenden(p, dauer, 0.25)


static func _sirene(p: PackedFloat32Array, dauer: float) -> void:
	# Motorsirene: Grundton steigt in 1,2 s von 170 auf 560 Hz, hält mit leichtem Schwanken, sinkt am Ende; dazu die
	# Lochscheibe als raue Obertöne (Quinte und Oktave, etwas eckig)
	var phase := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var hoch := smoothstep(0.0, 1.2, t) * (1.0 - smoothstep(dauer - 1.1, dauer, t) * 0.75)
		var f := 170.0 + 390.0 * hoch + sin(t * 5.5) * 6.0
		phase += f / RATE
		var w := phase * TAU
		var ton := sin(w) + 0.45 * sin(w * 1.5) + 0.35 * sin(w * 2.0) + 0.18 * signf(sin(w * 3.0))
		p[i] += ton * 0.3 * minf(t / 0.08, 1.0) * (0.55 + 0.45 * hoch)
	_ausblenden(p, dauer, 0.35)


static func _wecker(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	# Alarmglocke: 22 Schläge je Sekunde auf eine Stahlschale (Teiltöne 1 : 2,76 : 5,4), dazu das Schnarren des Ankers
	var schlag := 0.0
	while schlag < dauer - 0.25:
		var start := int(schlag * RATE)
		var staerke := z.randf_range(0.75, 1.0)
		for i in range(start, mini(start + int(RATE * 0.35), p.size())):
			var t := float(i - start) / RATE
			var h := exp(-t * 9.0) * staerke
			p[i] += h * (0.5 * sin(TAU * 980.0 * t) + 0.28 * sin(TAU * 2705.0 * t) + 0.12 * sin(TAU * 5292.0 * t))
			if t < 0.004:
				p[i] += z.randf_range(-0.4, 0.4) * staerke
		schlag += 1.0 / 22.0
	_ausblenden(p, dauer, 0.3)


static func _stellmotor(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	# Stellmotor: Surren, das kurz steigt, ein trockener Anschlag am Ende
	for i in p.size():
		var t := float(i) / RATE
		var f := 140.0 + 160.0 * smoothstep(0.0, dauer * 0.7, t)
		var huelle := smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(dauer * 0.68, dauer * 0.75, t))
		p[i] += huelle * (0.3 * sin(TAU * f * t) + 0.18 * sin(TAU * f * 3.0 * t) + z.randf_range(-0.05, 0.05))
	Bahnklang._stoss(p, dauer * 0.74, 900.0, 0.5, 40.0, z)


static func _kriechen(p: PackedFloat32Array, z: RandomNumberGenerator, dauer: float) -> void:
	# Knie aufs Blech: tiefer Schlag, das Blech schwingt auf zwei Tönen nach (gedämpft), dann schabt der Stoff
	Bahnklang._stoss(p, 0.0, 70.0, 0.9, 14.0, z)
	for i in p.size():
		var t := float(i) / RATE
		var h := exp(-t * 11.0)
		p[i] += h * (0.35 * sin(TAU * 118.0 * t) + 0.2 * sin(TAU * 337.0 * t + 0.6) + 0.08 * sin(TAU * 811.0 * t))
		var schaben := smoothstep(0.08, 0.16, t) * (1.0 - smoothstep(0.3, dauer, t))
		p[i] += z.randf_range(-1.0, 1.0) * 0.07 * schaben
	_ausblenden(p, dauer, 0.1)
