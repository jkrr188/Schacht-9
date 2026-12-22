class_name Krater
extends Grubenbau
## Der Kristallkrater in der Mitte der Grube: eine runde Kaverne, 36 m weit und 14 m tief, aus der die Resonanzkristalle
## kommen. Das Bild ist ein einziger Fels aus Blender (blender/bunker/grube.py, Modell „krater“, dazu Adern, Förderinsel
## und Mutterader); Kollision und Wegenetz entstehen hier aus Quadern nach denselben Maßen (BunkerPlan.KRATER_*, STEG_*).
##
## Vom Podest am Zugang (Westen, Stollen vom Stimmlabor) schraubt sich der Steg im Uhrzeigersinn die Wand hinab bis zum
## Grund mit der Mutterader. In der Mitte steht die Förderinsel, eine Hängebrücke führt von ihr zum Steg. Im Norden,
## Osten und Süden ragen Balkone der Schachthalle, der Kaue und des Reaktors in den Krater: Von dort sieht man hinein,
## hinüber kommt man nur mit der Seilbahn (Nord – Insel – Süd).
## Winkel in Grad ab Westen über Süden (BunkerPlan.krater_punkt).

const SEGMENT := 7.5         ## Grad je Quader des Stegs
const WAND_SEGMENT := 2.5    ## Grad je Quader der Kraterwand
const BALKON_TIEFE := 3.8    ## so weit ragen die Balkone in den Krater
const DECKE := 11.5          ## bis hier reichen die Quader der Wand (über der Kuppel)
## Öffnungen in der Kraterwand: Winkel, Breite, Höhe (wie in grube.py)
const OEFFNUNGEN := [[0.0, 4.2, 3.6], [90.0, 5.6, 3.8], [180.0, 4.2, 3.6], [270.0, 5.6, 3.8]]

var _m: Vector3
var _radius: float
var _innen: float


func alles() -> void:
	_in("krater")
	_m = BunkerPlan.krater_mitte()
	_radius = BunkerPlan.krater_radius()
	_innen = _radius - BunkerPlan.STEG_BREITE
	_fels()
	_grund_und_steg()
	_wand_ringsum()
	_insel()
	_balkone()
	_seilbahn()
	_licht()
	_kleinkram()
	_tagebau()


# --- Bild --------------------------------------------------------------------------------------------------------

func _fels() -> void:
	var ader := Stoffe.kristall(KRISTALL, 2.2)
	Stoffe.boden = -BunkerPlan.KRATER_TIEFE   # Dreck sammelt sich am Grund, nicht auf Höhe der Etage
	var fels := Stoffe.fels(Color(0.27, 0.26, 0.25))
	Stoffe.boden = NAN
	_req("krater", _m, 0.0, {"fels": fels}, false)
	_req("krater_adern", _m, 0.0, {"leucht-ader": ader, "leucht-kristall": ader}, false)
	_req("foerderinsel", _m, 0.0, {"leucht-kristall": Stoffe.kristall(KRISTALL, 2.6)}, false)
	# Die Mutterader am Grund, nordöstlich der Insel: der größte Kristall der Grube, sein Schein füllt den Krater
	var ader_ort := BunkerPlan.krater_punkt(228.0, 10.2, -BunkerPlan.KRATER_TIEFE)
	# eigener Stoff: Im Finale (quest/mutterader.gd) färbt er sich mit den Phasen und verlischt am Ende
	var ader_stoff: StandardMaterial3D = Stoffe.kristall(Color(0.45, 0.9, 1.0), 3.4).duplicate()
	_req("mutterader", ader_ort, 40.0, {"leucht-kristall": ader_stoff}, false)
	bunker.anker["mutterader_stoff"] = ader_stoff
	bau.kollision(Transform3D(Basis(Vector3.UP, deg_to_rad(40.0)), ader_ort + Vector3(0, 1.6, 0)), Vector3(4.6, 3.2, 3.6))
	bunker.anker["mutterader"] = ader_ort


# --- Kollision und Wegenetz ----------------------------------------------------------------------------------------

