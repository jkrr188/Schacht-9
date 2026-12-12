class_name Mutterader
extends Node3D
## Die Mutterader: letzter Gegner der Geheimquest „Die letzte Schicht“ und das Ende der Partie. Kein Zombie, sondern
## die Ader selbst am Grund des Kraters. Über ihr schwebt ihr Herz in einer Schale aus Fels.
##   Knoten: Je Phase brechen drei Adernknoten aus dem Kratergrund und speisen das Herz über Lichtstrahlen. Solange
##   einer steht, ist die Schale zu und das Herz unverwundbar. Sind alle zerschlagen, klappt die Schale auf.
##   Herz: Liegt es frei, nimmt die Ader Schaden, bis zur Schwelle der Phase (zwei Drittel, ein Drittel). Dann schließt
##   sie sich, die nächste Phase beginnt mit neuen, zäheren Knoten. Schafft man die Schwelle nicht, bevor die Schale
##   wieder zuklappt, wachsen die Knoten nach.
##   Kristallsaat: Sporne schießen dort aus dem Boden, wo man gleich steht (Ring am Boden warnt).
##   Pulswelle: Ein Ring läuft von der Ader über den ganzen Grund. Wer springt, den trifft er nicht.
##   Brut: Die Ader hebt Tote aus dem Grund, je Phase mehr. In der letzten Phase steigt dazu das Wasser.
## Zahlen in LetzteSchicht (ADER_*, SAAT_*, PULS_*). Modelle aderherz, aderschale, adernknoten (blender/bunker/quest.py).

signal erwacht
signal phase_beginnt(phase: int)
signal herz_liegt_frei
signal zerschlagen

const HERZ := Vector3(0, 6.6, 0)       ## Herz über dem Fuß der Ader
const GROESSE := 1.6                   ## Maßstab von Herz und Schale (man trifft es vom ganzen Grund aus)
const SCHALEN := 6
const FARBEN := [Color(0.4, 0.9, 1.0), Color(0.75, 0.6, 1.0), Color(1.0, 0.45, 0.35)]   ## je Phase
const KNOTEN_ORTE := [[62.0, 12.6], [98.0, 10.4], [140.0, 13.2], [186.0, 12.0], [268.0, 9.2], [302.0, 12.8], [338.0, 9.6], [20.0, 10.0]]
const NAME := "Die Mutterader"
const TITEL := "Ursprung der Resonanz"
const HINWEIS := "Zerschlag die Knoten, dann liegt das Herz frei"

static var aktive: Mutterader          ## die Ader, die gerade kämpft (für die Druckwelle von Granaten)

var bunker: Bunker
var spieler: Callable                  ## () -> Array der Spieler
var spezial := "mutterader"
var leben := LetzteSchicht.ADER_LEBEN
var max_leben := LetzteSchicht.ADER_LEBEN
var phase := 0
var wach := false
var offen := false
var tot := false
var knoten: Array[Adernknoten] = []
var brut: Array[Zombie] = []
var pulse := 0                         ## so viele Pulswellen sind schon gelaufen
var saaten := 0

var _zufall := RandomNumberGenerator.new()
var _herz: Node3D
var _herz_stoff: StandardMaterial3D
var _schalen: Array[Node3D] = []
var _schein: OmniLight3D
var _ziel: Area3D
var _strahlen := {}                    ## Adernknoten → MeshInstance3D
var _strahl_stoff: StandardMaterial3D
var _ader_stoff: StandardMaterial3D    ## der große Kristall am Grund (bunker.anker.mutterader_stoff)
var _bis_saat := 3.0
var _bis_puls := 7.0
var _bis_brut := 4.0
var _offen_rest := 0.0
var _wellen: Array = []                ## laufende Pulswellen: {radius, ring, getroffen}
var _zeit := 0.0
var _klappe: Tween
var _wasser_geschickt := false


