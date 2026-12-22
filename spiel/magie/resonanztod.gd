class_name Resonanztod
extends RefCounted
## Tode durch Resonanzwaffen: Jede Resonanz lässt den Blockmann anders sterben.
##   Singularität  – seine Haut zerspringt zu schwarzem Glas, dann reißt es ihn in einen Punkt, der implodiert
##   Überspannung  – der Strom leuchtet ihn durch, dass man die Knochen sieht, er zuckt und verkohlt mit glimmenden Rissen
##   Echo          – er wird zu Asche, Staubbilder springen aus ihm heraus, dann verweht die Hülle in Schussrichtung
##   Kristallsaat  – er erstarrt von der Wunde aus zu dunklem Glas, Drusen brechen heraus, ein Riss aus Licht, er zerspringt
##   Seelenfaden   – seine Seele wird schreiend aus ihm herausgezogen und zum Spieler gerissen, die leere Haut sackt zusammen
##   Zeitriss      – er wird zum Uhrwerk, das noch ein paarmal ruckt, dann springen die Räder heraus und er rieselt als Gold weg
## Stufe II legt Lichtblitz, mehr Teilchen und eine zweite Welle drauf. Statuen und Geister sind gebackene Abbilder der
## Pose (bake_mesh_from_current_skeleton_pose); der echte Zombie verschwindet dann über Zombie.zerfallen().
## Höchstens MAX_GLEICHZEITIG laufen zugleich, darüber leuchtet der Zombie nur auf (Bildrate).

const MAX_GLEICHZEITIG := 8
const TOD_META := &"resonanz_tod"
const VERWANDLUNG := preload("res://magie/verwandlung.gdshader")
const GLAS := 0.2           ## Singularität: Sekunden, bis die Haut ganz zu Glas geworden ist
const SOG := 0.5            ## … und bis es ihn eingesaugt hat
const HUELLE := 0.4         ## Echo: Sekunden, die der Körper als Asche stehen bleibt
const ASCHE := preload("res://magie/asche.gdshader")
const NACHBILD := preload("res://magie/nachbild.gdshader")
const GEIST := preload("res://magie/geist.gdshader")
const BLITZTOD := preload("res://magie/blitztod.gdshader")
const KNOCHEN := preload("res://magie/knochen.gdshader")
const STATUE := preload("res://magie/kristallstatue.gdshader")
const AUSGESAUGT := preload("res://magie/ausgesaugt.gdshader")

static var _enden: Array[float] = []   ## Spielzeit (s), zu der die laufenden Tode fertig sind


static func ausloesen(welt: Node, ziel: Node3D, art: String, stufe: int, richtung: Vector3, spieler: Node3D = null) -> void:
	if not (ziel is Zombie) or welt == null or not welt.is_inside_tree():
		return
	var z := ziel as Zombie
	if z.has_meta(TOD_META) or not is_instance_valid(z._figur):
		return
	var farbe := Resonanz.farbe_von(art)
	var jetzt := Time.get_ticks_msec() / 1000.0
	_enden = _enden.filter(func(e: float) -> bool: return e > jetzt)
	if _enden.size() >= MAX_GLEICHZEITIG:
		Resonanztreffer.aufleuchten(z, farbe, 1.5)
		return
	z.set_meta(TOD_META, true)
	stufe = clampi(stufe, 1, Resonanz.GRADE)   # Grad 1 bis 10: das Bild wächst mit (Resonanz.pracht)
	var dauer := 1.0
	match art:
		"singularitaet":
			dauer = _singularitaet(welt, z, stufe, farbe)
		"ueberspannung":
			dauer = _ueberspannung(welt, z, stufe, farbe)
		"echo":
			dauer = _echo(welt, z, stufe, richtung, farbe)
		"kristallsaat":
			dauer = _kristall(welt, z, stufe, farbe)
		"seelenfaden":
			dauer = _seele(welt, z, stufe, farbe, spieler)
		"zeitriss":
			dauer = _gold(welt, z, stufe, farbe)
	_enden.append(jetzt + dauer)


static func laufende() -> int:
	var jetzt := Time.get_ticks_msec() / 1000.0
	return _enden.filter(func(e: float) -> bool: return e > jetzt).size()


# --- Singularität ---------------------------------------------------------------------------------------------------

