class_name Tresortuer
extends Node3D
## Die Tresortür zwischen der Halle der Tiefen Börse und Bajos Spielsaal (Modelle saal_tresorrahmen, saal_tresorfluegel,
## saal_tresorrad). Mit E dreht das Handrad, vier Riegel schlagen zurück, die Lampe springt auf Grün, der Flügel
## schwenkt in die Halle auf. Einmal offen, bleibt sie offen. Ursprung = Mitte der Schwelle, Blick in die Halle (+z).

signal geoeffnet

const SCHARNIER := Vector3(-0.95, 0, 0.15)
const OFFEN := -102.0            ## Grad, so weit schwenkt der Flügel

var bunker: Bunker
var offen := false
var oeffnet := false
var griff: Kaufpunkt
var fluegel: Node3D
var _rad: MeshInstance3D
var _lampe: StandardMaterial3D
var _sperre: StaticBody3D


func bauen(b: Bunker, ebene: int, zu_text := "") -> Tresortuer:
	bunker = b
	name = "Tresortuer"
	_lampe = Stoffe.leucht(Color(1.0, 0.2, 0.08), 2.0).duplicate()
	add_child(Requisit.teil("saal_tresorrahmen", {"leucht-riegel": _lampe}, ebene))
	fluegel = Node3D.new()
	add_child(fluegel)
	fluegel.position = SCHARNIER
	fluegel.add_child(Requisit.teil("saal_tresorfluegel", {}, ebene))
	_rad = Requisit.teil("saal_tresorrad", {}, ebene)
	fluegel.add_child(_rad)
	_rad.position = Vector3(0.95, 1.2, 0.2)
	_sperre = StaticBody3D.new()
	_sperre.collision_mask = 0
	var form := CollisionShape3D.new()
	var kasten := BoxShape3D.new()
	kasten.size = Vector3(1.7, 2.3, 0.24)
	form.shape = kasten
	form.position = Vector3(0.95, 1.19, 0)
	_sperre.add_child(form)
	fluegel.add_child(_sperre)
	# Rahmen links und rechts der Öffnung und der Sturz
	for x: float in [-1.195, 1.195]:
		var k := StaticBody3D.new()
		k.collision_mask = 0
		var f := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.69, 3.0, 0.3)
		f.shape = bx
		k.add_child(f)
		add_child(k)
		k.position = Vector3(x, 1.5, 0.15)
	griff = Kaufpunkt.new().einrichten(Sprache.t("Tresortür öffnen · Bajos Spielsaal"), 0, null, 2.4)
	add_child(griff)
	griff.position = Vector3(0, 1.2, 0.55)
	griff.pruefung = func(_sp: Spieler) -> String: return zu_text
	griff.benutzt.connect(func(_sp: Spieler): oeffnen())
	return self


## Handrad, Riegel, Flügel. sofort = ohne Show (Tests, Fotos).
func oeffnen(sofort := false) -> void:
	if offen or oeffnet:
		return
	oeffnet = true
	griff.aktiv = false
	_sperre.collision_layer = 0
	if sofort or not is_inside_tree():
		_offen()
		fluegel.rotation.y = deg_to_rad(OFFEN)
		return
	Effekte.klang_bei(bunker, Klang.saal("tresor"), global_position + global_basis * Vector3(0, 1.3, 0.4), 0.0)
	var t := create_tween()
	t.tween_property(_rad, "rotation:z", -TAU * 1.5, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_offen)
	t.tween_property(fluegel, "rotation:y", deg_to_rad(OFFEN), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _offen() -> void:
	offen = true
	_lampe.albedo_color = Color(0.3, 1.0, 0.4)
	_lampe.emission = Color(0.3, 1.0, 0.4)
	geoeffnet.emit()
