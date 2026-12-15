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
var kuppel: Schildkuppel          ## die stehende Schildkuppel (Mark IV), sonst null
var schild: Armschild             ## Armschild am linken Unterarm (ab Mark II)
var rand: Visierrand              ## Visier-Rand an den Bildkanten (ab Mark II, abschaltbar)
var schau: Armschau               ## Show in der Ich-Sicht (hängt an der Kamera, entsteht beim ersten Mal)
var ueber: Ueberladung            ## Überladung (Mark V), sonst null
var ausbau: Modulausbau           ## Module auf Stufe 2 und 3 (Splitter, Brennstrahl, Serum)
var kuppel_taste := false         ## hält die Kuppel-Taste von außen (Tests)
var drohne_start := Vector3.INF   ## von dort fliegt die Drohne los (Dock im Anzugraum), sonst vom Spieler


func einrichten(spieler: Spieler) -> Anzugtechnik:
	sp = spieler
	return self


func _ready() -> void:
	sp.anzug.mark_gestiegen.connect(_stufe)
	ausbau = Modulausbau.new().einrichten(sp)
	add_child(ausbau)
	_stufe(sp.anzug.mark)


func _stufe(stufe: int) -> void:
	if stufe >= 2 and zeiger == null:
		var ebene := CanvasLayer.new()
		ebene.layer = 0
		add_child(ebene)
		zeiger = Anzugzeiger.new().einrichten(sp)
		ebene.add_child(zeiger)
		rand = Visierrand.new().einrichten(sp)
		ebene.add_child(rand)
	if stufe >= 2 and duesen == null:
		duesen = Schubduesen.new().einrichten(sp)
		add_child(duesen)
		sp.duesen = duesen
		sp.anzug.schub = float(sp.anzug.schub_ladungen)
	if stufe >= Marks.SCHILD_AB and schild == null:
		schild = Armschild.new().einrichten(sp)
		add_child(schild)
	if stufe >= 5 and ueber == null:
		ueber = Ueberladung.new().einrichten(sp)
		add_child(ueber)
	if stufe >= 3 and drohne == null and sp.is_inside_tree():
		var start := drohne_start if drohne_start != Vector3.INF else sp.global_position + Vector3(0, 1.9, 0)
		drohne = Schulterdrohne.new().einrichten(sp, start)
		sp.get_parent().add_child(drohne)
		sp.anzug.drohne_bereit = 1.0


## Show des Anzuggerüsts in der Ich-Sicht: arbeit Sekunden Werkzeug an den Armen, dann Hände drehen (0 = nur drehen).
func schau_starten(arbeit := 0.0) -> bool:
	if sp.kamera == null:
		return false
	if schau == null:
		schau = Armschau.new().einrichten(sp)
		sp.kamera.add_child(schau)
	return schau.starten(arbeit)


## Zündet die Schildkuppel am Ort des Spielers. false, solange sie lädt oder noch eine steht.
func kuppel_zuenden() -> bool:
	var a := sp.anzug
	if a.mark < 4 or sp.tot or a.kuppel_bereit < 1.0 or not sp.is_inside_tree():
		return false
	a.kuppel_bereit = 0.0
	a.kuppel_halten = 0.0
	kuppel = Schildkuppel.aufbauen(sp.get_parent(), sp.global_position, sp)
	sp.erschuettern(0.15)
	a.kuppel_gezuendet.emit()
	return true


func _kuppel_tick(delta: float) -> void:
	var a := sp.anzug
	var steht := kuppel != null and is_instance_valid(kuppel)
	a.kuppel_rest = kuppel.rest if steht else 0.0
	a.kuppel_bereit = minf(a.kuppel_bereit + delta / Marks.KUPPEL_LADEN, 1.0)
	# Die Kuppel ist die Aufladung des Armschilds: Block bei voller Energie halten. Die eigene Taste geht weiter.
	var am_schild := schild != null and schild.laedt_kuppel()
	var haelt := not sp.tot and (kuppel_taste or am_schild or (Steuerung.ist_gefangen() and Input.is_action_pressed("kuppel")))
	if haelt and a.kuppel_bereit >= 1.0:
		a.kuppel_halten += delta / (Marks.SCHILD_KUPPEL if am_schild and not kuppel_taste else Marks.KUPPEL_HALTEN)
		if a.kuppel_halten >= 1.0:
			kuppel_zuenden()
	else:
		if haelt and not am_schild and Input.is_action_just_pressed("kuppel"):
			sp._spiele(Klang.absage(), -14.0, 1.3)
		a.kuppel_halten = 0.0


func _process(_delta: float) -> void:
	if sp.anzug.mark >= 4:
		_kuppel_tick(_delta)
	if drohne and is_instance_valid(drohne) and Steuerung.ist_gefangen() and Input.is_action_just_pressed("drohne"):
		if not drohne.befehlen():
			sp._spiele(Klang.absage(), -14.0, 1.3)


## So viel weiter ist das Sichtfeld gerade (Grad): der Sog des Schubs.
func fov() -> float:
	return 7.0 * sp.anzug.schub_feuer * sp.anzug.schub_feuer


## Legt alle Technik wieder ab, der Anzug ist wieder Mark I (Tests).
func ablegen() -> void:
	if schau:
		schau.ablegen()
	if duesen:
		duesen.queue_free()
	duesen = null
	sp.duesen = null
	if drohne and is_instance_valid(drohne):
		drohne.queue_free()
	drohne = null
	sp.anzug.drohne_bereit = 1.0
	sp.anzug.drohne_sturm = false
	if schild:
		schild.ablegen()
		schild.queue_free()
	schild = null
	if ueber:
		ueber.beenden()
		ueber.queue_free()
	ueber = null
	sp.anzug.ueber_ladung = 0.0
	if kuppel and is_instance_valid(kuppel):
		kuppel.queue_free()
	kuppel = null
	sp.anzug.kuppel_bereit = 1.0
	sp.anzug.kuppel_halten = 0.0
	sp.anzug.kuppel_rest = 0.0
	if zeiger:
		zeiger.get_parent().queue_free()
	zeiger = null
	rand = null
	sp.anzug.mark = 1
	sp.anzug.schub_ladungen = Marks.SCHUB_LADUNGEN
	sp.anzug.schub_feuer = 0.0
