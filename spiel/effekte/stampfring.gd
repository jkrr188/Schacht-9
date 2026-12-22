class_name Stampfring
extends MeshInstance3D
## Druckwelle des Stampfers (Schubdüsen, Mark II): eine blaue Front läuft am Boden vom Spieler bis an den Rand des Umkreises, reißt Staub
## und Betonsplitter mit und lässt den Boden gerissen zurück. Ohne Schatten, ohne Licht (den Blitz macht Effekte.lichtblitz).

const DAUER := 0.42

var _radius := 3.0
var _zeit := 0.0
var _stoff: ShaderMaterial


static func zeigen(welt: Node, ort: Vector3, radius: float) -> Stampfring:
	var r := Stampfring.new()
	r._radius = radius
	var netz := PlaneMesh.new()
	netz.size = Vector2.ONE * 2.0
	r.mesh = netz
	r._stoff = Effektwerk.eigener_stoff(Effektwerk.WELLE, {"farbe": Marks.FARBE, "rauschen": Effektwerk.bild("rauschen"), "zufall": randf(), "leben": 1.0, "kraft": 2.2, "dicke": 0.10, "schweif": 1.5})
	r.material_override = r._stoff
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.scale = Vector3(0.3, 1.0, 0.3)
	welt.add_child(r)
	r.global_position = ort + Vector3(0, 0.07, 0)
	Knall.staubring(welt, ort, radius * 1.05, {"menge": 9, "ring": Vector2(0.4, 0.6)})
	Knall.brocken(welt, ort + Vector3(0, 0.06, 0), "beton", 0.0, {"menge": 14, "breit": 0.11, "ring": Vector2(0.4, radius * 0.5), "tempo": Vector2(1.5, 4.2), "streu": 30.0, "dauer": 0.9})
	Effektwerk.brandfleck(welt, ort, Vector3.UP, "brand_riss", {"breit": radius * 1.5, "kraft": 4.0, "kuehlen": 1.1, "bleibt": 5.0}).modulate = Marks.FARBE
	return r


func _process(delta: float) -> void:
	_zeit += delta
	var t := clampf(_zeit / DAUER, 0.0, 1.0)
	var weit := lerpf(0.3, _radius, 1.0 - (1.0 - t) * (1.0 - t))
	scale = Vector3(weit, 1.0, weit)
	_stoff.set_shader_parameter("leben", 1.0 - t * t)
	if t >= 1.0:
		queue_free()
