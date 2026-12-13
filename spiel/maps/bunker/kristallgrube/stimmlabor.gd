class_name Stimmlabor
extends Grubenbau
## Das Stimmlabor an der Westseite des Rings: Hier wurden die Rohkristalle auf ihren Ton gebracht. Ein schalltoter Raum,
## schwarz, Wände und Decke voller Schaumkeile; nur ein warmes Lichtband unter dem Sims und in der Mitte der Stimmring,
## in dem ein Kristall schwebt und leise singt. Man kann ihn anschlagen (Stimmring). 25,2 × 19,6 m, 6 m hoch.
## Türen: Norden und Süden am Ostende (Bahnstollen), im Osten das Schott zum Krater; das Gleis läuft 2,8 m vor der
## Ostwand durch.

const WARM := Color(1.0, 0.78, 0.5)
const SCHRIFT := Color(0.86, 0.84, 0.76, 0.8)
const KREIDE := Color(0.9, 0.9, 0.86, 0.75)
const SIMS := 2.3            ## Höhe des Simses; darüber die Keile
const KEIL := 0.8            ## Kantenlänge einer Keilkachel


func alles() -> void:
	_in("stimmlabor")
	_keile()
	_sims()
	var ring := _ort(10.6, 0, 9.8)
	_stimmring(ring)
	_messplaetze(ring)
	_proben()
	_licht_und_leben(ring)


## Freie Wandstücke einer Seite (Meter ab West bzw. Nord), ohne die Durchgänge. Gibt [[von, bis], …] zurück.
func _wandstuecke(seite: String, luft := 0.0) -> Array:
	var lang := _r.size.x if seite in ["n", "s"] else _r.size.y
	var start := _r.position.x if seite in ["n", "s"] else _r.position.y
	var i_raum := BunkerPlan.RAEUME.find(_raum)
	var stuecke := []
	var ab := 0.0
	for s in BunkerPlan.seiten(_r):
		if s.seite != seite:
			continue
		for d: Dictionary in BunkerPlan.durchgaenge(i_raum, s):
			var von := float(d.von) - start - luft
			if von > ab + 0.05:
				stuecke.append([ab, von])
			ab = float(d.bis) - start + luft
	if lang > ab + 0.05:
		stuecke.append([ab, lang])
	return stuecke


## Keilkacheln an allen Wänden über dem Sims und unter der ganzen Decke: ein einziges MultiMesh. Jede zweite Kachel ist
## um 90° gedreht (so schluckt die Wand jeden Schall, und das Auge findet kein Muster zum Festhalten).
func _keile() -> void:
	var h: float = _raum.hoehe
	var lagen := []
	var reihen := int((h - 0.4 - SIMS) / KEIL)
	for seite: String in ["n", "s", "w", "o"]:
		var lang := _r.size.x if seite in ["n", "s"] else _r.size.y
		var n := int(lang / KEIL)
		var rand := (lang - n * KEIL) / 2.0
		var frei := _wandstuecke(seite, 0.3)
		var grund := Basis(Vector3.UP, deg_to_rad(_dreh(_normale(seite))))
		for i in n:
			var t := rand + (i + 0.5) * KEIL
			var an_wand := false
			for st: Array in frei:
				if t > float(st[0]) and t < float(st[1]):
					an_wand = true
			for reihe in reihen:
				var y := SIMS + 0.12 + (reihe + 0.5) * KEIL
				if not an_wand and y - KEIL / 2.0 < 3.9:
					continue    # über dem Tor bleibt der Sturz frei
				var b := grund * Basis(Vector3(0, 0, 1), PI / 2.0) if (i + reihe) % 2 == 1 else grund
				lagen.append(Transform3D(b, _wand(seite, t, y)))
	var nx := int(_r.size.x / KEIL)
	var nz := int(_r.size.y / KEIL)
	var unten := Basis(Vector3.RIGHT, PI / 2.0)
	for ix in nx:
		for iz in nz:
			var ort := _ort((_r.size.x - nx * KEIL) / 2.0 + (ix + 0.5) * KEIL, h - 0.01, (_r.size.y - nz * KEIL) / 2.0 + (iz + 0.5) * KEIL)
			var b := unten * Basis(Vector3(0, 0, 1), PI / 2.0) if (ix + iz) % 2 == 1 else unten
			lagen.append(Transform3D(b, ort))
	_viele_req("schallkeil", lagen)


