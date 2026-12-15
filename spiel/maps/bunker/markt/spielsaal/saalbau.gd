class_name Saalbau
extends Zechenbau
## Bajos Spielsaal im alten Lohntresor der Zeche, hinter der Tresortür in der Westwand der Tiefen Börse (Räume
## „tresorgang“ und „spielsaal“, gleiche Höhe wie die Halle, Bereich der Hängebank). Aufgerufen von Boersenbau._tresor;
## Zahlen und Regeln in Saalplan, Modelle in blender/bunker/spielsaal.py.
##
## Aufteilung (Norden oben, die Tür im Nordosten):
##   Norden   Grubenrad (Glücksrad) und Druckkessel, darüber die Lohnliste
##   Westen   Pokertisch mit vier Clubsesseln, Zombie-Geber an der Kette, Schmuggelaufzug in der Wand
##   Süden    Schließfächer des alten Lohntresors, Blackjack-Tisch mit Geber, Hausregeln
##   Osten    Tür, Empfangspult (Tischwahl), Barwagen
## Wie die Halle hängt der Saal nicht am Netz: Tischlampen, Wandleuchten und Geräte leuchten immer.

const FILZ_POKER := Color(0.04, 0.22, 0.12)
const FILZ_BLACKJACK := Color(0.2, 0.05, 0.06)
const WESTEN := [Color(0.07, 0.2, 0.13), Color(0.28, 0.06, 0.07), Color(0.1, 0.1, 0.2), Color(0.25, 0.18, 0.06)]
const GOLDSCHRIFT := Color(0.95, 0.8, 0.5, 0.95)

var tuer: Tresortuer
var rad: Grubenrad
var kessel: Druckkessel
var aufzug: Schmuggelaufzug
var geber: Array[Geber] = []      ## [Pokertisch, Blackjack-Tisch]
var gaeste: Array[Geber] = []
var sessel: Array[MeshInstance3D] = []
var poker: Pokertisch
var tischwahl: Kaufpunkt          ## Empfangspult: öffnet die Tischwahl (Klub-Seite „tische“)
var blackjack: Kaufpunkt          ## öffnet vorerst Bajos Blackjack im Klub (markt/klub.gd), bis der Tisch selbst gibt
var poker_mitte: Vector3
var blackjack_mitte: Vector3
var _wellen := false


func bauen() -> void:
	_wellen = Steuerung.modus == Steuerung.WELLEN
	_tuer()
	_in("spielsaal")
	_huelle_schmuck()
	_poker()
	_blackjack()
	_geraete()


## Ort im Saal aus Saalplan (x von der Westwand, z von der Nordwand).
func _im(v: Vector3) -> Vector3:
	return _ort(v.x, v.y, v.z)


func _alle_spieler() -> Array:
	var liste: Array = bunker.get_tree().get_nodes_in_group(Zielwahl.GRUPPE)
	if liste.is_empty() and is_instance_valid(bunker.spieler):
		liste = [bunker.spieler]
	return liste


## Tresortür in der Mündung des Tresorgangs, flach mit der Westwand der Halle; der Flügel schlägt in die Halle auf.
func _tuer() -> void:
	_in("tresorgang")
	var gang: Rect2 = _r
	var schwelle := Vector3(gang.end.x, _y, gang.get_center().y)
	tuer = Tresortuer.new().bauen(bunker, bau.ebene, "" if _wellen else Sprache.t("Geschlossene Gesellschaft"))
	bunker.add_child(tuer)
	tuer.position = schwelle
	tuer.rotation.y = PI / 2.0
	_schild("GESCHLOSSENE GESELLSCHAFT", schwelle + Vector3(0.03, 3.45, 0), Vector3.RIGHT, 0.0021, Color(0.9, 0.84, 0.66, 0.9), "schablone")
	_schein(schwelle + Vector3(1.4, 2.8, 0), Color(1.0, 0.35, 0.18), 1.6, 5.0)
	# Laibung: Panzerstahl, unter der Decke eine rote Lampe
	_schein(Vector3(gang.get_center().x, _y + 2.6, gang.get_center().y), Color(1.0, 0.3, 0.15), 0.9, 3.5)
	bau.block(Vector3(gang.get_center().x, _y + 2.93, gang.get_center().y), Vector3(0.5, 0.08, 0.16), Stoffe.leucht(Color(1.0, 0.3, 0.15), 1.6), false, 0.0, false)


