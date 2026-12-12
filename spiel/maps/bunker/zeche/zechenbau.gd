class_name Zechenbau
extends Grubenbau
## Baukasten der Zeche (mittlere Etage): die alte Zechenverwaltung über dem Füllort, die später zum Bunker ausgebaut
## wurde. Eiche, Messing, Kacheln und Putz der Zeche stehen neben Beton und Stahl des Bunkers; jeder Raum hat seinen
## eigenen Stil (Bunker._stil) und ist eine eigene Klasse in diesem Ordner. Hier liegt, was die Räume gemeinsam haben:
## Glas zum Zerschießen (Scheibe), Bürotrennwände aus Glas, Lampen und Uhren der Zeche, kurze Gleisstücke.
## Orte über _ort (Meter ab West- und Nordwand, negativ ab Ost- und Südwand).

const WARM := Color(1.0, 0.8, 0.55)
const TAG := Color(0.76, 0.86, 1.0)          ## kaltes „Tageslicht“ der Lichtgaden (einen Himmel gibt es nicht mehr)
const SCHABLONE := Color(0.86, 0.83, 0.72, 0.85)
const DUNKEL := Color(0.12, 0.1, 0.08, 0.92)  ## Schablonenschrift auf hellem Putz
const ROT := Color(0.72, 0.1, 0.07, 0.9)
const WARNUNG := Color(0.95, 0.8, 0.25, 0.9)
const MESSING := Color(0.78, 0.62, 0.3, 0.95)

var _eiche: Material
var _guss: Material


func _init(b: Bunker) -> void:
	super(b)
	_eiche = Stoffe.holz(Color(0.24, 0.15, 0.08), 0.6)
	_guss = Stoffe.metall(Color(0.09, 0.09, 0.09), 0.55, 0.75)


## Glasscheibe zum Zerschießen im aktuellen Raum (Render-Ebene des Bereichs, Splitter fallen auf den Boden der Etage).
func _scheibe(mitte: Vector3, breite: float, hoehe: float, normale: Vector3, art := "klar") -> Scheibe:
	return Scheibe.setzen(bau.wurzel, mitte, breite, hoehe, normale, art, bau.ebene, _y)


## Bürotrennwand aus Glas von a nach b (auf dem Boden, längs x oder z): Felder zu rund 2,4 m (glaswand aus Blender),
## Brüstung aus Eiche (fest bis 1 m), darüber eine Scheibe zum Zerschießen. offen: Nummern der Felder, die als Tür
## frei bleiben (nur Pfosten und Oberlicht). Gibt die Scheiben zurück.
func _glaswand(a: Vector3, b: Vector3, offen := [], art := "klar") -> Array[Scheibe]:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var n := maxi(1, int(round(d.length() / 2.4)))
	var feld := d.length() / n
	var r := d.normalized()
	var gier := atan2(-r.z, r.x)
	var basis := Basis(Vector3.UP, gier)
	var normale := basis.z
	var scheiben: Array[Scheibe] = []
	for i in n:
		var m := a + r * (feld * (i + 0.5))
		m.y = _y
		if i in offen:
			for s: float in [-1.0, 1.0]:
				bau.block(m + r * s * (feld / 2.0 - 0.04) + Vector3(0, 1.45, 0), Vector3(0.08, 2.9, 0.12), _eiche, true, rad_to_deg(gier), false)
			bau.block(m + Vector3(0, 2.65, 0), Vector3(feld, 0.5, 0.12), _eiche, false, rad_to_deg(gier), false)
			continue
		_req("glaswand", m, rad_to_deg(gier), {}, false, Vector3(feld / 2.4, 1.0, 1.0))
		bau.kollision(Transform3D(basis, m + Vector3(0, 0.5, 0)), Vector3(feld, 1.0, 0.16))
		scheiben.append(_scheibe(m + Vector3(0, 1.72, 0), feld - 0.16, 1.36, normale, art))
	return scheiben


