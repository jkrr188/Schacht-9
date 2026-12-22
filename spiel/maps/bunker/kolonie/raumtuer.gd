class_name Raumtuer
extends Node3D
## Schiebetür zwischen Türgang und Raum eines Bauplatzes (Umbau, doku/kolonie.md, „Selbe Tür, anderer Raum“): zwei
## genietete Flügel (Modell raumtuer_fluegel) fahren in die Wand, sobald ein Spieler oder ein Zombie davorsteht, und
## fallen hinter ihm wieder zu. Solange sie zu ist, sieht niemand, was dahinter passiert: Der Umbau tauscht den Raum.
## Verraten wird der falsche Raum nur vom Schild: Die 9 hängt an einem Nagel und ist zur 6 gerutscht (falsch_setzen).
## Schläft nicht mit dem Bereich: Zombies laufen auch durch schlafende Räume.

const WEITE_AUF := 2.9        ## m: so nah geht sie auf
const WEITE_ZU := 3.7         ## m: und erst so weit weg wieder zu
const DAUER_AUF := 0.6
const DAUER_ZU := 0.45
const TAKT := 0.12
const NORMAL := Color(1.0, 0.72, 0.36)
const FALSCH := Color(0.95, 0.16, 0.2)
const FLUEGEL := Vector2(2.1, 3.2)   ## Maße des Modells

signal aufgegangen

var bunker: Bunker
var platz := ""
var breite := 4.2
var hoehe := 3.2
var offen := 0.0              ## 0 = zu, 1 = ganz offen
var auf := false              ## wohin sie gerade fährt
var gesperrt := false         ## im falschen Raum: bleibt zu, auch der Spieler kommt nicht hinaus
var falsch := false
var _fluegel: Array[Node3D] = []
var _koerper: StaticBody3D
var _sperre: StaticBody3D
var _verdecker: OccluderInstance3D
var _schild: Node3D
var _auge: StandardMaterial3D
var _licht: OmniLight3D
var _takt := 0.0
var _uhr := 0.0


## Steht in der Wand des Raums an der Öffnung d (BunkerPlan.durchgaenge) der Seite seite; +z zeigt in den Gang.
func bauen(b: Bunker, name_platz: String, seite: Dictionary, d: Dictionary, y: float, ebene: int) -> Raumtuer:
	bunker = b
	platz = name_platz
	breite = float(d.bis) - float(d.von)
	hoehe = d.hoehe
	var n: Vector3 = seite.normale
	position = BunkerPlan.punkt(seite, (float(d.von) + float(d.bis)) / 2.0, y) + n * (BunkerPlan.WAND / 2.0)
	rotation.y = atan2(n.x, n.z)
	_auge = Stoffe.leucht(NORMAL, 1.6)
	for i in 2:
		var f := Node3D.new()
		var m := Requisit.teil("raumtuer_fluegel", {"leucht-bullauge": _auge}, ebene)
		if m:
			m.scale = Vector3(breite / 2.0 / FLUEGEL.x, hoehe / FLUEGEL.y, 1.0)
			m.rotation.y = 0.0 if i == 0 else PI
			f.add_child(m)
		add_child(f)
		_fluegel.append(f)
	# Emailschild mit der Nummer des Schachts auf dem rechten Flügel, zum Gang hin
	_schild = Node3D.new()
	_schild.position = Vector3(0.95, 1.5, 0.1)
	_schild.scale = Vector3(1.6, 1.6, 1.0)
	var blech := Requisit.teil("raumtuer_schild", {}, ebene)
	if blech:
		_schild.add_child(blech)
	var ziffer := Label3D.new()
	ziffer.text = "9"
	ziffer.font_size = 128
	ziffer.pixel_size = 0.0021
	ziffer.outline_size = 0
	ziffer.position.z = 0.024
	ziffer.layers = ebene
	Schilder.gestalten(ziffer, "druck", Color(0.06, 0.06, 0.07))
	_schild.add_child(ziffer)
	_fluegel[0].add_child(_schild)
	var schiene := MeshInstance3D.new()
	var leiste := BoxMesh.new()
	leiste.size = Vector3(breite, 0.02, 0.2)
	leiste.material = Stoffe.metall(Color(0.3, 0.3, 0.3), 0.4, 0.8)
	schiene.mesh = leiste
	schiene.position.y = 0.01
	schiene.layers = ebene
	schiene.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(schiene)
	# Lämpchen über dem Schild: Die Ziffer muss man im Vorbeirennen lesen können
	_licht = OmniLight3D.new()
	_licht.position = Vector3(0.0, 2.1, 0.9)
	_licht.omni_range = 2.8
	_licht.light_energy = 0.5
	_licht.light_color = NORMAL
	_licht.light_cull_mask = ebene
	_licht.shadow_enabled = false
	_licht.distance_fade_enabled = true
	_licht.distance_fade_begin = 14.0
	_licht.distance_fade_length = 4.0
	add_child(_licht)
	_koerper = _quader(1)
	_sperre = _quader(0)
	_verdecker = OccluderInstance3D.new()
	var kasten := BoxOccluder3D.new()
	kasten.size = Vector3(breite, hoehe, 0.1)
	_verdecker.occluder = kasten
	_verdecker.position.y = hoehe / 2.0
	add_child(_verdecker)
	_stellen()
	return self