## Wandleuchten, Schließfächer, Teppich, Schilder, Barwagen, Empfangspult.
func _huelle_schmuck() -> void:
	var birne := Stoffe.leucht(Color(1.0, 0.7, 0.35), 2.2)
	for w: Array in [["n", 2.2], ["n", 14.6], ["s", 8.6], ["s", 15.6], ["w", 3.2], ["w", 11.6], ["o", 8.2], ["o", 11.4]]:
		var seite: String = w[0]
		var wand := _wand(seite, float(w[1]))
		var n := _normale(seite)
		_req("wandleuchte", wand, _dreh(n), {"leucht-birne": birne}, false)
		_schein(wand + n * 0.45 + Vector3(0, 1.95, 0), Color(1.0, 0.68, 0.4), 1.7, 6.5)
	# Grundlicht: warmer Dunst unter der Decke, damit Wände und Boden lesbar bleiben (ohne Schatten)
	for f: Vector2 in [Vector2(0.25, 0.3), Vector2(0.75, 0.3), Vector2(0.25, 0.72), Vector2(0.75, 0.72)]:
		_schein(Vector3(_r.position.x + _r.size.x * f.x, _y + 3.9, _r.position.y + _r.size.y * f.y), Color(1.0, 0.78, 0.55), 0.55, 9.0)
	# Schließfächer des alten Lohntresors an der Südwand
	for t: float in [1.6, 4.1]:
		_req("saal_schliessfach", _wand("s", t), 180.0, {}, true, Vector3.ONE, AABB(Vector3(-1.23, 0, 0), Vector3(2.46, 2.4, 0.34)))
	_schild("LOHNTRESOR · SCHACHT 9", _wand("s", 2.85, 2.72), Vector3.FORWARD, 0.0019, GOLDSCHRIFT, "messing")
	_schild("BAJOS SPIELSAAL", _wand("o", (BunkerPlan.raum("tresorgang").rechteck as Rect2).get_center().y - _r.position.y, 3.55), Vector3.LEFT, 0.0024,
			GOLDSCHRIFT, "messing")
	_tafel("HAUSREGELN\n1 bis 20 ◆ je Spiel\nkeine Punkte, kein Kredit\ndie Bank gewinnt", _wand("o", 9.8, 1.75), Vector3.LEFT, Vector2(1.5, 1.1), 0.0019)
	_req("saal_barwagen", _im(Vector3(10.4, 0, 3.2)), 20.0, {}, true)
	_req("saal_pult", _im(Saalplan.PULT), 180.0, {"leucht-pult": Stoffe.leucht(Color(1.0, 0.75, 0.4), 1.4)}, true,
			Vector3.ONE, AABB(Vector3(-0.42, 0, -0.25), Vector3(0.84, 1.3, 0.5)))
	_schild("TISCHE", _bei(_im(Saalplan.PULT), 180.0, Vector3(0, 1.36, 0.27)), Vector3.FORWARD, 0.0012, GOLDSCHRIFT, "messing")
	_schein(_bei(_im(Saalplan.PULT), 180.0, Vector3(-0.3, 1.5, -0.1)), Color(0.6, 1.0, 0.7), 0.5, 2.0)
	if _wellen:
		tischwahl = Kaufpunkt.new().einrichten(Sprache.t("Tische wählen · Poker"), 0, null, 2.2)
		bunker.add_child(tischwahl)
		tischwahl.position = _bei(_im(Saalplan.PULT), 180.0, Vector3(0, 1.15, 0.3))
		tischwahl.benutzt.connect(func(sp: Spieler): bunker.klub.betreten(sp, "tische"))
	# Bodenläufer von der Tür zum Pult
	var tuer_z := (BunkerPlan.raum("tresorgang").rechteck as Rect2).get_center().y
	bau.block(Vector3(_r.end.x - 2.6, _y + 0.006, tuer_z), Vector3(5.0, 0.012, 1.3), Stoffe.farbe(Color(0.26, 0.05, 0.05), 1.0), false, 0.0, false)


