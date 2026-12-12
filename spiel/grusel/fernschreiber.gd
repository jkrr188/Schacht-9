class_name Fernschreiber
extends Node3D
## Der linke Fernschreiber der Fernmeldezentrale lebt noch (Verwaltungs-Grusel, grusel/zechengrusel.gd): Die Regie
## lässt ihn ein Fernschreiben drucken, sobald man in der Nähe ist. Er rattert, die Betriebslampe blinkt, der
## Papierstreifen schiebt sich aus der Walze, und mit E liest man, was oben angeordnet wurde (Notizblatt).
## Steht auf dem Fernschreiber-Modell (blender/bunker/zeche.py), Ursprung = dessen Fuß, Front nach +z.

signal gedruckt(nummer: int)
signal gelesen_von(nummer: int)

const WALZE := Vector3(0.0, 1.12, -0.04)      ## dort kommt das Papier heraus
const STREIFEN := 0.42                        ## so hoch steigt der neue Streifen
const LAMPE := Color(1.0, 0.62, 0.2)

var nummer := -1                   ## das Fernschreiben im Papier (Verwaltung.FERNSCHREIBEN), -1 = keins
var druckt := false
var ungelesen := false
var punkt: Kaufpunkt
var bunker: Node3D

var _streifen: MeshInstance3D
var _lampe: StandardMaterial3D
var _zeit := 0.0


func bauen(b: Node3D, ebene: int) -> Fernschreiber:
	bunker = b
	_streifen = MeshInstance3D.new()
	var blatt := QuadMesh.new()
	blatt.size = Vector2(0.21, 1.0)
	blatt.center_offset = Vector3(0, 0.5, 0)    # steigt aus der Walze nach oben, wie ein Blatt aus der Maschine
	_streifen.mesh = blatt
	var papier := StandardMaterial3D.new()
	papier.albedo_texture = _bedruckt()
	papier.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	papier.roughness = 0.95
	papier.cull_mode = BaseMaterial3D.CULL_DISABLED
	papier.emission_enabled = true
	papier.emission = Color(0.9, 0.88, 0.8)
	papier.emission_energy_multiplier = 0.15
	_streifen.material_override = papier
	_streifen.layers = ebene
	_streifen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_streifen.position = WALZE + Vector3(0.06, 0, 0.0)
	_streifen.rotation.x = -0.3                 # oben leicht nach hinten geneigt
	_streifen.scale = Vector3(1, 0.001, 1)
	_streifen.visible = false
	add_child(_streifen)
	_lampe = Stoffe.leucht(LAMPE, 0.1)
	var lampe := MeshInstance3D.new()
	var kasten := BoxMesh.new()
	kasten.size = Vector3(0.05, 0.03, 0.03)
	lampe.mesh = kasten
	lampe.material_override = _lampe
	lampe.layers = ebene
	lampe.position = Vector3(0.22, 0.99, -0.2)
	add_child(lampe)
	punkt = Kaufpunkt.new()
	punkt.einrichten("Fernschreiben lesen", 0, null, 2.2)
	punkt.position = Vector3(0, 1.0, 0.0)
	punkt.aktiv = false
	punkt.benutzt.connect(lesen)
	add_child(punkt)
	return self


## Papier mit Schreibmaschinenzeilen (Pixel), gewürfelt, aber immer gleich.
static func _bedruckt() -> ImageTexture:
	var w := 24
	var h := 96
	var bild := Image.create(w, h, false, Image.FORMAT_RGB8)
	bild.fill(Color(0.9, 0.88, 0.8))
	var z := RandomNumberGenerator.new()
	z.seed = 1147
	for zeile in range(3, h - 2, 4):
		if z.randf() < 0.15:
			continue   # Leerzeile
		var ende := z.randi_range(8, w - 2)
		for x in range(2, ende):
			if z.randf() < 0.72:
				bild.set_pixel(x, h - 1 - zeile, Color(0.22, 0.2, 0.2))
	return ImageTexture.create_from_image(bild)


func _ready() -> void:
	set_process(false)


## Druckt dieses Fernschreiben (Verwaltung.FERNSCHREIBEN[n]).
func drucken(n: int) -> void:
	if druckt or Verwaltung.fernschreiben(n).is_empty():
		return
	nummer = n
	druckt = true
	ungelesen = true
	punkt.aktiv = false
	_zeit = 0.0
	_streifen.visible = true
	_streifen.scale = Vector3(1, 0.001, 1)
	set_process(true)
	if is_inside_tree():
		Effekte.klang_bei(bunker, Klang.grusel("fernschreiber"), global_position + Vector3(0, 0.95, 0), 0.0)
		Tarnung.laerm(get_tree(), global_position, 9.0)


func _process(delta: float) -> void:
	_zeit += delta
	var u := clampf(_zeit / Verwaltung.DRUCKEN, 0.0, 1.0)
	# ruckweise, Zeile um Zeile
	_streifen.scale.y = maxf(STREIFEN * floorf(u * 12.0) / 12.0, 0.001)
	_lampe.emission_energy_multiplier = 3.0 if fmod(_zeit, 0.4) < 0.2 else 0.4
	if u >= 1.0:
		druckt = false
		punkt.aktiv = true
		_lampe.emission_energy_multiplier = 2.2
		set_process(false)
		gedruckt.emit(nummer)


func lesen(_sp: Spieler = null) -> void:
	var fs := Verwaltung.fernschreiben(nummer)
	if fs.is_empty() or druckt:
		return
	if is_inside_tree():
		Notizblatt.zeigen(bunker, tr(String(fs.kopf)), tr(String(fs.text)), "")
		Effekte.klang_bei(bunker, Kleinklang.papier(), global_position + WALZE, -6.0)
	if ungelesen:
		ungelesen = false
		_lampe.emission_energy_multiplier = 0.1
		gelesen_von.emit(nummer)
