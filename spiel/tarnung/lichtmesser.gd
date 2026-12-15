class_name Lichtmesser
extends Node
## Schätzt die Helligkeit an Punkten des Spielers aus den Lampen der Map, ohne die Grafikkarte zu fragen:
## Abklingen und Lichtkegel wie in Godots Beleuchtung, dazu für die hellsten Lampen ein Strahl, ob etwas dazwischen
## steht (Wand, Regal, Kiste). Läuft nur ein paar Mal pro Sekunde und kostet so kaum etwas.

const TAKT := 0.1                ## Sekunden zwischen zwei Messungen
const STRAHLEN := 6              ## so viele der hellsten Lampen werden auf Schatten geprüft
const STREU := 0.12              ## verdeckte Lampen tragen noch so viel bei (Streulicht von Wänden)
const MIN_BEITRAG := 0.004       ## schwächere Lampen zählen nicht
const MASKE_WELT := 1

## Optional: Render-Ebene an einem Ort. Lampen, die diese Ebene nicht beleuchten, zählen dort nicht
## (im Bunker leuchtet jede Lampe nur in ihrem Bereich, siehe Bunker.ebene_von). 0 = keine Einschränkung.
var ebene_bei: Callable
var lampen: Array[Light3D] = []
var _gesucht := false   ## einmal die ganze Map durchsucht; danach meldet der Baum neue und entfernte Lampen


## Abklingen über die Entfernung, wie Godot es für Punkt- und Kegellichter rechnet.
static func abklingen(abstand: float, reichweite: float, zerfall: float) -> float:
	if reichweite <= 0.0 or abstand >= reichweite:
		return 0.0
	var nd := abstand / reichweite
	nd = maxf(1.0 - nd * nd * nd * nd, 0.0)
	return nd * nd * pow(maxf(abstand, 0.0001), -zerfall)


## Rand des Lichtkegels: 1 in der Mitte, 0 außerhalb. cos_winkel = Richtung zum Punkt gegen die Kegelachse.
static func kegel(cos_winkel: float, winkel_grad: float, zerfall: float) -> float:
	var grenze := cos(deg_to_rad(winkel_grad))
	if cos_winkel <= grenze:
		return 0.0
	var rand := maxf(0.0001, (1.0 - cos_winkel) / (1.0 - grenze))
	return 1.0 - pow(rand, zerfall)


## Beitrag einer Lampe am Ort, ohne Schatten.
static func beitrag(l: Light3D, ort: Vector3) -> float:
	var staerke := l.light_energy * l.light_color.srgb_to_linear().get_luminance()
	if staerke <= 0.0:
		return 0.0
	if l is DirectionalLight3D:
		return staerke
	var weg := ort - l.global_position
	var d := weg.length()
	if l is OmniLight3D:
		var o := l as OmniLight3D
		return staerke * abklingen(d, o.omni_range, o.omni_attenuation)
	if l is SpotLight3D:
		var s := l as SpotLight3D
		var a := abklingen(d, s.spot_range, s.spot_attenuation)
		if a <= 0.0:
			return 0.0
		var achse := -s.global_basis.z.normalized()
		return staerke * a * kegel(achse.dot(weg / maxf(d, 0.0001)), s.spot_angle, s.spot_angle_attenuation)
	return 0.0


## Sammelt alle Lampen der Map einmal ein. Danach hält der Baum die Liste aktuell (node_added/node_removed): Die Map
## alle paar Sekunden ganz zu durchsuchen (fast 20.000 Knoten) kostete im Bunker jedes Mal ein spürbares Ruckeln.
func neu_suchen() -> void:
	lampen.clear()
	var wurzel := get_tree().current_scene if is_inside_tree() else null
	if wurzel == null:
		return
	for n in wurzel.find_children("*", "Light3D", true, false):
		if _zaehlt(n):
			lampen.append(n as Light3D)
	_gesucht = true
	var baum := get_tree()
	if not baum.node_added.is_connected(_neu):
		baum.node_added.connect(_neu)
		baum.node_removed.connect(_weg)


## Eigene Lichter (Mündungsfeuer, Kopflampe) zählen nicht, Schüsse verraten den Spieler ohnehin.
func _zaehlt(n: Node) -> bool:
	if not n is Light3D:
		return false
	var traeger := get_parent()
	return not (traeger and traeger.is_ancestor_of(n))


func _neu(n: Node) -> void:
	if n is Light3D and _zaehlt(n):
		var wurzel := get_tree().current_scene
		if wurzel and wurzel.is_ancestor_of(n) and not lampen.has(n):
			lampen.append(n as Light3D)


func _weg(n: Node) -> void:
	if n is Light3D:
		lampen.erase(n)


func _exit_tree() -> void:
	var baum := get_tree()
	if baum.node_added.is_connected(_neu):
		baum.node_added.disconnect(_neu)
		baum.node_removed.disconnect(_weg)
	_gesucht = false


## Helligkeit als Mittel über die Punkte (z. B. Hüfte und Kopf).
func messen(punkte: Array[Vector3]) -> float:
	if punkte.is_empty() or not is_inside_tree():
		return 0.0
	if not _gesucht:
		neu_suchen()
	var mitte := Vector3.ZERO
	for p in punkte:
		mitte += p
	mitte /= punkte.size()
	var ebene := 0
	if ebene_bei.is_valid():
		ebene = ebene_bei.call(mitte)
	var kandidaten: Array[Dictionary] = []
	for l in lampen:
		if not is_instance_valid(l) or not l.is_visible_in_tree():
			continue
		if ebene != 0 and l.light_cull_mask & ebene == 0:
			continue
		var b := beitrag(l, mitte)
		if b > MIN_BEITRAG:
			kandidaten.append({"l": l, "b": b})
	if kandidaten.is_empty():
		return 0.0
	kandidaten.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.b > y.b)
	var traeger := get_parent() as Node3D
	var raum: PhysicsDirectSpaceState3D = traeger.get_world_3d().direct_space_state if traeger else null
	var summe := 0.0
	for i in kandidaten.size():
		var k: Dictionary = kandidaten[i]
		var l: Light3D = k.l
		if i >= STRAHLEN or raum == null:
			summe += float(k.b) * 0.5   # nicht geprüft: halb gerechnet
			continue
		var frei := 0
		for p in punkte:
			if _frei(raum, l, p):
				frei += 1
		var anteil := float(frei) / punkte.size()
		summe += float(k.b) * (anteil + (1.0 - anteil) * STREU)
	return summe


static func _frei(raum: PhysicsDirectSpaceState3D, l: Light3D, p: Vector3) -> bool:
	var von := l.global_position
	if l is DirectionalLight3D:
		von = p + l.global_basis.z.normalized() * 60.0
	var abfrage := PhysicsRayQueryParameters3D.create(von, p, MASKE_WELT)
	return raum.intersect_ray(abfrage).is_empty()

