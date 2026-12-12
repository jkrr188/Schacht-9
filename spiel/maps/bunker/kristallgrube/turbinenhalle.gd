class_name Turbinenhalle
extends Grubenbau
## Die Turbinenhalle im Südosten des Rings: die Zentrale der Grube, gebaut wie ein Festsaal. Dunkelroter Ziegel über
## cremefarbenen Kacheln, Klinkerboden, hohe Blindfenster aus Milchglas, hinter denen Lampen den Tag vortäuschen.
## Zwei Turbosätze stehen längs in der Halle (Satz II steht seit Jahren), an der Südwand die Schalttafel aus Marmor
## mit dem Hauptstromhebel. Mit dem Strom läuft Satz I an: Die Kupplung dreht sich, die Fenster werden hell.
## 25,2 × 22,4 m, 9 m hoch. Türen: Norden (Bahnstollen zur Kaue) und Westen (Bahnstollen zum Reaktor), beide in der
## Nordwest- bzw. Westseite; das Gleis läuft 2,8 m vor der Westwand und biegt nach Westen ab.

const WARM := Color(1.0, 0.82, 0.58)
const SCHRIFT := Color(0.88, 0.82, 0.66, 0.85)
const MESSING := Color(0.62, 0.48, 0.2)


func alles() -> void:
	_in("turbinenhalle")
	_huelle()
	_maschinen()
	_schaltwand()
	_licht_und_leben()
	_dampf("stollen_kaue", "w")
	_dampf("stollen_so", "n")


## Wandpfeiler aus Ziegel, Blindfenster dazwischen, Kranbahn unter der Decke.
func _huelle() -> void:
	var h: float = _raum.hoehe
	var ziegel := Stoffe.ziegel(Color(0.3, 0.1, 0.07))
	_lisenen("o", ziegel, 5.6, 0.7, 0.25)
	_lisenen("w", ziegel, 5.6, 0.7, 0.25)
	_lisenen("n", ziegel, 6.3, 0.7, 0.25)
	for x: float in [11.3, 17.5]:
		bau.block(_wand("s", x, h / 2.0) + Vector3(0, 0, -0.13), Vector3(0.7, h, 0.25), ziegel, false)
	# Blindfenster: Milchglas, das am Netz warm leuchtet (ein Material für alle)
	var glas: StandardMaterial3D = Stoffe.leucht(Color(1.0, 0.8, 0.5), 1.7).duplicate()
	var fenster := {"leucht-fenster": glas}
	var erstes := true
	for f: Array in [["o", 2.8], ["o", 8.4], ["o", 19.6], ["n", 9.45], ["n", 22.05], ["s", 8.0], ["w", 2.8], ["w", 8.4], ["w", 20.6]]:
		var seite: String = f[0]
		var n := _normale(seite)
		_req("bogenfenster", _wand(seite, f[1]), _dreh(n), fenster, false)
		if int(float(f[1]) * 10.0) % 2 == 0 or seite == "n":
			_glimmen(_wand(seite, f[1], 3.4) + n * 1.5, Color(1.0, 0.84, 0.6), 2.0, 9.5, glas if erstes else null, 0.0)
			erstes = false
	# Kranbahn: Schienen auf Konsolen an Ost- und Westwand, die Brücke steht über dem Nordende der Maschinen
	var stahl := Stoffe.metall(Color(0.13, 0.15, 0.14), 0.55, 0.8)
	for seite: String in ["w", "o"]:
		var n := _normale(seite)
		bau.block(_wand(seite, _r.size.y / 2.0, h - 1.65) + n * 0.3, Vector3(0.3, 0.4, _r.size.y), stahl, false)
		for z: float in [0.3, 5.6, 11.2, 16.8, 22.1]:
			bau.block(_wand(seite, z, h - 2.05) + n * 0.2, Vector3(0.4, 0.4, 0.5), stahl, false, 0.0, false)
	for kz: float in [2.1, 3.9]:
		bau.block(_ort(_r.size.x / 2.0, h - 1.25, kz), Vector3(_r.size.x - 0.3, 0.5, 0.26), stahl, false)
	var katze := _ort(10.2, h - 0.86, 3.0)
	_req("laufkatze", katze, 0.0, {}, false)
	_rohr(katze + Vector3(0, -0.2, 0), katze + Vector3(0, -3.4, 0), 0.018, _dunkel)
	bau.block(katze + Vector3(0, -3.55, 0), Vector3(0.16, 0.3, 0.1), Stoffe.metall(Color(0.75, 0.6, 0.1), 0.5, 0.6), false, 0.0, false)
	_schild("TRAGKRAFT 12 t", _ort(_r.size.x / 2.0, h - 1.25, 3.9) + Vector3(0, 0, 0.14), Vector3(0, 0, 1), 0.006, Color(0.9, 0.8, 0.3, 0.8), "schablone")


