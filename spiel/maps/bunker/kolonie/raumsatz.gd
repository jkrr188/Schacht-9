class_name Raumsatz
extends RefCounted
## Alles, was zu einem Raum auf einem Bauplatz gehört (Umbau, kolonie/umbau.gd), an einem Griff: Hülle, Einrichtung,
## Lampen, Kollision, Kaufpunkte. Gebaut wird einmal beim Laden, danach schaltet setzen() alles in einem Bild an oder aus.
## Drei Halter, weil Lichtblick und Raumschlaf verschiedene Dinge führen: Lampen gehören dem Lichtblick, die Einrichtung
## schläft mit ihrem Bereich, die Hülle steht immer.

## Gruppen, über die andere Dinge in der Map finden: Ein weggeschalteter Raum darf dort nicht vorkommen
const GRUPPEN: Array[StringName] = [Kaufpunkt.GRUPPE, Wandkauf.GRUPPE_WAND, Druse.GRUPPE, Schiessding.GRUPPE, Scheibe.GRUPPE, Spuk.GRUPPE]

var name := ""
var an := true
var weg_seit := 0              ## in dieser Welle weggeschaltet
var huelle: Node3D
var inhalt: Node3D
var lampen: Node3D
var sonden: Array[ReflectionProbe] = []


func _init(b: Bunker, titel: String, bereich: int) -> void:
	name = titel
	huelle = _halter(b, "Huelle_" + titel, bereich)
	huelle.set_meta(&"huelle", true)
	inhalt = _halter(b, "Raum_" + titel, bereich)
	lampen = _halter(b, "Licht_" + titel, bereich)


func _halter(b: Bunker, titel: String, bereich: int) -> Node3D:
	var h := Node3D.new()
	h.name = titel
	h.set_meta(&"bereich", bereich)
	b.add_child(h)
	return h


## Ruft baue() und nimmt alles, was dabei als Kind der Map entsteht, samt Hindernissen und Spiegelungssonden an sich.
## huelle_an: in die Hülle statt in die Einrichtung. lage: so liegt der ganze Raum (Kopfstand: umgedreht).
func sammeln(b: Bunker, baue: Callable, huelle_an := false, lage := Transform3D.IDENTITY) -> void:
	var ab := b.get_child_count()
	var ab_hindernis := b.bau.hindernisse.size()
	var ab_sonde := b._sonden.size()
	baue.call()
	for s in b._sonden.slice(ab_sonde):
		sonden.append(s)
	b._sonden.resize(ab_sonde)
	for k in b.get_children().slice(ab):
		if not k is Node3D:
			continue
		var ziel := huelle if huelle_an else inhalt
		if k is Light3D:
			ziel = lampen
		elif k is ReflectionProbe:
			ziel = inhalt   # nimmt nur auf, wenn der Bereich wach ist
		k.reparent(ziel, true)
	for h in b.bau.hindernisse.slice(ab_hindernis):
		h["satz"] = self
		h["xform"] = lage * (h.xform as Transform3D)
	if lage != Transform3D.IDENTITY:
		inhalt.transform = lage
		lampen.transform = lage


## Da oder weg: Bild, Ablauf, Kollision, Kaufpunkte. Mehrfach rufen schadet nicht (was inzwischen neu entstand, etwa
## nachgelieferte Kisten, bekommt denselben Zustand).
func setzen(da: bool) -> void:
	var neu := da and not an
	an = da
	for h: Node3D in [huelle, inhalt, lampen]:
		if not is_instance_valid(h):
			return
		h.visible = da
		h.process_mode = Node.PROCESS_MODE_INHERIT if da else Node.PROCESS_MODE_DISABLED
	for l in lampen.get_children():
		if da:
			l.remove_meta(&"weg")
		else:
			l.set_meta(&"weg", true)
	for h: Node3D in [huelle, inhalt]:
		for k in h.find_children("*", "Node3D", true, false):
			if k is CollisionObject3D:
				_koerper(k as CollisionObject3D, da)
			_gruppen(k, da)
	if neu:
		for s in sonden:
			if is_instance_valid(s):
				s.max_distance += 0.001   # Spiegelung neu aufnehmen


## Während der Raum weg war, begann eine neue Welle: Seine Drusen holen das Wachsen nach.
func nachwachsen() -> void:
	for d in inhalt.find_children("*", "", true, false):
		if d is Druse:
			(d as Druse).nachwachsen()


static func _koerper(k: CollisionObject3D, da: bool) -> void:
	if da:
		if k.has_meta(&"ebene_da"):
			if k.collision_layer == 0:
				k.collision_layer = k.get_meta(&"ebene_da")
			k.collision_mask = k.get_meta(&"maske_da")
			k.remove_meta(&"ebene_da")
			k.remove_meta(&"maske_da")
	elif k.collision_layer != 0 or k.collision_mask != 0:
		if not k.has_meta(&"ebene_da"):
			k.set_meta(&"maske_da", k.collision_mask)
			k.set_meta(&"ebene_da", k.collision_layer)
		elif k.collision_layer != 0:
			k.set_meta(&"ebene_da", k.collision_layer)
		k.collision_layer = 0
		k.collision_mask = 0


static func _gruppen(k: Node, da: bool) -> void:
	if da:
		if k.has_meta(&"gruppen_da"):
			for g: StringName in k.get_meta(&"gruppen_da"):
				k.add_to_group(g)
			k.remove_meta(&"gruppen_da")
		return
	var weg: Array = k.get_meta(&"gruppen_da") if k.has_meta(&"gruppen_da") else []
	for g in GRUPPEN:
		if k.is_in_group(g):
			k.remove_from_group(g)
			if not g in weg:
				weg.append(g)
	if not weg.is_empty():
		k.set_meta(&"gruppen_da", weg)
