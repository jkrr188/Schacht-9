class_name Rampe
extends Grubenbau
## Die Zahnradrampe: ein Schrägstollen von der Nordwand der Brecherhalle hinauf in die Wagenhalle der Zeche, 12 m
## Höhe auf gut 30 m (BunkerPlan.rampe_y). Hier fuhren die Hunte samt Rohkristall hinauf zur Verwaltung: In der
## Gleismitte liegt eine Zahnstange, in die das Zahnrad der Grubenbahn greift. Neben dem Gleis führt eine Treppe mit
## Handlauf hinauf, damit man die Rampe auch zu Fuß nehmen kann. Oben schließt das Schott in der Wagenhalle.
## Die beiden Räume „rampe“ und „rampe_oben“ gehören zur Brecherhalle; Bunker._raum baut für sie keine Hülle.

const SCHRIFT := Color(0.9, 0.86, 0.7, 0.8)
const WARNUNG := Color(0.95, 0.8, 0.25, 0.9)
const SCHRITT := 0.5           ## m zwischen zwei Querschnitten der Hülle
const STEG := 1.3              ## Breite der Treppe an der Westwand
const STUFE := 0.32            ## Auftritt einer Stufe (m)

var _x := 0.0                  ## Mitte der Rampe (= Gleismitte)
var _halb := 0.0               ## halbe lichte Breite
var _h := 0.0                  ## lichte Höhe über dem Boden
var _fuss := 0.0              ## z am Fuß (Nordwand der Brecherhalle)
var _kopf := 0.0               ## z am Kopf (Südwand der Wagenhalle)
var signale: Array[Dictionary] = []   ## {rot, gruen}: Lichter der Rampensignale (zeigen, ob das Schott oben offen ist)


func alles() -> void:
	_in("rampe")
	_x = BunkerPlan.RAMPE_X_ROH * BunkerPlan.SKALA
	_halb = BunkerPlan.RAMPE_BREITE_ROH * BunkerPlan.SKALA / 2.0
	_h = BunkerPlan.RAMPE_HOEHE
	_fuss = BunkerPlan.RAMPE_UNTEN_ROH * BunkerPlan.SKALA
	_kopf = BunkerPlan.RAMPE_OBEN_ROH * BunkerPlan.SKALA
	_huelle()
	_feste_teile()
	_treppe()
	_ausbau()
	_zahnstange()
	_portale()
	_weiche()
	bunker.anker["rampe"] = self


## Höhe des Bodens an der Stelle z.
func _boden(z: float) -> float:
	return BunkerPlan.rampe_y(z)


## Querschnitte der Rampe von unten nach oben (z-Werte im Abstand SCHRITT, beide Enden genau).
func _schnitte() -> Array[float]:
	var liste: Array[float] = []
	var z := _fuss
	while z > _kopf + 0.001:
		liste.append(z)
		z -= SCHRITT
	liste.append(_kopf)
	return liste


# --- Hülle -------------------------------------------------------------------------------------------------------

