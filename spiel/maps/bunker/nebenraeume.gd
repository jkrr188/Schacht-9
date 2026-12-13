class_name Nebenraeume
extends Grubenbau
## Pro Partie. Die Gänge gehören zur jeweiligen Station, damit Licht und Raumschlaf mitziehen.
const KAMMERN := {
	"eis": ["Kühlraum 17", "Kälteschlaf · Heilpause −0,6 s", "SIE ATMEN AUCH BEI −40 °C", Color("70ddff")],
	"kapelle": ["Schwarze Kapelle", "Blutpakt · jeder 9. Kill heilt 20", "WIR HABEN DIE ADER GEWECKT", Color("ee3352")],
	"null": ["Gleis Null", "Läufer · Sprint +8 %", "DER LETZTE ZUG KAM LEER ZURÜCK", Color("ffac38")],
	"echo": ["Abhörzentrale", "Phantom · Sichtbarkeit −15 %", "DIE STIMMEN KOMMEN AUS DEM KRISTALL", Color("4dffab")],
	"exo": ["Exo-Werkstatt", "Titan · +20 Leben", "PROTOTYP 09 · FELDVERSUCH", Color("ff5736")],
	"gold": ["Goldreserve", "Dividende · 150 Punkte pro Welle", "EVAKUIERUNG NUR FÜR DEN VORSTAND", Color("ffcf64")],
}
const TUERKIS := Color("44ebda")
var tueren: Array[Geheimtuer] = []
var offen := {}
var beute := {}
var schluessel := 1
var gekauft := 0
var kills := 0
var restladung := -1
var generator: Kaufpunkt
var startwahl: Array[Kaufpunkt] = []
var automaten: Array[Kaufpunkt] = []
var osttor: Geheimtuer
var einlass: Kaufpunkt
var rueckweg: Vector3
var blenden: Array[MeshInstance3D] = []


func bauen() -> void:
	for id: String in KAMMERN:
		_kammer(id)
	_in("krater")
	osttor = Geheimtuer.new()
	bunker.add_child(osttor)
	osttor.bauen_wand(bunker, bunker.anker.oststeg, Vector3.RIGHT, 3.0, 3.0, bau.ebene, _stahl, Stoffe.leucht(GLUT, 1.2), 0.18)
	_generatoren()
	_markt()
	_schleuse()
	# Alte Stationen bekommen nach dem ersten Besuch einen direkten Rückweg.
	_pendel("balkon_ost", "balkon_sued", "Kaue", "Reaktor")
	_pendel("stollen_alt_1", "stollen_krater", "Alter Stollen", "Krater")
	_pendel("gang_lueftung", "gang_funk", "Wetterwarte", "Fernmelde")
	_pendel("gang_wagen", "gang_umlauf", "Lohnhalle", "Hängebank")
	_pendel("galerie", "gang_salon", "Direktion", "Salon")
	_preise()


func _punkt(ort: Vector3, text: String, preis := 0) -> Kaufpunkt:
	var k := Kaufpunkt.new().einrichten(text, preis, bunker.konto)
	k.position = ort
	bunker.add_child(k)
	return k


