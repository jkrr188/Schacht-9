class_name Stimme
extends RefCounted
## Zombie-Stimmen aus einem kleinen Sprachsynthesizer: Stimmbandpulse (Rosenberg) mit Zittern, Knurren
## (jede zweite Periode schwächer, rasselnde Kehle) und Atem gehen durch vier Formantfilter, die von Vokal
## zu Vokal gleiten („uuoaah“). Tiefes unter 150 Hz wird abgeschnitten – genau dort saß das alte Furzen.
##
## Das Rechnen ist für jedes Spiel zu teuer, deshalb werden die Stimmen einmal gebacken:
##   godot --headless --path spiel --script res://klang/backen.gd
## und liegen dann als WAV in klang/gebacken/ (Klang.zombie_stimme lädt sie).

const RATE := 22050
const ORDNER := "res://klang/gebacken/"
const VARIANTEN := 5

## Formanten F1–F4 (Hz) und ihre Bandbreiten; Werte einer tiefen Männerstimme.
const VOKALE := {
	"u": [[300.0, 870.0, 2240.0, 3300.0], [70.0, 90.0, 130.0, 200.0]],
	"o": [[500.0, 900.0, 2400.0, 3300.0], [80.0, 90.0, 130.0, 200.0]],
	"a": [[730.0, 1090.0, 2440.0, 3400.0], [90.0, 110.0, 140.0, 220.0]],
	"ʌ": [[640.0, 1190.0, 2390.0, 3300.0], [90.0, 100.0, 140.0, 200.0]],
	"ə": [[500.0, 1500.0, 2500.0, 3400.0], [90.0, 120.0, 150.0, 220.0]],
	"ɜ": [[490.0, 1350.0, 1690.0, 3200.0], [90.0, 110.0, 140.0, 200.0]],
}

## Arten der Laute. ton: Grundton über die Zeit [Anteil, Hz]; vokale: [Anteil, Vokal]; knurren 0–1: rau und
## gebrochen; hauch: Atem; trakt < 1: längere Kehle (tiefere Formanten); druck: Übersteuern der Kehle;
## gurgeln: Hz des Röchelns (0 = keines); dunkel: Tiefpass für ferne Stimmen.
const ARTEN := {
	"stoehnen": {"dauer": 1.7, "ton": [[0.0, 92.0], [0.3, 100.0], [1.0, 74.0]], "vokale": [[0.0, "u"], [0.35, "o"], [0.65, "a"], [1.0, "ə"]],
		"knurren": 0.35, "hauch": 0.35, "trakt": 0.88, "druck": 1.6, "gurgeln": 0.0, "dunkel": 0.0, "anfang": 0.22, "ende": 0.45},
	"knurren": {"dauer": 1.1, "ton": [[0.0, 64.0], [0.5, 70.0], [1.0, 58.0]], "vokale": [[0.0, "ɜ"], [1.0, "ʌ"]],
		"knurren": 0.85, "hauch": 0.6, "trakt": 0.82, "druck": 2.4, "gurgeln": 0.0, "dunkel": 0.0, "anfang": 0.12, "ende": 0.35},
	"heulen": {"dauer": 2.3, "ton": [[0.0, 105.0], [0.4, 138.0], [1.0, 88.0]], "vokale": [[0.0, "u"], [0.45, "o"], [0.8, "u"], [1.0, "u"]],
		"knurren": 0.18, "hauch": 0.3, "trakt": 0.9, "druck": 1.3, "gurgeln": 0.0, "dunkel": 0.55, "anfang": 0.5, "ende": 0.8},
	"schrei": {"dauer": 0.65, "ton": [[0.0, 150.0], [0.35, 235.0], [1.0, 205.0]], "vokale": [[0.0, "ʌ"], [0.3, "a"], [1.0, "a"]],
		"knurren": 0.7, "hauch": 0.45, "trakt": 0.9, "druck": 3.2, "gurgeln": 0.0, "dunkel": 0.0, "anfang": 0.04, "ende": 0.25},
	"tod": {"dauer": 1.5, "ton": [[0.0, 115.0], [0.25, 98.0], [1.0, 44.0]], "vokale": [[0.0, "a"], [0.45, "ə"], [1.0, "u"]],
		"knurren": 0.6, "hauch": 0.55, "trakt": 0.86, "druck": 2.0, "gurgeln": 9.0, "dunkel": 0.0, "anfang": 0.05, "ende": 0.6},
}


## Pfad der gebackenen Datei.
static func pfad(art: String, variante: int) -> String:
	return ORDNER + "%s_%d.wav" % [art, variante]


