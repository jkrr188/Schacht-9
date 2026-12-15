class_name Zecheklang
extends RefCounted
## Klänge der aufgewerteten Zeche-Räume (Paket 9, werk/ und maps/bunker/zeche/), einmal gebacken
## (klang/backen.gd -- zeche):
##   strahl    – der Wasserwerfer spritzt: hartes Rauschen mit Zischen und Prasseln (Schleife)
##   pumpe     – die Kreiselpumpe läuft an: Motor heult hoch, das Ventil schlägt auf
##   aus       – die Pumpe fällt ab: Heulen sackt, Ventil schließt, Nachtropfen
##   fuellen   – der Tank wird gefüllt: Wasser schießt ein, es gluckert, der Ton steigt mit dem Spiegel
##   klatschen – der Strahl trifft einen Körper: nasses Klatschen

const RATE := Bahnklang.RATE
const ARTEN := {"strahl": 2.0, "pumpe": 1.3, "aus": 1.2, "fuellen": 2.6, "klatschen": 0.35}
const SCHLEIFEN := ["strahl"]
const UEBERBLENDEN := 0.25   ## Sekunden, die eine Schleife am Ende in den Anfang blendet


static func pfad(art: String) -> String:
	return Stimme.ORDNER + "zeche_%s.wav" % art


static func rechnen(art: String) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = hash("zeche_" + art)
	var dauer: float = ARTEN.get(art, 1.0)
	var rund := art in SCHLEIFEN
	var n := int(RATE * dauer)
	var extra := int(RATE * UEBERBLENDEN) if rund else 0
	var p := PackedFloat32Array()
	p.resize(n + extra)
	var tief := 0.0
	var band := 0.0
	var hoch := 0.0
	var phase := 0.0
	var gurgel := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var u := minf(t / dauer, 1.0)
		var r := z.randf_range(-1.0, 1.0)
		tief += (r - tief) * 0.05
		band += (r - band) * 0.45
		hoch = r - band
		var x := 0.0
		match art:
			"strahl":   # Druckstrahl: breites Rauschen, oben zischt es, darin Prasseln (Tropfen auf Beton)
				var prassel := 1.0 if z.randf() < 0.02 else 0.0
				x = tief * 0.55 + band * 0.32 + hoch * 0.22 + prassel * z.randf_range(-0.5, 0.5)
				x *= 0.85 + 0.15 * sin(TAU * 5.3 * t) * sin(TAU * 0.5 * t)
			"pumpe":
				phase += TAU * (60.0 + 190.0 * smoothstep(0.0, 0.7, u)) / RATE
				x = (sin(phase) * 0.35 + sin(phase * 2.0) * 0.15 + sin(phase * 3.02) * 0.08) * smoothstep(0.0, 0.2, u)
				x += (band * 0.5 + tief * 0.4) * smoothstep(0.6, 0.85, u)
			"aus":
				phase += TAU * (250.0 - 200.0 * smoothstep(0.0, 0.8, u)) / RATE
				x = (sin(phase) * 0.3 + sin(phase * 2.0) * 0.12) * (1.0 - smoothstep(0.3, 0.9, u))
				x += (band * 0.5 + tief * 0.3) * (1.0 - smoothstep(0.0, 0.25, u))
			"fuellen":   # einschießendes Wasser, Blasen, ein Ton, der mit dem Spiegel steigt
				gurgel += (z.randf_range(-1.0, 1.0) * (1.0 if z.randf() < 0.01 else 0.0) - gurgel) * 0.02
				phase += TAU * (110.0 + 260.0 * u) / RATE
				x = (tief * 0.6 + band * 0.25) * smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.85, 1.0, u))
				x += sin(phase) * 0.1 * smoothstep(0.1, 0.3, u) * (1.0 - smoothstep(0.85, 1.0, u)) + gurgel * 2.0
			"klatschen":
				x = (band * 0.8 + tief * 0.9) * exp(-u * 9.0) * smoothstep(0.0, 0.004, t)
		p[i] += x
	match art:
		"pumpe":
			Bahnklang._stoss(p, 0.92, 90.0, 0.9, 14.0, z)
			Bahnklang._blech(p, 0.92, 420.0, 0.3, 12.0)
		"aus":
			Bahnklang._stoss(p, 0.4, 70.0, 0.7, 12.0, z)
			for k in 4:
				Bahnklang._blech(p, 0.6 + k * 0.13 + z.randf_range(0.0, 0.05), 1500.0 + z.randf_range(-300.0, 300.0), 0.1, 60.0, [1.0, 1.9])
	if rund:
		for i in extra:
			var a := float(i) / extra
			p[i] = p[i] * a + p[n + i] * (1.0 - a)
		p.resize(n)
	var wav := Stimme._zu_wav(Stimme._normieren(p, 0.8))
	if rund:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = n
	return wav
