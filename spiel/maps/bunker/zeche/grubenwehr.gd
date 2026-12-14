class_name Grubenwehr
extends Zechenbau
## Die Grubenwehr, jetzt das Rüstwerk: die Wache von Trupp 4, weiß gekachelt mit rotem Sockel, und ihre Werkstatt für die
## späten Waffenstufen. In der Mitte der Sockel mit Kreisel und sechs Werkzeugarmen (kaufen/ruestwerk.gd), an der
## Westwand die Schmelze, von der flüssiger Kristall durch die Bodenrinne zum Sockel läuft, im Osten das Mutationspult,
## an der Nordwand die Wand der Meisterstücke (13 Vitrinen, links und rechts des Einstiegs), im Südwesten der Prüfstand
## mit Schadenszahl. Geblieben sind die Einsatztafel an der Westwand (drei Trupps vermisst, der vierte seid ihr), der
## Befehl der Werksleitung und das Glasbüro des Wehrführers in der Südostecke.
## 16,8 × 19,6 m, 5 m hoch. Türen: Westen (Wagenhalle), Süden (Lohnhalle). Einstiege: Nordwand Mitte, Ostwand.
## Anker: bunker.anker.ruestwerk, mutationspult, pruefstand, meisterwand.

const WEISS := Color(0.86, 0.95, 0.96)
const MITTE := Vector2(7.0, -52.0)      ## Mitte des Sockels (x, z)
const VITRINE := 0.96

var _wand_meister: Meisterwand


func alles() -> void:
	_in("grubenwehr")
	_wand_meister = Meisterwand.new()
	_wand_meister.name = "Meisterwand"
	bau.wurzel.add_child(_wand_meister)
	bunker.anker["meisterwand"] = _wand_meister
	_werk()
	_schmelze()
	_mutationspult()
	_meisterstuecke()
	_pruefstand()
	_einsatztafel()
	_wehrfuehrer()
	_licht_und_schrift()


## Sockel, Krone, Kreisel und Arme in der Mitte; ein Strahler von der Krone.
func _werk() -> void:
	var ort := Vector3(MITTE.x, _y, MITTE.y)
	var rw := Ruestwerk.new()
	rw.name = "Ruestwerk"
	bau.wurzel.add_child(rw)
	rw.aufstellen(bau, ort, 0.0, bunker.konto, bau.ebene, bau.ebene | Beleuchtung.ALLGEMEIN)
	rw.fertig.connect(_wand_meister.eintragen)
	bunker.anker["ruestwerk"] = rw
	var birne := Requisit.leuchtstoff("ruestwerk_krone", "leucht-strahler")
	_lampe(ort + Vector3(0, 3.3, 0), 2.6, 9.0, false, true, Color(1.0, 0.93, 0.82), birne)


## Schmelze an der Westwand, Bodenrinne bis zum Sockel; die Glut leuchtet ohne Netz.
func _schmelze() -> void:
	var rw: Ruestwerk = bunker.anker.ruestwerk
	var wand := Vector3(_r.position.x, _y, MITTE.y)
	_req("schmelze", wand, 90.0, {"leucht-fluss": rw.fluss}, true, Vector3.ONE, AABB(Vector3(-1.5, 0, 0), Vector3(3.0, 3.0, 1.5)))
	var quelle := wand + Vector3(1.75, 0, 0)
	rw.rinne_setzen(quelle)
	var ende := MITTE.x - Ruestwerk.SOCKEL_R - 0.26
	var teile := int(ceil((ende - quelle.x) / 1.0))
	var lang := (ende - quelle.x) / teile
	var lagen := []
	for i in teile:
		lagen.append(_lage(Vector3(quelle.x + lang * (i + 0.5), _y, MITTE.y), 0.0, Vector3(lang, 1, 1)))
	_viele_req("schmelzrinne", lagen, {"leucht-fluss": rw.fluss})
	_schein(wand + Vector3(2.2, 1.3, 0), Color(1.0, 0.5, 0.16), 3.2, 7.5)
	_schild("SCHMELZE", wand + Vector3(1.18 + 0.045, 1.42, 1.12), Vector3(1, 0, 0), 0.0011, MESSING, "messing")
	_brummen(wand + Vector3(0.8, 1.2, 0), "forceField_000.ogg", -20.0, 12.0, 0.5)