## Sims rund um den Raum: dunkles Holz mit Messingkante, darunter das warme Lichtband (am Netz). Unter dem Sims ist die
## Wand mit schwarzem Stoff bespannt, alle 1,2 m eine Leiste.
func _sims() -> void:
	var holz := Stoffe.holz(Color(0.1, 0.07, 0.05), 0.6)
	var messing := Stoffe.metall(Color(0.62, 0.48, 0.2), 0.35, 0.9)
	var band: StandardMaterial3D = Stoffe.leucht(WARM, 2.2).duplicate()
	var leiste := Stoffe.farbe(Color(0.09, 0.09, 0.095), 0.6)
	var erste := true
	for seite: String in ["n", "s", "w", "o"]:
		var n := _normale(seite)
		var laengs := Vector3(1, 0, 0) if seite in ["n", "s"] else Vector3(0, 0, 1)
		for st: Array in _wandstuecke(seite):
			var a := _wand(seite, float(st[0]), SIMS)
			var b := _wand(seite, float(st[1]), SIMS)
			var m := (a + b) / 2.0
			var lang := a.distance_to(b)
			var quer := Vector3(absf(n.x), 0, absf(n.z))
			bau.block(m + n * 0.3, laengs * lang + quer * 0.6 + Vector3(0, 0.07, 0), holz, false, 0.0, false)
			bau.block(m + n * 0.6 + Vector3(0, -0.01, 0), laengs * lang + quer * 0.025 + Vector3(0, 0.09, 0), messing, false, 0.0, false)
			_leuchtband(a + n * 0.42 + Vector3(0, -0.06, 0), b + n * 0.42 + Vector3(0, -0.06, 0), band, 0.045)
			var felder := maxi(1, int(round(lang / 1.2)))
			for i in felder + 1:
				bau.block(a.lerp(b, float(i) / felder) + n * 0.02 + Vector3(0, -SIMS / 2.0, 0), laengs * 0.05 + quer * 0.035 + Vector3(0, SIMS, 0), leiste, false, 0.0, false)
			# Licht des Bandes: alle rund 6 m ein Glimmen am Netz
			var lichter := maxi(1, int(round(lang / 6.5)))
			for i in lichter:
				_glimmen(a.lerp(b, (i + 0.5) / lichter) + n * 1.0 + Vector3(0, 0.45, 0), WARM, 1.7, 8.0, band if erste else null, 0.0)
				erste = false


## Der Stimmring in der Raummitte (schaut nach Osten, zum Gleis): Sockel, Kupferring mit zwölf Spulen, drei Stimmgabeln,
## darin der schwebende Kristall. Die Polschuhe glimmen erst mit dem Strom, der Kristall leuchtet immer.
func _stimmring(fuss: Vector3) -> void:
	var dreh := 90.0
	var mitte := fuss + Vector3(0, 2.6, 0)
	var pole: StandardMaterial3D = Stoffe.leucht(KRISTALL, 3.0).duplicate()
	_req("stimmring", fuss, dreh, {"leucht-kern": pole}, false)
	_klotz(fuss, Vector3(3.9, 0.4, 3.9))
	_klotz(fuss, Vector3(3.9, 0.4, 3.9), 45.0)
	_klotz(fuss, Vector3(4.5, 4.7, 0.7), dreh)
	_glimmen(mitte + Vector3(1.2, 0, 0), KRISTALL, 1.6, 7.0, pole, 0.0)
	# Schwingboden: schwarze Gummimatte mit Messingreif, darauf stehen die Mikrofone
	var matte := bau.zylinder(fuss + Vector3(0, 0.006, 0), 4.3, 0.012, Stoffe.farbe(Color(0.035, 0.035, 0.04), 0.95), Vector3.UP, false, 48)
	matte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reif := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 4.24
	torus.outer_radius = 4.3
	torus.rings = 64
	torus.ring_segments = 4
	torus.material = Stoffe.metall(Color(0.62, 0.48, 0.2), 0.35, 0.9)
	reif.mesh = torus
	reif.position = fuss + Vector3(0, 0.012, 0)
	reif.scale = Vector3(1, 0.3, 1)
	reif.layers = bau.ebene
	reif.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bau.wurzel.add_child(reif)
	# Der Kristall: eigenes Material (er leuchtet beim Anschlag auf), schwebt und dreht sich auch ohne Strom
	var stoff: StandardMaterial3D = Stoffe.kristall(KRISTALL, Stimmring.RUHE).duplicate()
	var dreher := _dreher("stimmkristall", Transform3D(Basis.IDENTITY, mitte), Vector3.UP, 0.5, {"leucht-kristall": stoff}, false)
	dreher.schweben = 0.1
	var schein := _schein(mitte, KRISTALL, 1.9, 13.0)
	var griff := _bei(fuss, dreh, Vector3(1.45, 1.45, 1.25))
	var ring := Stimmring.new().bauen(bunker, mitte, Vector3(1, 0, 0), griff, stoff, schein, dreher)
	bunker.anker["stimmring"] = ring
	# Hinweis an der Gabel: kleines Messingschild auf einem Ständer
	var tafel := _bei(fuss, dreh, Vector3(2.05, 0, 1.75))
	bau.block(tafel + Vector3(0, 0.5, 0), Vector3(0.03, 1.0, 0.03), _dunkel, false, 0.0, false)
	bau.block(tafel + Vector3(0, 1.05, 0), Vector3(0.03, 0.2, 0.34), Stoffe.metall(Color(0.62, 0.48, 0.2), 0.4, 0.9), false, 0.0, false)
	_schild("GABEL ANSCHLAGEN\nNUR AUF ANWEISUNG", tafel + Vector3(0.02, 1.05, 0), Vector3(1, 0, 0), 0.0012, Color(0.08, 0.06, 0.03, 0.95))


