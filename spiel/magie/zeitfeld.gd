class_name Zeitfeld
extends Node3D
## Felder sammeln ihre eigenen Ziele. Überlappungen wirken mit der stärksten Verlangsamung.
## Zeitschuld: Was ein Zombie im Feld an Schaden nimmt, wird gemerkt; beim Platzen zahlt das Feld den Anteil schuld davon
## noch einmal aus (0 = keine Zeitschuld). Stillstand (Stufe II): die ersten stillstand Sekunden steht die Zeit für alle darin
## ganz still: Zombies sind festgenagelt und erstarren mitten in der Bewegung (Animation angehalten, fahl überzogen).
## Krone „Zeitbruch“ (Grad X): beim Platzen zerspringt die Blase wie Glas, nach bruch Sekunden zahlt sie die Schuld
## noch einmal mit dem Anteil bruch_anteil aus. stufe = Grad 1 bis 10.

var dauer: float
var radius: float
var faktor: float
var schuld := 0.0
var stufe := 1
var farbe := Color(1.0, 0.78, 0.25)
var stillstand := 0.0
var bruch := 0.0
var bruch_anteil := 0.0
var bild: Zeitbild                ## Zifferblatt, Kuppel und alles, was darin in der Luft steht
var _alter := 0.0
var _eingefroren: Dictionary = {}   ## instance_id -> WeakRef: gerade erstarrt
var _takt := 0.0
var _betroffene: Dictionary = {}
var _offen: Dictionary = {}       ## instance_id -> [WeakRef, gemerkter Schaden]
var _zahlt := false


func _physics_process(delta: float) -> void:
	dauer -= delta
	_alter += delta
	if not _eingefroren.is_empty() and _alter >= stillstand:
		_auftauen()
	if dauer <= 0.0:
		auszahlen()
		queue_free()
		set_physics_process(false)
		return
	_takt -= delta
	if _takt > 0.0:
		return
	_takt = 0.15
	var aktuelle := {}
	var r2 := radius * radius
	for ziel in get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		var z := ziel as Zombie
		if z and not z.ist_tot() and z.global_position.distance_squared_to(global_position) <= r2:
			var id := z.get_instance_id()
			aktuelle[id] = weakref(z)
			if not _betroffene.has(id):
				z.zeitfeld_setzen(get_instance_id(), faktor)
				if _alter >= stillstand or z.groesse >= Wirkung.SCHWER:
					# verlangsamt: Das Uhrwerk bleibt stellenweise auf ihm, solange er in der Blase steckt
					Befall.an_zombie(z, "zeitriss", 0.6, 0.35, 0.34)
				if schuld > 0.0 and not z.verletzt.is_connected(_verletzt):
					z.verletzt.connect(_verletzt)
			if _alter < stillstand and z.groesse < Wirkung.SCHWER:
				_einfrieren(z)
	for id: int in _betroffene:
		if not aktuelle.has(id):
			_entfernen(_betroffene[id])
	_betroffene = aktuelle


func _exit_tree() -> void:
	for referenz in _betroffene.values():
		_entfernen(referenz)


func _entfernen(referenz: WeakRef) -> void:
	var z := referenz.get_ref() as Zombie
	if is_instance_valid(z):
		_loslassen(z)
		if not z.ist_tot() and z.is_inside_tree():
			Befall.an_zombie(z, "zeitriss", 0.4, 0.8)   # die Zeit gibt ihn frei
		z.zeitfeld_setzen(get_instance_id(), 1.0)
		if z.verletzt.is_connected(_verletzt):
			z.verletzt.disconnect(_verletzt)


## Stillstand: festnageln, Animation anhalten; das Uhrwerk wächst über ihn (bleibt, bis er auftaut).
func _einfrieren(z: Zombie) -> void:
	z.festnieten(0.3)
	var id := z.get_instance_id()
	if _eingefroren.has(id):
		return
	_eingefroren[id] = weakref(z)
	if z._anim:
		z._anim.speed_scale = 0.0
	Befall.an_zombie(z, "zeitriss", 0.95, 0.3, 0.88, 0.4)


## Gibt einen erstarrten Zombie frei (Animation läuft weiter, das Uhrwerk weicht zurück).
func _loslassen(z: Zombie) -> void:
	if not _eingefroren.has(z.get_instance_id()):
		return
	_eingefroren.erase(z.get_instance_id())
	if z._anim:
		z._anim.speed_scale = 1.0
	if not z.ist_tot() and z.is_inside_tree():
		Befall.an_zombie(z, "zeitriss", 0.9, 1.0, 0.34)   # taut auf, bleibt aber langsam


## Ende des Stillstands: alle tauen auf, ein Glockenschlag aus Licht läuft über das Zifferblatt.
func _auftauen() -> void:
	for ref: WeakRef in _eingefroren.values().duplicate():
		var z := ref.get_ref() as Zombie
		if is_instance_valid(z):
			_loslassen(z)
	_eingefroren.clear()
	if is_inside_tree():
		if is_instance_valid(bild):
			bild.weiter()
		Effekte.klang_bei(get_parent(), Klang.resonanz_klang("zeit"), global_position, -2.0, 1.5)


func eingefroren() -> int:
	return _eingefroren.size()


