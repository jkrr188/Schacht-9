class_name Vorwaermer
extends Node3D
## Holt beim Laden einer Map alles, was die Effekte der Waffen brauchen, und zeichnet jeden Shader einmal hinter einer schwarzen Blende.
## Sonst lädt das Spiel Bilder und übersetzt Shader mitten im ersten Schuss (Ruckler). Die Bilder der Flecken bleiben als unsichtbare
## Decals hängen: Kommt ein neues Bild dazu, baut Godot den ganzen Atlas der Decals neu.

const BILDER := ["rauch_a", "rauch_b", "feuer_a", "feuer_b", "schleier", "flocken", "rauschen", "muendung", "zeitblatt", "seele_gestalt", "seele_gesicht"]
const FLECKEN := ["brand_blitz", "brand_sog", "brand_uhr", "brand_riss", "brand_russ"]
const EINSCHUESSE := ["einschuss_stein_1", "einschuss_stein_2", "einschuss_metall", "einschuss_holz"]
const NETZE := ["kristall_1", "kristall_2", "kristall_3", "druse_1", "druse_2", "scherbe_1", "scherbe_2", "scherbe_3", "scherbe_4",
	"brocken_1", "brocken_2", "brocken_3", "zahnrad_1", "zahnrad_2", "zeiger"]
const ORDNER := ["res://effekte/", "res://magie/", "res://waffen/"]
const AUSSER := ["bodennebel.gdshader"]   ## gehört dem Bodennebel (FogMaterial oder eigener Knoten)
const BILDER_LANG := 6                    ## so viele Bilder bleibt die Probe stehen
const AUFBLENDEN := 0.35

var _bild := 0
var _blende: ColorRect
var _probe: Node3D


## Nach dem Spieler aufrufen: Die Probe hängt vor seiner Kamera. Ohne Grafikkarte (Tests) gibt es nichts vorzuwärmen.
static func starten(spieler: Spieler) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var v := Vorwaermer.new()
	v.name = "Vorwaermer"
	spieler.add_child(v)
	v._laden()
	v._probieren(spieler.kamera)


func _laden() -> void:
	for n: String in BILDER:
		Effektwerk.bild(n)
	for art: String in Befall.REIHE:
		Effektwerk.bild("befall_%s_form" % art)
		Effektwerk.bild("befall_%s_glut" % art)
	for n: String in NETZE:
		Effektwerk.netzdaten(n)
	for i in Knall.FAHNEN_ARTEN:
		Knall.fahnennetz(i)
	for n: String in FLECKEN:
		_fleck(Effektwerk.bild(n), Effektwerk.bild(n + "_glut") if ResourceLoader.exists(Effektwerk.ORDNER + n + "_glut.webp") else null, null)
	for n: String in EINSCHUESSE:
		_fleck(Effektwerk.bild(n + "_farbe"), null, Effektwerk.bild(n + "_normal"))
	for t in Effekte._lachen_bilder():
		_fleck(t, null, null)


func _fleck(farbe: Texture2D, glut: Texture2D, relief: Texture2D) -> void:
	var d := Decal.new()
	d.visible = false
	d.texture_albedo = farbe
	d.texture_emission = glut
	d.texture_normal = relief
	add_child(d)


func _probieren(kamera: Camera3D) -> void:
	var ebene := CanvasLayer.new()
	ebene.layer = 120
	_blende = ColorRect.new()
	_blende.color = Color.BLACK
	_blende.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blende.set_anchors_preset(Control.PRESET_FULL_RECT)
	ebene.add_child(_blende)
	add_child(ebene)
	_probe = Node3D.new()
	_probe.position = Vector3(0, 0, -2.5)
	kamera.add_child(_probe)
	var wuerfel := BoxMesh.new()
	wuerfel.size = Vector3.ONE * 0.1
	var blatt := QuadMesh.new()
	blatt.size = Vector2.ONE * 0.1
	var nr := 0
	for ordner: String in ORDNER:
		for datei in ResourceLoader.list_directory(ordner):
			if not datei.ends_with(".gdshader") or datei in AUSSER:
				continue
			var s := Effektwerk.eigener_stoff(load(ordner + datei) as Shader, {})
			var ort := Vector3((nr % 9 - 4) * 0.2, (nr / 9 - 4) * 0.2, 0)
			nr += 1
			var m := Effektwerk._netzknoten(wuerfel)
			m.material_override = s
			m.position = ort
			_probe.add_child(m)
			if "INSTANCE_CUSTOM" in s.shader.code:   # Teilchen und MultiMesh sind für die Grafikkarte ein eigener Fall
				var p := Effektwerk.quelle(blatt, {"menge": 1, "tempo": Vector2.ZERO, "schwer": 0.0, "dauer": 1.0})
				p.material_override = s
				p.position = ort
				_probe.add_child(p)
				p.restart()
	_bausteine(_probe.global_position)


## Die häufigsten Bausteine mit ihren echten Netzen: andere Eckdaten, also noch einmal eigene Fassungen der Shader.
func _bausteine(ort: Vector3) -> void:
	var f := Color(0.5, 0.8, 1.0)
	Effektwerk.rauch(_probe, ort, {"menge": 1})
	Effektwerk.dunst(_probe, ort, {"menge": 1})
	Effektwerk.feuer(_probe, ort, {"menge": 1})
	Effektwerk.schleier(_probe, ort, {"menge": 1})
	Effektwerk.funken(_probe, ort, {"menge": 2})
	Effektwerk.flocken(_probe, ort, {"menge": 2})
	Effektwerk.scherben(_probe, ort, {"menge": 4, "farbe": f})
	Effektwerk.strahl(_probe, [ort, ort + Vector3.UP], {"farbe": f, "dauer": 0.5})
	Effektwerk.blitz(_probe, ort, ort + Vector3.UP, {"farbe": f})
	Effektwerk.welle(_probe, ort, Vector3.UP, Vector2(0.1, 0.5), {"farbe": f})
	Effektwerk.welle(_probe, ort, Vector3.UP, Vector2(0.1, 0.5), {"farbe": f, "brechung": 0.02})
	Effektwerk.druckkugel(_probe, ort, Vector2(0.1, 0.5))
	Knall.stern(_probe, ort, 0.5)
	Knall.feuerball(_probe, ort, {"menge": 1})
	Knall.fahnen(_probe, ort)
	for art: String in ["beton", "holz", "metall"]:
		Knall.brocken(_probe, ort, art, 0.5, {"menge": 1})


func _process(_delta: float) -> void:
	_bild += 1
	if _bild < BILDER_LANG:
		return
	set_process(false)
	if is_instance_valid(_probe):
		_probe.queue_free()
	var t := create_tween()
	t.tween_property(_blende, "color:a", 0.0, AUFBLENDEN)
	t.tween_callback(_blende.get_parent().queue_free)