## Messplätze: zwei Pulte flankieren den Zugang von Osten, eines steht im Westen hinter dem Ring. Sechs Messmikrofone
## im Kreis um den Kristall, ihre Kabel laufen über die Matte zu den Pulten.
func _messplaetze(ring: Vector3) -> void:
	var schirm := {"leucht-schirm": Stoffe.leucht(Color(0.45, 1.0, 0.6), 1.6), "leucht-anzeige": Stoffe.leucht(Color(1.0, 0.85, 0.55), 0.9)}
	var pulte := [[ring + Vector3(5.2, 0, -3.1), 90.0], [ring + Vector3(5.2, 0, 3.1), 90.0], [ring + Vector3(-5.4, 0, 0.0), -90.0]]
	for p: Array in pulte:
		var ort: Vector3 = p[0]
		var dreh: float = p[1]
		_req("messpult", ort, dreh, schirm, true, Vector3.ONE, AABB(Vector3(-0.95, 0, -0.45), Vector3(1.9, 1.4, 0.9)))
		_req("stuhl", _bei(ort, dreh, Vector3(_zufall.randf_range(-0.3, 0.3), 0, 1.05)), dreh + 180.0 + _zufall.randf_range(-35.0, 35.0), {}, false)
	var kabel := []
	for w: float in [58.0, 122.0, 152.0, 208.0, 238.0, 302.0]:
		var a := deg_to_rad(w)
		var ort := ring + Vector3(cos(a), 0, sin(a)) * 3.3
		_req("mikrofon", ort, rad_to_deg(atan2(-cos(a), -sin(a))), {}, false)
		_klotz(ort, Vector3(0.3, 1.7, 0.3))
		var ziel: Vector3 = pulte[0][0] if w > 270.0 else (pulte[1][0] if w < 90.0 else pulte[2][0])
		var knick := ring + Vector3(cos(a), 0, sin(a)) * 4.6
		kabel.append([ort + Vector3(0, 0.02, 0), knick + Vector3(0, 0.02, 0)])
		kabel.append([knick + Vector3(0, 0.02, 0), ziel + Vector3(0, 0.02, 0)])
	_staebe(kabel, 0.012, Stoffe.farbe(Color(0.03, 0.03, 0.03), 0.8), 4)
	# Der Zettel des Stimmers liegt auf dem Nordpult
	var blatt := _notiz("labor", _bei(pulte[0][0], 90.0, Vector3(-0.5, 0.81, 0.28)), Vector3.ZERO)
	blatt.rotation.y = 0.4
	_dingo("glas", _bei(pulte[1][0], 90.0, Vector3(0.6, 0.8, 0.3)), 2)