func einrichten(b: Bunker, wer: Callable) -> Mutterader:
	bunker = b
	spieler = wer
	_zufall.randomize()
	max_leben = roundf(LetzteSchicht.ADER_LEBEN * float(Wellen.LEBEN_FAKTOR[b.regie.stufe if b.regie else Wellen.Stufe.NORMAL]))
	leben = max_leben
	_herz_stoff = Stoffe.kristall(FARBEN[0], 4.0).duplicate()
	_herz = Node3D.new()
	_herz.position = Vector3(0, 2.6, 0)
	_herz.scale = Vector3.ONE * 0.01
	_herz.visible = false
	add_child(_herz)
	var modell := Requisit.teil("aderherz", {"leucht-herz": _herz_stoff}, Zombie.EBENE_ZOMBIE)
	if modell != null:
		modell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_herz.add_child(modell)
	for i in SCHALEN:
		var gelenk := Node3D.new()
		gelenk.rotation.y = i * TAU / SCHALEN
		_herz.add_child(gelenk)
		var schale := Node3D.new()
		schale.position = Vector3(0, -0.95, 0)
		gelenk.add_child(schale)
		var platte := Requisit.teil("aderschale", {"leucht-knoten": _herz_stoff}, Zombie.EBENE_ZOMBIE)
		if platte != null:
			platte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			schale.add_child(platte)
		_schalen.append(schale)
	_schein = OmniLight3D.new()
	_schein.position = HERZ
	_schein.light_color = FARBEN[0]
	_schein.light_energy = 0.0
	_schein.omni_range = 30.0
	_schein.omni_attenuation = 1.2
	add_child(_schein)
	_ziel = Area3D.new()
	_ziel.collision_layer = 0
	_ziel.collision_mask = 0
	_ziel.monitoring = false
	_ziel.set_meta(&"ziel", self)
	var form := CollisionShape3D.new()
	var kugel := SphereShape3D.new()
	kugel.radius = 1.05 * GROESSE
	form.shape = kugel
	_ziel.position = HERZ
	_ziel.add_child(form)
	add_child(_ziel)
	_strahl_stoff = StandardMaterial3D.new()
	_strahl_stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_strahl_stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_strahl_stoff.albedo_color = Color(FARBEN[0], 0.55)
	_ader_stoff = b.anker.get("mutterader_stoff")
	return self


## Der große Kristall am Grund nimmt die Farbe der Phase an (energie: Leuchtkraft, Ruhe = 3.4).
func _ader_faerben(ton: Color, energie: float, dauer: float) -> void:
	if _ader_stoff == null:
		return
	var t := create_tween().set_parallel()
	t.tween_property(_ader_stoff, "emission", ton, dauer)
	t.tween_property(_ader_stoff, "emission_energy_multiplier", energie, dauer)
	t.tween_property(_ader_stoff, "albedo_color", ton.darkened(0.55), dauer)


func _ready() -> void:
	set_physics_process(false)
	set_process(false)


func _exit_tree() -> void:
	if aktive == self:
		aktive = null


func ist_tot() -> bool:
	return tot


func farbe() -> Color:
	return FARBEN[clampi(phase, 0, FARBEN.size() - 1)]


func herz_ort() -> Vector3:
	return global_position + HERZ


# --- Ablauf ----------------------------------------------------------------------------------------------------------