func _quader(maske: int) -> StaticBody3D:
	var k := StaticBody3D.new()
	k.collision_layer = maske
	k.collision_mask = 0
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(breite, hoehe, 0.3)
	form.shape = box
	form.position.y = hoehe / 2.0
	k.add_child(form)
	add_child(k)
	return k


## Ganz zu: Dahinter darf sich der Raum ändern.
func ist_zu() -> bool:
	return not auf and offen <= 0.0


## Abstand eines Orts zur Tür, waagrecht (andere Stockwerke zählen als weit weg).
func abstand(ort: Vector3) -> float:
	var l := to_local(ort)
	if absf(l.y) > 3.5:
		return INF
	return Vector2(maxf(absf(l.x) - breite / 2.0, 0.0), l.z).length()


## Fällt zu und bleibt es (falscher Raum), bis sperren(false) sie wieder freigibt.
func sperren(zu: bool) -> void:
	gesperrt = zu
	_sperre.collision_layer = Spieler.EBENE_SPERRE if zu else 0
	if zu:
		_fahren(false)


## Schild kippen: Die 9 rutscht zur 6, das Bullauge glimmt rot.
func falsch_setzen(an: bool, laut := true) -> void:
	if falsch == an:
		return
	falsch = an
	_auge.emission = FALSCH if an else NORMAL
	_auge.albedo_color = (FALSCH if an else NORMAL).darkened(0.6)
	_auge.emission_energy_multiplier = 1.6 if not an else 0.6
	_licht.light_color = FALSCH if an else NORMAL
	if laut and is_inside_tree():
		Effekte.klang_bei(bunker, Klang.kolonie("schild"), _schild.global_position, -2.0)
	var t := create_tween()
	t.tween_property(_schild, "rotation:z", -PI if an else 0.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_uhr += delta
	_takt -= delta
	if _takt <= 0.0:
		_takt = TAKT
		var will := not gesperrt and _jemand_da(WEITE_ZU if auf else WEITE_AUF)
		if will != auf:
			_fahren(will)
	var ziel := 1.0 if auf else 0.0
	if offen != ziel:
		offen = move_toward(offen, ziel, delta / (DAUER_AUF if auf else DAUER_ZU))
		_stellen()
	if falsch:   # das Bullauge atmet, kaum zu merken
		var atem := sin(_uhr * 2.4)
		_auge.emission_energy_multiplier = 0.6 + 0.25 * atem
		_licht.light_energy = 0.5 + 0.2 * atem


func _fahren(an: bool) -> void:
	if auf == an:
		return
	auf = an
	if is_inside_tree():
		Effekte.klang_bei(bunker, Klang.kolonie("tuer_auf" if an else "tuer_zu"), global_position + Vector3(0, 1.5, 0), -3.0 if an else -1.0,
			randf_range(0.96, 1.04))
	if an:
		aufgegangen.emit()


func _stellen() -> void:
	var weg := smoothstep(0.0, 1.0, offen) * (breite / 2.0 - 0.1)
	_fluegel[0].position.x = weg
	_fluegel[1].position.x = -weg
	_koerper.collision_layer = 1 if offen < 0.35 else 0
	_verdecker.visible = offen <= 0.0


func _jemand_da(weite: float) -> bool:
	for sp in Umbau.alle_spieler(bunker):
		if abstand(sp.global_position) < weite:
			return true
	if bunker.regie:
		for z in bunker.regie.lebend:
			if is_instance_valid(z) and not z.ist_tot() and abstand(z.global_position) < weite * 0.8:
				return true
	return false