## Gestimmte Proben an der Westwand: sechs Kristalle auf dem Brett, jeder mit seinem Ton. Daneben die Stimmtafel.
func _proben() -> void:
	var brett := _wand("w", 5.3, 1.2)
	_wandbrett(brett, Vector3(1, 0, 0), 4.4)
	var arten := ["echo", "ueberspannung", "kristallsaat", "singularitaet", "seelenfaden", "zeitriss"]
	var toene := ["392 Hz", "440 Hz", "494 Hz", "523 Hz", "587 Hz", "659 Hz"]
	for i in arten.size():
		var ort := brett + Vector3(0.16, 0.0, -1.85 + i * 0.74)
		_req("resonanzkristall_" + arten[i], ort, i * 40.0, {}, false, Vector3.ONE * 0.5)
		_schild(toene[i], ort + Vector3(0.15, -0.09, 0), Vector3(1, 0, 0), 0.0011, Color(0.9, 0.86, 0.7, 0.9))
	_schein(brett + Vector3(0.6, 0.3, 0), Color(0.8, 0.75, 1.0), 0.7, 4.5)
	_schild("GESTIMMTE PROBEN", brett + Vector3(0.03, 0.75, 0), Vector3(1, 0, 0), 0.0045, SCHRIFT)
	# Vitrine vor dem Brett: Glas im Messingrahmen (Scheibe, springt beim ersten Schuss)
	var vitrine := brett + Vector3(0.42, 0.43, 0)
	Scheibe.setzen(bau.wurzel, vitrine, 4.3, 0.84, Vector3(1, 0, 0), "klar", bau.ebene, _y)
	var messing := Stoffe.metall(Color(0.7, 0.55, 0.25), 0.3, 1.0)
	for y: float in [-0.435, 0.435]:
		bau.block(vitrine + Vector3(-0.2, y, 0), Vector3(0.44, 0.03, 4.36), messing, false, 0.0, false)
	for z: float in [-2.17, 2.17]:
		bau.block(vitrine + Vector3(-0.2, 0, z), Vector3(0.44, 0.9, 0.03), messing, false, 0.0, false)
	# Stimmtafel an der Nordwand: die letzte Messreihe in Kreide
	var tafel := _wand("n", 14.0, 1.35)
	bau.block(tafel + Vector3(0, 0, 0.02), Vector3(3.0, 1.5, 0.04), Stoffe.farbe(Color(0.05, 0.08, 0.07), 0.9), false, 0.0, false)
	bau.block(tafel + Vector3(0, -0.78, 0.05), Vector3(3.1, 0.05, 0.1), Stoffe.holz(Color(0.2, 0.13, 0.08), 0.7), false, 0.0, false)
	_schild("STIMMPLAN · SCHICHT C", tafel + Vector3(0, 0.56, 0.045), Vector3(0, 0, 1), 0.0026, KREIDE, "kreide")
	_schild("ROH AUS DEM BRECHER:  431 Hz ± 9\nNACH DEM STIMMEN:  440,0 Hz\nMUTTERADER:  singt von selbst.\nSeit Dienstag antwortet sie.", tafel + Vector3(0, -0.12, 0.045), Vector3(0, 0, 1), 0.002, KREIDE, "kreide")
	# Bildschirm neben Probe 7, links vom Schott der Schwarzen Kapelle (bei 5,6–8,4 m; rechts davon hängen die Klangstäbe)
	_schirm(_wand("n", 3.8, 1.5), Vector3(0, 0, 1), 1.5, "laden")


