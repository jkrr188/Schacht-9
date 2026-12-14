class_name Schubstand
extends Node3D
## Schubstand der Prüfstrecke im Anzugraum: Im Bock hängt der Düsentornister (Prototyp Mark II). Am Pult (schauen, E)
## zündet man einen Probelauf: Zwei Strahlen fauchen DAUER Sekunden in die Strahlhaube, das Licht flackert blau, die
## Haube glüht nach. Laut: Zombies hören es (Tarnung.laerm). Danach kühlen die Düsen KUEHLEN Sekunden.
## Für Mark II (Paket „Anzug Mark II–V“): zuenden() und das Signal gezuendet.
## Modell: blender/bunker/anzugraum.py (anzug_schubstand, anzug_schubflamme). Lokales +z zeigt in den Raum.

signal gezuendet

const DAUER := 1.7
const KUEHLEN := 6.0
const LAERM := 22.0
const DUESEN := [Vector3(0.5, 1.25, 0.37), Vector3(0.5, 1.25, 0.63)]
const PULT := Vector3(-0.75, 1.2, 0.95)

var kauf: Kaufpunkt
var laeuft := false
var _welt: Node
var _flammen: Array[Node3D] = []
var _stoff: StandardMaterial3D
var _licht: OmniLight3D
var _zeit := 99.0


func aufstellen(bau: Bau, welt: Node, wand: Vector3, normale: Vector3, ebene: int, maske: int) -> void:
	_welt = welt
	var dreh := atan2(normale.x, normale.z)
	position = wand
	rotation.y = dreh
	var stand := Requisit.teil("anzug_schubstand", {}, ebene)
	if stand:
		add_child(stand)
	var b := Basis(Vector3.UP, dreh)
	bau.kollision(Transform3D(b, wand + b * Vector3(0, 0.9, 0.5)), Vector3(3.4, 1.8, 0.92))
	_stoff = StandardMaterial3D.new()
	_stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stoff.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
	_stoff.albedo_color = Color(0.5, 0.8, 1.0, 0.9)
	for ort: Vector3 in DUESEN:
		var f := Requisit.teil("anzug_schubflamme", {"leucht-flamme": _stoff}, ebene)
		if f == null:
			continue
		f.position = ort
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.visible = false
		add_child(f)
		_flammen.append(f)
	_licht = OmniLight3D.new()
	_licht.position = Vector3(0.9, 1.3, 0.7)
	_licht.light_color = Color(0.55, 0.8, 1.0)
	_licht.omni_range = 8.0
	_licht.light_energy = 0.0
	_licht.light_cull_mask = maske
	_licht.shadow_enabled = false
	_licht.visible = false
	add_child(_licht)
	kauf = Kaufpunkt.new().einrichten("Schubdüsen zünden (Probelauf)", 0, null, 2.2)
	kauf.position = PULT
	kauf.pruefung = func(_sp: Spieler) -> String: return "" if bereit() else "Düsen kühlen ab"
	kauf.benutzt.connect(func(_sp: Spieler): zuenden())
	add_child(kauf)


func _ready() -> void:
	set_process(false)


func bereit() -> bool:
	return not laeuft and _zeit >= DAUER + KUEHLEN


## Probelauf: false, solange die Düsen noch laufen oder kühlen.
func zuenden() -> bool:
	if not bereit():
		return false
	laeuft = true
	_zeit = 0.0
	set_process(true)
	if is_inside_tree():
		Effekte.klang_bei(_welt, Anzugklang.klang("schub"), to_global(DUESEN[0]), 2.0)
		Tarnung.laerm(get_tree(), global_position, LAERM)
	gezuendet.emit()
	return true


## Hält den Probelauf an der Stelle zeit an (Sichtkontrolle mit foto.gd).
func vorspulen(zeit: float) -> void:
	_zeit = zeit
	_process(0.0)
	set_process(false)


func _process(delta: float) -> void:
	_zeit += delta
	if laeuft and _zeit >= DAUER:
		laeuft = false
	var an := smoothstep(0.0, 0.12, _zeit) * (1.0 - smoothstep(DAUER - 0.12, DAUER, _zeit))
	for f in _flammen:
		f.visible = an > 0.01
		f.scale = Vector3(an * randf_range(0.85, 1.15), randf_range(0.9, 1.1), randf_range(0.9, 1.1))
	_stoff.albedo_color = Color(0.5, 0.8, 1.0).lerp(Color(1.0, 0.75, 0.4), randf() * 0.35)
	_licht.visible = an > 0.01
	_licht.light_energy = an * randf_range(3.0, 5.0)
	if _zeit >= DAUER + KUEHLEN:
		set_process(false)