## Zwei Turbosätze längs der Halle (Regler im Süden). Satz I läuft mit dem Strom an, Satz II ist abgeklemmt.
func _maschinen() -> void:
	var email := {"leucht-lampe": Stoffe.leucht(WARM, 2.0)}
	var satz_1 := _ort(10.2, 0, 10.6)
	var satz_2 := _ort(18.6, 0, 10.6)
	for satz: Vector3 in [satz_1, satz_2]:
		_req("turbosatz", satz, 0.0, email, false)
		_klotz(satz, Vector3(3.0, 3.5, 11.0))
		for z: float in [-5.9, 5.9]:    # gelbe Linie um den Maschinentisch
			bau.block(satz + Vector3(0, 0.012, z), Vector3(3.8, 0.01, 0.08), Stoffe.farbe(Color(0.85, 0.65, 0.1), 0.7), false, 0.0, false)
		for x: float in [-1.9, 1.9]:
			bau.block(satz + Vector3(x, 0.012, 0), Vector3(0.08, 0.01, 11.88), Stoffe.farbe(Color(0.85, 0.65, 0.1), 0.7), false, 0.0, false)
	var kupplung := _dreher("turbokupplung", Transform3D(Basis.IDENTITY, satz_1 + Vector3(0, 2.3, -1.25)), Vector3.FORWARD, 11.0, {}, true, 14.0)
	bunker.anker["turbokupplung"] = kupplung
	_req("turbokupplung", satz_2 + Vector3(0, 2.3, -1.25), 0.0, {}, false)
	_schild("TURBOSATZ I", satz_1 + Vector3(-1.52, 0.6, 0), Vector3(-1, 0, 0), 0.0046, SCHRIFT, "email")
	_schild("TURBOSATZ II", satz_2 + Vector3(-1.52, 0.6, 0), Vector3(-1, 0, 0), 0.0046, SCHRIFT, "email")
	_schild("AUSSER BETRIEB\nLAGERSCHADEN · ERSATZ BESTELLT 03/61", satz_2 + Vector3(-1.52, 0.55, 3.2), Vector3(-1, 0, 0), 0.0019, Color(0.8, 0.14, 0.1, 0.9), "email")
	_brummen(satz_1 + Vector3(0, 2.0, 0), "spaceEngineLow_000.ogg", -6.0, 40.0, 1.25)
	_fleck(satz_2 + Vector3(-2.6, 0, 3.4), Vector2(2.4, 1.5), 25.0)
	# Kondensatkessel in den Ostecken: Deckung und Auge
	for z: float in [3.2, -3.0]:
		_req("kessel", _ort(-2.1, 0, z), 30.0, {}, true, Vector3.ONE, AABB(Vector3(-0.95, 0, -0.95), Vector3(1.9, 3.4, 1.9)))


## Schalttafel an der Südwand, davor das Pult mit dem Hauptstromhebel.
func _schaltwand() -> void:
	var h: float = _raum.hoehe
	var wand := _wand("s", 14.4)
	var lampe: StandardMaterial3D = Stoffe.leucht(WARM, 2.4).duplicate()
	var anzeige: StandardMaterial3D = Stoffe.leucht(Color(1.0, 0.85, 0.5), 1.2).duplicate()
	_req("schalttafel", wand, 180.0, {"leucht-lampe": lampe, "leucht-anzeige": anzeige}, false)
	_klotz(wand + Vector3(0, 0, -0.17), Vector3(5.5, 3.3, 0.34))
	_glimmen(wand + Vector3(0, 3.5, -1.3), WARM, 2.6, 9.0, lampe, 0.0)
	_glimmen(wand + Vector3(0, 1.8, -0.9), Color(1.0, 0.85, 0.5), 0.6, 4.0, anzeige, 0.0)
	_leuchtkasten("HAUPTSTROM", wand + Vector3(0, 4.5, 0), Vector3(0, 0, -1), 2.6, Color(1.0, 0.8, 0.3), 0.5, 1.2)
	_schild("ZENTRALE", wand + Vector3(0, 6.5, -0.03), Vector3(0, 0, -1), 0.018, SCHRIFT)
	_schild("KRAFT FÜR DIE GANZE GRUBE", wand + Vector3(0, 5.25, -0.03), Vector3(0, 0, -1), 0.0055, SCHRIFT, "schablone")
	licht.generator = _ort(14.4, 1.5, -1.6)
	var pult := _ort(14.4, 0, -1.55)
	_req("hauptschalter", pult, 180.0, {}, true, Vector3.ONE, AABB(Vector3(-0.9, 0, -0.4), Vector3(1.8, 1.3, 0.8)))
	var hebel := Kaufpunkt.new()
	hebel.position = pult + Vector3(0, 1.3, -0.5)
	bunker.add_child(hebel)
	bunker.stromhebel(hebel)
	licht.rundumlicht(wand + Vector3(0, 3.9, -0.6), 7.0)
	# Umformer (Zweig Strom) an der Südwand westlich des Fensters, hinter dem Gleisbogen
	_maschine("strom", _wand("s", 3.4), _dreh(_normale("s")), -1.0)
	for s: float in [-1.0, 1.0]:
		bau.block(pult + Vector3(s * 1.6, 0.012, -2.0), Vector3(0.16, 0.02, 4.4), Stoffe.warnstreifen(), false, 0.0, false)
	# Mit dem Strom springen ab und zu Funken über die Sammelschienen
	var funken := Funkenstrecke.new()
	funken.pause = Vector2(7.0, 18.0)
	funken.pegel = -20.0
	funken.farbe = Color(1.0, 0.9, 0.7)
	for x: float in [-1.9, 0.0, 1.7]:
		funken.strecken.append([wand + Vector3(x, 3.22, -0.2), wand + Vector3(x + 0.6, 3.3, -0.24)])
	bau.wurzel.add_child(funken)
	licht.strom_ist_an.connect(funken.starten)
	_rohr(wand + Vector3(-2.2, 3.3, -0.12), wand + Vector3(-2.2, h - 0.3, -0.12), 0.07)
	_rohr(wand + Vector3(2.2, 3.3, -0.12), wand + Vector3(2.2, h - 0.3, -0.12), 0.07)


