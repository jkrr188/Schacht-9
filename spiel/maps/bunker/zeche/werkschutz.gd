class_name Werkschutz
extends Zechenbau
## Der Werkschutz (Bereich WERKSCHUTZ): die Wache der Zeche, später die Festung des Bunkers vor der Waffenkammer.
## Sichtbeton und Stahl. An der Nordwand drei Arrestzellen hinter Gittern, in
## einer liegt noch einer. Im Südwesten die Wache hinter Panzerglas mit den Kameras, im Osten Brustwehren aus Beton vor
## der Tür zur Waffenkammer und der Sicherungskasten, der sie erst mit drei Sicherungen öffnet.
## 25,2 × 25,2 m, 4,6 m hoch. Türen: Westen (Lohnhalle), Süden (Grubenwarte), Osten (Waffenkammer).

const KALT := Color(0.8, 0.9, 1.0)
const ZELLE := 3.0          ## Breite einer Arrestzelle
const ZELLE_TIEF := 3.0
const WACHE := Vector2(24.0, -28.4)   ## Glaswände der Wache: Ostwand x, Nordwand z


func alles() -> void:
	_in("werkschutz")
	_zellen()
	_wache()
	_festung()
	_wachanlage()
	_wandseiten()
	_licht()


## Drei Arrestzellen an der Nordwand: Gitterfront (Blender) mit Sturz, Trennwände aus Beton, Pritsche und Kübel.
func _zellen() -> void:
	var w := _r.position.x
	var n := _r.position.y
	var h: float = _raum.hoehe
	var beton := Stoffe.schalbeton(Color(0.42, 0.42, 0.4), 2.4)
	var vorn := n + ZELLE_TIEF
	var lagen := []
	for i in 3:
		var mx := w + ZELLE * (i + 0.5)
		lagen.append(_lage(Vector3(mx, _y, vorn), 0.0))
		bau.block(Vector3(w + ZELLE * (i + 1), _y + h / 2.0, n + ZELLE_TIEF / 2.0), Vector3(0.2, h, ZELLE_TIEF), beton)
		# Pritsche an der Nordwand, Kübel in der Ecke
		bau.block(Vector3(mx - 0.4, _y + 0.45, n + 0.45), Vector3(1.9, 0.08, 0.8), _eiche, false, 0.0, false)
		for s: float in [-0.85, 0.85]:
			bau.block(Vector3(mx - 0.4 + s, _y + 0.22, n + 0.45), Vector3(0.06, 0.44, 0.7), _dunkel, false, 0.0, false)
		bau.zylinder(Vector3(mx + 1.05, _y + 0.2, n + 0.4), 0.17, 0.4, _blech)
		_schild(tr("ZELLE %d") % (i + 1), Vector3(mx, _y + 3.2, vorn + 0.13), Vector3(0, 0, 1), 0.003, SCHABLONE, "schablone")
		licht.kaefiglampe(Vector3(mx, _y + 2.95, n + 0.3), 1.2, 4.5, i == 2, true, Color(1.0, 0.82, 0.6))
	_viele_req("zellengitter", lagen, {}, false)
	bau.kollision(Transform3D(Basis.IDENTITY, Vector3(w + ZELLE * 1.5, _y + h / 2.0, vorn)), Vector3(ZELLE * 3, h, 0.12))
	bau.block(Vector3(w + ZELLE * 1.5, _y + (h + 2.8) / 2.0, vorn), Vector3(ZELLE * 3 + 0.1, h - 2.8, 0.24), beton, false)
	_schild("ARREST", Vector3(w + ZELLE * 1.5, _y + 3.75, vorn + 0.13), Vector3(0, 0, 1), 0.007, SCHABLONE, "schablone")
	# Zelle 2: einer liegt noch auf der Pritsche. Zelle 3: Striche an der Wand, 41 Tage
	_blockmann(Vector3(w + ZELLE * 1.5 - 0.4, _y + 0.5, n + 0.45), 90.0, Color(0.5, 0.52, 0.44), true)
	_schild("IIII IIII IIII IIII IIII IIII IIII IIII I", Vector3(w + ZELLE * 3 - 0.11, _y + 1.4, n + 1.6), Vector3(-1, 0, 0), 0.0016, Color(0.82, 0.8, 0.74, 0.7), "ritz")
	_schild("SIE HABEN UNS VERGESSEN", Vector3(w + ZELLE * 3 - 0.11, _y + 1.1, n + 1.6), Vector3(-1, 0, 0), 0.0016, Color(0.82, 0.8, 0.74, 0.7), "ritz")