## Boden (Schalbeton), Wände und Firste (roher Fels) als je ein Netz, das der Steigung folgt.
func _huelle() -> void:
	var boden := SurfaceTool.new()
	boden.begin(Mesh.PRIMITIVE_TRIANGLES)
	boden.set_material(Stoffe.schalbeton(Color(0.36, 0.35, 0.32), 2.0))
	var fels := SurfaceTool.new()
	fels.begin(Mesh.PRIMITIVE_TRIANGLES)
	fels.set_material(Stoffe.fels(FELS))
	var z := _schnitte()
	var w0 := _x - _halb
	var w1 := _x + _halb
	for i in z.size() - 1:
		var a := z[i]
		var b := z[i + 1]
		var ya := _boden(a)
		var yb := _boden(b)
		# Boden östlich der Treppe (unter dem Gleis), die Treppe baut _treppe
		_viereck(boden, Vector3(w0 + STEG, ya, a), Vector3(w1, ya, a), Vector3(w1, yb, b), Vector3(w0 + STEG, yb, b), Vector3.UP)
		# Wände (etwas über Boden und Firste hinaus) und Firste
		_viereck(fels, Vector3(w0, ya - 0.3, a), Vector3(w0, yb - 0.3, b), Vector3(w0, yb + _h + 0.1, b), Vector3(w0, ya + _h + 0.1, a), Vector3.RIGHT)
		_viereck(fels, Vector3(w1, ya - 0.3, a), Vector3(w1, yb - 0.3, b), Vector3(w1, yb + _h + 0.1, b), Vector3(w1, ya + _h + 0.1, a), Vector3.LEFT)
		_viereck(fels, Vector3(w0, ya + _h, a), Vector3(w1, ya + _h, a), Vector3(w1, yb + _h, b), Vector3(w0, yb + _h, b), Vector3.DOWN)
	for sf: SurfaceTool in [boden, fels]:
		var mi := MeshInstance3D.new()
		mi.mesh = sf.commit()
		mi.layers = bau.ebene
		bau.wurzel.add_child(mi)