func _mutationspult() -> void:
	var pult := Mutationspult.new()
	pult.name = "Mutationspult"
	bau.wurzel.add_child(pult)
	pult.aufstellen(bau, Vector3(MITTE.x + 4.7, _y, MITTE.y), -90.0, bau.ebene, bau.ebene | Beleuchtung.ALLGEMEIN)
	bunker.anker["mutationspult"] = pult
	_schild("MUTATIONSPULT", Vector3(MITTE.x + 4.7 - 0.335, _y + 0.47, MITTE.y), Vector3(-1, 0, 0), 0.0008, MESSING, "messing")


## Wand der Meisterstücke: sechs Vitrinen links, sieben rechts vom Einstieg in der Nordwand, je eine Waffe.
func _meisterstuecke() -> void:
	var waffen: Array = Arsenal.ALLE + Arsenal.SONDER
	var z: float = _r.position.y
	for i in waffen.size():
		var x := (-0.9 + VITRINE * (i + 0.5)) if i < 6 else (8.6 + VITRINE * (i - 6 + 0.5))
		var licht := Ruestwerk._leucht(Meisterwand.WARM, Meisterwand.RUHE)
		_req("meistervitrine", Vector3(x, _y, z), 0.0, {"leucht-vitrine": licht}, false)
		var d := Arsenal.daten(waffen[i])
		_meisterstueck(d, Vector3(x, _y + 1.84, z + 0.17))
		var schild := _fertig_schild(Sprache.t(d.name).to_upper() if d else "", Vector3(x, _y + 1.03, z + 0.336), Vector3(0, 0, 1), 0.00075,
			Color(0.5, 0.45, 0.35))
		schild.shaded = false
		_wand_meister.feld(waffen[i], licht, schild)
	_klotz(Vector3(-0.9 + VITRINE * 3.0, _y, z + 0.17), Vector3(VITRINE * 6.0, 2.72, 0.34))
	_klotz(Vector3(8.6 + VITRINE * 3.5, _y, z + 0.17), Vector3(VITRINE * 7.0, 2.72, 0.34))
	for x: float in [-0.9 + VITRINE * 3.0, 8.6 + VITRINE * 3.5]:
		_schild("MEISTERSTÜCKE", Vector3(x, _y + 3.0, z + 0.03), Vector3(0, 0, 1), 0.0034, MESSING, "messing")
		_glimmen(Vector3(x, _y + 2.3, z + 1.3), Meisterwand.WARM, 0.9, 6.0)


## Die Waffe in ihrer Vitrine: das Modell der entfesselten Waffe, auf 0,7 m Länge gebracht, ohne Schatten.
func _meisterstueck(d: WaffenDaten, ort: Vector3) -> void:
	if d == null:
		return
	var m := Waffe.modell_bauen(d, "", 2)
	var box := Bau.umriss(m)
	var s := minf(0.7 / maxf(box.size.x, 0.05), 0.5 / maxf(box.size.y, 0.05))
	m.scale = Vector3.ONE * s
	m.position = ort - box.get_center() * s
	bau.wurzel.add_child(m)
	for n in m.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).layers = bau.ebene
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Prüfstand in der Südwestecke: Panzerplatte vor der Südwand, Anzeige darüber.
func _pruefstand() -> void:
	var p := Pruefstand.new()
	p.name = "Pruefstand"
	bau.wurzel.add_child(p)
	var wand := _wand("s", 2.8)
	p.aufstellen(bau, wand + Vector3(0, 0, -0.75), 180.0, wand + Vector3(0, 2.75, 0), Vector3(0, 0, -1), bau.ebene)
	bunker.anker["pruefstand"] = p
	_schild("PRÜFSTAND · NUR AUF DIE PLATTE", wand + Vector3(0, 3.4, -0.03), Vector3(0, 0, -1), 0.0024, Color(0.2, 0.2, 0.2, 0.9), "email")


## Einsatztafel der Grubenwehr an der Westwand, daneben der versiegelte Einsatzbefehl (Notiz). In der Spalte von
## Trupp 4 steht, was der Trupp im Rüstwerk gebaut hat (Meisterwand.tafel).
func _einsatztafel() -> void:
	var wand := _wand("w", 13.6)
	_req("einsatztafel", wand, 90.0, {}, false)
	var trupps := [["TRUPP 1\nKRATER", "VERMISST"], ["TRUPP 2\nREAKTOR", "VERMISST"], ["TRUPP 3\nALTER STOLLEN", "VERMISST"], ["TRUPP 4\nRÜSTWERK", "BEREIT"]]
	for i in 4:
		var c := -0.9 + i * 0.6
		var p := wand + Vector3(0.07, 0, -c)
		_schild(trupps[i][0], p + Vector3(0, 2.05, 0), Vector3(1, 0, 0), 0.0012, Color(0.92, 0.92, 0.88, 0.85), "kreide")
		_schild(trupps[i][1], p + Vector3(0, 1.45, 0), Vector3(1, 0, 0), 0.0014, ROT if i < 3 else Color(0.5, 0.9, 0.5, 0.9), "kreide")
	var zeile := _fertig_schild("", wand + Vector3(0.07, 1.22, -0.9), Vector3(1, 0, 0), 0.00055, Color(0.5, 0.9, 0.5, 0.9))
	zeile.font = Schilder.schrift("kreide")
	_wand_meister.tafel = zeile
	_schild("GRUBENWEHR · EINSATZTAFEL", wand + Vector3(0.05, 2.62, 0), Vector3(1, 0, 0), 0.0022, Color(0.92, 0.9, 0.85, 0.9), "email")
	_notiz("einsatz", _wand("w", 16.4, 1.5), Vector3(1, 0, 0))
	licht.rundumlicht(wand + Vector3(0.3, 3.3, 0), 6.0)


