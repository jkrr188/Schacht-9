class_name Saalklang
extends RefCounted
## Klänge in Bajos Spielsaal (maps/bunker/markt/spielsaal/), einmal gebacken (klang/backen.gd -- saal):
##   tresor    – das Handrad der Tresortür dreht, vier Riegel schlagen zurück, die Tür seufzt auf
##   zu        – die Tresortür fällt ins Schloss, Riegel schießen vor
##   chip      – Kristallchips klimpern auf Filz oder Messing
##   rad       – das Grubenrad läuft: Stifte schnarren an der Lederzunge, werden langsamer, stehen
##   gewinn    – drei Glockentöne aus dem Förderturm, dazu Klimpern
##   verloren  – Bajos Kasse klappt zu, ein trockener Ton
##   heizen    – der Kessel heizt an: Brenner faucht, Wasser fängt an zu kochen (Schleife)
##   ablassen  – das Handrad wird aufgerissen: Dampf schießt heraus, Pfeife
##   platzen   – das Ventil fliegt: Knall, Blech, Zischen
##   aufzug    – der Schmuggelaufzug: Kette rasselt, Seilrolle singt, Anschlag
##   kiste     – Plombe reißt, der Deckel klappt, Kristalle singen an
##   karte     – eine Karte schnalzt aus dem Schlitten

const RATE := Bahnklang.RATE
const ARTEN := {"tresor": 2.4, "zu": 1.2, "chip": 0.5, "rad": 5.6, "gewinn": 1.6, "verloren": 0.8, "heizen": 2.0,
	"ablassen": 1.6, "platzen": 2.2, "aufzug": 2.4, "kiste": 1.4, "karte": 0.25}
const SCHLEIFEN := ["heizen"]


static func pfad(art: String) -> String:
	return Stimme.ORDNER + "saal_%s.wav" % art