## Die Haut zerspringt zu schwarzem Glas, die Risse glühen, dann reißt es ihn in den Punkt vor seiner Brust; seine Splitter kreisen noch
## und verschwinden mit. Am Ende eine kleine Implosion.
static func _singularitaet(welt: Node, z: Zombie, stufe: int, farbe: Color) -> float:
	var pr := Resonanz.pracht(stufe)
	var fuss := z.global_position
	var mitte := fuss + Vector3.UP * 1.15
	var stoff := _stoff(z, "singularitaet", {"wuchs": 0.2, "kante": farbe, "sog_ort": mitte, "beulen": 0.0, "drall": 3.0 + pr})
	var statue := _abbild(welt, z, stoff)
	z.zerfallen()
	var horizont := 0.034 + 0.006 * pr
	var loch := Sogloch.bild(horizont, farbe)
	var voll := loch.scale
	welt.add_child(loch)
	loch.global_position = mitte
	loch.scale = Vector3.ONE * 0.01
	var l := loch.create_tween()
	l.tween_interval(GLAS * 0.7)
	l.tween_property(loch, "scale", voll, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	l.tween_interval(SOG - 0.16)
	l.tween_property(loch, "scale", Vector3.ONE * 0.01, 0.10).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	l.tween_callback(_implodieren.bind(welt, mitte, fuss.y, farbe, stufe))
	l.tween_callback(loch.queue_free)
	var s := statue.create_tween()
	s.tween_property(stoff, "shader_parameter/wuchs", 1.1, GLAS).set_ease(Tween.EASE_OUT)
	s.parallel().tween_property(stoff, "shader_parameter/beulen", 0.05, GLAS)
	s.parallel().tween_property(stoff, "shader_parameter/leuchten", 1.6, GLAS)
	s.tween_property(stoff, "shader_parameter/sog", 0.8, SOG).from(0.04)
	s.tween_callback(statue.queue_free)
	# schwarze Splitter lösen sich von ihm und kreisen hinein
	var splitter := Sogloch.einfall(int(14 + 12 * pr), farbe, {"stoff": Color(0.035, 0.025, 0.05), "innen": horizont * 3.0,
		"aussen": 0.95, "tief": 1.1, "drall": 2.2 + pr * 0.5,
		"gross": 0.045, "kraft": 0.8, "einmal": 0.0})
	welt.add_child(splitter)
	splitter.global_position = mitte
	var e := splitter.create_tween()
	e.tween_interval(GLAS * 0.6)
	e.tween_property(splitter.material_override, "shader_parameter/einmal", 1.0, SOG + 0.2).set_ease(Tween.EASE_IN)
	e.tween_callback(splitter.queue_free)
	Effekte.klang_bei(welt, Klang.resonanz_klang("implosion"), mitte, 1.0)
	return 0.9


static func _implodieren(welt: Node, ort: Vector3, boden: float, farbe: Color, stufe: int) -> void:
	Sogloch.implosion(welt, ort, boden, farbe, stufe, 0.5, 2.0)


# --- Überspannung ---------------------------------------------------------------------------------------------------

static func _ueberspannung(welt: Node, z: Zombie, stufe: int, farbe: Color) -> float:
	var pr := Resonanz.pracht(stufe)
	var fuss := z.global_position
	var brust := fuss + Vector3.UP * 1.1
	var stoff := _blitz_stoff(z)
	for n in Resonanztreffer.huellen_netze(z):
		n.material_override = stoff
		n.material_overlay = null
	var t := z.create_tween()
	t.tween_property(stoff, "shader_parameter/wuchs", 1.1, 0.16).from(0.35)
	var zuckungen := int(5 + pr * 2)
	for i in zuckungen:
		t.parallel().tween_callback(_zucken.bind(welt, z, farbe, stufe, i)).set_delay(i * 0.08)
	# für einzelne Bilder ganz durchleuchtet, danach frisst sich die Kohle von den Ästen aus durch
	var knochen := _knochen(welt, z)
	for i in 2 + int(pr >= 1.6) + int(pr >= 3.0):
		t.parallel().tween_callback(_durchleuchten.bind(z, stoff, knochen, true)).set_delay([0.0, 0.13, 0.27, 0.40][i])
		t.parallel().tween_callback(_durchleuchten.bind(z, stoff, knochen, false)).set_delay([0.07, 0.18, 0.31, 0.43][i])
	t.parallel().tween_property(stoff, "shader_parameter/kohle", 1.0, 0.65).set_delay(0.28)
	t.parallel().tween_property(stoff, "shader_parameter/glimmen", 1.0, 0.35).set_delay(0.30)
	t.tween_callback(_zucken_ende.bind(z))
	t.tween_property(stoff, "shader_parameter/glimmen", 0.0, 2.6 + 0.4 * pr).set_ease(Tween.EASE_IN)
	knochen.create_tween().tween_callback(knochen.queue_free).set_delay(0.6)
	Effektwerk.brandfleck(welt, fuss, Vector3.UP, "brand_blitz", {"breit": 1.0 + 0.3 * pr, "kraft": 1.2 + 0.4 * pr, "kuehlen": 0.7 + 0.1 * pr, "bleibt": 5.0})
	Effektwerk.funken(welt, brust, {"menge": int(8 + 5 * pr), "laenge": 0.13, "dicke": 0.010, "tempo": Vector2(1.5, 5.0), "dauer": 0.8, "kasten": Vector3(0.2, 0.5, 0.2)})
	if pr >= 1.6:
		_lichtblitz(welt, brust, farbe, 1.4 + 0.5 * pr)
	# Nachklang: Rauch steigt aus dem Verkohlten, Asche löst sich ab und treibt nach oben
	var danach := z.create_tween()
	for art: String in ["brust", "becken", "kopf"]:
		danach.tween_interval(0.28)
		danach.tween_callback(_qualmen.bind(z, stufe, art))
	Effekte.klang_bei(welt, Klang.resonanz_klang("blitz"), brust, 2.0, 0.85)
	return 1.3


static func _blitz_stoff(z: Zombie) -> ShaderMaterial:
	var s := Effektwerk.eigener_stoff(BLITZTOD, Befall.muster("ueberspannung"))
	var vorlage := z._figur.koerper.mesh.surface_get_material(0) as ShaderMaterial
	if vorlage:
		s.set_shader_parameter("atlas", vorlage.get_shader_parameter("atlas"))
	var skala := maxf(z._figur.koerper.global_basis.get_scale().x, 0.01)
	var werte := {"risse": Effektwerk.bild("befall_singularitaet_glut"), "abwicklung": Befall.abwicklung(z._figur.koerper) * skala,
		"kachel": 1.0 / Befall.KACHEL_HAUT, "quelle": z.global_position + Vector3(0, 1.1, 0), "weite": 1.2 * skala, "leuchten": 1.2, "stoss": 0.5,
		"wuchs": 0.35, "roentgen": 0.0, "kohle": 0.0, "glimmen": 0.0}
	for k: String in werte:
		s.set_shader_parameter(k, werte[k])
	return s


static func _zucken_ende(z: Zombie) -> void:
	if z._anim:
		z._anim.speed_scale = 1.0


static func _zucken(welt: Node, z: Zombie, farbe: Color, stufe: int, nr: int) -> void:
	var pr := Resonanz.pracht(stufe)
	if z._anim:
		z._anim.speed_scale = randf_range(0.0, 2.6)
	if nr % 2 == 1 or not Effektwerk.steht(welt):
		return
	# über den Körper hinweg, auf hohen Stufen auch in den Boden daneben
	var fuss := z.global_position
	var a := fuss + Vector3(randf_range(-0.35, 0.35), randf_range(0.4, 1.8), randf_range(-0.35, 0.35))
	var winkel := randf() * TAU
	var b := fuss + Vector3(cos(winkel), 0.02, sin(winkel)) * randf_range(0.6, 0.6 + 0.35 * pr) if nr % 4 == 0 \
		else fuss + Vector3(randf_range(-0.35, 0.35), randf_range(0.2, 1.7), randf_range(-0.35, 0.35))
	Wirkung.blitz(welt, a, b, farbe, 0.10, 0.007 + 0.002 * pr)


## Röntgenblitz an oder aus: Der Körper leuchtet von innen, das Knochengerüst steht für ein paar Bilder dunkel darin.
static func _durchleuchten(z: Zombie, stoff: ShaderMaterial, knochen: MeshInstance3D, an: bool) -> void:
	stoff.set_shader_parameter("roentgen", 1.0 if an else 0.0)
	if is_instance_valid(knochen):
		knochen.visible = an
		if an:
			knochen.mesh = _knochennetz(z)


static func _knochen(welt: Node, z: Zombie) -> MeshInstance3D:
	var m := Effektwerk._netzknoten(_knochennetz(z))
	m.material_override = Effektwerk.stoff(KNOCHEN, {})
	m.layers = z._figur.koerper.layers
	m.top_level = true
	m.visible = false
	welt.add_child(m)
	return m


## Knochengerüst in der jetzigen Pose, in Weltkoordinaten: Jeder Kasten der Blockfigur bekommt innen seine Knochen.
static func _knochennetz(z: Zombie) -> ArrayMesh:
	var figur := z._figur
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var teile: Array[Dictionary] = figur._bau.teile
	for i in teile.size():
		var teil: Dictionary = teile[i]
		if figur.ab.has(i) or (teil.art == "kopf" and not figur.kopf.visible):
			continue
		var stuecke: Array = KNOCHENBAU.get(teil.art, [])
		if stuecke.is_empty():
			continue
		var lage: Transform3D = figur.skelett.global_transform * figur.skelett.get_bone_global_pose(figur.skelett.find_bone(teil.knochen)) * (teil.lage as Transform3D)
		var g: Vector3 = teil.groesse
		for st: Array in stuecke:
			_kasten(v, n, lage, (st[0] as Vector3) * g, (st[1] as Vector3) * g)
	var daten := []
	daten.resize(Mesh.ARRAY_MAX)
	daten[Mesh.ARRAY_VERTEX] = v
	daten[Mesh.ARRAY_NORMAL] = n
	var netz := ArrayMesh.new()
	if not v.is_empty():
		netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
	return netz


## Knochen je Kasten der Blockfigur: [Mitte, Größe] als Anteil des Kastens (y längs, z nach vorn).
const KNOCHENBAU := {
	# Schädeldach, Joch, Nase, Kiefer, die Augenhöhlen bleiben frei
	"kopf": [[Vector3(0, 0.24, 0), Vector3(0.66, 0.30, 0.66)], [Vector3(-0.29, 0.02, 0.05), Vector3(0.10, 0.20, 0.5)], [Vector3(0.29, 0.02, 0.05), Vector3(0.10, 0.20, 0.5)],
		[Vector3(0, 0.0, 0.05), Vector3(0.12, 0.24, 0.5)], [Vector3(0, -0.13, 0.05), Vector3(0.52, 0.10, 0.5)], [Vector3(0, -0.31, 0.08), Vector3(0.44, 0.11, 0.42)],
		[Vector3(-0.15, -0.22, 0.2), Vector3(0.05, 0.10, 0.1)], [Vector3(0, -0.22, 0.2), Vector3(0.05, 0.10, 0.1)], [Vector3(0.15, -0.22, 0.2), Vector3(0.05, 0.10, 0.1)]],
	"brust": [[Vector3(0, 0, -0.1), Vector3(0.09, 1.0, 0.16)], [Vector3(0, 0.36, 0.05), Vector3(0.94, 0.07, 0.14)], [Vector3(0, 0.20, 0.05), Vector3(0.74, 0.055, 0.6)],
		[Vector3(0, 0.05, 0.05), Vector3(0.72, 0.055, 0.6)], [Vector3(0, -0.10, 0.05), Vector3(0.66, 0.055, 0.6)], [Vector3(0, -0.25, 0.05), Vector3(0.54, 0.055, 0.5)]],
	"becken": [[Vector3(0, 0.28, 0), Vector3(0.10, 0.5, 0.2)], [Vector3(-0.22, 0.02, 0), Vector3(0.30, 0.32, 0.4)], [Vector3(0.22, 0.02, 0), Vector3(0.30, 0.32, 0.4)],
		[Vector3(0, -0.16, 0.05), Vector3(0.4, 0.10, 0.3)]],
	"arm_o": [[Vector3(0, 0, 0), Vector3(0.24, 0.80, 0.24)], [Vector3(0, 0.38, 0), Vector3(0.44, 0.13, 0.44)], [Vector3(0, -0.38, 0), Vector3(0.40, 0.11, 0.40)]],
	"arm_u": [[Vector3(-0.13, 0.05, 0), Vector3(0.14, 0.66, 0.16)], [Vector3(0.14, 0.05, 0), Vector3(0.14, 0.66, 0.16)], [Vector3(0, -0.29, 0), Vector3(0.46, 0.06, 0.3)],
		[Vector3(-0.17, -0.40, 0), Vector3(0.08, 0.15, 0.12)], [Vector3(0, -0.41, 0), Vector3(0.08, 0.17, 0.12)], [Vector3(0.17, -0.40, 0), Vector3(0.08, 0.15, 0.12)]],
	"bein_o": [[Vector3(0, 0, 0), Vector3(0.26, 0.80, 0.26)], [Vector3(0, 0.40, 0), Vector3(0.46, 0.13, 0.46)], [Vector3(0, -0.40, 0), Vector3(0.50, 0.13, 0.50)]],
	"bein_u": [[Vector3(-0.08, 0, 0), Vector3(0.22, 0.86, 0.22)], [Vector3(0.18, 0, 0), Vector3(0.10, 0.80, 0.12)], [Vector3(0, 0.42, 0), Vector3(0.46, 0.10, 0.46)]],
	"schuh": [[Vector3(0, -0.12, 0), Vector3(0.40, 0.22, 0.76)]],
}

static func _kasten(v: PackedVector3Array, n: PackedVector3Array, lage: Transform3D, mitte: Vector3, groesse: Vector3) -> void:
	for achse in 3:
		for seite: float in [-1.0, 1.0]:
			var hoch := Vector3.ZERO
			hoch[achse] = seite * 0.5
			var a := Vector3.ZERO
			a[(achse + 1) % 3] = 0.5 * seite
			var b := Vector3.ZERO
			b[(achse + 2) % 3] = 0.5
			var normale := (lage.basis * hoch).normalized()
			for e: Vector3 in [hoch - a - b, hoch + a + b, hoch + a - b, hoch - a - b, hoch - a + b, hoch + a + b]:
				v.append(lage * (mitte + e * groesse))
				n.append(normale)


## Rauch und Asche aus dem Verkohlten; hängt an der Welt, wo er liegt.
static func _qualmen(z: Zombie, stufe: int, art: String) -> void:
	var welt := z.get_parent()
	if not Effektwerk.steht(welt) or not is_instance_valid(z._figur):
		return
	var pr := Resonanz.pracht(stufe)
	var ort := z.global_position + Vector3(0, 0.3, 0)
	for teil: Dictionary in z._figur._bau.teile:
		if teil.art == art:
			ort = z._figur.skelett.global_transform * z._figur.skelett.get_bone_global_pose(z._figur.skelett.find_bone(teil.knochen)).origin
			break
	Wirkung.rauch(welt, ort, {"menge": int(2 + 0.6 * pr), "dauer": 2.0, "fort": 1.0, "kasten": Vector3(0.22, 0.1, 0.22), "gross": Vector2(0.30, 0.60), "deckung": 0.75,
		"tempo": Vector2(0.3, 0.8), "richtung": Vector3.UP, "streu": 20.0, "schwer": -0.5, "farbe": Color(0.27, 0.262, 0.255)})
	Effektwerk.flocken(welt, ort, {"menge": int(3 + 2 * pr), "dauer": 2.2, "fort": 1.0, "kasten": Vector3(0.25, 0.15, 0.25), "tempo": Vector2(0.2, 0.9),
		"richtung": Vector3.UP, "streu": 50.0, "schwer": -0.35, "bremse": 0.3, "breit": 0.045, "glut": 1.6, "trudeln": 4.0})


# --- Echo -----------------------------------------------------------------------------------------------------------

## Er wird in einem Schlag zu Asche. Nachbilder aus Staub springen aus ihm heraus, versetzt wie eine lange belichtete Aufnahme, und
## verwehen; die graue Hülle steht noch HUELLE Sekunden da und zerfällt dann von der Schussseite her. Der Boden behält seinen letzten Ton.
static func _echo(welt: Node, z: Zombie, stufe: int, richtung: Vector3, farbe: Color) -> float:
	var pr := Resonanz.pracht(stufe)
	var flach := Vector3(richtung.x, 0.0, richtung.z)
	if flach.length_squared() < 0.0001:
		flach = -z.global_basis.z
	flach = flach.normalized()
	var fuss := z.global_position
	var brust := fuss + Vector3.UP * 1.1
	var seite := flach.cross(Vector3.UP)
	var stoff := _stoff(z, "echo", {"wuchs": 0.15, "schuss": flach})
	stoff.shader = ASCHE
	var huelle := _abbild(welt, z, stoff)
	z._figur.hide()   # er selbst geht erst mit seiner Hülle: Das Echo springt noch von ihm weiter
	for i in int(pr):   # ein Bild auf I bis IV, drei auf X
		# mal links, mal rechts, jedes weiter weg und dünner
		var los := (0.26 + i * 0.20) * (1.0 if i % 2 == 0 else -1.0) * randf_range(0.8, 1.25)
		_nachbild(welt, huelle, seite * los + flach * (0.10 + i * 0.15) + Vector3.UP * randf_range(-0.03, 0.07), flach * 0.9 + seite * los * 1.4 + Vector3.UP * 0.25,
			1.0 - i * 0.12, i * 0.05)
	var weg := 0.55 + 0.05 * pr
	var t := huelle.create_tween()
	t.tween_property(stoff, "shader_parameter/wuchs", 1.2, 0.14).set_ease(Tween.EASE_OUT)
	t.tween_interval(HUELLE)
	t.tween_callback(_verwehen.bind(welt, brust, flach, pr, weg))
	t.tween_property(stoff, "shader_parameter/zerfall", 1.0, weg).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_fort.bind(z.get_instance_id()))
	t.tween_callback(huelle.queue_free)
	Schussspur.schall(welt, brust, flach, 0.9 + 0.35 * pr, 0.45, 0.55)
	if pr >= 2.0:
		Effektwerk.druckkugel(welt, brust, Vector2(0.3, 1.2 + 0.5 * pr), {"farbe": farbe, "dauer": 0.4, "brechung": 0.035, "kraft": 0.03})
	Schussspur.klangfigur(welt, fuss, 0.75 + 0.22 * pr)
	Effekte.klang_bei(welt, Klang.resonanz_klang("echo"), brust, 0.0, 0.7)
	return 1.3


