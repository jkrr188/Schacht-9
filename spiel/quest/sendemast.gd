class_name Sendemast
extends Node3D
## Der Sendemast des Direktors in der Direktion (Geschichte „Der Chor“, Kapitel 3; Ablauf im Chorwerk). Steht immer
## da (Chefetage._direktion), schläft mit der Direktion und glimmt nur, bis das Chorwerk ihn weckt (wecken). Dann lädt
## er alle Chor.PULS_ALLE Sekunden auf (laden) und schickt einen Puls durch die Etage (puls): Wer ihn sieht, den trifft
## er (deckung). Drei Verstärker an den Wänden speisen ihn über glühende Kabel; wer sie zerschießt (Treffer über
## Schiessding.melden), bringt ihn zum Schweigen (verstummen). Modelle sendemast und verstaerker (blender/bunker/quest.py).

signal verstaerker_kaputt(rest: int)

const KERN := 3.0                       ## Höhe der Kristallsäule, aus der der Puls kommt

var leuchten: StandardMaterial3D
var verstaerker: Array[Verstaerker] = []
var wach := false                       ## das Chorwerk hat ihn geweckt
var stumm := false                      ## alle Verstärker sind zerschossen
var _laedt := false
var _zeit := 0.0
var _ebene := 1


## ebene = Render-Ebene der Direktion, orte = [[ort, normale], …] der Verstärker an den Wänden (Weltkoordinaten,
## gesetzt, sobald der Mast im Baum hängt: anbringen).
func bauen(ebene: int) -> Sendemast:
	name = "Sendemast"
	_ebene = ebene
	leuchten = Stoffe.mit_adern(Stoffe.leucht(Chorwerk.FARBE, 0.4))
	var modell := Requisit.teil("sendemast", {"leucht-sender": leuchten}, ebene)
	if modell != null:
		add_child(modell)
	return self


## Hängt die Verstärker an die Wände und zieht ein Kabel von jedem zum Mast (nach add_child aufrufen).
func anbringen(orte: Array) -> void:
	for o: Array in orte:
		var v := Verstaerker.new()
		v.bauen(self, _ebene)
		add_child(v)
		var normale: Vector3 = o[1]
		v.global_transform = Transform3D(Basis.looking_at(-normale), o[0])
		v.kabel_ziehen(global_position + Vector3(0, KERN + 1.2, 0))
		verstaerker.append(v)


## Das Chorwerk weckt ihn: Er glüht, die Verstärker lassen sich zerschießen.
func wecken() -> void:
	wach = true
	for v in verstaerker:
		v.scharf = true


## Er lädt auf (Warnung vor dem Puls).
func laden(an: bool) -> void:
	_laedt = an


## Der Puls: eine Kugel aus Licht läuft durch die Etage.
func puls() -> void:
	_laedt = false
	if not can_process():
		return   # die Direktion schläft (Raumschlaf): niemand sieht den Puls, sonst stauen sich Kugeln und Lichter
	var kugel := MeshInstance3D.new()
	var netz := SphereMesh.new()
	netz.radius = 1.0
	netz.height = 2.0
	netz.radial_segments = 32
	netz.rings = 16
	kugel.mesh = netz
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
	stoff.albedo_color = Color(Chorwerk.FARBE, 0.55)
	kugel.material_override = stoff
	kugel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kugel.layers = _ebene
	add_child(kugel)
	kugel.position = Vector3(0, KERN, 0)
	kugel.scale = Vector3.ONE * 0.5
	var t := kugel.create_tween().set_parallel()
	t.tween_property(kugel, "scale", Vector3.ONE * Chor.PULS_WEITE * 0.6, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(stoff, "albedo_color:a", 0.0, 0.9)
	t.chain().tween_callback(kugel.queue_free)
	Effekte.lichtblitz(get_parent(), global_position + Vector3(0, KERN, 0), Chorwerk.FARBE, 14.0, 28.0, 0.8)


## Steht ort in Deckung vor dem Puls (etwas Festes zwischen der Kristallsäule und ort)?
func deckung(ort: Vector3, ausser: Array[RID] = []) -> bool:
	var raum := get_world_3d().direct_space_state
	var anfrage := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, KERN, 0), ort, 1, ausser)
	anfrage.hit_from_inside = false
	return not raum.intersect_ray(anfrage).is_empty()


## Alle Verstärker sind zerschossen: Der Mast verstummt.
func verstummen() -> void:
	stumm = true
	_laedt = false


## Für Tests und Fotos: alle Verstärker auf einmal zerschießen.
func alle_zerschiessen() -> void:
	for v in verstaerker:
		if not v.kaputt:
			v.beschossen(v.global_position, Vector3.FORWARD, Chor.VERSTAERKER_LEBEN * 2.0)


func rest() -> int:
	var n := 0
	for v in verstaerker:
		if not v.kaputt:
			n += 1
	return n


