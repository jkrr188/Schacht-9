class_name Lazarett
extends Grubenbau
## Das Lazarett der Grubenwehr im Südwesten des Rings: niedrig, cremeweiß, grün gekachelt, kaltes Neon. Betten hinter
## Vorhängen an Nord- und Südwand, die Aufnahme in der Mitte, der Behandlungsplatz unter der großen Leuchte. Im Bogen
## des Gleises (Nordostecke) steht das Gerät der Grubenwehr, davor der Schleifkorb mit dem, den sie zuletzt holten.
## Eine Schleifspur führt zur Westtür: Von dort, aus dem Alten Stollen, kamen die Ersten.
## 25,2 × 19,6 m, 4,5 m hoch. Türen: Norden (Bahnstollen zum Stimmlabor), Osten (Bahnstollen zum Reaktor), Westen
## (Alter Stollen). Das Gleis kommt von Osten und biegt nach Norden ab.

const SPRITZE_PREIS := 2500        ## Aufbauspritze: einmal mehr Leben
const SPRITZE_LEBEN := 50.0
const KALT := Color(0.84, 0.95, 0.94)
const SCHRIFT := Color(0.12, 0.25, 0.2, 0.85)
const BLUT := Color(0.22, 0.03, 0.02)

var _vorhang: Material


func alles() -> void:
	_in("lazarett")
	_vorhang = Stoffe.farbe(Color(0.56, 0.66, 0.6), 0.95)
	_betten()
	_aufnahme()
	_behandlung()
	_grubenwehr()
	_licht_und_leben()


## Bettenreihen an Nord- und Südwand (Kopf zur Wand), dazwischen Vorhänge an Schienen. Ein Bett im Norden ist ganz
## zugezogen: Dahinter brennt noch Licht.
func _betten() -> void:
	var b := 0
	for x: float in [2.2, 5.4, 8.6, 11.8]:
		_bett(_ort(x, 0, 1.25), 0.0, b % 2 == 1)
		_vorhang_quer(_ort(x + 1.6, 0, 0.05), 1.0)
		b += 1
	for x: float in [2.2, 5.4, 8.6]:
		_bett(_ort(x, 0, -1.25), 180.0, b % 2 == 0)
		_vorhang_quer(_ort(x + 1.6, 0, -0.05), -1.0)
		b += 1
	# das zugezogene Bett (zweites von Westen, Nordwand): Vorhang auch vorn, dahinter eine Lampe, die nie ausging
	var vorn := _ort(5.4, 0, 2.5)
	bau.block(vorn + Vector3(0, 1.25, 0), Vector3(3.2, 2.0, 0.03), _vorhang, false, 0.0, false)
	bau.block(vorn + Vector3(0, 2.3, 0), Vector3(3.2, 0.03, 0.05), _blech, false, 0.0, false)
	_schein(_ort(5.4, 1.5, 1.0), Color(1.0, 0.86, 0.6), 0.8, 3.2)
	_schild("NICHT WECKEN", vorn + Vector3(0, 1.75, 0.02), Vector3(0, 0, 1), 0.0034, Color(0.6, 0.08, 0.06, 0.9), "hand")
	# Bett 02 hängt an derselben Leitung wie der Injektor. Nach dem Kauf schlägt der Puls wieder.
	var monitor := vorn + Vector3(0,2.83,0)
	bau.block(monitor,Vector3(2.46,0.78,0.22),_blech,false,0,false)
	bau.block(monitor+Vector3.BACK*0.12,Vector3(2.33,0.67,0.04),_dunkel,false,0,false)
	for x: float in [-0.95,0.95]:
		_rohr(monitor+Vector3(x,0.39,0),_ort(5.4+x,float(_raum.hoehe),2.5),0.026)
	var status := _fertig_schild("02    /    000 BPM",monitor+Vector3(0,0.17,0.15),Vector3.BACK,0.0022,Color("ff8867"))
	status.shaded = false
	var spur := _fertig_schild("──────────────",monitor+Vector3(0,-0.12,0.15),Vector3.BACK,0.0021,Color("ff8867"))
	spur.shaded = false
	bunker.anker["bett02"] = status
	bunker.anker["pulslinie"] = spur
	# Nachttische an der Nordwand.
	for x: float in [2.2, 8.6, 11.8]:
		bau.block(_ort(x + 0.75, 0.3, 0.45), Vector3(0.45, 0.6, 0.45), Stoffe.farbe(Color(0.7, 0.72, 0.66), 0.7), true, 0.0, false)
	_dingo("glas", _ort(2.95, 0.6, 0.45))
	_dingo("flasche", _ort(9.35, 0.6, 0.42), 2)


