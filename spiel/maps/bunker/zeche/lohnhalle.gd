class_name Lohnhalle
extends Zechenbau
## Die Lohnhalle: Hier holte sich die Belegschaft am Monatsende ihren Lohn. Terrazzo, cremeweißer Putz über grünen
## Kacheln, gusseiserne Säulen, Kronleuchter und hohe Fenster, hinter denen es noch hell ist, obwohl es kein Draußen mehr
## gibt. An der Ostwand die vier Schalter aus Eiche mit Marmortisch und Glas, gegenüber der Markenschrank: Wer seine
## Marke nicht abgegeben hat, ist noch unten. Mitten durch die Halle fährt die Zechenbahn, an der Bahnsteigkante stehen
## die Wartebänke. Die Auszahlung wurde eingestellt, als der Schacht dichtgemacht wurde.
## 28 × 28 m, 8 m hoch. Türen: Süden (Hängebank, Gleis), Norden (Wagenhalle, Gleis; Grubenwehr), Westen (Archiv),
## Osten (Werkschutz, Grubenwarte).

const SCHALTER_Z := [-27.0, -24.6, -22.2, -19.8]    ## Mitte der Lohnschalter an der Ostwand (Welt z)
const SCHEIBE_TIEFE := 0.88                         ## so weit vor der Wand sitzt das Glas im Schalter


func alles() -> void:
	_in("lohnhalle")
	_schalter_reihe()
	_markenkontrolle()
	_bahnsteig()
	_halle()
	_maschinensteg()
	_licht()


## Vier Lohnschalter an der Ostwand: Kabine aus Eiche, Marmortisch, Glas zum Zerschießen (zwei klar, zwei Milchglas).
func _schalter_reihe() -> void:
	var x := _r.end.x
	for i in SCHALTER_Z.size():
		var z: float = SCHALTER_Z[i]
		var wand := Vector3(x, _y, z)
		_req("lohnschalter", wand, -90.0, {"leucht-banker": Stoffe.leucht(Color(0.3, 0.9, 0.5), 1.4)}, true, Vector3.ONE,
			AABB(Vector3(-1.2, 0, 0), Vector3(2.4, 3.3, 0.98)))
		_scheibe(wand + Vector3(-SCHEIBE_TIEFE, 1.75, 0), 1.3, 1.15, Vector3(-1, 0, 0), "milch" if i % 2 == 1 else "klar")
		_schild(tr("KASSE %d") % (i + 1), wand + Vector3(-0.96, 2.98, 0), Vector3(-1, 0, 0), 0.0016, DUNKEL, "druck")
	_schild("AUSZAHLUNG EINGESTELLT", Vector3(x - 0.97, _y + 0.62, SCHALTER_Z[2]), Vector3(-1, 0, 0), 0.0017, ROT, "hand")
	_schild("LOHN NUR GEGEN MARKE", _wand("s", 24.0, 3.4) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0036, DUNKEL, "schablone")
	_ding("glas", x - 1.2, 1.11, SCHALTER_Z[0] + 0.5)
	_ding("dose", x - 1.18, 1.11, SCHALTER_Z[3] - 0.6, 1)


## Markenschrank an der Westwand (die Haken sind fast alle leer), daneben die Lohnliste der dritten Sohle.
func _markenkontrolle() -> void:
	var wand := _wand("w", 15.4)
	_req("markenschrank", wand, 90.0, {}, true, Vector3.ONE, AABB(Vector3(-2.15, 0, 0), Vector3(4.3, 3.0, 0.45)))
	_schild("MARKENKONTROLLE", wand + Vector3(0.05, 3.4, 0), Vector3(1, 0, 0), 0.0045, DUNKEL, "schablone")
	_schild("FEHLEN: 118", wand + Vector3(0.1, 2.75, 1.4), Vector3(1, 0, 0), 0.0028, Color(0.92, 0.92, 0.88, 0.85), "kreide")
	_notiz("lohnliste", _wand("w", 19.0, 1.5), Vector3(1, 0, 0))
	_wandleuchte(_wand("w", 21.2), Vector3(1, 0, 0))
	_wandleuchte(_wand("w", 5.0), Vector3(1, 0, 0), false)


## Bahnsteig an der Zechenbahn: weiße Kante, Wartebänke, Schild.
func _bahnsteig() -> void:
	var gleis_x := BunkerPlan.ZECHE_GLEIS_OST_ROH * BunkerPlan.SKALA
	bau.block(Vector3(gleis_x + 1.55, _y + 0.012, _r.get_center().y), Vector3(0.12, 0.012, _r.size.y), Stoffe.farbe(Color(0.86, 0.84, 0.76), 0.7), false, 0.0, false)
	bau.block(Vector3(gleis_x - 1.55, _y + 0.012, _r.get_center().y), Vector3(0.12, 0.012, _r.size.y), Stoffe.farbe(Color(0.86, 0.84, 0.76), 0.7), false, 0.0, false)
	for z: float in [-31.0, -25.6, -20.2]:
		_req("hallenbank", Vector3(gleis_x + 3.9, _y, z), -90.0, {}, true, Vector3.ONE, AABB(Vector3(-1.2, 0, -0.32), Vector3(2.4, 1.0, 0.64)))
	_ding("dose", gleis_x + 3.85, 0.45, -25.0, 2)
	_schild("ZECHENBAHN · HÄNGEBANK · WAGENHALLE", _wand("n", 2.4, 3.3) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0035, WARNUNG, "email")