func _kammer(id: String) -> void:
	var daten: Array = KAMMERN[id]
	var farbe: Color = daten[3]
	_in(id)
	var m := _mitte()
	var gang := BunkerPlan.raum("zugang_" + id)
	var c: Vector2 = gang.rechteck.get_center()
	var n := (Vector3(c.x, _y, c.y) - m).normalized()
	var basis := Basis(Vector3.UP, atan2(n.x, n.z))
	var tor := m + n * (5.0 * BunkerPlan.SKALA)
	var t := Geheimtuer.new()
	t.name = "Siegel_" + id
	bunker.add_child(t)
	t.bauen_wand(bunker, tor, n, 2.8, 2.8, bau.ebene, _stahl, Stoffe.leucht(farbe, 1.2), 0.08)
	tueren.append(t)
	_leuchtkasten(daten[0].to_upper(), tor + Vector3.UP * 3.04, n, 2.8, farbe, 0.36)
	var k := _punkt(tor + n * 0.34 + Vector3.UP * 1.4, daten[0] + " · 1 Universalschlüssel")
	k.pruefung = _pruefen.bind(id)
	t.griff = k
	if id == "eis":
		var klopfen := _schreck("tuer", tor, -90)
		t.geoeffnet.connect(klopfen.queue_free)
	k.benutzt.connect(_oeffnen.bind(id, t, k))
	for seite: float in [-1, 1]:
		bau.block(tor + basis * Vector3(1.43 * seite, 1.4, 0.07), Vector3(0.09, 2.8, 0.14), Stoffe.leucht(farbe, 0.75), false, rad_to_deg(basis.get_euler().y), false)
	# Die hintere Wand und die Ausstellung zeigen immer zum Eingang.
	var winkel := rad_to_deg(atan2(n.x, n.z))
	_leuchtkasten(daten[2], m - n * 4.18 + Vector3.UP * 3.0, n, 6.3, farbe)
	_schein(m + Vector3.UP * 2.8, farbe, 2.2, 7.5)
	var sockel := m - n * 0.7
	bau.zylinder(sockel + Vector3.UP * 0.43, 0.68, 0.86, _dunkel, Vector3.UP, true)
	bau.zylinder(sockel + Vector3.UP * 0.88, 0.7, 0.05, Stoffe.leucht(farbe, 1.8))
	var fund := _kristall("kristall_1", sockel + Vector3.UP * 0.91, winkel, 0.42, farbe)
	var bonus := _punkt(sockel + Vector3.UP * 1.3, daten[1])
	bonus.aktiv = false
	beute[id] = bonus
	bonus.benutzt.connect(_nehmen.bind(id, fund))
	for seite: float in [-1, 1]:
		var rand := m + basis * Vector3(2.65 * seite, 0, -1.7)
		match id:
			"kapelle":
				_req("kandelaber", rand, winkel, {}, false)
				_kristall("kristall_2", rand - n, winkel, 1.1, farbe)
			"eis":
				_req("krankenbett", rand, winkel, {}, false)
				_req("sanitaetsschrank", rand - n * 1.9, winkel, {}, false)
			"null":
				_req("lore", rand, winkel, {}, false)
				for x: float in [-0.46, 0.46]:
					bau.block(rand + basis * Vector3(x, 0.04, 1.7), Vector3(0.09, 0.08, 7.8), _stahl, false, winkel)
			"exo":
				_req("roboterarm", rand, winkel - 90 * seite, {}, false)
				_req("werkzeugschrank", rand - n * 1.7, winkel, {}, false)
			"echo":
				_req("rechnerschrank", rand - n, winkel, {}, false)
				_req("fernschreiber", rand + n, winkel, {}, false)
			"gold":
				var gold := Stoffe.metall(farbe, 0.24, 0.94)
				for i in 12:
					bau.block(rand + basis * Vector3((i % 3 - 1) * 0.42, 0.12 + floori(i / 3.0) * 0.24, 0), Vector3(0.4, 0.23, 0.87), gold, false, winkel)
	if id == "kapelle":
		_req("barbaraschrein", m - n * 3.55, winkel, {}, false)


func _pruefen(_sp: Spieler, id: String) -> String:
	if schluessel == 0:
		return KAMMERN[id][0] + " · Schlüssel am Förderkorb kaufen"
	return ""


func _oeffnen(_sp: Spieler, id: String, tuer: Geheimtuer, k: Kaufpunkt) -> void:
	k.aktiv = false
	schluessel -= 1
	offen[id] = true
	beute[id].aktiv = true
	tuer.oeffnen()
	_preise()
	bunker.hud.ansage(KAMMERN[id][0] + " · Schlüssel übrig: %d" % schluessel, KAMMERN[id][3])


func _nehmen(sp: Spieler, id: String, fund: MeshInstance3D) -> void:
	beute[id].aktiv = false
	fund.queue_free()
	match id:
		"eis": sp.gesundheit.verzoegerung = maxf(0.4, sp.gesundheit.verzoegerung - 0.6)
		"kapelle": bunker.regie.kill.connect(_pakt)
		"null": sp.sprint_faktor *= 1.08
		"echo": sp.sicht_faktor *= 0.85
		"exo":
			sp.gesundheit.maximum += 20
			sp.gesundheit.heilen(20)
		"gold": bunker.regie.welle_beginnt.connect(_dividende)
	bunker.hud.ansage(KAMMERN[id][1], KAMMERN[id][3])


func _pakt(_z: Zombie, _zone: StringName) -> void:
	kills += 1
	if kills % 9 == 0 and not bunker.spieler.tot:
		bunker.spieler.gesundheit.heilen(20)


func _dividende(_welle: int) -> void:
	bunker.konto.gutschrift(150)