func _bett(ort: Vector3, drehung: float, blutig: bool) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	_req("krankenbett", ort, drehung, {}, false)
	var akte := ort + b * Vector3(0,0.67,1.15)
	bau.block(akte,Vector3(0.32,0.39,0.034),_blech,false,drehung,false)
	bau.block(akte+b.z*0.024,Vector3(0.27,0.34,0.012),Stoffe.farbe(Color("c3b598"),0.85),false,drehung,false)
	var nummer := roundi((ort.x-_r.position.x-2.2)/3.2)+1+(4 if drehung != 0 else 0)
	_fertig_schild("09-%02d" % nummer,akte+b.z*0.032,b.z,0.00086,Color("442320"))
	if blutig:
		bau.block(ort + b * Vector3(0.1, 0.645, 0.5), Vector3(0.7, 0.04, 0.9), Stoffe.farbe(Color(0.3, 0.06, 0.05), 0.9), false, drehung + 8.0, false)
	bau.kollision(Transform3D(b, ort + b * Vector3(0, 0.45, 0.1)), Vector3(1.0, 0.9, 2.05))


## Vorhang von der Wand in den Raum (richtung +1 = nach Süden): dünn, ohne Kollision, an einer Schiene.
func _vorhang_quer(wand: Vector3, richtung: float) -> void:
	var lang := _zufall.randf_range(1.5, 2.3)
	var mitte := wand + Vector3(0, 0, richtung * (lang / 2.0 + 0.1))
	bau.block(mitte + Vector3(0, 1.25, 0), Vector3(0.03, 2.0, lang), _vorhang, false, 0.0, false)
	bau.block(wand + Vector3(0, 2.3, richtung * 1.25), Vector3(0.05, 0.03, 2.5), _blech, false, 0.0, false)


## Aufnahme: Tresen mit Rechner und Akten, darüber die Tafel der Belegung. Wer von den Gleisen kommt, steht davor.
func _aufnahme() -> void:
	var ort := _ort(14.6, 0, 9.8)
	_req("tresen", ort, 0.0, {}, false)
	for teil: Array in [[Vector3(0, 0, -1.2), Vector3(3.4, 1.05, 0.5)], [Vector3(0, 0, 1.2), Vector3(3.4, 1.05, 0.5)], [Vector3(1.45, 0, 0), Vector3(0.5, 1.05, 1.9)]]:
		_klotz(ort + (teil[0] as Vector3), teil[1])
	_req("monitor", ort + Vector3(-0.6, 1.09, -1.2), 90.0, {}, false)
	_req("rechner", ort + Vector3(0.8, 1.09, 1.2), 90.0, {}, false)
	_req("stuhl", ort + Vector3(0.2, 0, 0), -90.0, {}, false)
	for i in 4:
		bau.block(ort + Vector3(-1.2 + i * 0.22, 1.13, 1.3), Vector3(0.18, 0.06, 0.26), Stoffe.farbe([Color(0.5, 0.18, 0.12), Color(0.2, 0.3, 0.42), Color(0.7, 0.66, 0.5)][i % 3], 0.9), false, i * 9.0, false)
	_radio(ort + Vector3(1.45, 1.07, 0.6), 90.0)
	_schild("AUFNAHME", ort + Vector3(1.72, 0.58, 0), Vector3(1, 0, 0), 0.0042, SCHRIFT)
	# Belegungstafel hängt von der Decke über dem Tresen
	var h: float = _raum.hoehe
	var tafel := ort + Vector3(1.5, 2.75, 0)
	bau.block(tafel, Vector3(0.05, 0.9, 2.4), Stoffe.farbe(Color(0.08, 0.1, 0.09), 0.8), false, 0.0, false)
	for z: float in [-1.0, 1.0]:
		bau.block(tafel + Vector3(0, (h - 2.75 + 0.45) / 2.0, z), Vector3(0.02, h - 2.75 - 0.45, 0.02), _dunkel, false, 0.0, false)
	_schild("BELEGUNG", tafel + Vector3(0.03, 0.31, 0), Vector3(1, 0, 0), 0.0022, Color(0.9, 0.9, 0.86, 0.8), "kreide")
	_schild("BETT 1–7: BELEGT\nBETT 2: NICHT WECKEN\nENTLASSEN: 0", tafel + Vector3(0.03, -0.13, 0), Vector3(1, 0, 0), 0.0017, Color(0.9, 0.9, 0.86, 0.75), "kreide")