## Pokertisch: vier Sessel im Bogen, der Geber an der Kette dahinter, zwei Stammgäste, Lampe mit drei grünen Schirmen
## (die einzige Schattenlampe des Saals).
func _poker() -> void:
	poker_mitte = _im(Saalplan.POKER)
	var d := Saalplan.POKER_DREH
	_req("saal_teppich", poker_mitte, d, {}, false)
	_req("saal_pokertisch", poker_mitte, d, {"filz-tisch": FILZ_POKER}, true, Vector3.ONE, AABB(Vector3(-1.5, 0, -0.82), Vector3(3.0, 0.86, 1.64)))
	_tischsperre(poker_mitte, d, AABB(Vector3(-1.5, 0, -0.82), Vector3(3.0, 0.86, 1.64)))
	for i in Saalplan.SITZE.size():
		var ort := _bei(poker_mitte, d, Saalplan.SITZE[i])
		var dreh := d + Saalplan.sitz_dreh(i)
		sessel.append(_req("saal_sessel", ort, dreh, {"leder": Color(0.24, 0.1, 0.05)}, true, Vector3.ONE, AABB(Vector3(-0.32, 0, -0.32), Vector3(0.64, 0.6, 0.62))))
	poker = Pokertisch.new().bauen(bunker, bau.ebene)
	bunker.add_child(poker)
	poker.position = poker_mitte
	poker.rotation.y = deg_to_rad(d)
	poker.aufstellen()
	geber.append(poker.geber)
	_klotz(_bei(poker_mitte, d, Saalplan.GEBER_POKER), Vector3(0.6, 1.8, 0.5), d)
	for g: Variant in poker.gaeste:
		if g != null:
			gaeste.append(g)
	_req("saal_lampe", poker_mitte + Vector3(0, _raum.hoehe, 0), d, {"leucht-schirm": Stoffe.leucht(Color(0.15, 0.55, 0.3), 0.8),
			"leucht-birne": Stoffe.leucht(Color(1.0, 0.8, 0.55), 3.0)}, false)
	_strahler(poker_mitte + Vector3(0, 2.3, 0), poker_mitte + Vector3(0, 0.8, 0), 9.0, 66.0, Color(1.0, 0.88, 0.68), false, true)
	_schein(poker_mitte + Vector3(0, 2.0, 0), Color(0.75, 1.0, 0.75), 0.6, 4.5)


## Nur fürs Navigationsnetz: Über einer Tischplatte darf kein Laufnetz entstehen (Zombies auf dem Filz).
func _tischsperre(mitte: Vector3, drehung: float, umriss: AABB) -> void:
	var hoehe := 2.0
	var innen := umriss.get_center()
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(drehung)), mitte)
	bau.hindernisse.append({"xform": xf * Transform3D(Basis.IDENTITY, Vector3(innen.x, hoehe / 2.0, innen.z)),
			"groesse": Vector3(umriss.size.x, hoehe, umriss.size.z)})


## Blackjack-Tisch: Halbmond mit rotem Filz, Geber an der Kette, darüber eine Lampe.
func _blackjack() -> void:
	blackjack_mitte = _im(Saalplan.BLACKJACK)
	var d := Saalplan.BLACKJACK_DREH
	_req("saal_blackjacktisch", blackjack_mitte, d, {"filz-tisch": FILZ_BLACKJACK}, true, Vector3.ONE, AABB(Vector3(-1.5, 0, -0.45), Vector3(3.0, 0.8, 1.95)))
	_tischsperre(blackjack_mitte, d, AABB(Vector3(-1.5, 0, -0.45), Vector3(3.0, 0.8, 1.95)))
	_geber(_bei(blackjack_mitte, d, Saalplan.GEBER_BLACKJACK), d, WESTEN[1], 11)
	_req("saal_lampe", blackjack_mitte + Vector3(0, _raum.hoehe, 0) + Basis(Vector3.UP, deg_to_rad(d)) * Vector3(0, 0, 0.45), d,
			{"leucht-schirm": Stoffe.leucht(Color(0.15, 0.55, 0.3), 0.8), "leucht-birne": Stoffe.leucht(Color(1.0, 0.8, 0.55), 3.0)}, false)
	_strahler(_bei(blackjack_mitte, d, Vector3(0, 2.3, 0.45)), _bei(blackjack_mitte, d, Vector3(0, 0.8, 0.45)), 8.0, 66.0, Color(1.0, 0.86, 0.66), false)
	if not _wellen:
		return
	blackjack = Kaufpunkt.new().einrichten(Sprache.t("Blackjack · gegen die Bank"), 0, null, 2.6)
	bunker.add_child(blackjack)
	blackjack.position = _bei(blackjack_mitte, d, Vector3(0, 0.95, 1.2))
	blackjack.benutzt.connect(func(sp: Spieler): bunker.klub.betreten(sp, "casino"))