func _schluesselautomat(p: Vector3, n: Vector3) -> void:
	_leuchtkasten("UNIVERSALSCHLÜSSEL", p + Vector3.UP * 2.25, n, 2.5, GLUT, 0.38)
	bau.block(p + Vector3.UP * 1.1, Vector3(0.88, 1.95, 0.36), _stahl)
	bau.block(p + Vector3.UP * 1.4 + n * 0.2, Vector3(0.54, 0.18, 0.04), Stoffe.leucht(GLUT, 1.4), false)
	var k := _punkt(p + Vector3.UP * 1.4 + n * 0.3, "")
	k.benutzt.connect(_kaufen)
	automaten.append(k)


func _kaufen(_sp: Spieler) -> void:
	schluessel += 1
	gekauft += 1
	_preise()
	bunker.hud.ansage("Universalschlüssel × %d" % schluessel, GLUT)


func _preise() -> void:
	for k in automaten:
		k.text = "Schlüssel kaufen · Besitz %d" % schluessel
		k.kosten = 1250 + 750 * gekauft
		k.aktiv = schluessel + offen.size() < KAMMERN.size()


func _schleuse() -> void:
	_in("eingang")
	_schluesselautomat(_wand("s", 10.4) + Vector3.FORWARD * 0.23, Vector3.FORWARD)
	var p := BunkerPlan.START + Vector3.FORWARD * 1.15
	p.y = 0
	for i in 3:
		var podest := p + Vector3(3.9 + 1.35 * i, 0, 0.45)
		var farbe: Color = [TUERKIS, GLUT, Color("f05342")][i]
		bau.block(podest + Vector3.UP * 0.53, Vector3(1.15, 1.06, 0.72), _stahl)
		bau.block(podest + Vector3.UP * 1.07, Vector3(1.16, 0.04, 0.74), Stoffe.leucht(farbe, 1.5), false)
		_req("kiste_stahl", podest + Vector3.UP * 1.1, 0, {}, false, Vector3.ONE * 1.1)
		var titel: String = ["+10 Leben", "+250 Punkte", "+5 % Sprint"][i]
		_leuchtkasten(titel, podest + Vector3(0, 0.79, 0.38), Vector3.BACK, 1.12, farbe, 0.24)
		var k := _punkt(podest + Vector3.UP * 1.36, "Eine Startkiste wählen · " + titel)
		k.benutzt.connect(_auswahl.bind(i))
		startwahl.append(k)
	_leuchtkasten("01   /   WÄHLE EINE KISTE   →", p + Vector3(5.25, 2.45, 0.45), Vector3.BACK, 4.1, GLUT)
	var warn := Stoffe.leucht(Color("ff641e"), 1.7)
	for seite: float in [-1, 1]:
		var rand := p + Vector3.RIGHT * seite * 2.45
		bau.block(rand + Vector3.UP * 1.9, Vector3(0.26, 3.8, 0.46), _stahl, false)
		bau.block(rand + Vector3.UP * 2.1 + Vector3.BACK * 0.24, Vector3(0.07, 2.6, 0.04), warn, false)
		var blende := bau.block(p + Vector3(seite * 1.17, 1.8, 0), Vector3(2.34, 3.6, 0.1), Stoffe.wellblech(Color("343b40")), false)
		blenden.append(blende)
		_kristall("kristall_wand", BunkerPlan.SCHACHT + Vector3(seite * 3.3, 3.8, 3.56), 0, 1.45, GLUT)
		for i in 5:
			bau.block(p + Vector3(seite * 1.06, 0.013, -i * 0.66), Vector3(0.085, 0.018, 0.41), warn, false, 0, false)
	_leuchtkasten("09   /   QUARANTÄNE", p + Vector3.UP * 3.83, Vector3.BACK, 5.2, GLUT)
	_leuchtkasten("← BRECHER    /    KAUE →", BunkerPlan.SCHACHT + Vector3(0, 3.18, 3.45), Vector3.BACK, 4.65, TUERKIS)
	_schein(BunkerPlan.SCHACHT + Vector3(0, 4.6, 4.3), GLUT, 1.7, 7)


func _auswahl(sp: Spieler, i: int) -> void:
	for k in startwahl:
		k.aktiv = false
	match i:
		0:
			sp.gesundheit.maximum += 10
			sp.gesundheit.heilen(10)
		1: bunker.konto.gutschrift(250)
		2: sp.sprint_faktor *= 1.05
	bunker.hud.ansage("Gleis Null · Suche das gelbe Siegel im Lokschuppen", GLUT)