## Grund (eine Platte) und der Steg: je SEGMENT ein schräger Quader für die Lauffläche, darunter massiver Fels.
func _grund_und_steg() -> void:
	var tiefe := BunkerPlan.KRATER_TIEFE
	bau.kollision(Transform3D(Basis.IDENTITY, _m + Vector3(0, -tiefe - 0.5, 0)), Vector3(2.0 * _radius + 2.0, 1.0, 2.0 * _radius + 2.0))
	var w := BunkerPlan.KLIPPE
	while w < BunkerPlan.STEG_UNTEN - 0.01:
		var w1 := minf(w + SEGMENT, BunkerPlan.STEG_UNTEN)
		_stegstueck(w, w1)
		w = w1


func _stegstueck(w0: float, w1: float) -> void:
	var wm := (w0 + w1) / 2.0
	var y0 := BunkerPlan.steg_hoehe(w0)
	var y1 := BunkerPlan.steg_hoehe(w1)
	var breite := BunkerPlan.STEG_BREITE + 0.9          # reicht in die Wand hinein
	var mitte_r := _innen + breite / 2.0
	var a := deg_to_rad(wm)
	var tang := Vector3(sin(a), 0, cos(a))              # Richtung wachsender Winkel
	var aussen := Vector3(-cos(a), 0, sin(a))
	var sehne := 2.0 * (_innen + breite) * sin(deg_to_rad((w1 - w0) / 2.0)) + 0.06
	var bogen := deg_to_rad(w1 - w0) * mitte_r
	var steigung := atan2(y1 - y0, bogen)
	var x := (tang * cos(steigung) + Vector3.UP * sin(steigung)).normalized()
	var y := aussen.cross(x).normalized()
	if y.y < 0.0:
		y = -y
	var basis := Basis(x, y, x.cross(y).normalized())
	var dicke := 0.5
	var ort := _m + aussen * mitte_r + Vector3(0, (y0 + y1) / 2.0, 0) - y * (dicke / 2.0)
	bau.kollision(Transform3D(basis, ort), Vector3(sehne / cos(steigung), dicke, breite))
	# Fels darunter bis zum Grund (hält die Wand unter dem Steg dicht)
	var unten := minf(y0, y1) - 0.3
	var hoch := unten + BunkerPlan.KRATER_TIEFE
	if hoch > 0.3:
		var gerade := Basis(tang, Vector3.UP, tang.cross(Vector3.UP).normalized())
		bau.kollision(Transform3D(gerade, _m + aussen * mitte_r + Vector3(0, unten - hoch / 2.0, 0)), Vector3(sehne, hoch, breite))


## Die Kraterwand als Kranz hoher Quader; an den Öffnungen bleibt die Mündung frei (darüber ein Sturz).
func _wand_ringsum() -> void:
	var w := BunkerPlan.KLIPPE
	while w < BunkerPlan.KLIPPE + 360.0 - 0.01:
		var wm := w + WAND_SEGMENT / 2.0
		var a := deg_to_rad(wm)
		var aussen := Vector3(-cos(a), 0, sin(a))
		var tang := Vector3(sin(a), 0, cos(a))
		var basis := Basis(tang, Vector3.UP, tang.cross(Vector3.UP).normalized())
		var r := _wandradius(wm) + 0.75
		var sehne := 2.0 * (r + 0.6) * sin(deg_to_rad(WAND_SEGMENT / 2.0)) + 0.05
		var unten := minf(BunkerPlan.steg_hoehe(w), BunkerPlan.steg_hoehe(w + WAND_SEGMENT)) - 0.4
		var frei := _oeffnung(wm)
		if frei > 0.0:
			unten = frei
		var hoch := DECKE - unten
		bau.kollision(Transform3D(basis, _m + aussen * r + Vector3(0, unten + hoch / 2.0, 0)), Vector3(sehne, hoch, 1.2))
		w += WAND_SEGMENT
	# Deckel über der Kuppel (damit nichts hinausfliegt und das Wegenetz oben geschlossen ist). Er endet bündig unter dem
	# Boden der Zeche (ETAGE_HOEHE): Wetterwarte und Fernmeldezentrale liegen zum Teil über dem Krater.
	var dicke := BunkerPlan.ETAGE_HOEHE - DECKE
	bau.kollision(Transform3D(Basis.IDENTITY, _m + Vector3(0, DECKE + dicke / 2.0, 0)), Vector3(2.0 * _radius + 3.0, dicke, 2.0 * _radius + 3.0))