func _licht_und_leben() -> void:
	var h: float = _raum.hoehe
	for p: Array in [[6.4, 5.0, false, false], [14.4, 5.0, true, false], [22.4, 6.0, false, true], [6.4, 14.6, false, false],
			[14.4, 15.6, false, false], [22.4, 16.4, false, false], [2.8, 19.6, false, false]]:
		licht.haengelampe(_ort(p[0], h - 2.0, p[1]), p[2], p[3], 10.0, 60.0)
	licht.notlampe(_wand("w", 11.2, 3.3) + Vector3(0.32, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("o", 11.2, 3.3) + Vector3(-0.32, 0, 0), Vector3(-1, 0, 0), true)
	licht.notlampe(_wand("n", 12.6, 3.3) + Vector3(0, 0, 0.32), Vector3(0, 0, 1))
	_schild("TURBINENHALLE", _wand("n", 15.75, 6.4) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.016, SCHRIFT)
	_schild("ERBAUT 1958 · 2 × 6 MW", _wand("n", 15.75, 5.2) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0055, SCHRIFT, "schablone")
	# Kaufbares und Leben an der Nordwand zwischen den Pfeilern
	bunker.wandkauf("revolver", _wand("n", 15.4), Vector3(0, 0, 1))
	_schalter(_wand("n", 17.6, 1.35), Vector3(0, 0, 1), BunkerPlan.TURBINE)
	_notiz("dampf", _wand("n", 13.6, 1.5), Vector3(0, 0, 1))
	_dingo("gas", _ort(-0.7, 0, 11.6))
	_dingo("gas", _ort(-0.75, 0, 12.25))
	bau.modell(PROPS + "blood_3.gltf", _ort(14.2, 0.0, 17.6), 150.0, 1.0, false)
	# Merkspruch der Maschinisten am Ostpfeiler
	_schild("ÖLSTAND TÄGLICH · LAGER STÜNDLICH · OHR IMMER", _wand("o", 11.2, 2.2) + Vector3(-0.29, 0, 0), Vector3(-1, 0, 0), 0.0024, SCHRIFT, "email")


## Dampfventil in einem Stollen: Handrad an der Wand seite, der Dampf strömt quer durch den Stollen.
func _dampf(gang: String, seite: String) -> void:
	_in(gang)
	var laengs_z := seite in ["w", "o"]
	var lang := _r.size.y if laengs_z else _r.size.x
	var s := lang / 2.0 + 0.6
	var a := _ort(0.3, 0, s) if laengs_z else _ort(s, 0, 0.3)
	var b := _ort(-0.3, 0, s) if laengs_z else _ort(s, 0, -0.3)
	var rad := _wand(seite, s - 1.6, 1.3)
	Dampfventil.new().bauen(bunker, bau.ebene, rad, _normale(seite), a, b)
	_schild("DAMPF · HANDRAD NUR IM NOTFALL", _wand(seite, s - 1.6, 1.85) + _normale(seite) * 0.03, _normale(seite), 0.0028, Color(0.95, 0.85, 0.3, 0.85), "email")