static func _fort(kennung: int) -> void:
	var z := instance_from_id(kennung) as Zombie
	if z != null:
		z.zerfallen()


## Asche, die in Schussrichtung davonweht, während die Hülle zerfällt.
static func _verwehen(welt: Node, brust: Vector3, flach: Vector3, pr: float, dauer: float) -> void:
	if not Effektwerk.steht(welt):
		return
	Effektwerk.flocken(welt, brust - Vector3(0, 0.1, 0), {"menge": int(13 + 5 * pr), "kasten": Vector3(0.3, 0.75, 0.3),
		"richtung": flach + Vector3(0, 0.25, 0), "streu": 28.0,
		"tempo": Vector2(0.5, 1.9), "schwerkraft": flach * 1.4 + Vector3(0, -0.5, 0), "bremse": 0.5, "dauer": 1.7, "fort": dauer, "stoss": 0.65, "breit": 0.075,
		"farbe": Color(0.46, 0.45, 0.44)})
	Effektwerk.rauch(welt, brust - Vector3(0, 0.15, 0), {"menge": 4 + int(pr * 0.5), "kasten": Vector3(0.2, 0.6, 0.2), "richtung": flach,
		"streu": 20.0, "tempo": Vector2(0.4, 1.2),
		"schwer": -0.05, "bremse": 0.3, "dauer": 1.3, "fort": dauer * 0.8, "stoss": 0.6, "gross": Vector2(0.5, 0.9),
		"deckung": 0.22, "weich": 0.7, "farbe": Color(0.40, 0.39, 0.38)})