func start() -> void:
	var animation := bunker.create_tween().set_parallel()
	for i in blenden.size():
		var tor := blenden[i]
		animation.tween_property(tor, "position:x", signf(tor.position.x) * 3.7, 1.15).set_trans(Tween.TRANS_SINE)
		animation.tween_callback(tor.queue_free).set_delay(1.16)
	var torlaut := AudioStreamPlayer.new()
	torlaut.stream = Klang.schott()
	torlaut.volume_db = -12
	torlaut.pitch_scale = 0.65
	bunker.add_child(torlaut)
	torlaut.finished.connect(torlaut.queue_free)
	torlaut.play()
	bunker.hud.ansage("Schicht 09 · 42 eingefahren. Keiner zurück.\nStartkisten rechts · 1 Schlüssel erhalten", GLUT)


func _markt() -> void:
	_in("haengebank")
	var wand := _wand("s", 12.0)
	rueckweg = wand + Vector3(0, 0.1, -1.65)
	_leuchtkasten("SCHWARZMARKT  ↓", wand + Vector3.UP * 2.66, Vector3.FORWARD, 3.2, TUERKIS)
	_req("schachtverschluss", wand, 180, {}, false, Vector3.ONE * 0.6)
	einlass = _punkt(wand + Vector3(0, 1.4, -0.5), "Marktschleuse betreten")
	_in("markt")
	bau.block(_wand("n", 5.6, 2), Vector3(11.2, 4, 0.18), Stoffe.glas(Color(0.08,0.24,0.3,0.48)))
	for x in [0.1, 1.8, 4.4, 6.8, 9.4, 11.1]:
		bau.block(_wand("n", x, 2), Vector3(0.15, 4, 0.25), _stahl, false)
	var m := _mitte()
	einlass.pruefung = _seite.bind(false)
	einlass.benutzt.connect(_fahrt.bind(m + Vector3(0, 0.1, -1.5)))
	_schein(m + Vector3.UP * 2.85, TUERKIS, 2.6, 8)
	_leuchtkasten("NACHTSCHICHT   /   KEINE NAMEN", _wand("s", 5.6, 3), Vector3.FORWARD, 6.7, TUERKIS)
	_schluesselautomat(_wand("s", 2.3) + Vector3.FORWARD * 0.25, Vector3.FORWARD)
	_req("bar_tresen", m + Vector3(0, 0, 2.4), 180)
	_req("fernschreiber", m + Vector3(3.5, 0, 2.5), 180, {}, false)
	_req("flaschenwand", m + Vector3(0, 0, 3.9), 180, {}, false)
	_leuchtkasten("MEDIZIN", m + Vector3(0, 1.48, 2.3), Vector3.FORWARD, 1.7, GLUT)
	var heilung := _punkt(m + Vector3(0, 1.3, 2), "Vollständig heilen", 100)
	heilung.pruefung = func(sp: Spieler): return "Gesund" if sp.gesundheit.anteil() >= 1.0 else ""
	heilung.benutzt.connect(func(sp: Spieler): sp.gesundheit.heilen(sp.gesundheit.maximum))
	bunker.munitionsschrank(_wand("o", 4.2), Vector3.LEFT)
	_ausgang(3.1, "Hängebank", rueckweg, BunkerPlan.HAENGEBANK)
	_ausgang(8.1, "Fernmelde", _ziel("gang_funk"), BunkerPlan.FUNK)


func _ausgang(x: float, titel: String, ziel: Vector3, gebiet: int) -> void:
	var p := _wand("n", x)
	_leuchtkasten("↑ " + titel.to_upper(), p + Vector3.UP * 2.6, Vector3.BACK, 3.2, TUERKIS)
	bau.block(p + Vector3.UP * 1.22, Vector3(2.1, 2.44, 0.15), _stahl, false)
	var k := _punkt(p + Vector3(0, 1.4, 0.3), "Zurück · " + titel)
	k.pruefung = _ausgang_frei.bind(gebiet)
	k.benutzt.connect(_fahrt.bind(ziel))


func _ziel(raum: String) -> Vector3:
	var r := BunkerPlan.raum(raum)
	var m: Vector2 = r.rechteck.get_center()
	return Vector3(m.x, r.y + 0.1, m.y)


func _pendel(a: String, b: String, links: String, rechts: String) -> void:
	_station(a, b, rechts)
	_station(b, a, links)