## Ein Viereck mit Normale n (die Reihenfolge der Ecken richtet sich nach n, Godot zeigt Dreiecke im Uhrzeigersinn).
static func _viereck(sf: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	var flaeche := (b - a).cross(c - a)
	var ecken: Array[Vector3] = [a, b, c, a, c, d]
	if flaeche.dot(n) > 0.0:
		ecken = [a, c, b, a, d, c]
	var echt := flaeche.normalized() * (1.0 if flaeche.dot(n) > 0.0 else -1.0)
	for p: Vector3 in ecken:
		sf.set_normal(echt)
		sf.add_vertex(p)


## Kollision: Boden und Firste als geneigte Platten je Meter, die Wände als hohe Kästen. Das Navigationsnetz wird
## daraus gebacken (die Steigung liegt unter agent_max_slope, Zombies kommen die Rampe hinauf).
func _feste_teile() -> void:
	var z := _fuss
	var stueck := 1.0
	while z > _kopf + 0.001:
		var b := maxf(z - stueck, _kopf)
		var pa := Vector3(_x, _boden(z), z)
		var pb := Vector3(_x, _boden(b), b)
		var laengs := (pa - pb).normalized()            # zeigt hangab (+z)
		var hoch := laengs.cross(Vector3.RIGHT)          # senkrecht zur Platte, nach oben
		var basis := Basis(Vector3.RIGHT, hoch, laengs)
		var mitte := (pa + pb) / 2.0
		var lang := pa.distance_to(pb) + 0.08
		bau.kollision(Transform3D(basis, mitte - hoch * 0.25), Vector3(2.0 * _halb + 1.2, 0.5, lang))
		bau.kollision(Transform3D(basis, mitte + Vector3(0, _h, 0) + hoch * 0.25), Vector3(2.0 * _halb + 1.2, 0.5, lang))
		var unten_y := minf(pa.y, pb.y) - 0.5
		var oben_y := maxf(pa.y, pb.y) + _h + 0.5
		for seite: float in [-1.0, 1.0]:
			bau.kollision(Transform3D(Basis.IDENTITY, Vector3(_x + seite * (_halb + 0.3), (unten_y + oben_y) / 2.0, (z + b) / 2.0)),
				Vector3(0.6, oben_y - unten_y, z - b + 0.05))
		z = b


# --- Treppe und Handlauf -----------------------------------------------------------------------------------------

## Treppe an der Westwand: Stufen aus Beton mit Stahlkante, wo die Rampe steil ist, sonst ein glatter Gehweg. Man läuft
## auf der geneigten Kollision des Bodens; die Stufen liegen so, dass die Schräge durch ihre Mitte geht.
func _treppe() -> void:
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	sf.set_material(Stoffe.schalbeton(Color(0.42, 0.41, 0.38), 1.4))
	var kanten := []
	var w0 := _x - _halb
	var w1 := w0 + STEG
	var z := _fuss
	while z > _kopf + 0.001:
		var b := maxf(z - STUFE, _kopf)
		var ya := _boden(z)
		var yb := _boden(b)
		if yb - ya < 0.06:
			# flach: Gehweg folgt dem Boden
			_viereck(sf, Vector3(w0, ya, z), Vector3(w1, ya, z), Vector3(w1, yb, b), Vector3(w0, yb, b), Vector3.UP)
		else:
			# Stufe: Auftritt auf der Höhe der Mitte, Setzstufe vorn (hangab)
			var y := _boden((z + b) / 2.0)
			_viereck(sf, Vector3(w0, y, z), Vector3(w1, y, z), Vector3(w1, y, b), Vector3(w0, y, b), Vector3.UP)
			var y_vor := _boden(z + STUFE / 2.0) if z < _fuss - STUFE / 2.0 else ya
			_viereck(sf, Vector3(w0, minf(y_vor, y) - 0.02, z), Vector3(w1, minf(y_vor, y) - 0.02, z), Vector3(w1, y, z), Vector3(w0, y, z), Vector3(0, 0, 1))
			_viereck(sf, Vector3(w1, y, z), Vector3(w1, y, b), Vector3(w1, ya - 0.3, b), Vector3(w1, ya - 0.3, z), Vector3.RIGHT)
			kanten.append(Transform3D(Basis.IDENTITY, Vector3((w0 + w1) / 2.0, y - 0.006, z - 0.03)))
		z = b
	var mi := MeshInstance3D.new()
	mi.mesh = sf.commit()
	mi.layers = bau.ebene
	bau.wurzel.add_child(mi)
	# Stahlkanten an den Stufen (gelb gestrichen, abgetreten)
	var kante := BoxMesh.new()
	kante.size = Vector3(STEG - 0.08, 0.025, 0.07)
	kante.material = Stoffe.metall(Color(0.55, 0.45, 0.14), 0.5, 0.6)
	if not kanten.is_empty():
		_viele(kante, kanten)
	# Handlauf an der Wand: Rohr auf Konsolen, jede 2,4 m eine
	var paare := []
	var halter := []
	var hand := 0.95
	var wand := w0 + 0.12
	var vor := Vector3(wand, _boden(_fuss) + hand, _fuss - 0.3)
	z = _fuss - 0.3
	while z > _kopf + 0.3:
		var b := maxf(z - 0.8, _kopf + 0.3)
		var p := Vector3(wand, _boden(b) + hand, b)
		paare.append([vor, p])
		vor = p
		z = b
	z = _fuss - 1.0
	while z > _kopf + 0.5:
		var p := Vector3(wand, _boden(z) + hand, z)
		halter.append([p, p + Vector3(-0.12, 0, 0)])
		z -= 2.4
	_staebe(paare, 0.024, Stoffe.metall(Color(0.6, 0.48, 0.16), 0.45, 0.7), 8)
	_staebe(halter, 0.014, Stoffe.metall(Color(0.18, 0.18, 0.18), 0.5, 0.8), 6)


# --- Ausbau: Bögen, Verzug, Lampen, Kabel ------------------------------------------------------------------------

func _ausbau() -> void:
	var boegen := []
	var decken := []
	var nasen := {"felsnase_1": [], "felsnase_2": [], "felsnase_3": []}
	var kabel := []
	var skala := Vector3((2.0 * _halb - 0.24) / 4.72, (_h - 0.12) / 3.6, 1.0)
	var feld := 2.6
	var felder := int(round((_fuss - _kopf) / feld))
	feld = (_fuss - _kopf) / felder
	var fels := {"fels": Stoffe.fels(FELS)}
	for i in felder + 1:
		var z := clampf(_fuss - i * feld, _kopf + 0.15, _fuss - 0.15)
		boegen.append(_lage(Vector3(_x, _boden(z), z), 0.0, skala))
		if i == felder:
			break
		var m := _fuss - (i + 0.5) * feld
		var ya := _boden(m + feld / 2.0)
		var yb := _boden(m - feld / 2.0)
		var neigung := atan2(yb - ya, feld)
		# Verzug unter der Firste, geneigt wie die Rampe
		decken.append(Transform3D(Basis(Vector3.RIGHT, neigung).scaled_local(Vector3((2.0 * _halb - 0.3) / 4.5, 1.0, feld / 2.4 * 1.05)),
			Vector3(_x, _boden(m) + _h - 0.2, m)))
		# Felsnasen nur an der Ostwand (im Westen läuft die Treppe)
		if _zufall.randf() < 0.75:
			var art: String = ["felsnase_1", "felsnase_2", "felsnase_3"][_zufall.randi() % 3]
			var masz := Vector3(minf(1.0, (feld - 0.3) / {"felsnase_1": 2.6, "felsnase_2": 3.6, "felsnase_3": 1.5}[art]), minf(1.0, (_h - 0.2) / 3.6),
				_zufall.randf_range(0.6, 0.95))
			(nasen[art] as Array).append(Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)).scaled_local(masz),
				Vector3(_x + _halb - 0.02, _boden(m) - 0.1, m)))
		# Grubenlampen an der Firste über der Treppe, jede zweite Lücke
		if i % 2 == 0:
			licht.kaefiglampe(Vector3(_x - _halb * 0.55, _boden(m) + _h - 0.55, m), 1.6, 7.5, _zufall.randf() < 0.15, true, GLUT)
	_viele_req("stahlbogen", boegen, {}, true)
	_viele_req("verzug", decken)
	for art: String in nasen:
		_viele_req(art, nasen[art], fels)
	# Kabel an der Firste entlang (hängt zwischen den Bögen durch), dazu zwei Rohre an der Ostwand
	var z := _fuss
	while z > _kopf + 0.01:
		var b := maxf(z - feld, _kopf)
		kabel.append_array(_seil(Vector3(_x - _halb * 0.55, _boden(z) + _h - 0.42, z), Vector3(_x - _halb * 0.55, _boden(b) + _h - 0.42, b), 0.12, 4))
		z = b
	_staebe(kabel, 0.014, Stoffe.farbe(Color(0.04, 0.04, 0.04), 0.7), 4)
	var rohre := []
	for hoehe: float in [_h - 0.9, _h - 1.25]:
		var vor := Vector3(_x + _halb - 0.22, _boden(_fuss) + hoehe, _fuss)
		z = _fuss
		while z > _kopf + 0.01:
			var b := maxf(z - 1.0, _kopf)
			var p := Vector3(_x + _halb - 0.22, _boden(b) + hoehe, b)
			rohre.append([vor, p])
			vor = p
			z = b
	_staebe(rohre, 0.07, _rohr_stoff, 8)