## Höhe der Öffnung bei diesem Winkel (0 = keine).
func _oeffnung(w: float) -> float:
	for o: Array in OEFFNUNGEN:
		var halb := rad_to_deg(atan(float(o[1]) / 2.0 / _radius))
		if absf(wrapf(w - float(o[0]), -180.0, 180.0)) < halb:
			return o[2]
	return 0.0


## Radius der Wand: an den Öffnungen eben (Ebene der Stollenmündung), dazwischen rund (wie grube.py).
func _wandradius(w: float) -> float:
	var beste := 999.0
	var halb_beste := 0.0
	for o: Array in OEFFNUNGEN:
		var halb := rad_to_deg(atan(float(o[1]) / 2.0 / _radius))
		var d := absf(wrapf(w - float(o[0]), -180.0, 180.0))
		if d - halb < beste - halb_beste:
			beste = d
			halb_beste = halb
	var eben := _radius / cos(deg_to_rad(minf(beste, halb_beste + 3.0)))
	var t := clampf((beste - halb_beste - 3.0) / 9.0, 0.0, 1.0)
	return lerpf(eben, _radius, t * t * (3.0 - 2.0 * t))


# --- Förderinsel und Hängebrücke -----------------------------------------------------------------------------------

func _insel() -> void:
	var oben := BunkerPlan.INSEL_Y
	var hoch := oben + BunkerPlan.KRATER_TIEFE
	var kante := BunkerPlan.INSEL_RADIUS * 2.0 * cos(PI / 8.0)       # Achteck aus zwei Quadern
	for dreh: float in [0.0, 45.0]:
		bau.kollision(Transform3D(Basis(Vector3.UP, deg_to_rad(dreh)), _m + Vector3(0, oben - hoch / 2.0, 0)), Vector3(kante, hoch, kante * tan(PI / 8.0)))
		bau.kollision(Transform3D(Basis(Vector3.UP, deg_to_rad(dreh + 90.0)), _m + Vector3(0, oben - hoch / 2.0, 0)), Vector3(kante, hoch, kante * tan(PI / 8.0)))
	# Hängebrücke zum Steg: drei gerade Stücke folgen dem Durchhang
	var w := BunkerPlan.BRUECKE_WINKEL
	var a := BunkerPlan.krater_punkt(w, BunkerPlan.INSEL_RADIUS - 0.15, oben)
	var b := BunkerPlan.krater_punkt(w, _innen + 0.15, BunkerPlan.steg_hoehe(w))
	var richtung := (b - a) * Vector3(1, 0, 1)
	var gier := atan2(richtung.x, richtung.z)
	var modell := _req("haengebruecke", a, rad_to_deg(gier), {}, false)
	if modell:
		modell.scale = Vector3(1.0, 1.0, richtung.length() / 10.7)
	var laenge := richtung.length()
	var fall := a.y - b.y
	var vor := a
	for i in range(1, 4):
		var u := i / 3.0
		var p := a + richtung * u - Vector3(0, fall * u + 0.45 * 4.0 * u * (1.0 - u), 0)
		_brueckenstueck(vor, p, gier)
		vor = p
	# Geländerseile der Brücke halten nur den Spieler (Zombies bleiben auf dem Wegenetz)
	var quer := Vector3(cos(gier), 0, -sin(gier))
	for seite: float in [-1.0, 1.0]:
		_sperre(Transform3D(Basis(Vector3.UP, gier), (a + b) / 2.0 + quer * seite * 0.95 + Vector3(0, 0.6, 0)), Vector3(0.1, 2.6, laenge))
	bunker.anker["bruecke_insel"] = a
	bunker.anker["bruecke_steg"] = b
	# Geländer am Rand der Plattform (Lücken an der Brücke und an den Seilbahnstegen Nord und Süd)
	var rand := BunkerPlan.INSEL_RADIUS - 0.25
	var gelaender := Stoffe.metall(Color(0.3, 0.2, 0.12), 0.7, 0.6)
	var paare := []
	var n := 28
	for i in n:
		var w0 := i * 360.0 / n
		var w1 := (i + 1) * 360.0 / n
		var wm := (w0 + w1) / 2.0
		if absf(wm - 180.0) < 14.0 or absf(wrapf(wm - w, -180.0, 180.0)) < 13.0 or absf(wrapf(wm - 90.0, -180.0, 180.0)) < 13.0 or absf(wrapf(wm - 270.0, -180.0, 180.0)) < 13.0:
			continue
		var p0 := BunkerPlan.krater_punkt(w0, rand, oben)
		var p1 := BunkerPlan.krater_punkt(w1, rand, oben)
		paare.append([p0, p0 + Vector3(0, 1.05, 0)])
		paare.append([p1, p1 + Vector3(0, 1.05, 0)])
		paare.append([p0 + Vector3(0, 1.05, 0), p1 + Vector3(0, 1.05, 0)])
		paare.append([p0 + Vector3(0, 0.55, 0), p1 + Vector3(0, 0.55, 0)])
		var am := deg_to_rad(wm)
		var tang := Vector3(sin(am), 0, cos(am))
		_sperre(Transform3D(Basis(tang, Vector3.UP, tang.cross(Vector3.UP)), (p0 + p1) / 2.0 + Vector3(0, 1.3, 0)), Vector3(p0.distance_to(p1) + 0.1, 2.6, 0.12))
	_staebe(paare, 0.028, gelaender, 6)