## Behandlungsplatz im Süden unter der großen Leuchte, daneben der umgestoßene Rollwagen. Von hier führt die
## Schleifspur quer durch den Saal zur Westtür.
func _behandlung() -> void:
	var tisch := _ort(13.6, 0, -4.4)
	_req("optisch", tisch, 0.0, {}, false)
	_klotz(tisch, Vector3(0.8, 1.0, 2.1))
	_fleck(tisch + Vector3(-0.6, 0, 1.0), Vector2(2.2, 1.4), 30.0, BLUT)
	var op := tisch + Vector3(0, 2.9, 0)
	bau.zylinder(op, 0.85, 0.12, Stoffe.metall(Color(0.7, 0.72, 0.72), 0.3, 0.8))
	for i in 7:
		var w := i * TAU / 7.0
		bau.zylinder(op + Vector3(cos(w) * 0.55, -0.07, sin(w) * 0.55), 0.17, 0.03, Stoffe.leucht(Color(0.9, 1.0, 0.95), 3.0))
	_rohr(op + Vector3(0, 0.06, 0), tisch + Vector3(0, float(_raum.hoehe), 0), 0.05)
	_strahler(op + Vector3(0, -0.1, 0), tisch + Vector3(0, 0.9, 0), 10.0, 44.0, Color(0.9, 1.0, 0.96), true, true)
	# Schleifspur zur Westtür (Alter Stollen): Flecken in einer leicht schlingernden Linie
	var ziel := _ort(0.4, 0, 9.8)
	var von := tisch + Vector3(-1.4, 0, 0.6)
	for i in 22:
		var u := (i + 0.5) / 22.0
		var p := von.lerp(ziel, u) + Vector3(0, 0, sin(u * 7.0) * 0.3)
		_fleck(p, Vector2(0.75, 0.2 + 0.07 * (i % 3)), rad_to_deg(atan2(ziel.x - von.x, ziel.z - von.z)) + 90.0 + sin(u * 9.0) * 14.0, BLUT.darkened(0.25))
	# Sanitätsschrank mit der Aufbauspritze an der Nordwand neben dem Tor
	_sanitaetsschrank(_wand("n", 15.2), Vector3(0, 0, 1))
	# Röntgenschirm an der Westwand: Milchglas, hinter dem manchmal jemand vorbeigeht
	_spuk("schatten", _wand("w", 14.6), 90.0, 3.6)
	_schild("ISOLIERZIMMER · KEIN ZUTRITT", _wand("w", 14.6, 2.95) + Vector3(0.04, 0, 0), Vector3(1, 0, 0), 0.0032, Color(0.7, 0.12, 0.08, 0.9), "email")
	for z: float in [4.2, 5.3]:
		_schrank(_wand("w", z), Vector3(1, 0, 0), Color(0.78, 0.8, 0.78))
	_wichtel(_wand("w", 5.3, 1.92) + Vector3(0.25, 0, 0), 90.0)


## Sanitätsschrank mit der Aufbauspritze: weißer Wandschrank mit grünem Kreuz, einmal pro Partie mehr Leben.
func _sanitaetsschrank(wand: Vector3, normale: Vector3) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	_req("sanitaetsschrank", wand, dreh, {}, false)
	bau.kollision(Transform3D(b, wand + b * Vector3(0, 1.4, 0.2)), Vector3(1.4, 1.6, 0.4))
	var ampullen: Array[MeshInstance3D] = []
	var kreuz := Stoffe.leucht(Color(0.2, 1.0, 0.45), 2.2)
	bau.block(wand + b * Vector3(0, 2.45, 0.05), Vector3(0.5, 0.14, 0.06), kreuz, false, dreh, false)
	bau.block(wand + b * Vector3(0, 2.45, 0.05), Vector3(0.14, 0.5, 0.06), kreuz, false, dreh, false)
	for i in 4:
		ampullen.append(bau.zylinder(wand + b * Vector3(-0.45 + i * 0.3, 0.96, 0.22), 0.05, 0.22, Stoffe.fluessigkeit(Color(0.25, 0.95, 0.5), 1.2), Vector3.UP, false, 8))
	var schild := _schild(tr("AUFBAUSPRITZE · +%d LEBEN") % int(Lazarett.SPRITZE_LEBEN), wand + b * Vector3(0, 2.8, 0.06), normale, 0.0045, Color(0.1, 0.45, 0.25, 0.95), "email")
	var l := OmniLight3D.new()
	l.position = wand + b * Vector3(0, 2.0, 0.8)
	l.light_color = Color(0.6, 1.0, 0.75)
	l.light_energy = 0.6
	l.omni_range = 2.4
	l.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	bau.wurzel.add_child(l)
	var k := Kaufpunkt.new()
	k.einrichten("Aufbauspritze (+50 Leben)", Lazarett.SPRITZE_PREIS, bunker.konto, 2.4)
	k.position = wand + b * Vector3(0, 1.3, 0.6)
	k.benutzt.connect(bunker.aufbauspritze.bind(k, Lazarett.SPRITZE_LEBEN, kreuz))   # nicht an diese Einrichtung binden: sie lebt nur beim Bauen
	bunker.anker["injektor"] = k
	var status: Label3D = bunker.anker.bett02
	var spur: Label3D = bunker.anker.pulslinie
	k.benutzt.connect(func(_sp: Spieler):
		for glas in ampullen:
			glas.hide()
		l.light_energy = 0.0
		kreuz.albedo_color = Color("35453d")
		schild.text = "EMPTY" if Sprache.englisch() else "LEER"
		status.text = "02    /    187 BPM"
		status.modulate = Color("77ffc4")
		spur.text = "──╱╲──╱╲──╱╲──"
		spur.modulate = status.modulate
		Effekte.klang_bei(status.get_tree().current_scene,Kleinklang.blech(),status.global_position,-9.0,0.58)
	,CONNECT_ONE_SHOT)
	bunker.add_child(k)


