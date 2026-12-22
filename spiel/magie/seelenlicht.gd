class_name Seelenlicht
extends Node3D
## Seelenfaden „Seelenwacht“ (Wirkung.ausloesen): Jeder Kill ruft ein Seelenlicht, das um den Spieler kreist
## (höchstens w.lichter zugleich). Kommt ein Zombie dem Spieler näher als w.weite, stürzt sich ein Licht auf ihn:
## Schaden (w.licht_schaden × Waffenschaden), ein Kill heilt den Spieler. Nach w.licht_dauer verglimmt es.
## Stufe II „Seelennova“: Fällt das Leben des Spielers unter w.nova_schwelle, stürzen alle seine Lichter in ihn und
## platzen als rote Nova (nova): Schaden und Stoß im Umkreis, Heilung je Licht; danach w.nova_pause Sekunden Ruhe.
## Krone „Seelensturm“ (Grad X): ein Licht stürzt sich w.sturz Mal, bevor es verglüht (dazwischen kehrt es in den
## Kreis zurück). stufe = Grad 1 bis 10, Gesicht und Fäden wachsen mit. Bild: ein kleines, glimmendes Gesicht aus rotem Rauch, das Fäden
## hinter sich herzieht (Seelenbild). Leuchtet ohne Lampe und ohne Schatten (Bildrate).

const GRUPPE := &"seelenlichter"
const KREIS := 1.1           ## Abstand vom Spieler beim Kreisen
const HOEHE := 1.0            ## auf Brusthöhe, so zieht es unten durchs Bild
const TAKT := 0.15           ## so oft sieht es sich nach Zombies um
const FLUG := 0.22           ## Sekunden für den Sturzflug
const BEUTE_META := &"seelenlicht_beute"   ## am Zombie: ein Licht ist schon zu ihm unterwegs
const NOVA_META := &"seelennova_ab"        ## am Spieler: Spielzeit (s), ab der wieder eine Nova platzen darf

var spieler: Spieler
var w: Dictionary = {}       ## Werte aus Resonanz.seelenfaden
var grundschaden := 0.0
var farbe := Color.RED
var stufe := 1
var phase := 0.0
var rest := 30.0
var _winkel := 0.0
var _takt := 0.0
var _beute: WeakRef = null
var _start := Vector3.ZERO
var _flug := 0.0
var _weg := false            ## stürzt sich gerade oder verglimmt: zählt nicht mehr mit
var _stuerze := 0            ## so oft hat es sich schon gestürzt
var _gesicht: ShaderMaterial
var _schweif: ShaderMaterial
var _orte := PackedVector3Array()   ## letzte Orte, neuester zuerst: daran hängen die Fäden


## Ruft ein neues Licht am Ort des Kills, wenn der Spieler noch nicht genug hat. Sonst frischt es das älteste auf.
static func rufen(welt: Node, ort: Vector3, sp: Spieler, werte: Dictionary, waffen_schaden: float, f: Color) -> Seelenlicht:
	if not is_instance_valid(sp) or sp.tot:
		return null
	var eigene := von(sp)
	if eigene.size() >= int(werte.lichter):
		var aeltestes: Seelenlicht = eigene[0]
		for l: Seelenlicht in eigene:
			if l.rest < aeltestes.rest:
				aeltestes = l
		aeltestes.rest = float(werte.licht_dauer)
		return null
	var licht := Seelenlicht.new()
	licht.spieler = sp
	licht.w = werte
	licht.grundschaden = waffen_schaden
	licht.farbe = f
	licht.stufe = int(werte.get("grad", Resonanz.grad_von_form(int(werte.get("stufe", 1)))))
	licht.rest = float(werte.licht_dauer)
	licht.phase = TAU * float(eigene.size()) / float(maxi(int(werte.lichter), 1))
	welt.add_child(licht)
	licht.global_position = ort
	return licht


## Die kreisenden Lichter eines Spielers.
static func von(sp: Spieler) -> Array:
	return sp.get_tree().get_nodes_in_group(GRUPPE).filter(func(l): return l.spieler == sp and not l._weg)


func _ready() -> void:
	add_to_group(Wirkung.GRUPPE_DAUER)
	add_to_group(GRUPPE)
	var p := Resonanz.pracht(stufe)
	var bild := Seelenbild.gesicht(0.30 + 0.05 * p, farbe, {"kraft": 0.9 + 0.12 * p})
	_gesicht = bild.material_override
	add_child(bild)
	var faeden := Seelenbild.schweif(int(5 + 2 * p), 0.012 + 0.002 * p, 0.035 + 0.01 * p, farbe)
	_schweif = faeden.material_override
	add_child(faeden)