func _brueckenstueck(a: Vector3, b: Vector3, gier: float) -> void:
	var d := b - a
	var steigung := atan2(d.y, Vector2(d.x, d.z).length())
	var basis := Basis(Vector3.UP, gier) * Basis(Vector3.RIGHT, -steigung)
	bau.kollision(Transform3D(basis, (a + b) / 2.0 - basis.y * 0.1), Vector3(1.8, 0.2, d.length() + 0.05))


# --- Balkone und Seilbahn ------------------------------------------------------------------------------------------

## Stahlbalkone an den Mündungen im Süden, Osten und Norden: Riffelblech auf Kragträgern, Geländer, dahinter der Abgrund.
func _balkone() -> void:
	var blech := Stoffe.riffelblech(Color(0.2, 0.2, 0.2))
	var traeger := Stoffe.metall(Color(0.26, 0.17, 0.11), 0.7, 0.6)
	var streben := []
	for o: Array in OEFFNUNGEN.slice(1):
		var w: float = o[0]
		var breite: float = float(o[1]) + 1.6
		var a := deg_to_rad(w)
		var aussen := Vector3(-cos(a), 0, sin(a))
		var tang := Vector3(sin(a), 0, cos(a))
		var basis := Basis(tang, Vector3.UP, tang.cross(Vector3.UP))
		var mitte := _m + aussen * (_radius - BALKON_TIEFE / 2.0)
		var platte := bau.block(mitte + Vector3(0, -0.11, 0), Vector3(breite, 0.2, BALKON_TIEFE + 0.3), blech, false)
		platte.basis = basis
		bau.kollision(Transform3D(basis, mitte + Vector3(0, -0.15, 0)), Vector3(breite, 0.3, BALKON_TIEFE + 0.3))
		var vorn := _m + aussen * (_radius - BALKON_TIEFE)
		for seite: float in [-1.0, 1.0]:
			var ecke := vorn + tang * seite * (breite / 2.0 - 0.15)
			streben.append([ecke + Vector3(0, -0.25, 0), ecke + aussen * (BALKON_TIEFE + 0.1) + Vector3(0, -3.4, 0)])
			streben.append([ecke + Vector3(0, -0.25, 0), ecke + aussen * (BALKON_TIEFE + 0.1) + Vector3(0, -0.25, 0)])
			# Geländer an den Seiten, mit Sperre
			var hinten := ecke + aussen * BALKON_TIEFE
			_gelaender(ecke, hinten - aussen * 0.3, false)
			_sperre(Transform3D(basis, (ecke + hinten) / 2.0 + Vector3(0, 1.5, 0)), Vector3(0.14, 3.0, BALKON_TIEFE))
			bau.kollision(Transform3D(basis, (ecke + hinten) / 2.0 + Vector3(0, 0.55, 0)), Vector3(0.1, 1.1, BALKON_TIEFE))
		if w == 180.0:
			_oststeg(vorn, breite)
			bunker.anker["balkon_180"] = mitte
			continue
		_gelaender(vorn - tang * (breite / 2.0 - 0.15), vorn + tang * (breite / 2.0 - 0.15), false)
		_sperre(Transform3D(basis, vorn + Vector3(0, 1.5, 0)), Vector3(breite, 3.0, 0.14))
		bau.kollision(Transform3D(basis, vorn + Vector3(0, 0.55, 0)), Vector3(breite, 1.1, 0.1))
		bunker.anker["balkon_%d" % int(w)] = mitte
	_staebe(streben, 0.07, traeger, 6)
	# Podest am Zugang: Geländer zur Klippe hin (dort bricht der Steg 14 m ab)
	var k0 := BunkerPlan.krater_punkt(BunkerPlan.KLIPPE + 0.6, _innen + 0.2, 0)
	var k1 := BunkerPlan.krater_punkt(BunkerPlan.KLIPPE + 0.6, _radius - 0.2, 0)
	_gelaender(k0, k1, true)