func _station(von: String, nach: String, titel: String) -> void:
	_in(von)
	var n := Vector3.RIGHT if _r.size.y > _r.size.x else Vector3.BACK
	if von in ["galerie", "gang_funk", "gang_lueftung", "gang_wagen", "gang_umlauf"]:
		n = Vector3.RIGHT
	var p := _mitte() - n * (_r.size.x if n == Vector3.RIGHT else _r.size.y) * 0.5
	if von == "galerie":
		p.z -= 1.35
	_leuchtkasten("⇄ " + titel.to_upper(), p + Vector3.UP * 2.1, n, 2.1, TUERKIS, 0.34)
	_req("alarmkasten", p + Vector3.UP * 1.25, 90 if n == Vector3.RIGHT else 0, {}, false)
	var k := _punkt(p + n * 0.3 + Vector3.UP * 1.4, "Resonanzsprung · " + titel)
	k.pruefung = _frei.bind(BunkerPlan.raum(nach).bereich)
	k.benutzt.connect(_fahrt.bind(_ziel(nach)))


func _frei(sp: Spieler, gebiet: int) -> String:
	if sp.platz != null:
		return "Zuerst absteigen"
	return "" if bunker.offen.get(gebiet, false) else "Ziel zuerst freischalten"


func _fahrt(sp: Spieler, ziel: Vector3) -> void:
	if sp.platz != null or sp.tot:
		return
	sp.velocity = Vector3.ZERO
	sp.global_position = ziel
	sp.reset_physics_interpolation()
	Effekte.klang_bei(bunker, Klang.schott(), ziel, -10, 1.4)


func _seite(sp: Spieler, innen: bool) -> String:
	if sp.platz != null:
		return "Zuerst absteigen"
	var im_markt := (BunkerPlan.raum("markt").rechteck as Rect2).has_point(Vector2(sp.position.x, sp.position.z))
	return "" if im_markt == innen else "-"


func _ausgang_frei(sp: Spieler, gebiet: int) -> String:
	if _seite(sp, true) != "":
		return "-"
	if gebiet == BunkerPlan.HAENGEBANK:
		return ""
	return _frei(sp, gebiet)


## Zwei voneinander versetzte Aggregate teilen die lange Sichtachse der Lohnhalle.
func _generatoren() -> void:
	_in("lohnhalle")
	for i in 2:
		var p := Vector3(1.2 + 7.2*i, _y, -24.0 + 3.2*i)
		_req("turbosatz", p, 0, {}, false, Vector3.ONE * 0.58)
		_klotz(p, Vector3(1.74, 2.03, 6.38))
		for seite: float in [-1, 1]:
			bau.block(p + Vector3(seite * 1.1, 0.015, 0), Vector3(0.1, 0.02, 6.7), Stoffe.warnstreifen(), false)
	var pult := Vector3(1.2, _y, -20.5)
	_req("steuerpult", pult, 0, {}, false, Vector3.ONE * 0.7)
	_leuchtkasten("NOTSTROM   /   6 ECHOS", pult + Vector3.UP * 1.85, Vector3.BACK, 2.4, GLUT, 0.34)
	generator = _punkt(pult + Vector3.UP * 1.3, "Notstrom starten · 6 Kills in der Lohnhalle für 1 Schlüssel")
	generator.benutzt.connect(_anlassen)


func _anlassen(_sp: Spieler) -> void:
	generator.aktiv = false
	restladung = 6
	bunker.regie.kill.connect(_laden)
	Tarnung.laerm(bunker.get_tree(), generator.global_position, 32)
	bunker.hud.ansage("Die Maschinen laufen mit den Stimmen der Toten. Halte die Lohnhalle!", GLUT)


func _laden(_z: Zombie, _zone: StringName) -> void:
	var p := bunker.spieler.global_position
	if BunkerPlan.bereich_von(p) != BunkerPlan.LOHNHALLE or not (BunkerPlan.raum("lohnhalle").rechteck as Rect2).has_point(Vector2(p.x, p.z)):
		return
	restladung -= 1
	if restladung > 0:
		bunker.hud.ansage("Notstrom · %d / 6 Echos" % (6 - restladung), GLUT)
		return
	bunker.regie.kill.disconnect(_laden)
	if offen.size() + schluessel < KAMMERN.size():
		schluessel += 1
		_preise()
		bunker.hud.ansage("Notstrom online · +1 Universalschlüssel", TUERKIS)
	else:
		bunker.konto.gutschrift(1250)
		bunker.hud.ansage("Notstrom online · +1250 Punkte", TUERKIS)
