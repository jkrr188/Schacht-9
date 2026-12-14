class_name Anzugtechnik
extends Node
## Was die Stufen des Anzugs (Mark II bis V, Zahlen in Marks) am Spieler tun: hängt als Kind am Spieler, hört auf
## Anzug.mark_gestiegen und baut je Stufe ihre Technik an (Mark II: Schubduesen). Dazu das eigene Zeichen im HUD
## (Anzugzeiger auf einer eigenen Ebene, je Spieler eins: so trägt es auch im Koop). Der Spieler selbst kennt nur die
## Stellschrauben (duesen, unverwundbar_bis, fov_zusatz).

var sp: Spieler
var duesen: Schubduesen
var zeiger: Anzugzeiger
var drohne: Schulterdrohne
var drohne_start := Vector3.INF   ## von dort fliegt die Drohne los (Dock im Anzugraum), sonst vom Spieler


func einrichten(spieler: Spieler) -> Anzugtechnik:
	sp = spieler
	return self


func _ready() -> void:
	sp.anzug.mark_gestiegen.connect(_stufe)
	_stufe(sp.anzug.mark)


func _stufe(stufe: int) -> void:
	if stufe >= 2 and zeiger == null:
		var ebene := CanvasLayer.new()
		ebene.layer = 0
		add_child(ebene)
		zeiger = Anzugzeiger.new().einrichten(sp)
		ebene.add_child(zeiger)
	if stufe >= 2 and duesen == null:
		duesen = Schubduesen.new().einrichten(sp)
		add_child(duesen)
		sp.duesen = duesen
		sp.anzug.schub = float(sp.anzug.schub_ladungen)
	if stufe >= 3 and drohne == null and sp.is_inside_tree():
		var start := drohne_start if drohne_start != Vector3.INF else sp.global_position + Vector3(0, 1.9, 0)
		drohne = Schulterdrohne.new().einrichten(sp, start)
		sp.get_parent().add_child(drohne)
		sp.anzug.drohne_bereit = 1.0


func _process(_delta: float) -> void:
	if drohne and is_instance_valid(drohne) and Steuerung.ist_gefangen() and Input.is_action_just_pressed("drohne"):
		if not drohne.befehlen():
			sp._spiele(Klang.absage(), -14.0, 1.3)


## So viel weiter ist das Sichtfeld gerade (Grad): der Sog des Schubs.
func fov() -> float:
	return 7.0 * sp.anzug.schub_feuer * sp.anzug.schub_feuer


## Legt alle Technik wieder ab, der Anzug ist wieder Mark I (Tests).
func ablegen() -> void:
	if duesen:
		duesen.queue_free()
	duesen = null
	sp.duesen = null
	if drohne and is_instance_valid(drohne):
		drohne.queue_free()
	drohne = null
	sp.anzug.drohne_bereit = 1.0
	sp.anzug.drohne_sturm = false
	if zeiger:
		zeiger.get_parent().queue_free()
	zeiger = null
	sp.anzug.mark = 1
	sp.anzug.schub_ladungen = Marks.SCHUB_LADUNGEN
	sp.anzug.schub_feuer = 0.0