## Feste Teile der Seilbahn (die Gondel und ihre Fahrt: fahrzeuge/seilbahn.gd): Masten auf dem Nord- und Südbalkon
## und auf der Insel, Tragseile dazwischen, an jeder Station ein Fahrstand mit Hebel, Meldelampe und Glocke.
func _seilbahn() -> void:
	var nord := _m + Vector3(0, 0, -(_radius - BALKON_TIEFE + 0.9))
	var sued := _m + Vector3(0, 0, _radius - BALKON_TIEFE + 0.9)
	var insel := _m + Vector3(0, BunkerPlan.INSEL_Y, 0)
	_req("seilbahnmast", nord, 0.0, {}, false)
	_req("seilbahnmast", sued, 180.0, {}, false)
	_req("seilbahnmast", insel, 0.0, {}, false, Vector3(1, Seilbahn.SEIL_INSEL / Seilbahn.SEIL_RAND, 1))
	for fuss: Vector3 in [nord, sued, insel]:
		bau.kollision(Transform3D(Basis.IDENTITY, fuss + Vector3(0, 1.8, 0)), Vector3(0.5, 3.6, 0.5))
	var seil := Stoffe.metall(Color(0.12, 0.12, 0.12), 0.5, 0.8)
	var paare := []
	var laenge := nord.distance_to(Vector3(insel.x, nord.y, insel.z)) + sued.distance_to(Vector3(insel.x, sued.y, insel.z))
	var teile := 28
	for x: float in [-Seilbahn.SEIL_X, Seilbahn.SEIL_X]:
		var vor := Seilbahn.seil(nord, insel, sued, 0.0, x)
		for i in range(1, teile + 1):
			var p := Seilbahn.seil(nord, insel, sued, laenge * i / teile, x)
			paare.append([vor, p])
			vor = p
	_staebe(paare, 0.022, seil, 5)
	# Fahrstände: auf den Balkonen neben dem Platz der Gondel, auf der Insel östlich von ihr
	var signal_licht := Stoffe.leucht(Color(1.0, 0.75, 0.2), 1.6)
	var pulte: Array[Vector3] = [nord + Vector3(2.35, 0, 0.3), insel + Vector3(2.35, 0, -1.5), sued + Vector3(2.35, 0, -0.3)]
	for i in pulte.size():
		_req("seilbahnpult", pulte[i], 0.0, {"leucht-signal": signal_licht})
		_schild("SEILBAHN\n" + ["NORD", "INSEL", "SÜD"][i], pulte[i] + Vector3(0.115, 0.3, 0), Vector3(1, 0, 0), 0.0016, Color(0.1, 0.08, 0.05, 0.9))
	bunker.anker["seilbahn_nord"] = nord
	bunker.anker["seilbahn_sued"] = sued
	bunker.anker["seilbahn_insel"] = insel
	bunker.anker["seilbahn_pulte"] = pulte


# --- Licht ---------------------------------------------------------------------------------------------------------