## Wache im Südwesten hinter Panzerglas: Pult mit Kameras, Waffengestell, Wachbuch, Stechuhr an der Wand.
func _wache() -> void:
	var w := _r.position.x
	var s := _r.end.y
	_glaswand(Vector3(WACHE.x, _y, WACHE.y), Vector3(WACHE.x, _y, s), [], "panzer")
	_glaswand(Vector3(w, _y, WACHE.y), Vector3(WACHE.x, _y, WACHE.y), [2], "panzer")
	var tisch := Vector3(WACHE.x - 1.0, _y, -25.4)
	_req("schreibtisch", tisch, 90.0)
	_req("stuhl", tisch + Vector3(-0.9, 0, 0.1), 90.0 + _zufall.randf_range(-20.0, 20.0), {}, false)
	_radio(tisch + Vector3(0.1, 0.76, -0.55), 80.0)
	_ding("glas", tisch.x - 0.1, 0.76, tisch.z + 0.45)
	_schirm(Vector3(w + 4.4, _y + 1.9, s), Vector3(0, 0, -1), 1.3, "kamera")
	_schirm(Vector3(w + 5.95, _y + 1.9, s), Vector3(0, 0, -1), 1.3, "kamera")
	_schild("KAMERAS · ALLE SOHLEN", Vector3(w + 5.2, _y + 2.65, s - 0.03), Vector3(0, 0, -1), 0.0036, KALT, "email")
	_req("gestell", Vector3(w + 0.17, _y, -26.0), 90.0, {}, true, Vector3.ONE, AABB(Vector3(-1.4, 0, -0.15), Vector3(2.8, 2.4, 0.3)))
	_tafel("WACHBUCH\n04:10  TÜR ZELLE 2 OFFEN?\n04:12  NEIN. GESCHLOSSEN.\n04:30  ER KLOPFT WIEDER\n05:00  ER KLOPFT NICHT MEHR", Vector3(w, _y + 1.75, -23.35), Vector3(1, 0, 0), Vector2(1.5, 1.1), 0.0019, false)
	_schild("WERKSCHUTZ · WACHE", Vector3(WACHE.x - 3.6, _y + 2.65, WACHE.y - 0.08), Vector3(0, 0, -1), 0.0024, MESSING, "messing")
	_hallenlampe(Vector3(w + 3.6, _y + 3.6, -25.4), false, false, 4.0, 64.0)


## Vor der Tür zur Waffenkammer: zwei Brustwehren aus Beton, der Sicherungskasten, die Rundumleuchte.
func _festung() -> void:
	var o := _r.end.x
	var beton := Stoffe.beton(Color(0.42, 0.42, 0.4), 0.85, 0.4)
	for p: Array in [[Vector3(o - 4.6, _y, -43.6), 0.0, 3.2], [Vector3(o - 6.4, _y, -38.4), 90.0, 2.6], [Vector3(o - 4.0, _y, -34.4), 0.0, 3.0]]:
		bau.block(p[0] + Vector3(0, 0.55, 0), Vector3(p[2], 1.1, 0.5), beton, true, p[1])
		bau.block(p[0] + Vector3(0, 1.12, 0), Vector3(p[2] + 0.04, 0.05, 0.54), Stoffe.warnstreifen(), false, p[1], false)
	bunker.sicherungskasten_aufhaengen(_wand("o", 12.1), Vector3(-1, 0, 0))
	_schild("WAFFENKAMMER →", _wand("o", 12.1, 3.55) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0065, WARNUNG, "schablone")
	_schild("ZUTRITT NUR MIT DREI SICHERUNGEN", _wand("o", 12.1, 2.85) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0034, Color(0.95, 0.4, 0.2, 0.85), "email")
	licht.rundumlicht(_wand("o", 3.9, 3.6) + Vector3(-0.15, 0, 0), 6.0)