func _verstaerker_weg() -> void:
	verstaerker_kaputt.emit(rest())


func _process(delta: float) -> void:
	_zeit += delta
	if leuchten == null:
		return
	if not wach or stumm:
		leuchten.emission_energy_multiplier = 0.35 + 0.15 * sin(_zeit * 0.8)
	elif _laedt:
		leuchten.emission_energy_multiplier = 3.0 + 3.0 * absf(sin(_zeit * 14.0))
	else:
		leuchten.emission_energy_multiplier = 1.5 + 0.6 * sin(_zeit * 2.4)


## Ein Verstärker an der Wand: anschießbar, solange der Mast wach ist.
class Verstaerker extends Node3D:
	var mast: Sendemast
	var leben := Chor.VERSTAERKER_LEBEN
	var scharf := false
	var kaputt := false
	var leuchten: StandardMaterial3D
	var _modell: MeshInstance3D
	var _kabel: MeshInstance3D
	var _kabel_stoff: StandardMaterial3D
	var _zone: Area3D
	var _flackern := 0.0
	var _zeit := 0.0

	func bauen(m: Sendemast, ebene: int) -> void:
		mast = m
		name = "Verstaerker"
		leuchten = Stoffe.mit_adern(Stoffe.leucht(Chorwerk.FARBE, 0.4))
		_modell = Requisit.teil("verstaerker", {"leucht-verstaerker": leuchten}, ebene)
		if _modell != null:
			add_child(_modell)
		_zone = Area3D.new()
		_zone.collision_layer = Schiessding.EBENE
		_zone.collision_mask = 0
		_zone.monitoring = false
		_zone.set_meta(&"ziel", self)
		var form := CollisionShape3D.new()
		var kasten := BoxShape3D.new()
		kasten.size = Vector3(0.8, 1.1, 0.5)
		form.shape = kasten
		form.position = Vector3(0, 0.55, 0.25)
		_zone.add_child(form)
		add_child(_zone)

	## Glühendes Kabel vom Verstärker zum Mast (ziel in Weltkoordinaten).
	func kabel_ziehen(ziel: Vector3) -> void:
		var von := global_position + global_basis * Vector3(0, 1.05, 0.25)
		var laenge := von.distance_to(ziel)
		var netz := CylinderMesh.new()
		netz.top_radius = 0.014
		netz.bottom_radius = 0.014
		netz.height = laenge
		netz.radial_segments = 6
		netz.rings = 1
		_kabel = MeshInstance3D.new()
		_kabel.mesh = netz
		_kabel_stoff = Stoffe.leucht(Chorwerk.FARBE, 0.9)
		_kabel.material_override = _kabel_stoff
		_kabel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_kabel.layers = _modell.layers if _modell != null else 1
		mast.add_child(_kabel)
		var richtung := (ziel - von).normalized()
		var quer := richtung.cross(Vector3.UP)
		if quer.length() < 0.01:
			quer = Vector3.RIGHT
		var y := richtung
		var x := quer.normalized()
		var z := x.cross(y)
		_kabel.global_transform = Transform3D(Basis(x, y, z), (von + ziel) / 2.0)

	## Ein Treffer von einer Waffe (Schiessding.melden).
	func beschossen(_punkt: Vector3, _richtung: Vector3, wucht: float) -> void:
		if not scharf or kaputt or wucht <= 0.0:
			return
		leben -= wucht
		_flackern = 0.25
		if leben > 0.0:
			return
		kaputt = true
		leuchten.emission_energy_multiplier = 0.0
		if _modell != null:
			_modell.create_tween().tween_property(_modell, "scale", Vector3(1.0, 0.92, 0.7), 0.15)
		if _kabel != null:
			_kabel.visible = false
		_zone.queue_free()
		Effekte.lichtblitz(mast.get_parent(), global_position + global_basis * Vector3(0, 0.55, 0.3), Chorwerk.FARBE, 8.0, 10.0, 0.5)
		Effekte.klang_bei(mast.get_parent(), Klang.quest("knoten"), global_position + Vector3(0, 0.5, 0), 4.0)
		mast._verstaerker_weg()

	func _process(delta: float) -> void:
		_zeit += delta
		if kaputt or leuchten == null:
			return
		_flackern = maxf(0.0, _flackern - delta)
		var grund := 0.4 if not scharf or mast.stumm else 2.4 + 0.6 * sin(_zeit * 3.1 + float(get_index()))
		leuchten.emission_energy_multiplier = (0.2 if fmod(_zeit * 20.0, 1.0) < 0.5 else 5.0) if _flackern > 0.0 else grund
		if _kabel_stoff != null:
			_kabel_stoff.emission_energy_multiplier = 0.25 if not scharf or mast.stumm else 0.6 + 0.5 * absf(sin(_zeit * 4.0 + float(get_index())))