static func rechnen(art: String) -> AudioStreamWAV:
	var z := RandomNumberGenerator.new()
	z.seed = hash("saal_" + art)
	var dauer: float = ARTEN.get(art, 1.0)
	var p := PackedFloat32Array()
	p.resize(int(RATE * dauer))
	var tief := 0.0
	var band := 0.0
	var phase := 0.0
	var naechster := 0.0
	for i in p.size():
		var t := float(i) / RATE
		var u := t / dauer
		var r := z.randf_range(-1.0, 1.0)
		tief += (r - tief) * 0.06
		band += (r - band) * 0.55
		var x := 0.0
		match art:
			"tresor":   # Ratschen des Handrads, darunter das schwere Seufzen der Tür
				phase += TAU * (48.0 - 14.0 * u) / RATE
				x = tief * 0.9 * smoothstep(0.55, 0.8, u) * (1.0 - smoothstep(0.9, 1.0, u)) + sin(phase) * 0.18 * smoothstep(0.6, 0.75, u) * (1.0 - u)
			"rad":      # Schnarren: die Abstände werden länger, bis es steht
				var tempo := 22.0 * pow(1.0 - u, 1.6) + 0.4
				if t >= naechster and u < 0.97:
					naechster = t + 1.0 / tempo
					Bahnklang._blech(p, t, 1850.0 + z.randf_range(-120.0, 120.0), 0.32, 70.0, [1.0, 2.3])
					Bahnklang._stoss(p, t, 420.0, 0.25, 90.0, z)
				x = tief * 0.12 * (1.0 - u)
			"heizen":   # Brenner faucht, Blasen steigen (läuft rund)
				var blasen := 1.0 if z.randf() < 0.004 else 0.0
				x = tief * 0.7 + (band - tief) * 0.12 + blasen * 0.5
			"ablassen":
				x = (band - tief) * 0.9 * exp(-u * 2.2) + tief * 0.4 * (1.0 - u)
				phase += TAU * (1240.0 + 60.0 * sin(t * 30.0)) / RATE
				x += sin(phase) * 0.25 * smoothstep(0.02, 0.1, u) * (1.0 - smoothstep(0.35, 0.7, u))
			"platzen":
				x = (band * 0.6 + tief * 1.4) * exp(-u * 3.0) * smoothstep(0.0, 0.01, t) + (band - tief) * 0.5 * smoothstep(0.1, 0.3, u) * (1.0 - u)
			"aufzug":   # Kette rasselt in schnellen Schlägen, die Seilrolle singt
				if t >= naechster and u < 0.82:
					naechster = t + z.randf_range(0.035, 0.06)
					Bahnklang._blech(p, t, 2600.0 + z.randf_range(-300.0, 300.0), 0.12, 60.0, [1.0, 1.7])
				phase += TAU * (220.0 + 40.0 * sin(u * PI)) / RATE
				x = sin(phase) * 0.12 * sin(PI * minf(u / 0.82, 1.0)) + tief * 0.3
		p[i] += x
	match art:
		"tresor":
			for k in 4:
				Bahnklang._stoss(p, 0.05 + k * 0.28, 260.0, 0.5, 30.0, z)
				Bahnklang._blech(p, 0.05 + k * 0.28, 1180.0 + k * 40.0, 0.25, 22.0)
			Bahnklang._stoss(p, 1.25, 70.0, 1.0, 10.0, z)
			Bahnklang._blech(p, 1.25, 330.0, 0.4, 8.0)
		"zu":
			Bahnklang._stoss(p, 0.0, 55.0, 1.4, 7.0, z)
			Bahnklang._blech(p, 0.0, 260.0, 0.5, 6.0)
			for k in 4:
				Bahnklang._stoss(p, 0.35 + k * 0.08, 300.0, 0.4, 40.0, z)
		"chip":
			for k in 6:
				Bahnklang._blech(p, k * 0.035 + z.randf_range(0.0, 0.02), 3100.0 + z.randf_range(-500.0, 600.0), 0.3, 45.0, [1.0, 1.52, 2.4])
		"rad":
			Bahnklang._stoss(p, 0.0, 90.0, 0.7, 12.0, z)
			Bahnklang._blech(p, 5.35, 1850.0, 0.45, 18.0, [1.0, 2.3])
		"gewinn":
			for k in 3:
				Bahnklang._blech(p, k * 0.22, [880.0, 1108.73, 1318.51][k], 0.4, 3.0, [1.0, 2.0, 3.01])
			for k in 8:
				Bahnklang._blech(p, 0.5 + k * 0.05, 3200.0 + z.randf_range(-600.0, 600.0), 0.2, 40.0, [1.0, 1.52])
		"verloren":
			Bahnklang._stoss(p, 0.0, 160.0, 0.8, 26.0, z)
			Bahnklang._blech(p, 0.0, 520.0, 0.3, 14.0)
			Bahnklang._blech(p, 0.15, 196.0, 0.3, 6.0, [1.0, 2.0])
		"ablassen":
			Bahnklang._stoss(p, 0.0, 200.0, 0.6, 24.0, z)
		"platzen":
			Bahnklang._stoss(p, 0.0, 40.0, 1.8, 5.0, z)
			Bahnklang._stoss(p, 0.0, 110.0, 1.0, 9.0, z)
			Bahnklang._blech(p, 0.02, 740.0, 0.5, 9.0)
			Bahnklang._blech(p, 0.3, 1400.0, 0.25, 12.0)
		"aufzug":
			Bahnklang._stoss(p, 1.95, 120.0, 0.9, 20.0, z)
			Bahnklang._blech(p, 1.95, 610.0, 0.3, 16.0)
		"kiste":
			Bahnklang._stoss(p, 0.0, 900.0, 0.3, 60.0, z)
			Bahnklang._stoss(p, 0.18, 180.0, 0.6, 26.0, z)
			for ton: float in [659.25, 987.77, 1318.51]:
				Bahnklang._blech(p, 0.32, ton, 0.22, 3.2, [1.0, 2.0, 3.01])
		"karte":
			for k in 2:
				Bahnklang._stoss(p, k * 0.03, 2400.0, 0.35, 120.0, z)
	return Stimme._zu_wav(Stimme._normieren(p, 0.85))
