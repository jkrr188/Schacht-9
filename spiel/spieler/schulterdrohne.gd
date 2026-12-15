class_name Schulterdrohne
extends Node3D
## Schulterdrohne des Anzugs (Mark III, Zahlen in Marks): kommt aus dem Drohnen-Dock des Anzugraums, schwebt über der
## rechten Schulter (am Bildrand zu sehen) und arbeitet von selbst: Sie markiert die nächsten Zombies in Sicht mit einer
## Raute, die man auch durch Wände sieht, und schießt in ruhigem Takt auf den nächsten Markierten.
## Neue Taste „drohne“: Angriffsbefehl. Die Drohne fliegt dorthin, wohin der Spieler schaut (ein Zombie im Fadenkreuz
## wird ihr erstes Ziel), hält dort DROHNE_STURM Sekunden die Stellung und feuert schnell, dann kehrt sie zurück und
## lädt DROHNE_LADEN Sekunden. Ihre Treffer zählen wie Treffer des Spielers. Sie hängt an der Map (nicht am Spieler),
## zeichnet auf Zombie.EBENE_ZOMBIE und schläft nicht mit einem Bereich. Modell: anzug_drohne (blender/bunker/anzugraum.py).

enum Lage { SCHULTER, ANFLUG, STURM, HEIM }

const VERSATZ := Vector3(0.85, 1.95, -1.3)   ## Platz über der rechten Schulter, ein Stück voraus
const ROTOR_X := 0.23
const AUGE := Color(0.4, 0.95, 1.0)
const AUGE_STURM := Color(1.0, 0.42, 0.12)

var sp: Spieler
var lage := Lage.SCHULTER
var treffer := 0                  ## gesetzte Schüsse (Tests, Statistik)
var markiert: Array[Zombie] = []  ## die gerade Markierten, der nächste zuerst
var _posten := Vector3.ZERO
var _vorrang: Zombie
var _sturm := 0.0
var _bis_schuss := 1.0
var _bis_suche := 0.0
var _uhr := 0.0
var _rotoren: Array[Node3D] = []
var _auge: StandardMaterial3D
var _spur: MeshInstance3D
var _spur_zeit := 0.0
var _rauten: Array[MeshInstance3D] = []
var _rueckstoss := 0.0


func einrichten(spieler: Spieler, start: Vector3) -> Schulterdrohne:
	sp = spieler
	position = start
	return self


func _ready() -> void:
	_auge = Stoffe.leucht(AUGE, 2.8)
	var rumpf := Requisit.teil("anzug_drohne", {"leucht-auge": _auge}, Zombie.EBENE_ZOMBIE)
	if rumpf:
		rumpf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rumpf)
	for s in [-1.0, 1.0]:
		var rotor := Requisit.teil("anzug_drohne_rotor", {}, Zombie.EBENE_ZOMBIE)
		if rotor == null:
			continue
		rotor.position = Vector3(s * ROTOR_X, 0, 0)
		rotor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rotor)
		_rotoren.append(rotor)
	_spur = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.014, 0.014, 1.0)
	box.material = _hell(AUGE_STURM.lerp(Color.WHITE, 0.4), false)
	_spur.mesh = box
	_spur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spur.top_level = true
	_spur.visible = false
	add_child(_spur)
	var stoff := _hell(Color(1.0, 0.45, 0.15, 0.9), true)
	for i in Marks.DROHNE_MARKEN:
		var raute := MeshInstance3D.new()
		var prisma := PrismMesh.new()
		prisma.size = Vector3(0.2, 0.2, 0.03)
		prisma.material = stoff
		raute.mesh = prisma
		raute.rotation_degrees.x = 180.0   # Spitze nach unten: zeigt auf den Kopf
		raute.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raute.top_level = true
		raute.visible = false
		add_child(raute)
		_rauten.append(raute)
	Effekte.klang_bei(get_parent(), Anzugklang.klang("drohne"), global_position, -6.0)