## Der Krater leuchtet aus sich selbst: die Mutterader am Grund, Drusen am Steg. Dazu eine Kette Grubenlampen an der
## Wand über dem Steg (am Netz) und ein Akku-Scheinwerfer auf dem Ostbalkon, der auf die Mutterader zeigt.
func _licht() -> void:
	var tiefe := BunkerPlan.KRATER_TIEFE
	var ader: Vector3 = bunker.anker.mutterader
	_schein(ader + Vector3(0, 3.2, 0), Color(0.4, 0.88, 1.0), 6.0, 26.0)
	_schein(ader + Vector3(0, 0.8, 0), Color(0.3, 0.75, 1.0), 2.5, 12.0)
	_schein(_m + Vector3(0, -tiefe + 4.0, 0) + Vector3(5.5, 0, 3.0), KRISTALL, 1.6, 11.0)
	_schein(_m + Vector3(0, -7.0, 0) + Vector3(-5.0, 0, -3.5), KRISTALL, 1.4, 10.0)
	# Drusen am Steg: abwechselnd an der Wand und an der Kante, jede mit kleinem Schein
	var winkel := [22.0, 58.0, 104.0, 141.0, 166.0, 203.0, 239.0, 262.0, 291.0, 322.0]
	for i in winkel.size():
		var w: float = winkel[i]
		var a := deg_to_rad(w)
		if i % 2 == 0:
			var p := BunkerPlan.steg_punkt(w, 1.0) + Vector3(0, 1.1 + (i % 3) * 0.5, 0)
			# Vorderseite (+z) zur Kratermitte
			# aus diesen Drusen bricht man Rohkristalle (schicht/druse.gd)
			_druse(p, rad_to_deg(atan2(cos(a), -sin(a))), 1.0 + (i % 3) * 0.3, 1.1, 6.5)
		else:
			_kristall("kristall_1" if i % 4 == 1 else "kristall_2", BunkerPlan.steg_punkt(w, 0.92), w * 3.0, 0.9, KRISTALL, 1.0, 6.0)
	# Grund: Drusen zwischen den Adern
	for p: Array in [[35.0, 11.5, "kristall_3"], [120.0, 12.5, "kristall_2"], [160.0, 8.0, "kristall_3"], [285.0, 11.0, "kristall_2"],
			[320.0, 8.5, "kristall_1"], [75.0, 7.5, "kristall_1"], [250.0, 13.2, "kristall_1"]]:
		var ort := BunkerPlan.krater_punkt(p[0], p[1], -tiefe)
		_kristall(p[2], ort, float(p[0]) * 2.0, 1.0, KRISTALL, 1.3 if p[2] == "kristall_3" else 0.0, 8.0)
		if p[2] == "kristall_3":
			bau.kollision(Transform3D(Basis.IDENTITY, ort + Vector3(0, 0.7, 0)), Vector3(1.3, 1.4, 1.3))
	# Lampenkette über dem Steg
	var kabel := []
	var vor := Vector3.INF
	var w := 4.0
	while w < BunkerPlan.STEG_UNTEN - 6.0:
		var p := BunkerPlan.krater_punkt(w, _wandradius(w) - 0.25, BunkerPlan.steg_hoehe(w) + 2.7)
		if _oeffnung(w) == 0.0 or w < 20.0:
			if int(w / 12.0) % 2 == 0:
				licht.kaefiglampe(p, 1.3, 6.5, int(w) % 5 == 0, true, GLUT)
			if vor != Vector3.INF:
				kabel.append_array(_seil(vor, p, 0.25, 4))
			vor = p
		else:
			vor = Vector3.INF
		w += 12.0
	_staebe(kabel, 0.014, Stoffe.farbe(Color(0.04, 0.04, 0.04), 0.7), 4)
	# Scheinwerfer auf dem Ostbalkon
	var ost: Vector3 = bunker.anker.balkon_180
	licht.scheinwerfer(ost + Vector3(-1.2, 0, 1.3), ader + Vector3(0, 2.0, 0), 11.0, true)
	# Kuppel: ein kaltes Restlicht von oben, damit man die Höhe ahnt
	_schein(_m + Vector3(0, 7.5, 0), Color(0.25, 0.4, 0.55), 0.9, 22.0)