## Das Herz steigt aus der Ader, die Schale schließt sich, die ersten Knoten brechen aus dem Grund.
func erwachen() -> void:
	if wach or tot:
		return
	wach = true
	aktive = self
	_herz.visible = true
	_schale_stellen(false, 0.0)
	var t := create_tween().set_parallel()
	t.tween_property(_herz, "position", HERZ, 2.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(_herz, "scale", Vector3.ONE * GROESSE, 2.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.tween_property(_schein, "light_energy", 5.0, 2.4)
	Effekte.klang_bei(bunker, Klang.quest("herz"), herz_ort(), 8.0, 0.6)
	Effekte.klang_bei(bunker, Klang.quest("puls"), global_position, 6.0, 0.7)
	Bossverhalten.ring(bunker, global_position, farbe(), 16.0, 1.2)
	for sp: Spieler in spieler.call():
		sp.erschuettern(0.6)
	_ziel.collision_layer = Schiessding.EBENE
	_ader_faerben(farbe(), 4.4, 2.0)
	set_physics_process(true)
	set_process(true)
	_knoten_wachsen()
	erwacht.emit()


func _process(delta: float) -> void:
	_zeit += delta
	if is_instance_valid(_herz):
		_herz.rotate_y(delta * (1.6 if offen else 0.35))
		_herz.position.y = HERZ.y + sin(_zeit * 1.3) * 0.12 if wach and _herz.scale.x > GROESSE - 0.01 else _herz.position.y
	var puls := 0.75 + 0.25 * sin(_zeit * (7.0 if offen else 2.2))
	_herz_stoff.emission_energy_multiplier = (7.0 if offen else 3.2) * puls
	for k: Adernknoten in _strahlen:
		if is_instance_valid(k) and not k.kaputt:
			_strahl_legen(_strahlen[k], k.spitze(), herz_ort())
	_strahl_stoff.albedo_color.a = 0.35 + 0.25 * sin(_zeit * 9.0)


func _physics_process(delta: float) -> void:
	if not wach or tot:
		return
	_wellen_laufen(delta)
	if offen:
		_offen_rest -= delta
		if _offen_rest <= 0.0:
			_schliessen(false)
	var ziele := _ziele()
	if ziele.is_empty():
		return
	_bis_saat -= delta
	if _bis_saat <= 0.0:
		_bis_saat = float(LetzteSchicht.SAAT_PAUSE[phase]) * _zufall.randf_range(0.85, 1.15)
		saat(ziele[_zufall.randi_range(0, ziele.size() - 1)])
	_bis_puls -= delta
	if _bis_puls <= 0.0:
		_bis_puls = float(LetzteSchicht.PULS_PAUSE[phase]) * _zufall.randf_range(0.9, 1.1)
		puls()
	_bis_brut -= delta
	if _bis_brut <= 0.0:
		_bis_brut = float(LetzteSchicht.ADER_BRUT_PAUSE[phase])
		brueten()


## Spieler, die am Kratergrund oder auf dem Weg dorthin sind (wer oben bleibt, den erreicht die Ader nicht).
func _ziele() -> Array:
	var liste := []
	for sp: Spieler in spieler.call():
		if is_instance_valid(sp) and not sp.tot and sp.global_position.y < global_position.y + 9.0:
			liste.append(sp)
	return liste


# --- Knoten und Herz -------------------------------------------------------------------------------------------------

func _knoten_wachsen() -> void:
	var plaetze := _knoten_plaetze(LetzteSchicht.KNOTEN)
	for ort: Vector3 in plaetze:
		var k := Adernknoten.new().bauen(float(LetzteSchicht.KNOTEN_LEBEN[phase]), farbe())
		bunker.add_child(k)
		k.global_position = ort
		k.rotation.y = _zufall.randf() * TAU
		k.zerstoert.connect(_knoten_kaputt)
		k.wachsen()
		knoten.append(k)
		var strahl := MeshInstance3D.new()
		var z := CylinderMesh.new()
		z.top_radius = 0.05
		z.bottom_radius = 0.09
		z.height = 1.0
		z.radial_segments = 5
		z.rings = 0
		strahl.mesh = z
		strahl.material_override = _strahl_stoff
		strahl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strahl.layers = Zombie.EBENE_ZOMBIE
		bunker.add_child(strahl)
		_strahlen[k] = strahl
		_strahl_legen(strahl, k.spitze(), herz_ort())


## Freie Plätze am Kratergrund, weit auseinander und nicht dort, wo gerade jemand steht.
func _knoten_plaetze(anzahl: int) -> Array[Vector3]:
	var grund := -BunkerPlan.KRATER_TIEFE
	var karte := bunker.get_world_3d().navigation_map
	var frei: Array[Vector3] = []
	for p: Array in KNOTEN_ORTE:
		var ort := BunkerPlan.krater_punkt(float(p[0]), float(p[1]), grund)
		var nah := NavigationServer3D.map_get_closest_point(karte, ort)
		if Vector2(nah.x - ort.x, nah.z - ort.z).length() > 0.6 or absf(nah.y - grund) > 0.7:
			continue
		var besetzt := false
		for sp: Spieler in spieler.call():
			if is_instance_valid(sp) and sp.global_position.distance_to(ort) < 3.0:
				besetzt = true
		if not besetzt:
			frei.append(ort)
	if frei.size() <= anzahl:
		return frei
	# würfeln, aber verteilt: erster zufällig, dann immer der, der am weitesten von den gewählten liegt
	var wahl: Array[Vector3] = [frei.pop_at(_zufall.randi_range(0, frei.size() - 1))]
	while wahl.size() < anzahl:
		var bester := 0
		var weite := -1.0
		for i in frei.size():
			var d := INF
			for w: Vector3 in wahl:
				d = minf(d, w.distance_to(frei[i]))
			if d > weite:
				weite = d
				bester = i
		wahl.append(frei.pop_at(bester))
	return wahl


func _strahl_legen(strahl: MeshInstance3D, von: Vector3, nach: Vector3) -> void:
	var d := nach - von
	if d.length() < 0.01:
		return
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	strahl.global_transform = Transform3D(Basis(x, y * d.length(), x.cross(y)), (von + nach) / 2.0)


func _knoten_kaputt(k: Adernknoten) -> void:
	knoten.erase(k)
	if _strahlen.has(k):
		(_strahlen[k] as MeshInstance3D).queue_free()
		_strahlen.erase(k)
	if tot:
		return
	bunker.konto.gutschrift(50)
	if knoten.is_empty():
		_oeffnen()


func _schale_stellen(auf: bool, dauer: float) -> void:
	if _klappe:
		_klappe.kill()
	var winkel := deg_to_rad(-62.0) if auf else 0.0
	if dauer <= 0.0:
		for s in _schalen:
			s.rotation.x = winkel
		return
	_klappe = create_tween().set_parallel()
	for s in _schalen:
		_klappe.tween_property(s, "rotation:x", winkel, dauer).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Alle Knoten zerschlagen: Die Schale klappt auf, das Herz liegt frei.
func _oeffnen() -> void:
	if offen or tot:
		return
	offen = true
	_offen_rest = LetzteSchicht.HERZ_OFFEN
	_schale_stellen(true, 0.7)
	Effekte.klang_bei(bunker, Klang.quest("herz"), herz_ort(), 8.0)
	Effekte.lichtblitz(bunker, herz_ort(), farbe(), 8.0, 20.0, 0.8)
	if bunker.hud:
		bunker.hud.ansage(tr("Das Herz liegt frei"), farbe().lightened(0.3))
	herz_liegt_frei.emit()


## Die Schale klappt zu. naechste: Die Schwelle ist erreicht, die nächste Phase beginnt; sonst wachsen die Knoten nach.
func _schliessen(naechste: bool) -> void:
	if not offen or tot:
		return
	offen = false
	_schale_stellen(false, 0.5)
	if naechste:
		phase = mini(phase + 1, LetzteSchicht.ADER_PHASEN.size())
		var ton := farbe()
		_herz_stoff.emission = ton
		_schein.light_color = ton
		_strahl_stoff.albedo_color = Color(ton, 0.55)
		_ader_faerben(ton, 4.4 + 0.8 * phase, 1.2)
		Effekte.klang_bei(bunker, Klang.quest("puls"), global_position, 8.0, 0.8)
		Bossverhalten.ring(bunker, global_position, ton, 20.0, 1.0)
		for sp: Spieler in spieler.call():
			sp.erschuettern(0.7)
		_bis_puls = 2.5
		_bis_saat = 1.5
		if phase >= 2 and not _wasser_geschickt and bunker.grusel != null:
			_wasser_geschickt = true
			var ziele := _ziele()
			bunker.grusel.ereignis_schicken("wasser", ziele[0] if not ziele.is_empty() else bunker.spieler)
		if bunker.hud:
			bunker.hud.ansage(tr("Die Ader bäumt sich auf"), ton.lightened(0.3))
		phase_beginnt.emit(phase)
	_knoten_wachsen()
	if knoten.is_empty():
		_oeffnen.call_deferred()   # kein Platz für Knoten frei: nicht hängen bleiben


## Ein Schuss auf das Herz (Ebene 4, Schiessding.melden).
func beschossen(punkt: Vector3, richtung: Vector3, wucht: float) -> void:
	treffer(wucht, &"koerper", punkt, richtung)


## Schaden am Herz. Zu: Die Schale hält (Funken, kein Schaden). Offen: bis zur Schwelle der Phase.
func treffer(menge: float, _zone: StringName, punkt: Vector3, _richtung: Vector3) -> bool:
	if not wach or tot or menge <= 0.0:
		return false
	if not offen:
		Effekte.funken(bunker, punkt, Vector3.UP, 6)
		return false
	var neu := LetzteSchicht.ader_treffer(leben, max_leben, menge, phase)
	var echt := leben - neu
	leben = neu
	if echt > 0.0:
		Effekte.schadenszahl(bunker, punkt, echt, true)
		Effekte.splitter(bunker, punkt, Vector3.UP, farbe(), 6, 4.0)
	if leben <= 0.0:
		_sterben()
		return true
	if phase < LetzteSchicht.ADER_PHASEN.size() and leben <= max_leben * float(LetzteSchicht.ADER_PHASEN[phase]) + 0.01:
		_schliessen(true)
	return false


## Druckwelle einer Granate: trifft Knoten und Herz im Umkreis. schaden: Callable(Abstand) -> Menge.
static func druck(mitte: Vector3, radius: float, schaden: Callable) -> void:
	var a := aktive
	if a == null or not is_instance_valid(a) or a.tot:
		return
	for k: Adernknoten in a.knoten.duplicate():
		var d := (k.global_position + Vector3(0, 1.0, 0)).distance_to(mitte)
		if is_instance_valid(k) and d < radius:
			k.treffer(float(schaden.call(d)), k.global_position + Vector3(0, Adernknoten.HOEHE, 0))
	var d_herz := a.herz_ort().distance_to(mitte)
	if d_herz < radius:
		a.treffer(float(schaden.call(d_herz)), &"koerper", a.herz_ort(), Vector3.UP)


# --- Angriffe --------------------------------------------------------------------------------------------------------

## Kristallsaat unter einem Spieler (je Phase mehr Sporne in einer Reihe).
func saat(sp: Spieler) -> Array[Kristallsaat]:
	var gesetzt: Array[Kristallsaat] = []
	if not is_instance_valid(sp):
		return gesetzt
	saaten += 1
	var grund := Vector3(sp.global_position.x, _boden_bei(sp.global_position), sp.global_position.z)
	for ort: Vector3 in LetzteSchicht.saat_orte(grund, sp.velocity, int(LetzteSchicht.SAAT_ANZAHL[phase]), _zufall):
		gesetzt.append(Kristallsaat.setzen(bunker, Vector3(ort.x, grund.y, ort.z), spieler, LetzteSchicht.SAAT_SCHADEN, farbe()))
	return gesetzt


func _boden_bei(ort: Vector3) -> float:
	var raum := get_world_3d().direct_space_state
	var unten := raum.intersect_ray(PhysicsRayQueryParameters3D.create(ort + Vector3(0, 0.6, 0), ort + Vector3(0, -3.0, 0), 1))
	return float(unten.position.y) if not unten.is_empty() else ort.y


## Pulswelle: Ein Ring läuft von der Ader über den Grund. Wer am Boden steht, wenn er durchläuft, wird getroffen.
func puls() -> void:
	pulse += 1
	var ring := MeshInstance3D.new()
	var form := TorusMesh.new()
	form.inner_radius = 0.93
	form.outer_radius = 1.0
	form.rings = 48
	form.ring_segments = 5
	ring.mesh = form
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff.albedo_color = Color(farbe(), 0.9)
	ring.material_override = stoff
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.layers = Zombie.EBENE_ZOMBIE
	bunker.add_child(ring)
	ring.global_position = global_position + Vector3(0, 0.18, 0)
	ring.scale = Vector3(0.5, 0.5, 0.5)
	_wellen.append({"radius": 0.5, "ring": ring, "stoff": stoff, "getroffen": {}})
	Effekte.klang_bei(bunker, Klang.quest("puls"), global_position + Vector3(0, 1.0, 0), 8.0)
	Effekte.lichtblitz(bunker, herz_ort(), farbe(), 5.0, 16.0, 0.4)


func _wellen_laufen(delta: float) -> void:
	for w: Dictionary in _wellen.duplicate():
		w.radius = float(w.radius) + LetzteSchicht.PULS_TEMPO * delta
		var ring: MeshInstance3D = w.ring
		var r: float = w.radius
		ring.scale = Vector3(r, 2.2, r)
		(w.stoff as StandardMaterial3D).albedo_color.a = 0.9 * (1.0 - smoothstep(LetzteSchicht.PULS_WEITE * 0.7, LetzteSchicht.PULS_WEITE, r))
		for sp: Spieler in spieler.call():
			if not is_instance_valid(sp) or sp.tot or (w.getroffen as Dictionary).has(sp.get_instance_id()):
				continue
			var d := Vector2(sp.global_position.x - global_position.x, sp.global_position.z - global_position.z).length()
			var hoch := sp.global_position.y - _boden_bei(sp.global_position)
			if absf(sp.global_position.y - global_position.y) < 3.0 and LetzteSchicht.puls_trifft(d, r, hoch):
				w.getroffen[sp.get_instance_id()] = true
				sp.schaden_nehmen(LetzteSchicht.PULS_SCHADEN, global_position)
				sp.erschuettern(0.5)
		if r >= LetzteSchicht.PULS_WEITE:
			ring.queue_free()
			_wellen.erase(w)


## Die Ader hebt Tote aus dem Grund: bis zur Zahl der Phase, rund um die Spieler.
func brueten() -> int:
	brut = brut.filter(func(z): return is_instance_valid(z) and not z.ist_tot())
	var fehlt := int(LetzteSchicht.ADER_BRUT[phase]) - brut.size()
	if fehlt <= 0 or bunker.grusel == null:
		return 0
	var ziele := _ziele()
	if ziele.is_empty():
		return 0
	var gesetzt := 0
	for i in mini(fehlt, 2):
		var sp: Spieler = ziele[_zufall.randi_range(0, ziele.size() - 1)]
		var ort: Vector3 = bunker.grusel._boden_nahe(sp.global_position, 7.0, 13.0)
		if ort == Vector3.INF or absf(ort.y - sp.global_position.y) > 2.0:
			continue
		var hin := sp.global_position - ort
		var z := bunker.grusel.lauerer_stellen(ort, atan2(hin.x, hin.z), true)
		if z == null:
			continue
		Effekte.splitter(bunker, ort + Vector3(0, 0.1, 0), Vector3.UP, farbe(), 8, 3.0)
		z.aufwachen.call_deferred(false)
		brut.append(z)
		gesetzt += 1
	return gesetzt


# --- Ende --------------------------------------------------------------------------------------------------------------

func _sterben() -> void:
	if tot:
		return
	tot = true
	offen = false
	leben = 0.0
	if aktive == self:
		aktive = null
	_ziel.set_deferred("collision_layer", 0)
	set_physics_process(false)
	for w: Dictionary in _wellen:
		(w.ring as MeshInstance3D).queue_free()
	_wellen.clear()
	for k: Adernknoten in knoten.duplicate():
		if is_instance_valid(k):
			k.treffer(1.0e6, k.global_position)
	for z in brut:
		if is_instance_valid(z) and not z.ist_tot():
			z.treffer(1.0e6, &"koerper", z.global_position + Vector3(0, 1.0, 0), Vector3.UP)
	var mitte := herz_ort()
	Effekte.klang_bei(bunker, Klang.quest("ader_tod"), mitte, 10.0)
	for sp: Spieler in spieler.call():
		sp.erschuettern(0.9)
	# das Herz zuckt, reißt, zerspringt; das Licht der Ader fällt in sich zusammen
	var t := create_tween()
	for i in 7:
		t.tween_callback(func() -> void:
			var seite := Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)).normalized() * 0.8
			Effekte.splitter(bunker, mitte + seite, seite, FARBEN[i % FARBEN.size()], 16, 7.0)
			Effekte.lichtblitz(bunker, mitte + seite, FARBEN[i % FARBEN.size()], 7.0, 18.0, 0.3))
		t.tween_property(_herz, "scale", Vector3.ONE * GROESSE * (1.0 + 0.06 * (i + 1)), 0.34)
	t.tween_callback(func() -> void:
		Effekte.explosion(bunker, mitte)
		Effekte.splitter(bunker, mitte, Vector3.UP, Color(0.85, 0.97, 1.0), 60, 11.0)
		Effekte.lichtblitz(bunker, mitte, Color(0.9, 1.0, 1.0), 14.0, 40.0, 1.4)
		Bossverhalten.ring(bunker, global_position, Color(0.9, 1.0, 1.0), 34.0, 1.6)
		_herz.visible = false
		for sp: Spieler in spieler.call():
			sp.erschuettern(1.0))
	t.tween_callback(_ader_faerben.bind(Color(0.5, 0.62, 0.7), 0.25, 2.6))
	t.tween_property(_schein, "light_energy", 0.0, 2.6)
	t.tween_callback(func() -> void:
		set_process(false)
		zerschlagen.emit())