## Büro des Wehrführers in der Südostecke: Glas über der Brüstung, Schreibtisch mit Funklicht, Sanitätsschrank.
## Davor an der Ostwand das letzte Geräteregal der Wehr.
func _wehrfuehrer() -> void:
	var x0 := 10.6
	var z0 := -47.6
	_glaswand(Vector3(x0, _y, _r.end.y), Vector3(x0, _y, z0))
	_glaswand(Vector3(x0, _y, z0), Vector3(_r.end.x, _y, z0), [1])
	var tisch := Vector3(_r.end.x - 0.5, _y, -44.6)
	_req("schreibtisch", tisch, -90.0)
	_req("stuhl", tisch + Vector3(-0.95, 0, 0.1), 90.0, {}, false)
	_req("leselampe", tisch + Vector3(0.05, 0.76, -0.5), -90.0, {}, false)
	_dingo("dose", tisch + Vector3(0.0, 0.76, 0.4), 2)
	_glimmen(tisch + Vector3(-0.3, 1.1, -0.5), Color(0.4, 1.0, 0.55), 1.0, 4.0)
	_req("sanitaetsschrank", _wand("s", 14.0), 180.0, {}, false)
	_schild("WEHRFÜHRER", Vector3(x0 - 0.07, _y + 2.62, -45.2), Vector3(-1, 0, 0), 0.0032, MESSING, "messing")
	_tafel("BEFEHL DER WERKSLEITUNG:\nTRUPP 4 MELDET SICH\nBEI DER DIREKTION.\nNICHT BEIM WERKSCHUTZ.", _wand("o", 17.0, 1.75), Vector3(-1, 0, 0), Vector2(1.5, 0.9), 0.0021, false)
	_req("geraeteregal", Vector3(_r.end.x, _y, -49.6), -90.0, {}, true, Vector3.ONE, AABB(Vector3(-1.3, 0, 0), Vector3(2.6, 2.4, 0.46)))
	_schild("GERÄTE NUR GEPRÜFT AUSGEBEN", Vector3(_r.end.x - 0.03, _y + 2.75, -49.6), Vector3(-1, 0, 0), 0.0022, Color(0.2, 0.2, 0.2, 0.9), "email")


## Kaltes Neon nur noch am Rand: Die Mitte gehört dem Strahler der Krone, der Glut und dem Kristall.
func _licht_und_schrift() -> void:
	var h: float = _raum.hoehe
	for p: Vector2 in [Vector2(1.6, -57.6), Vector2(12.4, -57.6), Vector2(2.2, -46.0), Vector2(8.0, -44.6)]:
		licht.neonroehre(Vector3(p.x, _y + h - 0.3, p.y), true, false, p.y > -46.5 and p.x < 5.0, true, WEISS, 1.7, 9.0)
	licht.neonroehre(Vector3(13.0, _y + h - 0.3, -44.8), false, false, false, true, Color(1.0, 0.9, 0.75), 1.6, 7.0)
	licht.notlampe(_wand("s", 4.4, 2.8) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	licht.notlampe(_wand("o", 6.0, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	_schild("GRUBENWEHR", _wand("n", 8.4, 3.75) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0075, ROT, "schablone")
	_schild("WER RETTET, DARF NICHT ZÖGERN", _wand("n", 8.4, 3.2) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0026, Color(0.2, 0.2, 0.2, 0.9), "email")
	_rohr(_ort(0, h - 0.4, 0.4), _ort(-0.001, h - 0.4, 0.4), 0.08)
	_kabelbahn(_ort(0.5, h - 0.35, 0), _ort(0.5, h - 0.35, -0.001))
