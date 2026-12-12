class_name Lichtblick
extends Node
## Schaltet die Lampen eines Bereichs ab, solange von ihm nichts zu sehen ist. Jede Lampe beleuchtet nur die
## Render-Ebene ihres Bereichs (Bunker.ebene_von); hinter einer Wand trägt sie also nichts zum Bild bei, kostet die
## Grafikkarte aber trotzdem: Jedes Pixel in ihrer Reichweite rechnet sie mit, dazu der Volumen-Nebel.
## Ob ein Bereich zu sehen ist, sagt pro Raum ein VisibleOnScreenNotifier3D, den Godot wie jedes Modell gegen
## Blickfeld und Verdecker (OccluderInstance3D der Wände) prüft. Der eigene Bereich bleibt immer an, ebenso jeder,
## in dessen Lampenreichweite der Spieler steht (Waffe und Zombies nehmen Licht aller Bereiche an). Ein Bereich
## bleibt nach dem letzten Blick noch NACHLAUF Sekunden an (kein Flackern an Türkanten).
## Die Lampen hängen dazu unter einem Halter je Bereich; ihr eigenes visible (Strom, Flackern, Lampenschläger)
## bleibt unberührt. Schläft ein Bereich (Raumschlaf: mehr als einen Schritt weg und nicht zu sehen), bleiben seine
## Lampen in jedem Fall aus, auch bei alle_an.

const NACHLAUF := 0.6
## Ebenen, die eine Lampe neben ihrem Bereich beleuchten darf (siehe Beleuchtung.ALLGEMEIN)
const ALLGEMEIN := Beleuchtung.ALLGEMEIN

var halter := {}             ## Bereich -> Node3D, unter dem die Lampen des Bereichs hängen
var _melder: Array[Dictionary] = []     ## {melder: VisibleOnScreenNotifier3D, bereich}
var _reichweiten := {}       ## Bereich -> Array[Vector4] (Ort der Lampe, Reichweite)
var _zuletzt := {}           ## Bereich -> Zeitpunkt, an dem er zuletzt zu sehen war
var schlaf: Raumschlaf       ## schlafende Bereiche bleiben dunkel (optional)
var _spieler: Node3D
var _zeit := 0.0
var _alle_bis := 0.0         ## bis dahin bleiben alle Bereiche an (Spiegelungen werden aufgenommen)
var _alle_bilder := 0