func _kleinkram() -> void:
	var oben := BunkerPlan.INSEL_Y
	# Auf der Insel: Kiste mit der Sicherung, Loren-Kübel, ein Schild für alle, die es bis hierher schaffen
	var kiste := _m + Vector3(-2.2, oben, 1.6)
	_req("kiste_stahl", kiste, 24.0)
	bunker.sicherung_auslegen(kiste + Vector3(0, 0.62, 0), 20.0)
	_req("fass", _m + Vector3(3.1, oben, -2.7), 0.0)
	_schild("FÖRDERINSEL", _m + Vector3(0, oben + 2.2, 0.27), Vector3(0, 0, 1), 0.006, Color(0.9, 0.82, 0.5, 0.85), "schablone")
	_schild("MUTTERADER ↓ 13 m", _m + Vector3(0, oben + 1.85, 0.27), Vector3(0, 0, 1), 0.0034, Color(0.5, 0.9, 1.0, 0.85))
	# Am Podest: Warnung und ein Wegweiser
	var podest := BunkerPlan.krater_punkt(0.0, _radius - 0.05, 0)
	_schild("KRISTALLKRATER", podest + Vector3(0.03, 3.0, -3.6), Vector3(1, 0, 0), 0.008, Color(0.5, 0.9, 1.0, 0.8))
	_schild("STEG NUR EINZELN BETRETEN.\nNICHT IN DIE ADER SEHEN.", podest + Vector3(0.03, 2.2, -3.6), Vector3(1, 0, 0), 0.0032, Color(0.9, 0.3, 0.2, 0.85), "email")


## Die Kaue erhält einen zweiten Fußweg über die Tiefe. Das Schott am Balkon
## öffnet erst, wenn beide Enden freigespielt sind (auch im Run).
func _oststeg(vorn: Vector3, breite: float) -> void:
	# Ein ebenes Widerlager überdeckt den achteckigen Inselrand vor der Steigung.
	var a := _m + Vector3(BunkerPlan.INSEL_RADIUS + 1.0, BunkerPlan.INSEL_Y, 0)
	bau.block(a + Vector3(-1.1, -0.15, 0), Vector3(2.4, 0.3, 2.8), Stoffe.riffelblech(Color("43372b")))
	var b := vorn + Vector3.RIGHT * 0.7
	var d := b - a
	var basis := Basis(Vector3.BACK, atan2(d.y, d.x))
	var deck := bau.block((a+b)*0.5 - basis.y*0.1, Vector3(d.length(), 0.2, 2.8), Stoffe.riffelblech(Color("43372b")), false)
	deck.basis = basis
	bau.kollision(deck.transform, (deck.mesh as BoxMesh).size)
	for seite: float in [-1, 1]:
		var rand := Vector3.BACK * seite * 1.36
		_gelaender(a + rand + Vector3.LEFT * 1.5, b + rand, false)
		_sperre(Transform3D(basis, (a+b)*0.5 + rand + Vector3.UP + Vector3.LEFT * 0.75), Vector3(d.length() + 1.5, 2.6, 0.14))
		var streifen := bau.block((a+b)*0.5 + rand * 0.88 + Vector3.UP * 0.015, Vector3(d.length(), 0.025, 0.06), Stoffe.leucht(GLUT, 1.2), false)
		streifen.basis = basis
		_gelaender(vorn + rand, vorn + Vector3.BACK * seite * breite * 0.5)
	bunker.anker["oststeg"] = vorn
	_leuchtkasten("OSTSTEG   /   KAUE", vorn + Vector3.UP * 3.25, Vector3.LEFT, 3.1, GLUT)