func _process(delta: float) -> void:
	# Der Schweif folgt auf festen Abständen: jeder Ort zieht dem vor ihm nach, so ist er bei jeder Bildrate gleich lang
	if _orte.is_empty():
		_orte.resize(Seelenbild.SCHWEIF_ORTE)
		_orte.fill(global_position)
	_orte[0] = global_position
	var folgt := 1.0 - exp(-delta * 17.0)
	for i in range(1, _orte.size()):
		_orte[i] = _orte[i].lerp(_orte[i - 1], folgt)
	_schweif.set_shader_parameter("weg", _orte)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(spieler) or spieler.tot:
		queue_free()
		return
	if _beute != null:
		_stuerzen(delta)
		return
	if _weg:
		return
	rest -= delta
	if rest <= 0.0:
		_verglimmen()
		return
	if float(w.get("nova_schwelle", 0.0)) > 0.0 and spieler.gesundheit.anteil() < float(w.nova_schwelle) and nova_bereit(spieler):
		nova(get_parent(), spieler, w, grundschaden, farbe)
		return
	_winkel += delta * 2.4
	var a := _winkel + phase
	var soll := spieler.global_position + Vector3(cos(a) * KREIS, HOEHE + sin(a * 1.7) * 0.12, sin(a) * KREIS)
	global_position = global_position.lerp(soll, 1.0 - exp(-7.0 * delta))
	_takt -= delta
	if _takt <= 0.0:
		_takt = TAKT
		_suchen()


## Nächster lebender Zombie, der dem Spieler zu nahe kommt und frei zu sehen ist.
func _suchen() -> void:
	var weite := float(w.weite)
	var beste: Node3D = null
	var beste_d := weite * weite
	for z in Wirkung.ziele(get_tree()):
		var n := z as Node3D
		if n.has_meta(BEUTE_META):
			continue   # ein anderes Licht ist schon unterwegs
		var d := n.global_position.distance_squared_to(spieler.global_position)
		if d < beste_d and absf(n.global_position.y - spieler.global_position.y) < 2.0:
			beste = n
			beste_d = d
	if beste == null:
		return
	var raum := get_world_3d().direct_space_state
	if not raum.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, beste.global_position + Vector3(0, 1.1, 0), 1)).is_empty():
		return
	beste.set_meta(BEUTE_META, true)
	_beute = weakref(beste)
	_start = global_position
	_flug = 0.0
	_weg = true


func _stuerzen(delta: float) -> void:
	var z := _beute.get_ref() as Node3D
	if not is_instance_valid(z) or (z.has_method("ist_tot") and z.ist_tot()):
		if is_instance_valid(z) and z.has_meta(BEUTE_META):
			z.remove_meta(BEUTE_META)
		_beute = null
		_weg = false   # Ziel schon tot: zurück in den Kreis
		return
	_flug += delta
	var t := minf(_flug / FLUG, 1.0)
	var nach := z.global_position + Vector3(0, 1.1, 0)
	global_position = _start.lerp(nach, t * t)
	if t < 1.0:
		return
	z.remove_meta(BEUTE_META)
	var welt := get_parent()
	var richtung := (nach - _start).normalized()
	if Wirkung._schaden(z, grundschaden * float(w.licht_schaden), nach, richtung, welt, farbe, "seelenfaden", stufe):
		spieler.gesundheit.heilen(float(w.heilung) * 0.5)
	_durchfahren(welt, nach, richtung)
	Effekte.klang_bei(welt, Klang.resonanz_klang("seele"), nach, -2.0, 0.8)
	_stuerze += 1
	if _stuerze < int(w.get("sturz", 1)):
		# Seelensturm: zurück in den Kreis
		_beute = null
		_weg = false
		_takt = TAKT
		return
	queue_free()


## Es fährt durch den Zombie hindurch: Er erbleicht, hinter ihm reißen Fäden heraus.
func _durchfahren(welt: Node, ort: Vector3, richtung: Vector3) -> void:
	var p := Resonanz.pracht(stufe)
	var z := _beute.get_ref() as Zombie
	if is_instance_valid(z) and not z.ist_tot():
		Seelenbild.erbleichen(z, farbe, 0.5)
	Seelenbild.sehne(welt, ort, ort + richtung * (0.7 + 0.15 * p) + Vector3.UP * 0.25, farbe, {"straenge": 2 + int(p), "dicke": 0.008, "weite": 0.14, "bogen": 0.1,
		"spannen": 0.05, "halten": 0.12, "reissen": 0.25})
	Effektwerk.schleier(welt, ort, {"menge": 2 + int(p * 0.7), "farbe": farbe, "kraft": 0.8, "gross": Vector2(0.25, 0.45), "dauer": 0.7, "richtung": richtung, "streu": 35.0,
		"tempo": Vector2(0.6, 2.0), "bremse": 2.0})