## Wandtelefon (Verwaltungs-Grusel, grusel/telefon.gd) an einer Wand des aktuellen Raums: wand = Punkt auf der Wand in
## Bodenhöhe, normale zeigt in den Raum. Die Regie (Zechengrusel) findet es selbst.
func _telefon(wand: Vector3, normale: Vector3) -> Telefon:
	var t := Telefon.new().bauen(bunker, bau.ebene, String(_raum.name))
	bunker.add_child(t)
	t.global_position = Vector3(wand.x, _y + Zechengrusel.TELEFON_HOEHE, wand.z) + normale * 0.005
	t.rotation.y = deg_to_rad(_dreh(normale))
	return t


## Trichterlautsprecher der Werksdurchsage hoch an der Wand (die Regie spielt dort den Gong, bunker.anker.lautsprecher).
func _lautsprecher(wand: Vector3, normale: Vector3, hoehe: float) -> void:
	var ort := Vector3(wand.x, _y + hoehe, wand.z)
	_req("lautsprecher", ort, _dreh(normale), {}, false)
	var liste: Array = bunker.anker.get("lautsprecher", [])
	liste.append(ort + normale * 0.4)
	bunker.anker["lautsprecher"] = liste


## Kronleuchter der Zeche: Messingreif mit Kerzenbirnen an der Kette (Blender), Licht am Netz.
func _kronleuchter(ort: Vector3, energie := 3.0, weite := 13.0, flackert := false, schatten := false, radius := 0.7) -> void:
	var birne := Stoffe.leucht(Color(1.0, 0.78, 0.45), 4.0)
	_req("kronleuchter", ort, 0.0, {"leucht-birne": birne}, false, Vector3(radius / 0.7, 1.0, radius / 0.7))
	_lampe(ort + Vector3(0, -0.3, 0), energie, weite, flackert, schatten, Beleuchtung.WARM, birne)


## Wandleuchte (Messing, zwei Tulpen); hell = mit eigenem Licht.
func _wandleuchte(wand: Vector3, normale: Vector3, hell := true) -> void:
	var birne := Stoffe.leucht(Color(1.0, 0.7, 0.35), 2.2)
	_req("wandleuchte", wand, _dreh(normale), {"leucht-birne": birne}, false)
	if hell:
		_lampe(wand + normale * 0.5 + Vector3(0, 1.95, 0), 1.5, 7.5, false, false, Color(1.0, 0.72, 0.42), birne)


## Hohes Fenster der Lohnhalle (lichtgaden): leuchtet kalt, als wäre draußen noch Tag. unten = Höhe der Sohlbank.
func _lichtgaden(wand: Vector3, normale: Vector3, unten: float, licht_an := true) -> void:
	var tag: StandardMaterial3D = Stoffe.leucht(TAG, 1.6).duplicate()
	_req("lichtgaden", wand + Vector3(0, unten, 0), _dreh(normale), {"leucht-tag": tag}, false)
	if licht_an:
		_glimmen(wand + normale * 1.6 + Vector3(0, unten + 1.1, 0), TAG, 1.4, 9.0, tag, 0.35)


## Hallenuhr an einer Stange von der Decke (zwei Zifferblätter, stehen auf 6:12).
func _hallenuhr(ort_oben: Vector3, drehung: float) -> void:
	_req("hallenuhr", ort_oben, drehung, {"leucht-ziffer": Stoffe.leucht(Color(0.95, 0.92, 0.8), 0.7)}, false)