## Rechnet einen Laut. variante verschiebt Tonhöhe, Länge, Kehle und Zufall, damit kein Zombie wie der andere klingt.
static func rechnen(art: String, variante: int) -> AudioStreamWAV:
	var w: Dictionary = ARTEN[art]
	var z := RandomNumberGenerator.new()
	z.seed = hash(art) + variante * 7919
	var hoehe := 1.0 + (variante - VARIANTEN / 2) * 0.055 + z.randf_range(-0.02, 0.02)
	var dauer: float = w.dauer * z.randf_range(0.85, 1.15)
	var trakt: float = w.trakt * z.randf_range(0.95, 1.04)
	var proben := _stimme(w, dauer, hoehe, trakt, z)
	return _zu_wav(proben)


static func _stimme(w: Dictionary, dauer: float, hoehe: float, trakt: float, z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	var q := PackedFloat32Array()
	q.resize(n)
	var knurren: float = w.knurren
	var hauch: float = w.hauch
	var druck: float = w.druck
	var gurgeln: float = w.gurgeln
	var dunkel: float = w.dunkel
	var anfang: float = w.anfang
	var ende: float = w.ende
	# Zustand der Quelle
	var phase := 0.0
	var periode := 0
	var amp_periode := 1.0
	var zittern := 0.0
	var wandern := 0.0
	var g_alt := 0.0
	var rassel := 0.0
	var rassel2 := 0.0
	# Formantfilter (Kaskade aus vier Resonatoren): je zwei Speicher und drei Koeffizienten
	var y1 := PackedFloat32Array([0, 0, 0, 0])
	var y2 := PackedFloat32Array([0, 0, 0, 0])
	var ka := PackedFloat32Array([1, 1, 1, 1])
	var kb := PackedFloat32Array([0, 0, 0, 0])
	var kc := PackedFloat32Array([0, 0, 0, 0])
	# Rauheit der Kehle (zwei Bandpässe) und Hochpass gegen Brummen
	var r_b := 0.0
	var r_c := 0.0
	var r1 := 0.0
	var r2 := 0.0
	var s_b := 0.0
	var s_c := 0.0
	var s1 := 0.0
	var s2 := 0.0
	var hp_x := 0.0
	var hp_y := 0.0
	var hp_k := exp(-TAU * 150.0 / RATE)
	var tp := 0.0
	var tp_k := 1.0 - dunkel * 0.85
	var gurgel_phase := z.randf() * TAU
	for i in n:
		var t := float(i) / RATE
		var u := t / dauer
		if i % 32 == 0:
			_formanten(w.vokale, u, trakt, ka, kb, kc)
			var rr := exp(-PI * 700.0 / RATE)
			r_b = 2.0 * rr * cos(TAU * 1300.0 * trakt / RATE)
			r_c = -rr * rr
			var sr := exp(-PI * 1400.0 / RATE)
			s_b = 2.0 * sr * cos(TAU * 2900.0 * trakt / RATE)
			s_c = -sr * sr
		# Grundton: Verlauf, langsames Wandern, Zittern je Periode
		wandern += (z.randf_range(-1.0, 1.0) - wandern) * 0.0006
		var f := _kurve(w.ton, u) * hoehe * (1.0 + 0.05 * wandern + zittern)
		phase += f / RATE
		if phase >= 1.0:
			phase -= 1.0
			periode += 1
			zittern = z.randf_range(-0.03, 0.03) * (0.4 + knurren)
			# Knurren: jede zweite Periode bricht ein (Unterton), dazu unruhige Lautstärke
			amp_periode = (1.0 - knurren * 0.55 * float(periode % 2)) * (1.0 - knurren * 0.35 * z.randf())
		# Rosenberg-Puls (Öffnen 40 %, Schließen 16 %), abgeleitet = Schallfluss am Mund
		var g := 0.0
		if phase < 0.4:
			g = 0.5 * (1.0 - cos(PI * phase / 0.4))
		elif phase < 0.56:
			g = cos(PI * (phase - 0.4) / 0.32)
		var quelle := (g - g_alt) * 18.0 * amp_periode
		g_alt = g
		# rasselnde Kehle: langsames Rauschen (30–60 Hz) moduliert Stimme und Atem
		rassel += (z.randf_range(-1.0, 1.0) - rassel) * 0.012
		rassel2 += (rassel - rassel2) * 0.012
		var rau := 1.0 + knurren * clampf(rassel2 * 9.0, -0.9, 2.0)
		var gurgel := 1.0
		if gurgeln > 0.0:
			gurgel = 0.55 + 0.45 * sin(TAU * gurgeln * t * (1.0 + 0.3 * u) + gurgel_phase)
		var offen := 0.35 + 0.65 * (1.0 if phase < 0.5 else 0.0)
		var atem := z.randf_range(-1.0, 1.0) * hauch * offen * (0.6 + 0.4 * u if gurgeln > 0.0 else 1.0)
		var x := (quelle * (1.0 - hauch * 0.35) * rau + atem * 0.9) * gurgel
		# Kaskade der Formanten
		for k in 4:
			var y := ka[k] * x + kb[k] * y1[k] + kc[k] * y2[k]
			y2[k] = y1[k]
			y1[k] = y
			x = y
		# Rauheit: Rauschen in zwei Bändern (Kies um 1,3 kHz, Zischen um 2,8 kHz), pulst mit Stimmband und Rasseln
		var rn := z.randf_range(-1.0, 1.0) * offen * maxf(rau, 0.1)
		var ry := rn * (1.0 - r_b - r_c) + r_b * r1 + r_c * r2
		r2 = r1
		r1 = ry
		var sy := rn * (1.0 - s_b - s_c) + s_b * s1 + s_c * s2
		s2 = s1
		s1 = sy
		# Hochpass 150 Hz
		var hp := hp_k * (hp_y + x - hp_x)
		hp_x = x
		hp_y = hp
		var huelle := smoothstep(0.0, anfang * dauer, t) * (1.0 - smoothstep(dauer * (1.0 - ende), dauer, t))
		huelle *= 0.85 + 0.15 * sin(TAU * 1.7 * t + float(periode % 7))
		p[i] = hp * huelle
		q[i] = (ry + sy * 0.7) * huelle
	# Stimme und Rauheit getrennt auf gleiche Stärke bringen, dann nach Art mischen
	_normieren(p, 1.0)
	_normieren(q, 1.0)
	var mischung := knurren * 0.55 + hauch * 0.2
	var alt := 0.0
	var grenze := tanh(druck)
	for i in n:
		var x := p[i] + q[i] * mischung
		# etwas Präsenz (Höhen +6 dB/Oktave), ferne Stimmen dafür dunkler
		var praesent := x + (x - alt) * 0.8
		alt = x
		tp += (praesent - tp) * tp_k
		p[i] = tp
	# Kehle übersteuern: erst auf 1 bringen, dann weich begrenzen (druck = wie stark)
	_normieren(p, 1.0)
	for i in n:
		p[i] = tanh(p[i] * druck) / grenze
	return _normieren(p, 0.9)


## Formantkoeffizienten für den Zeitpunkt u (0–1): Vokale werden weich ineinander geblendet.
static func _formanten(vokale: Array, u: float, trakt: float, ka: PackedFloat32Array, kb: PackedFloat32Array, kc: PackedFloat32Array) -> void:
	var a: Array = vokale[0]
	var b: Array = vokale[vokale.size() - 1]
	for j in vokale.size() - 1:
		if u >= vokale[j][0] and u <= vokale[j + 1][0]:
			a = vokale[j]
			b = vokale[j + 1]
			break
	var spanne: float = maxf(b[0] - a[0], 0.0001)
	var s := smoothstep(0.0, 1.0, clampf((u - a[0]) / spanne, 0.0, 1.0))
	var va: Array = VOKALE[a[1]]
	var vb: Array = VOKALE[b[1]]
	for k in 4:
		var f: float = lerpf(va[0][k], vb[0][k], s) * trakt
		var bw: float = lerpf(va[1][k], vb[1][k], s)
		var r := exp(-PI * bw / RATE)
		kb[k] = 2.0 * r * cos(TAU * f / RATE)
		kc[k] = -r * r
		ka[k] = 1.0 - kb[k] - kc[k]


## Stückweise lineare Kurve aus [Anteil, Wert]-Paaren.
static func _kurve(punkte: Array, u: float) -> float:
	if u <= punkte[0][0]:
		return punkte[0][1]
	for j in punkte.size() - 1:
		var a: Array = punkte[j]
		var b: Array = punkte[j + 1]
		if u <= b[0]:
			return lerpf(a[1], b[1], (u - a[0]) / maxf(b[0] - a[0], 0.0001))
	return punkte[punkte.size() - 1][1]


static func _normieren(p: PackedFloat32Array, ziel: float) -> PackedFloat32Array:
	var spitze := 0.0001
	for v in p:
		spitze = maxf(spitze, absf(v))
	var f := ziel / spitze
	var rand := mini(300, p.size() / 4)
	for i in p.size():
		p[i] *= f
	for i in rand:
		p[i] *= float(i) / rand
		p[p.size() - 1 - i] *= float(i) / rand
	return p


static func _zu_wav(proben: PackedFloat32Array) -> AudioStreamWAV:
	var daten := PackedByteArray()
	daten.resize(proben.size() * 2)
	for i in proben.size():
		daten.encode_s16(i * 2, int(clampf(proben[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = daten
	return wav


## Anteil der Energie unter grenze Hz (grob über einen Tiefpass gemessen). Für den Test gegen das Furzen.
static func anteil_tief(wav: AudioStreamWAV, grenze := 150.0) -> float:
	var k := 1.0 - exp(-TAU * grenze / wav.mix_rate)
	var tief := 0.0
	var e_tief := 0.0
	var e_alle := 0.0
	for i in wav.data.size() / 2:
		var x := wav.data.decode_s16(i * 2) / 32767.0
		tief += (x - tief) * k
		e_tief += tief * tief
		e_alle += x * x
	return e_tief / maxf(e_alle, 0.000001)