## Wachanlage (werk/wachanlage.gd): Alarmkasten in der Wache, zwei Selbstschussanlagen unter der Decke.
func _wachanlage() -> void:
	var h: float = _raum.hoehe
	var kasten := Vector3(_r.position.x + 2.0, _y + 1.0, _r.end.y)
	_req("alarmkasten", kasten, 180.0, {}, false)
	_schild("ALARM", kasten + Vector3(0, 0.45, -0.14), Vector3(0, 0, -1), 0.0016, Color(0.15, 0.05, 0.04), "druck")
	_schild("SELBSTSCHUSSANLAGE · NUR BEI DURCHBRUCH", kasten + Vector3(0, 0.82, -0.03), Vector3(0, 0, -1), 0.0012, WARNUNG, "email")
	var decke: Array[Vector3] = [Vector3(25.5, _y + h, -40.0), Vector3(34.0, _y + h, -29.0)]
	for d in decke:
		_req("selbstschuss", d, 0.0, {}, false, Vector3.ONE * Wachanlage.GROESSE)
	Wachanlage.new().aufbauen(bunker, bau.wurzel, kasten + Vector3(0, 0.23, -0.15), Vector3(0, 0, -1), decke, bau.ebene)


## Wandseiten: Spinde des Werkschutzes, Durchsuchungstisch, Schilder.
func _wandseiten() -> void:
	var s := _r.end.y
	for x: float in [27.0, 28.25, 29.5]:
		_spinde(Vector3(x, _y, s - 0.26), Vector3(0, 0, -1), x == 28.25)
	var tisch := Vector3(30.0, _y, -32.0)
	_req("tisch_kantine", tisch, 90.0, {}, true)
	_req("kiste_stahl", tisch + Vector3(0.1, 0.76, -0.4), 8.0, {}, false)
	_req("munitionsdose", tisch + Vector3(-0.1, 0.76, 0.5), 80.0, {}, false)
	_ding("dose", tisch.x + 0.2, 0.76, tisch.z + 0.1, 4)
	_schild("WERKSCHUTZ", _wand("w", 3.4, 3.2) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.009, SCHABLONE, "schablone")
	_schild("AUSWEIS BEREITHALTEN", _wand("w", 3.4, 2.5) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.0034, WARNUNG, "email")
	_schild("BEI ALARM: TÜREN ZU, NIEMAND RAUS", _wand("s", 10.0, 2.6) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0034, WARNUNG, "email")
	bau.modell(PROPS + "blood_2.gltf", Vector3(33.0, _y, -40.0), 210.0, 1.0, false)


func _licht() -> void:
	var h: float = _raum.hoehe
	for p: Vector2 in [Vector2(22.0, -39.0), Vector2(31.0, -40.5), Vector2(31.0, -30.0), Vector2(38.0, -27.0)]:
		licht.neonroehre(Vector3(p.x, _y + h - 0.25, p.y), false, p == Vector2(31.0, -40.5), p == Vector2(22.0, -39.0), true, KALT, 3.0, 12.0)
	licht.notlampe(_wand("w", 21.2, 2.8) + Vector3(0.07, 0, 0), Vector3(1, 0, 0), true)
	licht.notlampe(_wand("o", 22.0, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0))
	_rohr(_ort(0, h - 0.35, 3.6), _ort(-0.001, h - 0.35, 3.6), 0.1)
	_kabelbahn(_ort(2.0, h - 0.3, 0), _ort(2.0, h - 0.3, -0.001))   # Luke des Wetterkanals bei x +0,6