func _geber(ort: Vector3, dreh: float, weste: Color, saat: int) -> void:
	var g := Geber.new().bauen(false, bau.ebene, weste, saat)
	g.spieler_holen = _alle_spieler
	bunker.add_child(g)
	g.position = ort
	g.rotation.y = deg_to_rad(dreh)
	_klotz(ort, Vector3(0.6, 1.8, 0.5), dreh)
	geber.append(g)


## Grubenrad und Druckkessel an der Nordwand, der Schmuggelaufzug in der Westwand.
func _geraete() -> void:
	var r := _wand("n", Saalplan.RAD_WAND)
	rad = Grubenrad.new().bauen(bunker, bau.ebene)
	bunker.add_child(rad)
	rad.position = r
	_klotz(r + Vector3(0, 0, 0.42), Vector3(1.95, 2.5, 0.84))
	_schild("GRUBENRAD", r + Vector3(0, 2.86, 0.2), Vector3.BACK, 0.0026, GOLDSCHRIFT, "messing")
	_schild("rot und schwarz zahlen doppelt · grün neunfach", r + Vector3(0, 0.55, 0.82), Vector3.BACK, 0.0009, Color(0.92, 0.88, 0.8, 0.85), "kreide")
	var k := _im(Saalplan.KESSEL)
	kessel = Druckkessel.new().bauen(bunker, bau.ebene)
	bunker.add_child(kessel)
	kessel.position = k
	_klotz(k, Vector3(1.0, 1.6, 1.0))
	_schild("GRUBENDRUCK", k + Vector3(0, 2.42, 0.47), Vector3.BACK, 0.0022, GOLDSCHRIFT, "messing")
	_tafel("ab 50 %  × 0,8\nab 75 %  × 1,6\nab 90 %  × 3,8", _wand("n", Saalplan.KESSEL.x + 1.75, 1.75), Vector3.BACK, Vector2(1.0, 0.75), 0.0017)
	var a := _wand("w", Saalplan.AUFZUG_WAND)
	aufzug = Schmuggelaufzug.new().bauen(bunker, bau.ebene)
	bunker.add_child(aufzug)
	aufzug.position = a
	aufzug.rotation.y = PI / 2.0
	_klotz(a + Vector3(0.36, 0, 0), Vector3(0.72, 2.6, 1.3))
	_req("wandleuchte", a + Vector3(0, 0, 1.05), _dreh(Vector3.RIGHT), {"leucht-birne": Stoffe.leucht(Color(1.0, 0.7, 0.35), 2.2)}, false)
	_schein(a + Vector3(0.9, 2.1, 0.6), Color(1.0, 0.7, 0.42), 1.4, 4.5)
	_schild("VERSIEGELTE KISTE", a + Vector3(0.75, 2.6, 0), Vector3.RIGHT, 0.0018, GOLDSCHRIFT, "messing")
	_schild("halb · gleich · zweieinhalbfach", a + Vector3(0.75, 2.42, 0), Vector3.RIGHT, 0.0009, Color(0.92, 0.88, 0.8, 0.85), "kreide")
	for kp: Kaufpunkt in [rad.anwerfen, kessel.wahl, kessel.hahn, aufzug.wahl, aufzug.hebel] + rad.mulden:
		kp.aktiv = _wellen