# --- Zahnstange --------------------------------------------------------------------------------------------------

## Leiterzahnstange in der Gleismitte, Stück für Stück entlang des Gleises zur Zeche (Bahnnetz: Abzweig „zeche“).
func _zahnstange() -> void:
	var netz: Bahnnetz = bunker.anker.bahnnetz
	var gleis := netz.abzweig("zeche")
	if gleis < 0:
		return
	var a: Dictionary = netz.abzweige[gleis - 1]
	var k: Curve3D = a.kurve
	var zahn: Vector2 = a.zahn
	var lagen := []
	var s := zahn.x + 1.0
	while s < zahn.y:
		lagen.append(_gleislage(k, s))
		s += 2.0
	_viele_req("zahnstange", lagen)


## Lage eines Stücks im Gleis bei s: +z entlang der Kurve, x waagrecht, y senkrecht zur Neigung.
static func _gleislage(k: Curve3D, s: float) -> Transform3D:
	var p := k.sample_baked(s)
	var z := (k.sample_baked(s + 0.5) - k.sample_baked(maxf(s - 0.5, 0.0))).normalized()
	var x := Vector3.UP.cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z), p)


# --- Portale: Schilder und Signale -------------------------------------------------------------------------------

func _portale() -> void:
	var fuss := Vector3(_x, 0, _fuss)
	# unten (in der Brecherhalle, über der Öffnung): Name und Steigung
	_schild("ZAHNRADRAMPE · ZECHE ↑", fuss + Vector3(0, _h + 1.35, 0.06), Vector3(0, 0, 1), 0.0075, SCHRIFT, "schablone")
	_schild("STEIGUNG 43 %\nNUR MIT ZAHNRAD", fuss + Vector3(0, _h + 0.5, 0.06), Vector3(0, 0, 1), 0.003, WARNUNG, "email")
	# Signal am Fuß (östlich des Gleises, schaut in die Brecherhalle)
	_signal(Vector3(_x + 1.75, 0, _fuss + 1.6), 0.0)
	# (das Signal oben steht in der Wagenhalle neben dem Schott: Wagenhalle._rampe)
	# in der Rampe: Kilometertafeln mit der Höhe (alle 4 m Höhe), Bodenschrift am Fuß
	for hoehe: float in [4.0, 8.0]:
		var z := _z_bei(hoehe)
		_schild("+%d m" % int(hoehe), Vector3(_x + _halb - 0.04, hoehe + 1.8, z), Vector3.LEFT, 0.007, SCHRIFT, "schablone")