## Staubbild der Pose von vorlage (teilt ihre gebackenen Netze), um versatz verschoben, das mit wind verweht.
static func _nachbild(welt: Node, vorlage: Node3D, versatz: Vector3, wind: Vector3, dichte: float, spaeter: float) -> void:
	var stoff := Effektwerk.eigener_stoff(NACHBILD, {"rauschen": Effektwerk.bild("rauschen"), "dichte": 0.0, "leben": 1.0, "wind": wind, "einheit": 0.0})
	var bild: MeshInstance3D = null
	for k in vorlage.get_children():
		var m := MeshInstance3D.new()
		m.mesh = (k as MeshInstance3D).mesh
		m.material_override = stoff
		m.layers = (k as MeshInstance3D).layers
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if bild == null:
			bild = m
			welt.add_child(m)
		else:
			bild.add_child(m)   # der Kopf hängt am Körper: ein Knoten weniger, ein Tween für beide
		m.global_transform = (k as MeshInstance3D).global_transform
	if bild == null:
		return
	var t := bild.create_tween()
	t.tween_interval(spaeter)
	t.tween_property(stoff, "shader_parameter/dichte", dichte, 0.03)
	t.tween_property(bild, "global_position", bild.global_position + versatz, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(stoff, "shader_parameter/leben", 0.0, 0.95).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	t.tween_callback(bild.queue_free)


# --- Kristallsaat ---------------------------------------------------------------------------------------------------

static func _kristall(welt: Node, z: Zombie, stufe: int, farbe: Color) -> float:
	var pr := Resonanz.pracht(stufe)
	var gross := maxf(z._figur.koerper.global_basis.get_scale().x, 0.01)
	var stoff := _koerperstoff(STATUE, z, "kristallsaat", {"risse": Effektwerk.bild("befall_singularitaet_glut"), "leuchten": 1.0, "wuchs": 0.05, "beulen": 0.055, "riss": 0.0})
	var statue := _abbild(welt, z, stoff)
	var boden := z.global_position.y
	var mitte := z.global_position + Vector3.UP * 1.0
	var haut := _auf_haut(z, int(16 + pr * 7))
	z.zerfallen()
	# Drusen brechen aus Schultern, Rücken und Armen, die nächsten an der Wunde zuerst
	var drusen: Array[Node] = []
	var frei: Array = haut.frei
	var zahl := int(5 + pr * 5)
	var lagen: Array[Array] = [[], []]
	var verzug: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
	for i in mini(zahl, frei.size()):
		var f: Array = frei[i]
		var raus := ((f[1] as Vector3) + Vector3(randfn(0, 0.25), randf_range(0.1, 0.7), randfn(0, 0.25))).normalized()
		var art := 0 if i % 3 == 0 else 1
		var laenge := randf_range(0.24, 0.50) * (0.85 + 0.13 * pr) * (0.8 if art == 0 else 1.0)
		lagen[art].append(statue.global_transform.affine_inverse() * Kristallwuchs.lage((f[0] as Vector3) - raus * laenge * 0.12, raus, laenge, randf_range(0.8, 1.15)))
		verzug[art].append(clampf((f[0] as Vector3).distance_to(mitte) * 0.9 + randf_range(-0.1, 0.25), 0.0, 1.0))
	for art in 2:
		var liste: Array[Transform3D] = []
		liste.assign(lagen[art])
		if not liste.is_empty():
			drusen.append(Kristallwuchs.strauss(statue, "druse_%d" % randi_range(1, 2) if art == 0 else "kristall_%d" % randi_range(1, 3), liste, verzug[art], farbe, {"glut": 0.9}))
	var steht := 0.52 + 0.05 * pr
	var t := statue.create_tween()
	t.tween_property(stoff, "shader_parameter/wuchs", 1.1, 0.30).from(0.05).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	for d: MultiMeshInstance3D in drusen:
		t.parallel().tween_property(d.material_override, "shader_parameter/wuchs", 1.0, 0.34).set_delay(0.08)
	t.tween_property(stoff, "shader_parameter/riss", 1.0, steht - 0.42 + 0.06).from(0.0).set_ease(Tween.EASE_IN)
	for d: MultiMeshInstance3D in drusen:
		t.parallel().tween_property(d.material_override, "shader_parameter/stoss", 0.8, 0.08).set_delay(steht - 0.46)
	t.tween_callback(_zerspringen.bind(welt, haut.orte, mitte, boden, gross, farbe, stufe))
	t.tween_callback(statue.queue_free)
	Kristallwuchs.staub(welt, mitte, 0.4, int(4 + 2 * pr), 0.6, {"kasten": Vector3(0.3, 0.7, 0.3)})   # die Haut springt ab, wo er erstarrt
	Effekte.klang_bei(welt, Klang.resonanz_klang("splitter"), mitte, -4.0, 1.4)
	return 1.4


## Die Statue zerspringt: große Brocken aus dem Leib, dünne Scherben, Glasstaub; was auf den Boden schlägt, bleibt kurz liegen.
static func _zerspringen(welt: Node, orte: PackedVector3Array, mitte: Vector3, boden: float, gross: float, farbe: Color, stufe: int) -> void:
	if not Effektwerk.steht(welt):
		return
	var pr := Resonanz.pracht(stufe)
	var dauer := 2.2 + 0.3 * pr
	var viele := int(orte.size() * 0.42)
	var kern := mitte - Vector3(0, 0.25, 0)
	Kristallwuchs.bruch(welt, orte.slice(0, viele), kern, boden, farbe, {"form": "brocken_%d" % randi_range(1, 3), "gross": Vector2(0.09, 0.30) * gross, "tempo": Vector2(0.5, 2.2),
		"hoch": 1.2, "dauer": dauer, "glut": 0.8})
	Kristallwuchs.bruch(welt, orte.slice(viele), kern, boden, farbe, {"form": "scherbe_%d" % randi_range(1, 4), "gross": Vector2(0.07, 0.26) * gross, "tempo": Vector2(1.2, 3.6 + 0.4 * pr),
		"hoch": 1.8, "dauer": dauer * 0.85})
	Kristallwuchs.staub(welt, mitte, 0.4, int(8 + pr * 5), 1.6, {"kasten": Vector3(0.28, 0.75, 0.28)})
	Effektwerk.rauch(welt, mitte, {"menge": 3 + int(pr), "farbe": Kristallwuchs.STAUB, "deckung": 0.18, "dichte": 0.6, "von": 0.2, "gross": Vector2(0.55, 0.95), "dauer": 1.7, "tempo": Vector2(0.2, 0.9),
		"schwer": 0.25, "kasten": Vector3(0.2, 0.6, 0.2)})
	if pr >= 2.0:
		Effektwerk.welle(welt, mitte, Vector3.UP, Vector2(0.3, 1.3 + 0.35 * pr), {"farbe": farbe, "dauer": 0.28, "dicke": 0.10, "kraft": 0.18, "schweif": 0.6, "brechung": 0.012})
	Effekte.lichtblitz(welt, mitte, farbe, 0.7 + 0.3 * pr, 3.5, 0.22)
	Effekte.klang_bei(welt, Klang.resonanz_klang("splitter"), mitte, 2.0, 0.8)


## Zufällige Orte auf den Kästen des Blockmanns in seiner jetzigen Haltung (Welt); große Kästen bekommen mehr. orte: PackedVector3Array,
## frei: [Ort, Normale] für Drusen (oben, hinten, manchmal außen).
static func _auf_haut(z: Zombie, menge: int) -> Dictionary:
	var orte := PackedVector3Array()
	var frei: Array = []
	var teile: Array[Dictionary] = z._figur._bau.teile
	var lagen: Array[Transform3D] = []
	var masse: Array[Vector3] = []
	var summe := PackedFloat32Array()
	var ganz := 0.0
	for i in teile.size():
		var t: Dictionary = teile[i]
		if t.zone == &"" or z._figur.ab.has(i) or (t.zone == &"kopf" and not z._figur.kopf.visible):
			continue
		var g: Vector3 = t.groesse
		lagen.append(z._figur._lage(i))
		masse.append(g)
		ganz += g.x * g.y + g.y * g.z + g.z * g.x
		summe.append(ganz)
	if lagen.is_empty():
		return {"orte": PackedVector3Array([z.global_position + Vector3.UP]), "frei": frei}
	var hinten := -z.global_basis.z.normalized()
	for i in menge * 2:
		var wahl := randf() * ganz
		var k := 0
		while k < summe.size() - 1 and summe[k] < wahl:
			k += 1
		var achse := randi() % 3
		var p := Vector3(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5), randf_range(-0.5, 0.5))
		p[achse] = 0.5 * signf(p[achse])
		var ort := lagen[k] * (p * masse[k])
		if i < menge:
			orte.append(ort)
		var n := Vector3.ZERO
		n[achse] = signf(p[achse])
		n = (lagen[k].basis * n).normalized()
		if n.y > 0.4 or n.dot(hinten) > 0.4 or (absf(n.y) < 0.5 and randf() < 0.6):
			frei.append([ort, n])
	return {"orte": orte, "frei": frei}


