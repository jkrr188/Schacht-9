class_name Treiblicht
extends Node3D
## Das Treiblicht des Kristallgartens (Raumvorrat der Kolonie, Zahlen in Raumvorrat): Wer den Hebel am Schaltschrank
## zieht (Punkte, einmal je Welle), lässt alle Drusen der Beete sofort nachwachsen. Die Treiblampen gleißen auf, die
## Düsen nebeln, und das Summen lockt Zombies aus der ganzen Gegend (Tarnung.locken). Hängt im Garten, schläft mit ihm.

signal getrieben

var bunker: Bunker
var drusen: Array[Druse] = []
var schalter: Kaufpunkt
var hebel: Node3D
var nebel: Array[CPUParticles3D] = []
var lichter: Array[OmniLight3D] = []  ## eigene Blitzlichter über den Beeten (nicht am Netz, sonst aus)
var stoff: StandardMaterial3D           ## Leuchtröhren der Lampen (teilen sich ein Material)
var welle_benutzt := -1                 ## in welcher Welle zuletzt getrieben (einmal je Welle)
var mal := 0                            ## wie oft getrieben (Tests)

var _energie := 2.6


func aufbauen(b: Bunker, schrank: Transform3D, ebene: int, roehren: StandardMaterial3D) -> Treiblicht:
	bunker = b
	name = "Treiblicht"
	stoff = roehren
	hebel = Node3D.new()
	hebel.transform = schrank * Transform3D(Basis.IDENTITY, Vector3(0.62, 1.1, 0.5))
	hebel.rotation.x = deg_to_rad(-35.0)
	add_child(hebel)
	var h := Requisit.teil("treibhebel", {}, ebene)
	if h:
		hebel.add_child(h)
	schalter = Kaufpunkt.new()
	schalter.einrichten("Treiblicht einschalten", Raumvorrat.GARTEN_TREIBLICHT, b.konto, 2.4)
	schalter.position = schrank * Vector3(0.3, 1.2, 0.7)
	schalter.pruefung = _hindernis
	schalter.benutzt.connect(func(_sp: Spieler) -> void: treiben())
	add_child(schalter)
	return self


## Blitzlicht über einem Beet (violett, ohne Schatten, nur beim Treiben an).
func blitz(ort: Vector3, ebene: int) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(0.78, 0.5, 1.0)
	l.light_energy = 0.0
	l.omni_range = 9.0
	l.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
	l.visible = false
	add_child(l)
	l.global_position = ort
	lichter.append(l)


## Nebeldüse (Partikel ohne Schatten), nebelt beim Treiben.
func duese(ort: Vector3, ebene: int) -> void:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 24
	p.lifetime = 2.4
	p.direction = Vector3(0, -1, 0)
	p.spread = 40.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0, -0.15, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.85, 0.8, 1.0, 0.16)
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.mesh = q
	var rampe := Gradient.new()
	rampe.set_color(0, Color(1, 1, 1, 0.0))
	rampe.add_point(0.25, Color(1, 1, 1, 1.0))
	rampe.set_color(rampe.get_point_count() - 1, Color(1, 1, 1, 0.0))
	p.color_ramp = rampe
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.layers = ebene
	add_child(p)
	p.global_position = ort
	nebel.append(p)


func _welle() -> int:
	return bunker.regie.welle if bunker and bunker.regie else 0


func _hindernis(_sp: Spieler) -> String:
	if welle_benutzt == _welle():
		return "Das Treiblicht kühlt ab (nächste Welle)"
	for d in drusen:
		if is_instance_valid(d) and d.kaputt:
			return ""
	return "Alle Drusen sind reif"


## Hebel umlegen: Drusen wachsen nach, Licht und Nebel, Zombies hören es.
func treiben() -> void:
	welle_benutzt = _welle()
	mal += 1
	for d in drusen:
		if is_instance_valid(d):
			d.nachwachsen()
	getrieben.emit()
	if is_inside_tree():
		Tarnung.locken(get_tree(), global_position, Raumvorrat.GARTEN_LOCKEN)
		Effekte.klang_bei(self, Klang.maschine("druse"), schalter.global_position, 0.0, 0.6)
	var t := create_tween().set_parallel()
	t.tween_property(hebel, "rotation:x", deg_to_rad(35.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if stoff:
		_energie = stoff.emission_energy_multiplier
		stoff.emission_energy_multiplier = _energie * 3.2
		t.tween_property(stoff, "emission_energy_multiplier", _energie, Raumvorrat.GARTEN_TREIB_DAUER).set_delay(0.4)
	for l in lichter:
		l.visible = true
		l.light_energy = 5.0
		t.tween_property(l, "light_energy", 0.0, Raumvorrat.GARTEN_TREIB_DAUER).set_delay(0.4)
	for n in nebel:
		n.emitting = true
	t.chain().tween_property(hebel, "rotation:x", deg_to_rad(-35.0), 0.8)
	t.tween_callback(func() -> void:
		for n in nebel:
			if is_instance_valid(n):
				n.emitting = false
		for l in lichter:
			if is_instance_valid(l):
				l.visible = false)
