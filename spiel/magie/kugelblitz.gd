class_name Kugelblitz
extends Node3D
## Überspannung II „Kugelblitz“ (Wirkung.ausloesen): Jede Entladung lässt eine knisternde Kugel aus Strom zurück. Sie
## treibt über den Köpfen zum nächsten Zombie und schlägt alle w.kugel_takt Sekunden in den Nächsten im Umkreis
## w.kugel_weite ein (w.kugel_schaden × Waffenschaden, kurze Lähmung). Nach w.kugel_dauer Sekunden platzt sie.
## Höchstens w.kugel_max (sonst HOECHSTENS) zugleich, auf Grad X bis zu fünf und größer. stufe = Grad 1 bis 10.
## Bild: Plasma unter einer dünnen Haut (plasma.gdshader), aus dem Entladungen nach Boden, Decke und Wänden tasten; heiße Tropfen
## fallen heraus. Nur die ersten LAMPEN Kugeln haben ein schwaches Licht (Bildrate).

const GRUPPE := &"kugelblitze"
const HOECHSTENS := 3
const TEMPO := 2.6           ## m/s, mit dem sie treibt
const HOEHE := 2.2           ## über dem Boden: schwebt über den Köpfen und schlägt nach unten ein
const SUCHWEITE := 12.0      ## so weit sucht sie sich ein Ziel zum Hintreiben
const PLASMA := preload("res://magie/plasma.gdshader")
const RADIUS := 0.27
const LAMPEN := 2
const TASTWEITE := 2.6       ## so weit greifen die tastenden Entladungen

var w: Dictionary = {}
var grundschaden := 0.0
var farbe := Color(0.25, 0.9, 1.0)
var stufe := 2
var rest := 4.0
var _takt := 0.2
var _tasten := 0.15
var _zeit := 0.0
var _haut: ShaderMaterial
var _licht: OmniLight3D
var _aufblitzen := 1.0       ## 1 = gerade entladen, klingt ab
var _aus := false

static var _netz: SphereMesh


## Lässt eine Kugel am Ort entstehen; null, wenn schon genug unterwegs sind.
static func rufen(welt: Node, ort: Vector3, werte: Dictionary, waffen_schaden: float, f: Color) -> Kugelblitz:
	if welt == null or not welt.is_inside_tree() \
			or welt.get_tree().get_nodes_in_group(GRUPPE).size() >= int(werte.get("kugel_max", HOECHSTENS)):
		return null
	var k := Kugelblitz.new()
	k.w = werte
	k.grundschaden = waffen_schaden
	k.farbe = f
	k.stufe = int(werte.get("grad", Resonanz.grad_von_form(int(werte.get("stufe", 2)))))
	k.rest = float(werte.get("kugel_dauer", 4.0))
	k.position = ort   # vor dem Einhängen: _ready sucht damit Bereich und Klangort
	welt.add_child(k)
	k.global_position = ort
	return k