func _licht_und_leben(ring: Vector3) -> void:
	var h: float = _raum.hoehe
	# Licht: drei enge warme Kegel auf die Pulte, sonst nur Band und Kristall. Rotes „Aufnahme“ über beiden Türen
	licht.haengelampe(ring + Vector3(5.6, h - 0.75, -3.1), false, false, 6.0, 40.0)
	licht.haengelampe(ring + Vector3(5.6, h - 0.75, 3.1), true, true, 6.0, 40.0)
	licht.haengelampe(ring + Vector3(-5.8, h - 0.75, 0.0), false, false, 6.0, 40.0)
	_leuchtkasten("RUHE · AUFNAHME", _wand("n", 16.45, 2.02), Vector3(0, 0, 1), 1.9, Color(1.0, 0.2, 0.12), 0.34, 1.0)
	_leuchtkasten("RUHE · AUFNAHME", _wand("s", 5.0, 2.02), Vector3(0, 0, -1), 1.9, Color(1.0, 0.2, 0.12), 0.34, 1.0)
	licht.notlampe(_wand("w", 12.3, 2.0) + Vector3(0.07, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("o", 9.8, 2.0) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	_schild("STIMMLABOR", _wand("o", 9.8, 1.72) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.008, SCHRIFT)
	_schild("JEDES WORT KOSTET EINE MESSUNG", _wand("o", 9.8, 1.08) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0032, SCHRIFT, "email")
	_bodenlinie(_ort(-4.45, 0, 0.3), _ort(-4.45, 0, -0.3))
	# Kaufbares und Leben
	bunker.wandkauf("doppelflinte", _wand("s", 18.6), Vector3(0, 0, -1))
	_schalter(_wand("s", 17.2, 1.35), Vector3(0, 0, -1), BunkerPlan.STIMMLABOR)
	_wichtel(_ort(0.3, SIMS + 0.04, 17.9), 60.0)
	_spuk("lichtaus", _mitte(), 0.0, h)
	_probe_sieben(_ort(1.7, 0, 1.7))
	# Klangbad (Zweig Klang): steht frei in der Südwestecke und schaut schräg zum Stimmring
	_maschine("klang", _ort(3.4, 0, 16.2), 135.0)
	bau.modell(PROPS + "blood_1.gltf", ring + Vector3(3.4, 0.0, 1.2), 10.0, 0.7, false)
	var rechner := [load(KLANG + "computerNoise_000.ogg"), load(KLANG + "computerNoise_001.ogg")]
	bunker.umgebungsgeraeusch(rechner, [ring + Vector3(5.2, 1.2, -3.1), ring + Vector3(-5.4, 1.2, 0.0)], Vector2(3.0, 8.0), -20.0, true)


## Probe 7 in der dunklen Nordwestecke, gleich neben dem Brett mit den sechs gestimmten Kristallen: der Hauer, an dem
## sie die Töne ausprobiert haben. Steht in seiner Glasröhre, dreht den Kopf langsam mit, wenn man durch den Raum
## geht, und schlägt an die Scheibe, wenn man zu nahe kommt (Spuk „blick“). Im schalltoten Raum hört man davon fast
## nichts: Das macht es schlimmer.
## (Die anderen Ecken sind vergeben: im Südwesten kommen Schacht und Rohr der Einstiege heraus, im Osten läuft das Gleis.)
func _probe_sieben(fuss: Vector3) -> void:
	var h: float = _raum.hoehe
	var gier := 45.0   # schaut aus der Ecke in den Raum
	var blau: StandardMaterial3D = Stoffe.leucht(KRISTALL, 1.3)
	bau.zylinder(fuss + Vector3(0, 0.2, 0), 0.95, 0.4, _dunkel, Vector3.UP, true, 20)
	bau.zylinder(fuss + Vector3(0, 0.415, 0), 0.74, 0.03, blau, Vector3.UP, false, 20)
	_glasroehre(fuss + Vector3(0, 0.4, 0), 0.8, 2.6)
	_spuk("blick", fuss + Vector3(0, 0.45, 0), gier)
	# Schläuche und Messleitung von der Decke in den Deckel, Elektroden-Kabel zum Sims
	for d: Vector3 in [Vector3(-0.3, 0, 0.1), Vector3(0.25, 0, -0.2)]:
		_rohr(fuss + d + Vector3(0, h - 0.4, 0), fuss + d * 0.6 + Vector3(0, 2.95, 0), 0.035, _dunkel)
	_rohr(fuss + Vector3(-0.5, 2.95, 0.5), fuss + Vector3(-1.3, SIMS + 0.1, 0.2), 0.015, _dunkel)
	_schein(fuss + Vector3(0.5, 1.5, 0.5), KRISTALL, 0.4, 3.6)
	var vorn := Basis(Vector3.UP, deg_to_rad(gier)) * Vector3(0, 0, 1)
	_schild("PROBE 7", fuss + vorn * 0.96 + Vector3(0, 0.24, 0), vorn, 0.0032, Color(0.7, 0.95, 1.0, 0.9))
	_schild("HÖRT ALLES. NICHT ANSPRECHEN.", fuss + vorn * 0.96 + Vector3(0, 0.1, 0), vorn, 0.0011, Color(0.9, 0.86, 0.7, 0.85))