## Sammelt die fertig gebauten Lampen der Map ein und legt die Raum-Melder an.
func einrichten(bunker: Node3D, spieler: Node3D) -> void:
	_spieler = spieler
	var kinder := bunker.get_children()
	for b in BunkerPlan.NAMEN.size():
		var h := Node3D.new()
		h.name = "Lampen_%s" % BunkerPlan.NAMEN[b]
		bunker.add_child(h)
		halter[b] = h
		_zuletzt[b] = -INF
	# Render-Ebene → Bereich. Die Chefetage teilt sich Ebenen mit der unteren Etage (BunkerPlan.TEILT): Dort
	# steht statt des Bereichs eine Liste [Bereich je Etage], die Höhe der Lampe entscheidet.
	var ebenen := {}
	for b in BunkerPlan.NAMEN.size():
		var e := Bunker.ebene_von(b)
		if not ebenen.has(e):
			ebenen[e] = {}
		ebenen[e][BunkerPlan.etage_des_bereichs(b)] = b
	for kind in kinder:
		var bereich := _bereich_von(kind, ebenen)
		if bereich >= 0:
			kind.reparent(halter[bereich], true)
	for b: int in halter:
		var liste: Array[Vector4] = []
		for l in (halter[b] as Node).find_children("*", "Light3D", true, false):
			var weite: float = (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
			var p := (l as Node3D).global_position
			liste.append(Vector4(p.x, p.y, p.z, weite))
		_reichweiten[b] = liste
	for raum: Dictionary in BunkerPlan.RAEUME:
		var r: Rect2 = raum.rechteck
		var m := VisibleOnScreenNotifier3D.new()
		# Raum samt Wanddicke, damit schon ein Blick durch die Türöffnung zählt
		var rand := BunkerPlan.WAND
		var hoch: float = raum.hoehe + (BunkerPlan.ETAGE_HOEHE if raum.get("rampe", false) else 0.0)   # die Zahnradrampe steigt eine Etage
		m.aabb = AABB(Vector3(r.position.x - rand, raum.y, r.position.y - rand), Vector3(r.size.x + 2.0 * rand, hoch, r.size.y + 2.0 * rand))
		bunker.add_child(m)
		_melder.append({"melder": m, "bereich": raum.bereich})
	alle_an()


## Alle Lampen für eine Weile an, z. B. während die Spiegelungssonden (ReflectionProbe) neu aufnehmen:
## Sie sehen nur Lampen, die gerade an sind. Mindestens so viele Sekunden und so viele Bilder.
func alle_an(sekunden := 1.5, bilder := 30) -> void:
	_alle_bis = _zeit + sekunden
	_alle_bilder = bilder


## Bereich einer Lampe (oder eines Knotens, an dem nur Lampen hängen, z. B. Rundumleuchte), sonst -1.
static func _bereich_von(knoten: Node, ebenen: Dictionary) -> int:
	if knoten is Light3D:
		return _bereich_der_lampe(knoten as Light3D, ebenen)
	if knoten.get_class() != "Node3D" or knoten.get_child_count() == 0:
		return -1
	var bereich := -1
	for kind in knoten.get_children():
		if not (kind is Light3D):
			return -1
		var b := _bereich_der_lampe(kind as Light3D, ebenen)
		if b < 0 or (bereich >= 0 and b != bereich):
			return -1
		bereich = b
	return bereich


## Bereich zu Render-Ebene und Höhe einer Lampe: Teilen sich zwei Bereiche die Ebene, liegt einer ganz unten und
## einer auf der Chefetage.
static func _bereich_der_lampe(l: Light3D, ebenen: Dictionary) -> int:
	var je_etage: Dictionary = ebenen.get(l.light_cull_mask & ~ALLGEMEIN, {})
	if je_etage.is_empty():
		return -1
	if je_etage.size() == 1:
		return int(je_etage.values()[0])
	return int(je_etage.get(BunkerPlan.etage_von(l.global_position.y), -1))


## Läuft gerade eine Zeit, in der alle Lampen an bleiben?
func erzwungen() -> bool:
	return _zeit < _alle_bis or _alle_bilder > 0


## Ist der Bereich gerade an (zu sehen, eigener Bereich oder im Nachlauf)?
func an(bereich: int) -> bool:
	return halter.has(bereich) and (halter[bereich] as Node3D).visible


func _process(delta: float) -> void:
	_zeit += delta
	var ort := _spieler.global_position if is_instance_valid(_spieler) else Vector3.ZERO
	var hier := BunkerPlan.bereich_von(ort) if is_instance_valid(_spieler) else -1
	for e in _melder:
		if (e.melder as VisibleOnScreenNotifier3D).is_on_screen():
			_zuletzt[e.bereich] = _zeit
	_alle_bilder -= 1
	var alle := _zeit < _alle_bis or _alle_bilder > 0
	for b: int in halter:
		# außerhalb aller Räume (z. B. beim Springen über eine Kante) bleibt alles an
		if alle or hier < 0 or b == hier or _in_reichweite(b, ort):
			_zuletzt[b] = _zeit
		var sichtbar: bool = _zeit - float(_zuletzt[b]) <= NACHLAUF and (schlaf == null or schlaf.ist_wach(b))
		var h: Node3D = halter[b]
		if h.visible != sichtbar:
			h.visible = sichtbar


func _in_reichweite(bereich: int, ort: Vector3) -> bool:
	for r: Vector4 in _reichweiten[bereich]:
		if Vector3(r.x, r.y, r.z).distance_squared_to(ort) < r.w * r.w:
			return true
	return false
