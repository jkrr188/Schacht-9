class_name Sprenglager
extends Node3D
## Das Sprenglager der Sprengmeisterei (Raumvorrat der Kolonie, Zahlen in Raumvorrat): Raumvorrat.SPRENG_KISTEN Kisten
## Sprengstoff (Schiessding „spreng“) stehen auf Paletten neben dem Gitter, aus dem die Zombies klettern. Ein Schuss
## auf eine Kiste jagt das ganze Lager in Kette hoch (Granate.druckwelle reißt über Schiessding.druck die Nachbarn mit),
## die Zündmaschine an der Tür tut es für Punkte aus sicherer Entfernung. Zu jeder Welle liefert die Zeche nach.
## Hängt im Raum (schläft mit ihm), die Kisten sind seine Kinder.

signal gezuendet

var bunker: Bunker
var kisten: Array[Schiessding] = []
var zuender: Kaufpunkt
var griff: Node3D
var lieferungen := 0                   ## wie oft nachgeliefert wurde (Tests)

var _orte: Array[Transform3D] = []
var _ebene := 1
var _lampe: StandardMaterial3D
var _lampe_an := Color(1.0, 0.22, 0.08)


## orte: Fuß jeder Kiste (Weltkoordinaten), zuender_ort: Fuß der Zündmaschine (+z = Vorderseite), lampe: Stoff der
## Kontrolllampe. Den Bock der Maschine stellt der Raum auf, hier kommen Griff und Kaufpunkt dazu.
func aufbauen(b: Bunker, orte: Array[Transform3D], ebene: int, zuender_ort: Transform3D, lampe: StandardMaterial3D) -> Sprenglager:
	bunker = b
	name = "Sprenglager"
	_orte = orte
	_ebene = ebene
	_lampe = lampe
	griff = Node3D.new()
	griff.transform = zuender_ort * Transform3D(Basis.IDENTITY, Vector3(0, 1.22, 0))
	add_child(griff)
	var g := Requisit.teil("zuendgriff", {}, ebene)
	if g:
		griff.add_child(g)
	zuender = Kaufpunkt.new()
	zuender.einrichten("Sprenglager zünden", Raumvorrat.SPRENG_ZUENDEN, b.konto, 2.4)
	zuender.position = zuender_ort * Vector3(0, 1.25, 0.1)
	zuender.pruefung = func(_sp: Spieler) -> String: return "Das Lager ist leer" if _zuendet or bereit() == 0 else ""
	zuender.benutzt.connect(func(_sp: Spieler) -> void: zuenden())
	add_child(zuender)
	return self


func _ready() -> void:
	liefern()
	_verbinden.call_deferred()   # die Regie entsteht erst nach der Einrichtung (Bunker._ready)


func _verbinden() -> void:
	if bunker and bunker.regie and not bunker.regie.welle_beginnt.is_connected(_welle_beginnt):
		bunker.regie.welle_beginnt.connect(_welle_beginnt)


func _welle_beginnt(_n: int) -> void:
	liefern()


var _zuendet := false   ## Griff ist unten, die Kisten gehen gleich hoch


## Stellt auf jeden leeren Platz eine neue Kiste.
func liefern() -> void:
	var neu := false
	for i in _orte.size():
		if i < kisten.size() and is_instance_valid(kisten[i]) and not kisten[i].kaputt:
			continue
		var d := Schiessding.new()
		d.art = "spreng"
		d.bunker = bunker
		d._bauen(_ebene, i)
		add_child(d)
		d.global_transform = _orte[i]
		if i < kisten.size():
			kisten[i] = d
		else:
			kisten.append(d)
		neu = true
	if neu:
		lieferungen += 1
	_lampe_setzen()


## Kisten, die noch stehen.
func bereit() -> int:
	var n := 0
	for k in kisten:
		if is_instance_valid(k) and not k.kaputt:
			n += 1
	return n


## Die Zündmaschine: Griff fährt herunter, die Lampe blitzt, dann geht die erste Kiste hoch (die anderen folgen).
func zuenden() -> void:
	var erste: Schiessding = null
	for k in kisten:
		if is_instance_valid(k) and not k.kaputt:
			erste = k
			break
	if erste == null:
		return
	_zuendet = true   # bis die Kisten hochgehen, kostet ein zweiter Druck nichts
	gezuendet.emit()
	Effekte.klang_bei(self, Kleinklang.schlag(), griff.global_position, -2.0, 0.8)
	var t := create_tween()
	t.tween_property(griff, "position:y", griff.position.y - 0.22, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_interval(0.5)
	t.tween_callback(func() -> void:
		if is_instance_valid(erste) and not erste.kaputt:
			erste.beschossen(erste.global_position + Vector3(0, 0.3, 0), Vector3.UP, 200.0))
	t.tween_property(griff, "position:y", griff.position.y, 0.6).set_delay(1.2)
	t.tween_callback(func() -> void:
		_zuendet = false
		_lampe_setzen())
	if _lampe:
		_lampe.emission_energy_multiplier = 6.0


func _lampe_setzen() -> void:
	if _lampe:
		var voll := bereit() > 0
		_lampe.emission = _lampe_an if voll else Color(0.1, 0.03, 0.02)
		_lampe.emission_energy_multiplier = 2.2 if voll else 0.2
