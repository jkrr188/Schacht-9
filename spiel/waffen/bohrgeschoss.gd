class_name Bohrgeschoss
extends Node3D
## Geschoss des Bohrkopfs: eine Bohrkrone, die sich durch Zombies frisst. Die Spitze glüht, zwei Funkenschweife drehen sich mit ihr. Auf
## Stufe X (Die Teufe) bleibt sie am Ende stehen, beißt weiter und lässt den Boden beben (Bild: Sonderbild.bohrkrone, funkenrad).

const TEMPO := 22.0
const REICHWEITE := 39.0
const MAX_TREFFER := 6

var _richtung: Vector3
var _schaden: float
var _rest := REICHWEITE
var _modell: Node3D
var _ignorieren: Array[RID] = []
var _getroffene: Dictionary = {}
var _waffe: WeakRef
var _farbe: Color
var _teufe := false        ## Endbild „Die Teufe“ auf X: bleibt am Ende stehen und frisst weiter
var _steht := -1.0         ## Sekunden, die er noch steht (-1 = fliegt)
var _biss := 0.0
var _stoff: ShaderMaterial
var _versatz := Vector3.ZERO     ## Mündung gegenüber dem Auge


func starten(w: Waffe, ort: Vector3, richtung: Vector3) -> void:
	_waffe = weakref(w)
	_richtung = richtung
	_schaden = w.werte.schaden
	_teufe = Sonderschuss.art(w) == "teufe"
	_ignorieren.append(w.spieler.get_rid())
	_farbe = Resonanz.farbe_von(w.resonanz) if w.resonanz != "" else Sondermodell.FARBEN.bohrkopf
	global_position = ort
	var traeger := Node3D.new()
	add_child(traeger)
	traeger.look_at(ort + richtung, Vector3.UP if absf(richtung.y) < 0.95 else Vector3.RIGHT)
	_modell = Node3D.new()
	traeger.add_child(_modell)
	_stoff = Sonderbild.bohrkrone(_modell, _farbe)
	_versatz = w._muendung.global_position - ort
	_zeigen()


## Der Weg beginnt am Auge, das Bild an der Mündung: Es schwenkt auf den ersten Metern auf die Bahn ein und wächst dabei auf volle Größe.
func _zeigen() -> void:
	var weg := REICHWEITE - _rest
	var nah := clampf(1.0 - weg / 7.0, 0.0, 1.0)
	_modell.visible = weg > 0.7 or _steht >= 0.0
	(_modell.get_parent() as Node3D).position = _versatz * nah * nah
	_modell.scale = Vector3.ONE * lerpf(1.0, 0.3, nah * nah) if _steht < 0.0 else Vector3.ONE


