class_name Kolonieklang
extends RefCounted
## Klänge der wandelnden Kolonie (maps/bunker/kolonie/), einmal gebacken (klang/backen.gd -- kolonie):
##   brand – die Kneipe brennt: tiefes Fauchen, Holz knackt und prasselt (Schleife)
##   glut  – ausgebrannt: leises Glimmen, ab und zu ein Knacken (Schleife)

const RATE := Bahnklang.RATE
const ARTEN := {"brand": 3.0, "glut": 3.0}
const SCHLEIFEN := ["brand", "glut"]
const UEBERBLENDEN := 0.3   ## Sekunden, die eine Schleife am Ende in den Anfang blendet


static func pfad(art: String) -> String:
	return Stimme.ORDNER + "kolonie_%s.wav" % art


static func rechnen(art: String) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = hash("kolonie_" + art)
	var dauer: float = ARTEN.get(art, 1.0)
	var rund := art in SCHLEIFEN
	var n := int(RATE * dauer)
	var extra := int(RATE * UEBERBLENDEN) if rund else 0
	var p := PackedFloat32Array()
	p.resize(n + extra)
	var tief := 0.0
	var tiefer := 0.0
	var band := 0.0
	var knack := 0.0
	var knack_ton := 0.0
	var phase := 0.0
	var brand := art == "brand"
	for i in p.size():
		var t := float(i) / RATE
		var r := z.randf_range(-1.0, 1.0)
		tief += (r - tief) * 0.02
		tiefer += (tief - tiefer) * 0.05
		band += (r - band) * 0.35
		# Knacken: kurze, harte Impulse mit Nachklang, beim Brand dicht, bei der Glut selten
		if z.randf() < (0.0016 if brand else 0.00012):
			knack = z.randf_range(0.5, 1.0)
			knack_ton = z.randf_range(900.0, 2600.0)
		knack *= 0.992 if brand else 0.996
		phase += TAU * knack_ton / RATE
		var prassel := (band - tief) * knack * 1.4 + sin(phase) * knack * 0.25
		var x := 0.0
		if brand:
			var atem := 0.75 + 0.25 * sin(TAU * 0.33 * t) * sin(TAU * 0.71 * t + 1.0)
			x = tiefer * 9.0 * atem + tief * 1.6 * atem + prassel
		else:
			x = tiefer * 3.0 + prassel * 0.9 + (band - tief) * 0.03
		p[i] = x
	if rund:
		for i in extra:
			var a := float(i) / extra
			p[i] = p[i] * a + p[n + i] * (1.0 - a)
		p.resize(n)
	var wav := Stimme._zu_wav(Stimme._normieren(p, 0.75 if brand else 0.5))
	if rund:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = n
	return wav
