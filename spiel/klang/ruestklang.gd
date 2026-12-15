class_name Ruestklang
extends RefCounted
## Klänge des Rüstwerks in der Grubenwehr (kaufen/ruestwerk.gd), einmal gebacken (klang/backen.gd -- ruest):
##   arm       – ein Werkzeugarm fährt aus: Hydraulik surrt, Gelenk schlägt an
##   schweiss  – Lichtbogen: es prasselt und brummt
##   fraese    – Fräse frisst sich in Stahl: hohes Singen, das unter Last einbricht
##   bohrer    – Bohrer: tiefes Schnarren, steigt beim Durchbruch
##   niet      – drei Schläge des Niethammers
##   greifer   – Greifer packt zu: Ventil, Backen, Riegel
##   nadel     – Kristallnadel sticht: Glaston, es zischt hinein
##   kreisel   – der Kreisel läuft an: drei Ringe singen gegeneinander hoch
##   guss      – Abstich: flüssiger Kristall schießt in die Rinne, es gluckert und singt
##   schuss    – der Kristall schießt in die Waffe: Schlag aus dem Boden, ein heller Akkord steht
##   dunkel    – das Netz bricht ein: Schütz fällt, Brummen sackt ab
##   hebel     – Hebel des Mutationspults rastet, Glas singt an
##   treffer   – Kugel auf die Panzerplatte des Prüfstands
##   vitrine   – eine Vitrine der Meisterstücke geht an: Relais, warmer Zweiklang

const RATE := Bahnklang.RATE
const ARTEN := {"arm": 0.7, "schweiss": 1.1, "fraese": 1.2, "bohrer": 1.2, "niet": 0.9, "greifer": 0.5, "nadel": 0.9,
	"kreisel": 2.4, "guss": 3.2, "schuss": 2.6, "dunkel": 1.2, "hebel": 0.9, "treffer": 0.5, "vitrine": 1.0}


static func pfad(art: String) -> String:
	return Stimme.ORDNER + "ruest_%s.wav" % art


static func rechnen(art: String) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = hash("ruest_" + art)
	var dauer: float = ARTEN.get(art, 1.0)
	var p := PackedFloat32Array()
	p.resize(int(RATE * dauer))
	var tief := 0.0
	var band := 0.0
	var phase := 0.0
	var phase2 := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var u := t / dauer
		var r := z.randf_range(-1.0, 1.0)
		tief += (r - tief) * 0.08
		band += (r - band) * 0.6
		var x := 0.0
		match art:
			"arm":
				phase += TAU * (140.0 + 260.0 * smoothstep(0.0, 0.5, u)) / RATE
				x = (sin(phase) * 0.35 + sin(phase * 2.01) * 0.2 + (band - tief) * 0.25) * sin(PI * minf(u * 1.15, 1.0))
			"schweiss":
				var knister := 1.0 if z.randf() < 0.35 else 0.15
				x = ((band - tief) * knister * 0.9 + sin(TAU * 100.0 * t) * 0.3 * signf(sin(TAU * 50.0 * t))) * smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.85, 1.0, u))
			"fraese":
				var last := 0.5 + 0.5 * sin(TAU * 1.7 * t)
				phase += TAU * (1900.0 - 500.0 * last * smoothstep(0.1, 0.4, u)) / RATE
				x = (sin(phase) * 0.3 + sin(phase * 0.5) * 0.2 + (band - tief) * (0.3 + 0.5 * last)) * smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.8, 1.0, u))
			"bohrer":
				phase += TAU * (62.0 + 70.0 * smoothstep(0.6, 0.9, u)) / RATE
				x = (signf(sin(phase)) * 0.25 + sin(phase * 7.0) * 0.12 + (band - tief) * 0.35) * smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.88, 1.0, u))
			"guss":
				phase += TAU * (180.0 + 520.0 * u * u) / RATE
				phase2 += TAU * (271.0 + 780.0 * u * u) / RATE
				var gluck := 0.5 + 0.5 * sin(TAU * (7.0 + 5.0 * sin(t * 3.1)) * t)
				x = ((band - tief) * 0.5 * (1.0 - 0.5 * u) + tief * 1.4 * gluck + (sin(phase) + sin(phase2)) * 0.14 * smoothstep(0.1, 0.9, u)) \
					* smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(0.85, 1.0, u))
			"kreisel":
				phase += TAU * (40.0 + 330.0 * u * u) / RATE
				x = (sin(phase) * 0.3 + sin(phase * 1.5 + sin(t * 9.0)) * 0.22 + sin(phase * 2.02) * 0.16 + (band - tief) * 0.08 * u) \
					* smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.9, 1.0, u))
			"dunkel":
				phase += TAU * (100.0 - 62.0 * smoothstep(0.05, 0.8, u)) / RATE
				x = (sin(phase) * 0.5 + sin(phase * 3.0) * 0.15) * (1.0 - smoothstep(0.3, 1.0, u))
		p[i] = x
	match art:
		"arm":
			Bahnklang._stoss(p, 0.52, 120.0, 0.6, 22.0, z)
			Bahnklang._blech(p, 0.52, 640.0, 0.2, 18.0)
		"niet":
			for k in 3:
				Bahnklang._stoss(p, 0.05 + k * 0.2, 150.0, 0.9, 26.0, z)
				Bahnklang._blech(p, 0.05 + k * 0.2, 980.0 + k * 60.0, 0.4, 16.0)
		"greifer":
			Bahnklang._stoss(p, 0.0, 300.0, 0.3, 40.0, z)
			Bahnklang._blech(p, 0.12, 1500.0, 0.3, 22.0)
			Bahnklang._stoss(p, 0.2, 110.0, 0.7, 24.0, z)
		"nadel":
			Bahnklang._blech(p, 0.0, 2350.0, 0.4, 7.0, [1.0, 1.5, 2.25])
			for i in p.size():
				var t := float(i) / RATE
				p[i] += z.randf_range(-1.0, 1.0) * 0.18 * smoothstep(0.1, 0.25, t) * exp(-(t - 0.1) * 5.0)
		"schuss":
			Bahnklang._stoss(p, 0.0, 38.0, 1.6, 4.0, z)
			Bahnklang._stoss(p, 0.0, 86.0, 0.9, 9.0, z)
			for ton: float in [523.25, 659.25, 783.99, 1046.5, 1567.98]:
				Bahnklang._blech(p, 0.03, ton, 0.24, 2.4, [1.0, 2.0, 3.01])
			Bahnklang._blech(p, 0.0, 3100.0, 0.12, 12.0)
		"dunkel":
			Bahnklang._stoss(p, 0.0, 90.0, 0.9, 30.0, z)
			Bahnklang._blech(p, 0.0, 420.0, 0.3, 25.0)
		"hebel":
			Bahnklang._stoss(p, 0.0, 130.0, 0.8, 28.0, z)
			Bahnklang._blech(p, 0.0, 520.0, 0.35, 20.0)
			Bahnklang._blech(p, 0.12, 1318.5, 0.3, 5.0, [1.0, 1.5, 2.0])
		"treffer":
			Bahnklang._stoss(p, 0.0, 210.0, 0.7, 30.0, z)
			Bahnklang._blech(p, 0.0, 760.0, 0.6, 11.0)
		"vitrine":
			Bahnklang._stoss(p, 0.0, 240.0, 0.4, 45.0, z)
			Bahnklang._blech(p, 0.06, 659.25, 0.3, 4.0, [1.0, 2.0])
			Bahnklang._blech(p, 0.16, 987.77, 0.26, 4.0, [1.0, 2.0])
	return Stimme._zu_wav(Stimme._normieren(p, 0.85))