func _physics_process(delta: float) -> void:
	if _steht >= 0.0:
		_fressen(delta)
		return
	var weg := minf(_rest, TEMPO * delta)
	var ende := global_position + _richtung * weg
	var raum := get_world_3d().direct_space_state
	_modell.rotate_z(delta * 38.0)
	var strahl := PhysicsRayQueryParameters3D.create(global_position, ende, Waffe.MASKE_SCHUSS)
	strahl.collide_with_areas = true
	# Auch bei langen Physikframes alle hitboxes entlang des Segments einzeln abfragen.
	while true:
		strahl.exclude = _ignorieren
		var treffer := raum.intersect_ray(strahl)
		if treffer.is_empty():
			break
		var zone := treffer.collider as Area3D
		var w := _waffe.get_ref() as Waffe
		if not zone or not zone.has_meta("besitzer"):
			# Scheiben, Drusen, Klappscheiben, Schwachstellen und Kleinkram antworten selbst, wie bei jeder Kugel
			Waffe.schiesst = w
			var antwort := Schiessding.melden(treffer.collider, treffer.position, _richtung, _schaden)
			Waffe.schiesst = null
			if antwort == 2:
				_ignorieren.append(treffer.rid)
				continue
			if antwort == 0:
				Effekte.einschlag(get_parent(), treffer.position, treffer.normal, treffer.position - _richtung * 6.0)
			global_position = treffer.position - _richtung * 0.3
			_ende()
			return
		_ignorieren.append(treffer.rid)
		var ziel: Node3D = zone.get_meta("besitzer")
		if not is_instance_valid(ziel) or _getroffene.has(ziel.get_instance_id()):
			continue
		_getroffene[ziel.get_instance_id()] = true
		var bohrt := w != null and w.hat_mutation("bohrer")   # Mutation: volle Wucht und drei Zombies mehr
		var zone_name: StringName = zone.get_meta("zone")
		var menge := _schaden * (1.0 if bohrt else pow(0.82, _getroffene.size() - 1))
		if w != null and is_instance_valid(w.spieler):
			menge *= w.spieler.schaden_faktor * (w.spieler.kopfschuss_faktor if zone_name == &"kopf" else 1.0)
		Waffe.schiesst = w   # Kristallpanzer und Herausforderungen fragen, welche Waffe trifft
		var tot: bool = ziel.treffer(menge, zone_name, treffer.position, _richtung)
		if tot and ziel is Zombie and w:
			w.abschuss(zone_name == &"kopf")
		if is_instance_valid(w):
			Wirkung.ausloesen(w, ziel, menge, zone_name, treffer.position, _richtung, tot)
			if w.resonanz != "" and w.stufe >= Waffenleiter.MUTATION_AUF[0] and w.relikt == "":
				Mutation.treffer(w, ziel, menge, zone_name, treffer.position, _richtung, tot)
			w.getroffen.emit(Waffe.KILL if tot else (Waffe.KOPF if zone_name == &"kopf" else Waffe.TREFFER))
		Waffe.schiesst = null
		Sonderbild.bohrbiss(get_parent(), treffer.position, -_richtung, false)
		Effekte.schadenszahl(get_parent(), treffer.position, menge, zone_name == &"kopf")
		if _getroffene.size() >= MAX_TREFFER + (3 if bohrt else 0):
			_ende()
			return
	global_position = ende
	_rest -= weg
	_zeigen()
	if _rest <= 0.0:
		_ende()


## Am Ende des Wegs: weg, oder (Teufe) stehen bleiben und weiterfressen.
func _ende() -> void:
	if not _teufe:
		queue_free()
		return
	_steht = Endbilder.TEUFE_DAUER
	_biss = 0.0
	_versatz = Vector3.ZERO
	_zeigen()
	Sonderbild.funkenrad(self, _modell, _stoff, Endbilder.TEUFE_DAUER)


## Teufe: dreht sich auf der Stelle, beißt alle TEUFE_TAKT Sekunden alles im Umkreis.
func _fressen(delta: float) -> void:
	_modell.rotate_z(delta * 60.0)
	_steht -= delta
	_biss -= delta
	if _biss <= 0.0:
		_biss += Endbilder.TEUFE_TAKT
		var w := _waffe.get_ref() as Waffe
		var menge := _schaden * Endbilder.TEUFE_ANTEIL
		Waffe.schiesst = w
		for z in get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
			if not (z is Zombie) or z.ist_tot() or (z.global_position + Vector3(0, 1.0, 0)).distance_to(global_position) > Endbilder.TEUFE_RADIUS:
				continue
			var brust: Vector3 = z.global_position + Vector3(0, 1.0, 0)
			var tot: bool = z.treffer(menge, &"koerper", brust, (brust - global_position).normalized())
			if tot and w:
				w.abschuss(false)
			Effekte.schadenszahl(get_parent(), brust, menge, false)
		Waffe.schiesst = null
		Sonderbild.bohrbiss(get_parent(), global_position, Vector3.UP, true)
		if w != null and is_instance_valid(w.spieler):
			w.spieler.erschuettern(clampf(0.16 - w.spieler.global_position.distance_to(global_position) * 0.016, 0.0, 0.14))
	if _steht <= 0.0:
		Sonderbild.bohrer_bricht(get_parent(), global_position)
		queue_free()