static func _hell(farbe: Color, durch_waende: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = farbe
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.no_depth_test = durch_waende
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Welle der laufenden Partie (für den Schaden), ohne Regie 1.
func welle() -> int:
	var szene := get_tree().current_scene if is_inside_tree() else null
	var regie: Variant = szene.get("regie") if szene else null
	return maxi(int(regie.get("welle")), 1) if regie is Object and regie.get("welle") != null else 1


## Angriffsbefehl: wohin der Spieler schaut. false, solange sie unterwegs ist oder lädt.
func befehlen() -> bool:
	if sp == null or sp.tot or lage != Lage.SCHULTER or sp.anzug.drohne_bereit < 1.0:
		return false
	var auge := sp.kamera.global_position
	var blick := -sp.kamera.global_basis.z
	var raum := get_world_3d().direct_space_state
	var ende := auge + blick * Marks.DROHNE_BEFEHL_WEITE
	var wand := raum.intersect_ray(PhysicsRayQueryParameters3D.create(auge, ende, 1))
	if not wand.is_empty():
		ende = wand.position
	# ein Zombie nah am Fadenkreuz wird das erste Ziel
	_vorrang = null
	var bester := 0.985
	for k in Wirkung.ziele(get_tree()):
		var z := k as Zombie
		if z == null:
			continue
		var hin := z.global_position + Vector3(0, 1.1, 0) - auge
		if hin.length() > auge.distance_to(ende) + 1.0:
			continue
		var w := blick.dot(hin.normalized())
		if w > bester:
			bester = w
			_vorrang = z
	if _vorrang:
		ende = _vorrang.global_position + Vector3(0, 1.1, 0)
	# Stellung: ein Stück vor dem Ziel, über Kopfhöhe
	var zurueck := (auge - ende).normalized()
	_posten = ende + zurueck * 2.2
	_posten.y = maxf(_posten.y, sp.global_position.y + 1.2) + 0.9
	var decke := raum.intersect_ray(PhysicsRayQueryParameters3D.create(_posten - Vector3(0, 0.9, 0), _posten + Vector3(0, 0.5, 0), 1))
	if not decke.is_empty():
		_posten.y = decke.position.y - 0.5
	lage = Lage.ANFLUG
	sp.anzug.drohne_bereit = 0.0
	sp.anzug.drohne_sturm = true
	_farbe(AUGE_STURM)
	Effekte.klang_bei(get_parent(), Anzugklang.klang("drohnenbefehl"), global_position, -4.0)
	return true


func _farbe(f: Color) -> void:
	_auge.albedo_color = f
	_auge.emission = f


func _process(delta: float) -> void:
	_uhr += delta
	for i in _rotoren.size():
		_rotoren[i].rotation.y += delta * (80.0 if lage != Lage.SCHULTER else 55.0) * (1.0 if i == 0 else -1.0)
	if _spur_zeit > 0.0:
		_spur_zeit -= delta
		_spur.visible = _spur_zeit > 0.0
	_rueckstoss = maxf(_rueckstoss - delta * 6.0, 0.0)
	if sp == null or not is_instance_valid(sp) or sp.tot:
		_rauten_zeigen([])
		return
	var a := sp.anzug
	var gier := deg_to_rad(sp._blick.x)
	var heim := sp.global_position + Basis(Vector3.UP, gier) * VERSATZ + Vector3(0, sin(_uhr * 2.3) * 0.04, 0)
	var ziel := heim
	var tempo := 6.0
	match lage:
		Lage.SCHULTER:
			a.drohne_bereit = minf(a.drohne_bereit + delta / Marks.DROHNE_LADEN, 1.0)
			if global_position.distance_to(heim) > 14.0:
				global_position = heim   # Förderkorb, Sprung durch den Markt: nicht hinterherhängen
		Lage.ANFLUG:
			ziel = _posten
			tempo = 0.0
			global_position = global_position.move_toward(_posten, delta * Marks.DROHNE_TEMPO)
			if global_position.distance_to(_posten) < 0.3:
				lage = Lage.STURM
				_sturm = Marks.DROHNE_STURM
				_bis_schuss = 0.1
		Lage.STURM:
			ziel = _posten + Vector3(sin(_uhr * 1.7) * 0.25, sin(_uhr * 2.9) * 0.12, cos(_uhr * 1.3) * 0.25)
			_sturm -= delta
			if _sturm <= 0.0 or global_position.distance_to(sp.global_position) > Marks.DROHNE_LEINE:
				lage = Lage.HEIM
				a.drohne_sturm = false
				_farbe(AUGE)
		Lage.HEIM:
			tempo = 0.0
			global_position = global_position.move_toward(heim, delta * Marks.DROHNE_TEMPO)
			if global_position.distance_to(heim) < 0.4:
				lage = Lage.SCHULTER
	if tempo > 0.0:
		global_position = global_position.lerp(ziel, 1.0 - exp(-delta * tempo))
	# Suchen und Markieren (nicht jedes Bild)
	_bis_suche -= delta
	if _bis_suche <= 0.0:
		_bis_suche = 0.2
		_suchen()
	_rauten_zeigen(markiert)
	# Ausrichten: auf das Ziel, sonst in Blickrichtung des Spielers
	var schaut := gier
	if not markiert.is_empty() and is_instance_valid(markiert[0]):
		var hin := markiert[0].global_position - global_position
		schaut = atan2(-hin.x, -hin.z)
	rotation.y = lerp_angle(rotation.y, schaut + PI, 1.0 - exp(-delta * 9.0))
	rotation.x = -0.25 * _rueckstoss
	rotation.z = sin(_uhr * 1.7) * 0.05
	_bis_schuss -= delta
	if _bis_schuss <= 0.0:
		var takt := Marks.DROHNE_TAKT_STURM if lage == Lage.STURM else Marks.DROHNE_TAKT
		_bis_schuss = takt if (lage == Lage.SCHULTER or lage == Lage.STURM) and schiessen() else 0.2


## Die nächsten Zombies mit freier Sicht (höchstens DROHNE_MARKEN), der Vorrang des Befehls zuerst.
func _suchen() -> void:
	var raum := get_world_3d().direct_space_state
	var funde: Array = []
	for k in Wirkung.ziele(get_tree()):
		var z := k as Zombie
		if z == null or z.zustand == Zombie.Zustand.AUFTAUCHEN:
			continue
		var punkt := z.global_position + Vector3(0, 1.2, 0)
		var d := global_position.distance_to(punkt)
		if d > Marks.DROHNE_WEITE:
			continue
		if not raum.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, punkt, 1)).is_empty():
			continue
		funde.append([d - (100.0 if z == _vorrang else 0.0), z])
	funde.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	markiert.clear()
	for f: Array in funde.slice(0, Marks.DROHNE_MARKEN):
		markiert.append(f[1] as Zombie)