## Gusseiserne Säule mit Fuß und Kapitell (Zeche: Lohnhalle, Wagenhalle), fest.
func _gusssaeule(fuss: Vector3, hoehe: float, dicke := 0.36) -> void:
	bau.zylinder(fuss + Vector3(0, hoehe / 2.0, 0), dicke / 2.0, hoehe, _guss, Vector3.UP, false, 14)
	bau.block(fuss + Vector3(0, 0.22, 0), Vector3(dicke + 0.28, 0.44, dicke + 0.28), _guss, false, 0.0, false)
	bau.block(fuss + Vector3(0, 0.5, 0), Vector3(dicke + 0.16, 0.12, dicke + 0.16), _guss, false, 45.0, false)
	bau.block(fuss + Vector3(0, hoehe - 0.3, 0), Vector3(dicke + 0.5, 0.18, dicke + 0.5), _guss, false, 0.0, false)
	bau.block(fuss + Vector3(0, hoehe - 0.12, 0), Vector3(dicke + 0.9, 0.24, dicke + 0.3), _guss, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, fuss + Vector3(0, hoehe / 2.0, 0)), Vector3(dicke + 0.28, hoehe, dicke + 0.28))


## Kurzes gerades Gleisstück (Abstellgleis, Stumpf): Schienen und Schwellen ohne Kollision, von a nach b auf dem Boden.
func _gleisstueck(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var r := Vector3(d.x, 0, d.z).normalized()
	var q := Vector3(r.z, 0, -r.x)
	var gier := rad_to_deg(atan2(r.x, r.z))
	var schiene := Stoffe.metall(Color(0.34, 0.3, 0.26), 0.38, 0.9)
	for s: float in [-1.0, 1.0]:
		bau.block((a + b) / 2.0 + q * s * Gleis.SPUR / 2.0 + Vector3(0, 0.065, 0), Vector3(0.07, 0.13, d.length()), schiene, false, gier, false)
	var schwelle := BoxMesh.new()
	schwelle.size = Vector3(1.5, 0.09, 0.2)
	schwelle.material = Stoffe.holz(Color(0.16, 0.11, 0.07), 0.9, 1.4)
	var lagen := []
	var n := int(d.length() / Gleis.SCHWELLEN)
	for i in n + 1:
		lagen.append(Transform3D(Basis(Vector3.UP, deg_to_rad(gier) + _zufall.randf_range(-0.03, 0.03)), a + r * (i * Gleis.SCHWELLEN + 0.1) + Vector3(0, 0.045, 0)))
	_viele(schwelle, lagen)


## Tafel an der Wand (Kreide oder Emailschild): dunkle Fläche mit Rahmen, darauf Schrift. ort = Mitte auf der Wand.
func _tafel(text: String, wand: Vector3, normale: Vector3, groesse: Vector2, schrift := 0.0035, kreide := true) -> void:
	var quer := Vector3(absf(normale.z), 0, absf(normale.x))
	var tiefe := Vector3(absf(normale.x), 0, absf(normale.z))
	bau.block(wand + normale * 0.02, quer * (groesse.x + 0.12) + tiefe * 0.03 + Vector3(0, groesse.y + 0.12, 0), _eiche, false, 0.0, false)
	bau.block(wand + normale * 0.04, quer * groesse.x + tiefe * 0.02 + Vector3(0, groesse.y, 0),
		Stoffe.farbe(Color(0.08, 0.11, 0.09) if kreide else Color(0.8, 0.78, 0.7), 0.85), false, 0.0, false)
	_schild(text, wand + normale * 0.056, normale, schrift, Color(0.9, 0.9, 0.86, 0.8) if kreide else DUNKEL, "kreide" if kreide else "druck")


## Glühbirne unter einem Blechschirm (Industrie der Zeche): hängt an der Decke, Licht am Netz.
func _hallenlampe(ort: Vector3, schatten := false, flackert := false, energie := 8.0, winkel := 58.0) -> void:
	licht.haengelampe(ort, schatten, flackert, energie, winkel)
	var decke: float = _y + float(_raum.hoehe)
	if decke - ort.y > 0.6:
		bau.zylinder(Vector3(ort.x, (decke + ort.y + 0.4) / 2.0, ort.z), 0.012, decke - ort.y - 0.4, _dunkel)