## Der neue Abbau führt von der Westkante durch die Quarantäne über drei Sohlen.
## Alle Maße sind relativ zum Krater. Dieselben Platten tragen Spieler und Navigation.
func _tagebau() -> void:
	var bernstein := Color("ff9c36")
	var fels := Stoffe.fels(Color("423831"))
	var guss := Stoffe.riffelblech(Color("4a4640"))
	var markierung := Stoffe.leucht(bernstein, 1.6)
	for p: Vector3 in [Vector3(-11.8, 0, -3.2), Vector3(-10, -2.6, -10.2), Vector3(0, -5.3, -10.8)]:
		var breite := 6.0 if p.x != 0 else 7.0
		bau.block(_m + p - Vector3.UP * 0.6, Vector3(breite, 1.2, 5.2), fels)
		bau.block(_m + p - Vector3.UP * 0.1, Vector3(breite + 0.1, 0.22, 5.3), guss)
		for s: float in [-1, 1]:
			var fuss := _m + p + Vector3(2.15*s, 0, 1.84)
			var h := 14.0 + p.y
			bau.block(fuss - Vector3.UP * h/2.0, Vector3(0.46,h,0.46), _stahl)
			bau.block(fuss + Vector3.UP*0.42, Vector3(0.16,0.84,0.16), markierung, false)
		_schein(_m + p + Vector3.UP*2.7, bernstein, 1.45, 7)
	bau.block(_m + Vector3(-13.5,-0.15,-0.6), Vector3(4.4,0.3,2.7),guss)
	_schraege(Vector3(-10.8,0,-5.7),Vector3(-10.8,-2.6,-10.0),3.0)
	_schraege(Vector3(-7.1,-2.6,-10.7),Vector3(-3.4,-5.3,-10.7),3.2)
	# Am Rand kann man auf den tieferen Steg abspringen. Der Rundweg darunter bleibt frei.
	bau.block(_m+Vector3(0,-5.43,-14.5),Vector3(3.2,0.26,3.0),guss)
	_leuchtkasten("↓   ABSPRUNG",_m+Vector3(1.33,-4.32,-14.65),Vector3.BACK,1.9,bernstein,0.3)
	# Quarantänefenster mit Gegenlicht und Silhouetten.
	var glas := _m + Vector3(-13.5,0,-4.1)
	bau.block(glas + Vector3.UP*1.95,Vector3(0.2,3.9,4.7),Stoffe.leucht(Color("971807"),1.8))
	var schatten := Stoffe.farbe(Color("131214"),0.94)
	for i in 4:
		var wurzel := Node3D.new()
		wurzel.position = glas + Vector3(0.28,0.18,i*0.98-1.42)
		wurzel.rotation.y = PI/2
		wurzel.scale = Vector3.ONE*(0.91+0.07*(i%3))
		bunker.add_child(wurzel)
		var figur := Spuk.new()
		figur.ebene = bau.ebene
		figur._figur(wurzel,schatten,0.18)
		figur.free()
		wurzel.get_node("arm1").rotation.z = 2.45 - i*0.22
	bau.block(glas + Vector3(0.5,1.9,0), Vector3(0.06,3.8,4.8), Stoffe.glas(Color(0.41,0.38,0.32,0.36)))
	for i in 5:
		bau.block(glas + Vector3(0.6,1.9,i*1.2-2.4),Vector3(0.16,3.8,0.11),_dunkel,false)
	_leuchtkasten("QUARANTÄNE   /   09",glas+Vector3(0.65,3.37,0),Vector3.RIGHT,4.7,bernstein)
	# Abgerissene Förderbrücke und verkeilte Lok hoch im Schacht.
	var wrack := _m + Vector3(-6,4.8,4.8)
	var lok := _req("grubenlok",wrack,65,{},false)
	lok.rotate_z(-0.49)
	var ketten := []
	for s: float in [-1,1]:
		var punkt := wrack + Vector3(1.7*s,1.1,-s)
		ketten.append([punkt,punkt+Vector3(s,6,0)])
	_staebe(ketten,0.052,_stahl,6)
	_leuchtkasten("0 9",_m+Vector3(0,5.4,14),Vector3.FORWARD,6.6,bernstein,3.1)
	for i in 8:
		var w := 46.0 + i*11.0
		_kristall("kristall_2",BunkerPlan.krater_punkt(w,16.9,BunkerPlan.steg_hoehe(w)),w,1.9+0.6*(i%3),bernstein)
	_schein(wrack,bernstein,2.7,11)
	_req("gabelstapler",_m+Vector3(-11.8,-2.6,-11.4),55,{},false,Vector3.ONE*0.77)
	_kristall("kristall_2",_m+Vector3(2.6,-5.3,-8.9),35,1.3,bernstein)
	bunker.anker["quarantaene"] = glas + Vector3.RIGHT*2


func _schraege(a: Vector3, b: Vector3, breit: float) -> void:
	var delta := b-a
	var quer := delta.cross(Vector3.UP).normalized()
	var basis := Basis(delta.normalized(),quer.cross(delta).normalized(),quer)
	var masse := Vector3(delta.length()+0.16,0.24,breit)
	var deck := bau.block(_m+(a+b)*0.5-basis.y*0.12,masse,Stoffe.riffelblech(Color("5a5146")),false)
	deck.basis = basis
	bau.kollision(deck.transform,masse)
	for s: float in [-1,1]:
		var k := quer*(breit*0.5-0.1)*s
		_gelaender(_m+a+k,_m+b+k,false)
