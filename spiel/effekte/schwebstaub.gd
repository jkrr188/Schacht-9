class_name Schwebstaub
extends CPUParticles3D
## Staub, der in der Luft steht: hängt am Spieler, die Körner bleiben in der Welt stehen. Sie leuchten nicht selbst, sondern
## fangen nur das Licht der Lampen und der Kopflampe ein. Zeichnet auf der Ebene des Bereichs, damit die richtigen Lampen
## sie treffen, ohne Schatten. Auf der Stufe „Leistung“ ist er aus.

const MENGE := 170
const WEITE := Vector3(6.0, 1.7, 6.0)   ## halbe Kantenlängen um den Spieler
const TAKT := 0.4                        ## s zwischen zwei Blicken auf Bereich und Grafikstufe

var _rest := 0.0


func _init() -> void:
	name = "Schwebstaub"
	var korn := QuadMesh.new()
	korn.size = Vector2(0.015, 0.015)
	var stoff := StandardMaterial3D.new()
	stoff.albedo_color = Color(1.0, 0.95, 0.86, 0.8)
	stoff.albedo_texture = Effekte.flocke()
	stoff.vertex_color_use_as_albedo = true
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	stoff.billboard_keep_scale = true
	stoff.disable_ambient_light = true
	stoff.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	stoff.backlight_enabled = true   # im Gegenlicht einer Lampe sieht man ihn am besten
	stoff.backlight = Color(0.9, 0.9, 0.9)
	stoff.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	stoff.distance_fade_min_distance = 0.25   # keiner klebt vor dem Auge
	stoff.distance_fade_max_distance = 0.8
	korn.material = stoff
	mesh = korn
	amount = MENGE
	lifetime = 11.0
	preprocess = 11.0
	local_coords = false
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = WEITE
	position = Vector3(0, 1.5, 0)
	direction = Vector3(0.3, 0.1, 0.0)
	spread = 180.0
	gravity = Vector3(0, -0.004, 0)
	initial_velocity_min = 0.01
	initial_velocity_max = 0.07
	scale_amount_min = 0.4
	scale_amount_max = 1.5
	var blenden := Gradient.new()
	blenden.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	blenden.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	color_ramp = blenden
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_rest -= delta
	if _rest > 0.0:
		return
	_rest = TAKT
	var an := Steuerung.grafik_stufe <= Grafik.MITTEL
	if visible != an:
		visible = an
		emitting = an
	var ebene := Bunker.ebene_bei(global_position)
	if ebene != 0 and layers != ebene:
		layers = ebene
