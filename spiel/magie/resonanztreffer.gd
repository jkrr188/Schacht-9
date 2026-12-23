class_name Resonanztreffer
extends RefCounted
## Was ein Resonanz-Treffer am Zombie zeigt: Der ganze Körper leuchtet kurz in der Resonanzfarbe auf (Hülle über dem Netz),
## farbige Funken sprühen, und an der Wunde erscheint ein kleines Zeichen der Resonanz (Sog, Funkenbogen, Schallring,
## Kristallsplitter, roter Dunst, Zeitring). Überspannung zeigt ihre Ladung: der Zombie knistert immer stärker, bis
## der Bogen überspringt. Tödliche Treffer übergibt es an Resonanztod. Aufgerufen von Wirkung.ausloesen.

const GEIST := preload("res://magie/geist.gdshader")
const HUELLE_META := &"resonanz_huelle"   ## am Ziel: Leucht-Hülle (ShaderMaterial), einmal pro Ziel gebaut
const HUELLE_TWEEN := &"resonanz_huelle_tween"


static func treffer(welt: Node, ziel: Node3D, art: String, stufe: int, punkt: Vector3, richtung: Vector3, tot: bool, spieler: Node3D = null) -> void:
	if not is_instance_valid(ziel) or not Resonanz.ARTEN.has(art):
		return
	var farbe := Resonanz.farbe_von(art)
	var pr := Resonanz.pracht(stufe)   # stufe = Grad 1 bis 10
	Wirkung._funken(welt, punkt, farbe, int(3 + pr * 2))
	_zeichen(welt, art, stufe, punkt, richtung, farbe)
	if tot:
		Resonanztod.ausloesen(welt, ziel, art, stufe, richtung, spieler)
		return
	var rest := 0.0
	if art == "ueberspannung":
		# Ladung nach diesem Treffer (Wirkung zählt sie gleich danach hoch); bei der Entladung wieder 0
		var ladung := int(Resonanz.werte("ueberspannung", stufe).ladung)
		var r := Resonanz.laden(int(ziel.get_meta(Wirkung.LADUNG_META, 0)), ladung)
		rest = 0.0 if r[1] else float(r[0]) / float(ladung) * 0.7
	aufleuchten(ziel, farbe, 0.8 + pr * 0.2, rest, art == "ueberspannung", punkt)


## Zeigt am Körper, dass ihn eine Resonanz trifft: Ihr Befall frisst sich von der Wunde aus über die Haut und zieht sich auf rest zurück
## (0 = wieder weg, etwa 0,6 bleibt stehen, bis der nächste Aufruf ihn löst). Farben, die keiner Resonanz gehören (Sonderwaffen),
## legen nur einen Lichtsaum um die Figur.
static func aufleuchten(ziel: Node3D, farbe: Color, staerke: float, rest := 0.0, flackern := false, wunde := Vector3.INF) -> void:
	var art := Befall.art_von(farbe)
	if art != "":
		Befall.an_zombie(ziel, art, 0.26 + 0.24 * staerke, staerke, rest * 0.9, 0.5 + 0.2 * staerke, wunde)
		return
	var netze := huellen_netze(ziel)
	if netze.is_empty():
		return
	var stoff: ShaderMaterial = ziel.get_meta(HUELLE_META) if ziel.has_meta(HUELLE_META) else null
	if stoff == null:
		stoff = ShaderMaterial.new()
		stoff.shader = GEIST
		stoff.set_shader_parameter("kern", 0.02)
		ziel.set_meta(HUELLE_META, stoff)
	stoff.set_shader_parameter("farbe", farbe)
	stoff.set_shader_parameter("flackern", 1.0 if flackern else 0.0)
	stoff.set_shader_parameter("staerke", staerke)
	for n in netze:
		n.material_overlay = stoff
	if ziel.has_meta(HUELLE_TWEEN):
		var alt: Tween = ziel.get_meta(HUELLE_TWEEN)
		if alt and alt.is_valid():
			alt.kill()
	var t := ziel.create_tween()
	t.tween_property(stoff, "shader_parameter/staerke", rest, 0.22).from(staerke).set_ease(Tween.EASE_OUT)
	if rest <= 0.0:
		t.tween_callback(func():
			for n in netze:
				if is_instance_valid(n) and n.material_overlay == stoff:
					n.material_overlay = null)
	ziel.set_meta(HUELLE_TWEEN, t)


## Die sichtbaren Netze eines Ziels: beim Blockmann Körper und Kopf.
static func huellen_netze(ziel: Node3D) -> Array[MeshInstance3D]:
	var liste: Array[MeshInstance3D] = []
	if ziel is Zombie and is_instance_valid((ziel as Zombie)._figur):
		var figur: Blockfigur = (ziel as Zombie)._figur
		liste.append(figur.koerper)
		if figur.kopf.visible:
			liste.append(figur.kopf)
	return liste


## Kleines Zeichen der Resonanz an der Wunde.
static func _zeichen(welt: Node, art: String, stufe: int, punkt: Vector3, richtung: Vector3, farbe: Color) -> void:
	var pr := Resonanz.pracht(stufe)   # stufe = Grad 1 bis 10
	var k := 1.0 + 0.25 * pr
	match art:
		"singularitaet":
			# winziges Loch, das in sich zusammenfällt
			var loch := Sogloch.bild(0.013 * k, farbe)
			welt.add_child(loch)
			loch.global_position = punkt - richtung * 0.05
			var t := loch.create_tween()
			t.tween_property(loch, "scale", loch.scale * 0.05, 0.24).from(loch.scale * 1.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
			t.tween_callback(loch.queue_free)
		"ueberspannung":
			for i in int(pr) + 1:   # kleine Entladungen kriechen über die Wunde
				var weg := Vector3(randf_range(-1, 1), randf_range(-0.8, 0.8), randf_range(-1, 1)).normalized() * randf_range(0.2, 0.4)
				Effektwerk.blitz(welt, punkt, punkt + weg, {"farbe": farbe, "breite": 0.012, "kraft": 5.0, "dauer": 0.09, "zucken": 0, "aeste": false})
		"echo":
			Schussspur.schall(welt, punkt, -richtung, 0.2 * k, 0.3, 0.7)
		"kristallsaat":
			Effektwerk.scherben(welt, punkt, {"farbe": farbe, "menge": int(2 + pr * 2), "breit": 0.04, "glut": 1.0, "dauer": 0.6, "richtung": -richtung,
				"streu": 60.0, "tempo": Vector2(1.5, 3.4)})
		"seelenfaden":
			Effektwerk.schleier(welt, punkt, {"farbe": farbe, "menge": 1 + int(pr), "dauer": 0.7, "tempo": Vector2(0.3, 0.9), "gross": Vector2(0.1, 0.17) * k,
				"richtung": Vector3.UP, "streu": 40.0, "kraft": 0.8})
		"zeitriss":
			Effektwerk.scherben(welt, punkt, {"stoff": Zeitbild.raederstoff(), "formen": ["zahnrad_1", "zahnrad_2"], "breit": 0.06, "menge": 1 + int(pr), "dauer": 0.8,
				"richtung": -richtung, "streu": 50.0, "tempo": Vector2(1.2, 2.8)})