func _ready() -> void:
	add_to_group(Wirkung.GRUPPE_DAUER)
	add_to_group(GRUPPE)
	if _netz == null:
		_netz = SphereMesh.new()
		_netz.radius = 1.0
		_netz.height = 2.0
		_netz.radial_segments = 48
		_netz.rings = 24
	_haut = Effektwerk.eigener_stoff(PLASMA, {"rauschen": Effektwerk.bild("rauschen"), "farbe": farbe, "zufall": randf(), "kraft": 1.0,
		"faeden": 6 + int(Resonanz.pracht(stufe))})
	var kugel := Effektwerk._netzknoten(_netz)
	kugel.material_override = _haut
	kugel.scale = Vector3.ONE * RADIUS
	add_child(kugel)
	# glühende Tropfen, die aus ihr herausfallen und auskühlen
	var d := Effektwerk.funkenwerte({"menge": 7, "dauer": 0.8, "fort": 1.0, "laenge": 0.09, "dicke": 0.010, "tempo": Vector2(0.3, 1.6), "radius": RADIUS * 0.8})
	var tropfen := Effektwerk.quelle(d.netz, d)
	add_child(tropfen)
	tropfen.emitting = true
	if get_tree().get_nodes_in_group(GRUPPE).size() <= LAMPEN:
		_licht = OmniLight3D.new()
		_licht.light_color = farbe
		_licht.omni_range = 4.5
		_licht.light_energy = 0.0
		_licht.shadow_enabled = false
		if get_parent() is Bunker:
			var ebene := Bunker.ebene_bei(global_position)
			if ebene != 0:
				_licht.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
		add_child(_licht)
	scale = Vector3.ONE * 0.1
	var gross := 0.7 + 0.15 * Resonanz.pracht(stufe)   # Grad V wie bisher, X deutlich größer
	create_tween().tween_property(self, "scale", Vector3.ONE * gross, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effekte.klang_bei(get_parent(), Klang.resonanz_klang("blitz"), global_position, -4.0, 0.7)


func _process(delta: float) -> void:
	_zeit += delta
	_aufblitzen = move_toward(_aufblitzen, 0.0, delta * 7.0)
	var flackern := 0.75 + 0.35 * sin(_zeit * 31.0) * sin(_zeit * 47.0 + 1.3)
	_haut.set_shader_parameter("kraft", flackern + _aufblitzen * 1.1)
	if _licht:
		_licht.light_energy = 0.7 * flackern + 1.6 * _aufblitzen
	if _aus:
		return
	_tasten -= delta
	if _tasten <= 0.0:
		_tasten = randf_range(0.07, 0.24)
		_abtasten()


## Eine dünne Entladung sucht sich den Weg zu irgendetwas Festem in der Nähe, am liebsten nach unten.
func _abtasten() -> void:
	var weg := Vector3(randf_range(-1, 1), randf_range(-1.6, 0.9), randf_range(-1, 1)).normalized()
	var strahl := PhysicsRayQueryParameters3D.create(global_position, global_position + weg * TASTWEITE, 1)
	var treffer := get_world_3d().direct_space_state.intersect_ray(strahl)
	var rand := global_position + weg * RADIUS * scale.x * 0.95
	if treffer.is_empty():
		Effektwerk.blitz(get_parent(), rand, rand + weg * randf_range(0.25, 0.6), {"farbe": farbe, "breite": 0.022, "kraft": 5.0, "dauer": 0.09, "zucken": 0})
		return
	_aufblitzen = maxf(_aufblitzen, 0.45)
	Effektwerk.blitz(get_parent(), rand, treffer.position, {"farbe": farbe, "breite": 0.034, "kraft": 7.0, "dauer": 0.14, "zucken": 1})
	if randf() < 0.3:
		Effektwerk.brandfleck(get_parent(), treffer.position, treffer.normal, "brand_blitz", {"breit": randf_range(0.35, 0.7), "kraft": 2.0, "kuehlen": 0.9, "bleibt": 2.5})


func _physics_process(delta: float) -> void:
	if _aus:
		return
	rest -= delta
	if rest <= 0.0:
		platzen()
		return
	var ziel := _naechstes(SUCHWEITE, false)
	if ziel:
		var soll := ziel.global_position + Vector3(0, HOEHE, 0)
		var weg := soll - global_position
		if weg.length() > 1.2:
			global_position += weg.normalized() * minf(TEMPO * delta, weg.length() - 1.2)
	_takt -= delta
	if _takt <= 0.0:
		_takt = float(w.get("kugel_takt", 0.35))
		_einschlagen()


## Schlägt in den nächsten Zombie im Umkreis ein (frei zu sehen).
func _einschlagen() -> void:
	var ziel := _naechstes(float(w.get("kugel_weite", 4.5)), true)
	if ziel == null:
		return
	var welt := get_parent()
	var nach := ziel.global_position + Vector3(0, 1.1, 0)
	_aufblitzen = 1.0
	Wirkung.blitz(welt, global_position, nach, farbe, 0.13, 0.010 + 0.004 * Resonanz.pracht(stufe))
	var richtung := (nach - global_position).normalized()
	if not Wirkung._schaden(ziel, grundschaden * float(w.get("kugel_schaden", 1.0)), nach, richtung, welt, farbe, "ueberspannung", stufe):
		Wirkung._laehmen(ziel, 0.3, farbe)
	Effektwerk.funken(welt, nach, {"menge": 6, "laenge": 0.10, "dicke": 0.010, "tempo": Vector2(1.0, 4.0), "dauer": 0.6})
	Effekte.klang_bei(welt, Klang.resonanz_klang("blitz"), nach, -8.0, randf_range(1.1, 1.4))


func _naechstes(weite: float, sicht: bool) -> Node3D:
	var beste: Node3D = null
	var beste_d := weite * weite
	for z in Wirkung.ziele(get_tree()):
		var n := z as Node3D
		var d := n.global_position.distance_squared_to(global_position - Vector3(0, HOEHE, 0))
		if d < beste_d:
			if sicht:
				var raum := get_world_3d().direct_space_state
				if not raum.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, n.global_position + Vector3(0, 1.0, 0), 1)).is_empty():
					continue
			beste = n
			beste_d = d
	return beste


## Ende: Die Haut reißt, der Rest schlägt nach allen Seiten ein.
func platzen() -> void:
	if _aus:
		return
	_aus = true
	var welt := get_parent()
	_aufblitzen = 1.6
	if is_instance_valid(_licht):
		_licht.hide()
	Effekte.lichtblitz(welt, global_position, farbe, 2.5, 4.5, 0.25)
	for i in 3 + int(Resonanz.pracht(stufe) >= 2.5):
		var winkel := TAU * i / 4.0 + randf()
		var weg := Vector3(cos(winkel), randf_range(-0.9, 0.5), sin(winkel)).normalized() * randf_range(0.7, 1.5)
		Effektwerk.blitz(welt, global_position, global_position + weg, {"farbe": farbe, "breite": 0.05, "kraft": 8.0, "dauer": 0.2, "zucken": 1})
	Effektwerk.funken(welt, global_position, {"menge": 20, "laenge": 0.13, "dicke": 0.010, "tempo": Vector2(1.5, 5.5), "dauer": 0.8})
	var t := create_tween()
	t.tween_property(self, "scale", scale * 1.35, 0.05)
	t.tween_property(self, "scale", Vector3.ONE * 0.05, 0.09)
	t.tween_callback(queue_free)