## Weiche „zeche“ in der Brecherhalle: Wo der Ring nach Osten biegt, läuft das Gleis zur Zeche gerade nach Norden weiter.
## Bock mit Hebel und Laterne westlich des Gleises.
func _weiche() -> void:
	_in("brecherhalle")
	var netz: Bahnnetz = bunker.anker.bahnnetz
	var gleis := netz.abzweig("zeche")
	var spitze := BunkerPlan.rampengleis()[0]
	var bock := spitze + Vector3(-1.6, 0, 0.5)
	_req("weichenbock", bock, 0.0)
	var weiche := Weiche.new()
	bunker.add_child(weiche)
	weiche.global_position = bock
	weiche.einrichten(bunker, netz, gleis, spitze, Vector3(0, 0, -1), bau.ebene)
	bunker.anker["weiche_zeche"] = weiche
	_schild("ZECHE ↑", bock + Vector3(0.1, 0.02, 1.0), Vector3(0, 1, 0), 0.0045, Color(0.75, 0.6, 0.12, 0.8), "schablone").rotation = Vector3(-PI / 2.0, 0, 0)
	_in("rampe")


## Das Schott oben in der Wagenhalle: Die Signale zeigen rot, bis es offen ist (Fuhrpark verbindet es).
func schott_verbinden(s: Schott) -> void:
	signal_stellen(s.offen)
	s.geoeffnet.connect(_schott_auf)


func _schott_auf(_s: Schott) -> void:
	signal_stellen(true)


## z, an dem der Boden die Höhe y hat (Rampe steigt nach Norden).
func _z_bei(y: float) -> float:
	var a := _fuss
	var b := _kopf
	for i in 30:
		var m := (a + b) / 2.0
		if _boden(m) < y:
			a = m
		else:
			b = m
	return (a + b) / 2.0


## Rampensignal: rot = Schott oben geschlossen, grün = Fahrt frei. Die Lichter schaltet Rampe.signal_stellen.
func _signal(fuss: Vector3, drehung: float) -> void:
	var rot := Stoffe.leucht(Color(1.0, 0.18, 0.1), 2.4)
	var gruen := Stoffe.leucht(Color(0.3, 1.0, 0.45), 0.15)
	_req("rampensignal", fuss, drehung, {"leucht-rot": rot, "leucht-gruen": gruen}, true, Vector3.ONE, AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 2.4, 0.4)))
	signale.append({"rot": rot, "gruen": gruen})


## Stellt alle Rampensignale: frei = das Schott oben ist offen.
func signal_stellen(frei: bool) -> void:
	for s in signale:
		(s.rot as StandardMaterial3D).emission_energy_multiplier = 0.15 if frei else 2.4
		(s.gruen as StandardMaterial3D).emission_energy_multiplier = 2.4 if frei else 0.15