func _verletzt(z: Zombie, _zone: StringName, menge: float, toedlich: bool) -> void:
	if toedlich and is_instance_valid(z):
		_loslassen(z)   # der Tod soll sich bewegen
	if _zahlt or toedlich or not is_instance_valid(z):
		return
	var id := z.get_instance_id()
	var eintrag: Array = _offen.get(id, [weakref(z), 0.0])
	eintrag[1] = float(eintrag[1]) + menge
	_offen[id] = eintrag


## Wie viel Zeitschuld für z offen ist (vor dem Anteil schuld).
func offen(z: Zombie) -> float:
	var eintrag: Array = _offen.get(z.get_instance_id(), [])
	return float(eintrag[1]) if eintrag.size() > 1 else 0.0


## Das Feld platzt: jeder Zombie mit Zeitschuld bekommt den Anteil schuld seines Schadens noch einmal.
func auszahlen() -> void:
	if _zahlt:
		return
	_zahlt = true
	_auftauen()
	for referenz in _betroffene.values():
		_entfernen(referenz)
	_betroffene.clear()
	var welt := get_parent()
	if is_instance_valid(bild):
		bild.loslassen(bruch if bruch_anteil > 0.0 else 0.0)
	if schuld <= 0.0 or welt == null:
		return
	var offen := _offen.duplicate()
	_offen.clear()
	if _zahlen(welt, offen, schuld, stufe, farbe):
		Effekte.klang_bei(welt, Klang.resonanz_klang("zeit"), global_position, 0.0, 1.6)
	if bruch > 0.0 and bruch_anteil > 0.0:
		_zerspringen(welt, global_position, radius, farbe)
		var t := welt.create_tween()
		t.tween_interval(bruch)
		t.tween_callback(Zeitfeld._nachzahlen.bind(welt, offen, bruch_anteil, stufe, farbe, global_position))


## Zahlt jedem Lebenden in offen (instance_id → [WeakRef, Schaden]) den Anteil seiner Schuld aus; true, wenn jemand zahlte.
static func _zahlen(welt: Node, offen: Dictionary, anteil: float, grad: int, f: Color) -> bool:
	var gezahlt := 0
	for eintrag: Array in offen.values():
		var z := (eintrag[0] as WeakRef).get_ref() as Zombie
		var menge := float(eintrag[1]) * anteil
		if not is_instance_valid(z) or z.ist_tot() or menge < 1.0:
			continue
		var brust := z.global_position + Vector3(0, 1.0, 0)
		if gezahlt < 5:
			# Die gestundeten Treffer schlagen alle auf einmal durch: Räder und Blattgold springen aus ihm heraus
			Effektwerk.scherben(welt, brust, {"stoff": Zeitbild.raederstoff(), "formen": ["zahnrad_2"], "breit": 0.12, "menge": int(2 + 2 * Resonanz.pracht(grad)),
				"tempo": Vector2(1.5, 4.0), "strecken": false, "dauer": 0.9})
			Effektwerk.funken(welt, brust, {"farbe": f, "menge": int(8 + 5 * Resonanz.pracht(grad)), "laenge": 0.14, "dicke": 0.010, "tempo": Vector2(2.0, 6.0)})
		Wirkung._schaden(z, menge, brust, Vector3.UP, welt, f, "zeitriss", grad)
		gezahlt += 1
	return gezahlt > 0


## Zeitbruch: der zweite Schlag nach dem Zerspringen.
static func _nachzahlen(welt: Node, offen: Dictionary, anteil: float, grad: int, f: Color, ort: Vector3) -> void:
	if not is_instance_valid(welt) or not welt.is_inside_tree():
		return
	if _zahlen(welt, offen, anteil, grad, f):
		Effektwerk.welle(welt, ort - Vector3(0, 0.9, 0), Vector3.UP, Vector2(0.4, 5.0), {"farbe": f, "dauer": 0.5, "dicke": 0.09, "kraft": 2.2, "brechung": 0.02})
		Effekte.lichtblitz(welt, ort, f, 4.0, 5.0, 0.3)
		Effekte.klang_bei(welt, Klang.resonanz_klang("zeit"), ort, 2.0, 0.7)


## Zeitbruch: Die Kuppel zerspringt wie Glas, ihre Scherben fallen als goldene Splitter zu Boden.
static func _zerspringen(welt: Node, mitte: Vector3, r: float, f: Color) -> void:
	Effektwerk.scherben(welt, mitte, {"farbe": f, "glut": 0.5, "dunkel": 0.35, "breit": 0.24, "menge": 38, "radius": r * 0.8, "tempo": Vector2(0.4, 2.2),
		"zieh": 3.0, "schwer": 7.0, "dauer": 1.2, "trudeln": 3.0})
	Effektwerk.flocken(welt, mitte, {"farbe": Zeitbild.GOLD, "metall": 1.0, "rauheit": 0.3, "breit": 0.07, "menge": 28, "radius": r * 0.6, "tempo": Vector2(0.5, 3.0),
		"dauer": 2.4, "trudeln": 7.0})
	Effekte.klang_bei(welt, Klang.resonanz_klang("splitter"), mitte, 0.0, 1.35)