# --- Seelenfaden ----------------------------------------------------------------------------------------------------

static func _seele(welt: Node, z: Zombie, stufe: int, farbe: Color, spieler: Node3D) -> float:
	var pr := Resonanz.pracht(stufe)
	var brust := z.global_position + Vector3.UP * 1.1
	var gross := clampf(z.groesse, 0.8, 1.6)
	# der Körper bleibt als leere Haut zurück: fahl, schwarze Adern, er fällt ein, sackt zusammen und zerbröselt
	var haut := _koerperstoff(AUSGESAUGT, z, "seelenfaden", {"wuchs": 0.0, "abfluss": 0.0, "hohl": 0.0, "sack": 0.0, "zerfall": 0.0, "leuchten": 1.0,
		"mitte": z.global_position})
	for n in Resonanztreffer.huellen_netze(z):
		n.material_override = haut   # bis zum nächsten Bild steht er noch selbst da
	var huelle := _abbild(welt, z, haut)
	var boden := z.global_position
	z.zerfallen()
	var t := huelle.create_tween()
	t.tween_property(haut, "shader_parameter/wuchs", 1.3, 0.34).from(0.0)
	t.parallel().tween_property(haut, "shader_parameter/abfluss", 1.0, 0.55).from(0.0)
	t.parallel().tween_property(haut, "shader_parameter/hohl", 1.0, 0.5).from(0.0).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(haut, "shader_parameter/sack", 1.0, 0.55).from(0.0).set_delay(0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(_leere_haut_faellt.bind(welt, boden))
	t.tween_interval(0.9)
	t.tween_property(haut, "shader_parameter/zerfall", 1.0, 1.0).from(0.0)
	t.tween_callback(huelle.queue_free)
	# die Seele wird aus der Wunde gezogen, hängt schreiend über ihm und wird zum Spieler gerissen
	var seele := Seelenbild.gestalt(welt, brust + Vector3.DOWN * 0.15, gross * (0.92 + 0.05 * pr), farbe)
	var stoff := seele.material_override as ShaderMaterial
	stoff.set_shader_parameter("kraft", 0.85 + 0.12 * pr)
	var ziel: WeakRef = weakref(spieler) if spieler != null else null
	var oben := brust + Vector3.UP * (0.32 + 0.05 * pr)
	var s := seele.create_tween()
	s.tween_property(stoff, "shader_parameter/austritt", 1.0, 0.42).from(0.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	s.parallel().tween_property(seele, "global_position", oben, 0.62).set_ease(Tween.EASE_OUT)
	if ziel != null:
		s.tween_method(_zum_spieler.bind(stoff, ziel, oben + Vector3.UP), 0.0, 1.0, 0.5).set_ease(Tween.EASE_IN)
	else:
		s.tween_property(seele, "global_position", oben + Vector3.UP * 0.9, 0.7).set_ease(Tween.EASE_IN)
		s.parallel().tween_property(stoff, "shader_parameter/leben", 0.0, 0.7).from(1.0)
	s.tween_callback(seele.queue_free)
	# was sich beim Austritt losreißt, treibt als dünne Fäden nach
	Effektwerk.schleier(welt, brust, {"menge": 2 + int(pr), "farbe": farbe.lerp(Color(0.8, 0.7, 0.66), 0.45), "kraft": 0.55, "gross": Vector2(0.35, 0.6), "dauer": 1.2, "radius": 0.2,
		"tempo": Vector2(0.1, 0.5), "schwer": -0.5})
	if pr >= 2.0:
		Effekte.lichtblitz(welt, brust, farbe, 1.0 + 0.4 * pr, 3.5, 0.3)
	Effekte.klang_bei(welt, Klang.resonanz_klang("seele"), brust, 2.0, 0.8)
	return 1.1


static func _zum_spieler(x: float, stoff: ShaderMaterial, wem: WeakRef, sonst: Vector3) -> void:
	var sp := wem.get_ref() as Node3D
	stoff.set_shader_parameter("ziel", sp.global_position + Vector3.UP * 1.0 if is_instance_valid(sp) and sp.is_inside_tree() else sonst)
	stoff.set_shader_parameter("sog", x)


## Die leere Haut schlägt auf: Staub und graue Fetzen.
static func _leere_haut_faellt(welt: Node, boden: Vector3) -> void:
	if not Effektwerk.steht(welt):
		return
	Effektwerk.flocken(welt, boden + Vector3.UP * 0.15, {"menge": 9, "farbe": Color(0.24, 0.235, 0.24), "breit": 0.05, "dauer": 2.0, "tempo": Vector2(0.3, 1.1), "radius": 0.35,
		"streu": 80.0, "schwer": 0.6})
	Effektwerk.rauch(welt, boden + Vector3.UP * 0.1, {"menge": 3, "farbe": Color(0.30, 0.29, 0.29), "deckung": 0.35, "gross": Vector2(0.4, 0.65), "dauer": 1.4, "radius": 0.3,
		"schwer": -0.05, "flach": 0.8})


# --- Zeitriss -------------------------------------------------------------------------------------------------------

static func _gold(welt: Node, z: Zombie, stufe: int, farbe: Color) -> float:
	var pr := Resonanz.pracht(stufe)
	var fuss := z.global_position
	var stoff := _stoff(z, "zeitriss", {"wuchs": 0.3, "kante": farbe, "kante_kraft": 2.6, "kante_breite": 0.035, "innen": 0.5, "stoss": 0.0})
	var statue := _abbild(welt, z, stoff)
	z.zerfallen()
	# Das Uhrwerk überwächst ihn, er steht. Dann ruckt es dreimal, als wollte er weitergehen
	var t := statue.create_tween()
	t.tween_property(stoff, "shader_parameter/wuchs", 1.15, 0.14)
	for i in 3:
		t.tween_property(statue, "rotation:y", 0.05 * (1.0 if i % 2 == 0 else -1.0), 0.03).as_relative()
		t.parallel().tween_property(stoff, "shader_parameter/stoss", 0.16 + 0.05 * i, 0.03)
		t.tween_property(stoff, "shader_parameter/stoss", 0.0, 0.07)
	t.tween_callback(_sand.bind(welt, fuss, stufe))
	t.tween_property(stoff, "shader_parameter/zerfall", 1.0, 1.25).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_callback(statue.queue_free)
	var blatt := Zeitbild.zifferblatt(farbe, 0.65 + 0.18 * pr)
	welt.add_child(blatt)
	blatt.global_position = fuss + Vector3(0, 0.015, 0)
	var b := blatt.create_tween()
	b.tween_property(blatt.material_override, "shader_parameter/wuchs", 1.25, 0.35).set_ease(Tween.EASE_OUT)
	b.tween_property(blatt.material_override, "shader_parameter/minute", 0.52 + TAU * 2.0, 1.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	b.tween_property(blatt.material_override, "shader_parameter/leben", 0.0, 1.2)
	b.tween_callback(blatt.queue_free)
	if pr >= 2.0:
		_lichtblitz(welt, fuss + Vector3.UP, farbe, 2.0)
	Effekte.klang_bei(welt, Klang.resonanz_klang("zeit"), fuss + Vector3.UP, 1.0, 0.7)
	return 1.8


## Er zerfällt von oben nach unten: Räder springen heraus und fallen schwer, Blattgold trudelt, Goldstaub sackt zusammen.
static func _sand(welt: Node, fuss: Vector3, stufe: int) -> void:
	if not Effektwerk.steht(welt):
		return
	var pr := Resonanz.pracht(stufe)
	var oben := fuss + Vector3.UP * 1.65
	var quellen: Array = Effektwerk.scherben(welt, oben, {"stoff": Zeitbild.raederstoff(), "formen": ["zahnrad_1", "zahnrad_2"], "breit": 0.17, "menge": int(6 + 5 * pr),
		"kasten": Vector3(0.28, 0.12, 0.2), "tempo": Vector2(0.6, 2.4), "richtung": Vector3.UP, "streu": 80.0, "strecken": false, "dauer": 1.0, "fort": 1.0, "gross": Vector2(0.35, 1.3)})
	quellen.append(Effektwerk.flocken(welt, oben, {"farbe": Zeitbild.GOLD, "metall": 1.0, "rauheit": 0.3, "breit": 0.05, "menge": int(12 + 5 * pr), "kasten": Vector3(0.3, 0.12, 0.22),
		"tempo": Vector2(0.3, 1.3), "dauer": 1.7, "fort": 1.1, "schwer": 1.4, "trudeln": 8.0}))
	quellen.append(Effektwerk.funken(welt, oben, {"farbe": Color(1.0, 0.62, 0.16), "laenge": 0.05, "dicke": 0.008, "menge": int(16 + 8 * pr), "kasten": Vector3(0.26, 0.1, 0.2),
		"tempo": Vector2(0.0, 0.5), "dauer": 0.75, "fort": 1.15, "schwer": 5.0, "bremse": 0.2}))
	for q: CPUParticles3D in quellen:
		if q:
			q.create_tween().tween_property(q, "global_position:y", fuss.y + 0.2, 1.15).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	Effektwerk.rauch(welt, fuss + Vector3(0, 0.2, 0), {"menge": 4, "dauer": 1.8, "fort": 0.9, "gross": Vector2(0.3, 0.55), "deckung": 0.35, "radius": 0.25, "schwer": 0.0,
		"farbe": Color(0.42, 0.33, 0.18)})


# --- Bausteine ------------------------------------------------------------------------------------------------------

## Gebackene Abbilder von Körper und Kopf in ihrer jetzigen Pose, mit eigenem Stoff, in der Welt.
static func _abbild(welt: Node, z: Zombie, stoff: Material) -> Node3D:
	var figur := z._figur
	var wurzel := Node3D.new()
	welt.add_child(wurzel)
	wurzel.global_position = z.global_position
	for netz: MeshInstance3D in [figur.koerper, figur.kopf]:
		if not netz.visible:
			continue
		var m := MeshInstance3D.new()
		# ohne Bildschirm (Tests) ist die Haut nicht beim Renderer angemeldet: dann das Netz in Grundhaltung
		m.mesh = netz.mesh if DisplayServer.get_name() == "headless" else netz.bake_mesh_from_current_skeleton_pose()
		m.material_override = stoff
		m.layers = netz.layers
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wurzel.add_child(m)
		m.global_transform = netz.global_transform
	return wurzel


## Hängt ein Abbild an einen Drehpunkt (z. B. die Brust), damit es um diesen schrumpft und kreist.
static func _drehpunkt(welt: Node, bild: Node3D, ort: Vector3) -> Node3D:
	var dreh := Node3D.new()
	welt.add_child(dreh)
	dreh.global_position = ort
	bild.reparent(dreh)
	return dreh


## Stoff des Todes (verwandlung.gdshader): Haut des Zombies, darüber der Befall der Resonanz. werte: wuchs, zerfall, sog … (alles, was
## später getweent wird, steht hier schon mit seinem Anfangswert).
static func _stoff(z: Zombie, art: String, werte := {}) -> ShaderMaterial:
	var s := Effektwerk.eigener_stoff(VERWANDLUNG, Befall.muster(art))
	var vorlage := z._figur.koerper.mesh.surface_get_material(0) as ShaderMaterial
	if vorlage:
		s.set_shader_parameter("atlas", vorlage.get_shader_parameter("atlas"))
	var skala := maxf(z._figur.koerper.global_basis.get_scale().x, 0.01)
	var anfang := {"abwicklung": Befall.abwicklung(z._figur.koerper) * skala, "kachel": 1.0 / Befall.KACHEL_HAUT, "leuchten": 1.0, "stoss": 0.0,
		"wuchs": 0.0, "haut": Color.WHITE, "fahl": 0.0, "zerfall": 0.0, "sog": 0.0, "beulen": 0.0, "kante": Resonanz.farbe_von(art), "kante_kraft": 4.0,
		"quelle": z.global_position + Vector3(0, 1.1, 0), "boden": z.global_position.y, "hoehe": 1.9 * skala, "weite": 1.2 * skala}
	anfang.merge(werte, true)
	for k: String in anfang:
		s.set_shader_parameter(k, anfang[k])
	return s


## Stoff mit eigenem Shader für ein Abbild des Zombies: Haut, Muster der Resonanz, Wunde und Maße; werte wie bei _stoff.
static func _koerperstoff(shader: Shader, z: Zombie, art: String, werte: Dictionary) -> ShaderMaterial:
	var s := Effektwerk.eigener_stoff(shader, Befall.muster(art))
	var vorlage := z._figur.koerper.mesh.surface_get_material(0) as ShaderMaterial
	if vorlage:
		s.set_shader_parameter("atlas", vorlage.get_shader_parameter("atlas"))
	var skala := maxf(z._figur.koerper.global_basis.get_scale().x, 0.01)
	var d := {"abwicklung": Befall.abwicklung(z._figur.koerper) * skala, "kachel": 1.0 / Befall.KACHEL_HAUT, "stoss": 0.0, "boden": z.global_position.y,
		"hoehe": 1.9 * skala, "weite": 1.2 * skala, "quelle": z.global_position + Vector3(0, 1.1, 0)}
	d.merge(werte, true)
	for k: String in d:
		s.set_shader_parameter(k, d[k])
	return s


static func _geist_stoff(farbe: Color, staerke: float, kern: float) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = GEIST
	s.set_shader_parameter("farbe", farbe)
	s.set_shader_parameter("staerke", staerke)
	s.set_shader_parameter("kern", kern)
	return s


## Heller Blitz, Druckwelle am Boden und Funken (Ende von Singularität und Kristall).
static func _knall(welt: Node, ort: Vector3, farbe: Color, stufe: int, groesse: float) -> void:
	var pr := Resonanz.pracht(stufe)
	if not welt.is_inside_tree():
		return
	var kugel := Wirkung._kugel(0.25 * groesse, farbe.lightened(0.4), true)
	var stoff := (kugel.mesh as SphereMesh).material as StandardMaterial3D
	welt.add_child(kugel)
	kugel.global_position = ort
	kugel.scale = Vector3.ONE * 0.3
	var t := kugel.create_tween().set_parallel()
	t.tween_property(kugel, "scale", Vector3.ONE * 2.2, 0.18).set_ease(Tween.EASE_OUT)
	t.tween_property(stoff, "albedo_color:a", 0.0, 0.18).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(kugel.queue_free)
	Schussspur.ring(welt, Vector3(ort.x, ort.y - 0.85, ort.z), Vector3.UP, 0.4 * groesse, farbe, 0.4, 4.0 + pr, 0.4)
	Wirkung._funken(welt, ort, farbe, int(10 + pr * 6))
	if pr >= 2.0:
		_lichtblitz(welt, ort, farbe, 5.0)


## Kurzer farbiger Lichtschein (nur Stufe II, damit nicht zu viele Lichter gleichzeitig brennen).
static func _lichtblitz(welt: Node, ort: Vector3, farbe: Color, staerke: float) -> void:
	var licht := OmniLight3D.new()
	licht.light_color = farbe
	licht.omni_range = 4.5
	licht.light_energy = staerke
	licht.shadow_enabled = false
	welt.add_child(licht)
	licht.global_position = ort
	var t := licht.create_tween()
	t.tween_property(licht, "light_energy", 0.0, 0.35).set_ease(Tween.EASE_IN)
	t.tween_callback(licht.queue_free)