func _halle() -> void:
	var h: float = _raum.hoehe
	for x: float in [1.2, 8.4]:
		for z: float in [-29.8, -15.0]:
			_gusssaeule(Vector3(x, _y, z), h)
	_hallenuhr(_ort(18.8, h, 14.0), 90.0)
	# Gedenktafel und Barbara an der Südwand
	var tafel := _wand("s", 17.0, 2.1)
	bau.block(tafel + Vector3(0, 0, -0.03), Vector3(1.9, 1.2, 0.05), Stoffe.metall(Color(0.42, 0.3, 0.14), 0.4, 0.9), false, 0.0, false)
	_schild("UNSEREN TOTEN\nSCHACHT 9", tafel + Vector3(0, 0.22, -0.06), Vector3(0, 0, -1), 0.0032, MESSING, "messing")
	_schild("GLÜCK AUF", tafel + Vector3(0, -0.34, -0.06), Vector3(0, 0, -1), 0.0022, MESSING, "messing")
	_req("barbaraschrein", _wand("s", 20.6, 1.25), 180.0, {"leucht-flamme": Stoffe.leucht(Color(1.0, 0.7, 0.35), 3.0)}, false)
	_glimmen(_wand("s", 20.6, 1.6) + Vector3(0, 0, -0.6), Color(1.0, 0.7, 0.35), 0.8, 3.5)
	# Lichtgaden: zwei über den Schaltern, zwei an der Westwand
	for z: float in [-25.8, -21.0]:
		_lichtgaden(Vector3(_r.end.x, _y, z), Vector3(-1, 0, 0), 4.3, z > -24.0)
	for z: float in [-32.6, -26.0]:
		_lichtgaden(Vector3(_r.position.x, _y, z), Vector3(1, 0, 0), 3.9, z < -30.0)
	_schild("LOHNHALLE", _wand("n", 14.0, 6.2) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.01, DUNKEL)
	_schild("ZECHE SCHACHT 9", _wand("n", 14.0, 5.3) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0045, DUNKEL, "schablone")
	# der Bunker kam später: Kabelbahn und Rohr quer über den Putz
	_kabelbahn(_ort(0, h - 0.6, 3.0), _ort(-0.001, h - 0.6, 3.0))
	_rohr(_ort(0.4, h - 0.5, 0), _ort(0.4, h - 0.5, -0.001), 0.12)
	bau.modell(PROPS + "blood_1.gltf", _ort(19.2, 0, 21.6), 30.0, 0.9, false)


func _licht() -> void:
	var h: float = _raum.hoehe
	_kronleuchter(_ort(18.8, h - 1.8, 6.6), 3.6, 15.0, false, true, 1.0)
	_kronleuchter(_ort(18.8, h - 1.8, 21.4), 3.0, 14.0, true, false, 1.0)
	_wandleuchte(_wand("s", 2.4), Vector3(0, 0, -1))
	for z: float in [-25.5, -20.7]:
		licht.neonroehre(Vector3(_r.end.x - 2.4, _y + 3.9, z), false, false, z > -24.0, true, Color(0.85, 0.92, 0.95), 2.2, 9.0)
	licht.notlampe(_wand("o", 25.6, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0))
	licht.notlampe(_wand("w", 2.0, 2.8) + Vector3(0.07, 0, 0), Vector3(1, 0, 0), true)


## Über den beiden Sätzen läuft ein Wartungssteg. Unten bleibt die Querachse offen.
func _maschinensteg() -> void:
	var stahl := Stoffe.riffelblech(Color("344642"))
	var kupfer := Stoffe.metall(Color("955833"),0.54)
	var warm := Color("ffac4d")
	var m := Vector3(4.8,_y+3.45,-22.4)
	bau.block(m - Vector3.UP*0.13,Vector3(10,0.26,6.6),stahl)
	for s: float in [-1,1]:
		var a := m + Vector3(0,0,s*3.2)
		var b := a + Vector3(0,-3.45,s*6.8)
		var d := b-a
		var basis := Basis(Vector3.RIGHT,-atan2(d.y*s,absf(d.z)))
		var deck := bau.block((a+b)*0.5-basis.y*0.12, Vector3(3.3,0.24,d.length()+0.12),stahl,false)
		deck.basis = basis
		bau.kollision(deck.transform, (deck.mesh as BoxMesh).size)
		for seite: float in [-1,1]:
			var r := Vector3.RIGHT*seite*1.6
			_gelaender(a+r,b+r,false)
			_gelaender(a+r,a+r*3.08)
			_rohr(a+r-Vector3.UP*0.5,b+r-Vector3.UP*0.5,0.13,kupfer)
		_gelaender(m+Vector3(s*4.92,0,-3.2),m+Vector3(s*4.92,0,3.2))
		var rohr := m + Vector3(s*3.6,-0.46,0)
		_rohr(rohr+Vector3.FORWARD*3.2,rohr+Vector3.BACK*3.2,0.19,kupfer)
		_leuchtkasten("GENERATOR  /  09",m+Vector3(0,2.1,s*3.2),Vector3.BACK*s,4.0,warm)
		_leuchtband(m+Vector3(-4.9,-0.23,s*3.3),m+Vector3(4.9,-0.23,s*3.3),Stoffe.leucht(warm,1.8),0.065)
	bunker.anker["maschinensteg"] = m