func _exit_tree() -> void:
	if _beute == null:
		return
	var z := _beute.get_ref() as Node3D
	if is_instance_valid(z) and z.has_meta(BEUTE_META):
		z.remove_meta(BEUTE_META)


static func nova_bereit(sp: Spieler) -> bool:
	return sp.tarnung.uhr >= float(sp.get_meta(NOVA_META, -1.0))


## Seelennova: alle Lichter des Spielers stürzen in ihn und platzen. Gibt zurück, wie viele Ziele sie trifft.
static func nova(welt: Node, sp: Spieler, werte: Dictionary, waffen_schaden: float, f: Color) -> int:
	var lichter := von(sp)
	if lichter.is_empty() or welt == null or not welt.is_inside_tree():
		return 0
	sp.set_meta(NOVA_META, sp.tarnung.uhr + float(werte.get("nova_pause", 20.0)))
	var anzahl := lichter.size()
	var mitte := sp.global_position + Vector3(0, 1.0, 0)
	for l: Seelenlicht in lichter:
		l._weg = true
		var t := l.create_tween()
		t.tween_property(l, "global_position", mitte, 0.14).set_ease(Tween.EASE_IN)
		t.tween_callback(l.queue_free)
	sp.gesundheit.heilen(float(werte.get("nova_heilung", 15.0)) * anzahl)
	var schaden := waffen_schaden * float(werte.get("nova_schaden", 3.0)) * anzahl
	var weite := float(werte.get("nova_radius", 6.0))
	var getroffen := 0
	for z in Wirkung.ziele(sp.get_tree()):
		var n := z as Node3D
		var weg := n.global_position - sp.global_position
		var flach := Vector3(weg.x, 0.0, weg.z)
		if absf(weg.y) > 2.0 or flach.length() > weite:
			continue
		var raus := flach.normalized() if flach.length() > 0.05 else Vector3.BACK
		var tot := Wirkung._schaden(n, schaden * lerpf(1.0, 0.5, flach.length() / weite), n.global_position + Vector3(0, 1.0, 0), raus,
			welt, f, "seelenfaden", int(werte.get("grad", Resonanz.AB_ZWEI)))
		if not tot and n is Zombie and (n as Zombie).groesse < Wirkung.SCHWER:
			(n as Zombie)._stoss = raus * 10.0
		if not tot and n is Zombie:
			Seelenbild.erbleichen(n as Zombie, f)
		getroffen += 1
	# Bild: ein Schrei. Gesichter und eine Wand aus Fäden rasen hinaus, die Luft staucht sich, rotes Licht flackert nach
	var p := Resonanz.pracht(int(werte.get("grad", Resonanz.AB_ZWEI)))
	var boden := sp.global_position
	Seelenbild.schrei(welt, boden, weite, p, f)
	Effektwerk.welle(welt, boden + Vector3(0, 0.15, 0), Vector3.UP, Vector2(0.6, weite), {"farbe": f, "dauer": 0.45, "dicke": 0.10, "kraft": 0.45, "schweif": 1.0, "brechung": 0.02})
	_flackern(welt, mitte + Vector3.UP * 0.6, f, 1.6 + 0.6 * p, 5.0)
	sp.erschuettern(0.3)
	Effekte.klang_bei(welt, Klang.resonanz_klang("seele"), mitte, 4.0, 0.5)
	Effekte.klang_bei(welt, Klang.resonanz_klang("implosion"), mitte, 0.0, 1.3)
	return getroffen


## Rotes Licht, das wie eine sterbende Röhre dreimal nachzuckt.
static func _flackern(welt: Node, ort: Vector3, f: Color, staerke: float, weit: float) -> void:
	Effekte.lichtblitz(welt, ort, f, staerke, weit, 0.12)
	var t := welt.create_tween()
	for k in [0.6, 0.35]:
		t.tween_interval(0.11 + randf() * 0.05)
		t.tween_callback(Effekte.lichtblitz.bind(welt, ort, f, staerke * k, weit, 0.1))


## Das Herz erlischt, das Gesicht zerfasert.
func _verglimmen() -> void:
	_weg = true
	var t := create_tween().set_parallel()
	t.tween_property(_gesicht, "shader_parameter/leben", 0.0, 0.6).from(1.0)
	t.tween_property(_schweif, "shader_parameter/kraft", 0.0, 0.5).from(1.0)
	t.chain().tween_callback(queue_free)