## Im Bogen des Gleises (Nordostecke): das Gerät der Grubenwehr, der Schleifkorb mit dem Leichensack, das grüne Kreuz.
func _grubenwehr() -> void:
	for z: float in [1.2, 2.3, 3.4]:
		_schrank(_wand("o", z), Vector3(-1, 0, 0), Color(0.6, 0.16, 0.1))
	_schild("GRUBENWEHR · GERÄT", _wand("o", 2.3, 2.5) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0052, Color(0.5, 0.1, 0.07, 0.9), "schablone")
	_schild("ERST DAS GERÄT. DANN DER KAMERAD.", _wand("o", 2.3, 2.15) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0026, SCHRIFT, "schablone")
	_leuchtkasten("+", _wand("o", 6.4, 2.7), Vector3(-1, 0, 0), 0.9, Color(0.3, 1.0, 0.5), 0.9, 1.5)
	_glimmen(_wand("o", 6.4, 2.7) + Vector3(-1.2, 0, 0), Color(0.4, 1.0, 0.6), 1.6, 7.0)
	var korb := _ort(-1.9, 0, 6.2)
	_req("schleifkorb", korb, 12.0, {}, false)
	_klotz(korb, Vector3(0.7, 0.4, 2.1), 12.0)
	_schreck("sack", korb + Vector3(0, 0.12, 0), 12.0)
	_notiz("sack", _wand("o", 7.9, 1.4), Vector3(-1, 0, 0))
	_req("schleifkorb", _wand("o", 4.6, 0.0) + Vector3(-0.22, 0.95, 0), 0.0, {}, false, Vector3.ONE)
	bau.modell(PROPS + "blood_1.gltf", korb + Vector3(-0.9, 0, 0.8), 60.0, 0.8, false)


func _licht_und_leben() -> void:
	var h: float = _raum.hoehe
	# kaltes Neon über dem Saal (eine Röhre flackert), Notlicht
	for p: Array in [[4.0, 5.2, false, false], [10.4, 5.2, false, true], [4.0, 14.4, true, false], [10.4, 14.4, false, false],
			[16.6, 9.8, false, false], [22.8, 4.4, false, false]]:
		licht.neonroehre(_ort(p[0], h - 0.3, p[1]), false, p[2], p[3], true, KALT, 3.4, 12.0)
	licht.notlampe(_wand("w", 6.6, 2.9) + Vector3(0.07, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("s", 14.0, 2.9) + Vector3(0, 0, -0.07), Vector3(0, 0, -1), true)
	licht.notlampe(_wand("o", 11.0, 2.9) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0))
	# Blutwäsche (Zweig Blut) an der Südwand, östlich der Schrift
	_maschine("blut", _wand("s", 18.2), _dreh(_normale("s")))
	_schild("LAZARETT", _wand("s", 13.6, 3.72) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.009, SCHRIFT)
	_schild("RUHE · DIE SCHICHT SCHLÄFT", _wand("s", 13.6, 2.92) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0034, SCHRIFT, "email")
	_schild("← ALTER STOLLEN · GESPERRT SEIT 1961", _wand("w", 9.8, 4.1) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.004, Color(0.7, 0.12, 0.08, 0.9), "email")
	_schirm(_wand("n", 10.2, 2.0), Vector3(0, 0, 1), 0.9, "ekg")
	_schalter(_wand("n", 16.5, 1.35), Vector3(0, 0, 1), BunkerPlan.LAZARETT)
	_kanal(_ort(0.5, h - 0.35, 3.4), _ort(17.0, h - 0.35, 3.4), 0.6, 0.4)
	_rinne(_ort(12.0, 0, -6.0), _ort(15.4, 0, -6.0))