func _rauten_zeigen(ziele: Array) -> void:
	for i in _rauten.size():
		var z: Zombie = ziele[i] if i < ziele.size() and is_instance_valid(ziele[i]) and not (ziele[i] as Zombie).ist_tot() else null
		_rauten[i].visible = z != null
		if z:
			_rauten[i].global_position = z.global_position + Vector3(0, 2.25 + sin(_uhr * 4.0 + i) * 0.04, 0)
			_rauten[i].rotation.y = _uhr * 2.4


## Ein Schuss auf den nächsten Markierten. false, wenn keiner da ist.
func schiessen() -> bool:
	while not markiert.is_empty() and (not is_instance_valid(markiert[0]) or markiert[0].ist_tot()):
		markiert.remove_at(0)
	if markiert.is_empty():
		return false
	var z := markiert[0]
	var ziel := z.global_position + Vector3(0, 1.2, 0)
	var muendung := global_position + Vector3(0, -0.06, 0)
	var richtung := (ziel - muendung).normalized()
	_spur.global_transform = Transform3D(Basis.looking_at(richtung, Vector3.UP if absf(richtung.y) < 0.95 else Vector3.RIGHT), (muendung + ziel) / 2.0)
	_spur.scale = Vector3(1, 1, muendung.distance_to(ziel))
	_spur.visible = true
	_spur_zeit = 0.06
	_rueckstoss = 1.0
	var welt := get_parent()
	Effekte.lichtblitz(welt, muendung, AUGE_STURM, 1.6, 3.0, 0.1)
	Effekte.funken(welt, ziel, -richtung, 6)
	Effekte.klang_bei(welt, Anzugklang.klang("drohnenschuss"), global_position, -7.0, randf_range(0.95, 1.08))
	var menge := Marks.drohne_schaden(welle())
	z.treffer(menge, &"koerper", ziel, richtung)
	Effekte.schadenszahl(welt, ziel, menge, false)
	treffer += 1
	return true
