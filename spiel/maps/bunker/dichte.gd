class_name Dichte
extends Einrichtung
## Dichte der unteren zwei Etagen: füllt die großen Räume mit Gruppen aus Regalgassen, Kistenstapeln, Maschinen,
## Schaltschränken, Rohrbündeln, Trennwänden und mehr, passend zum Bereich (THEMEN). So entstehen enge Zonen mit
## kurzen Sichtlinien neben offenen Flächen. Läuft als Letztes: Alles, was schon steht, bleibt, wo es ist.
##
## Platzregeln (_passt): Eine Gruppe steht bündig an einer Wand oder mindestens GASSE davon entfernt, hält GASSE
## Abstand zu allem Festen und lässt frei, was man erreichen muss: Durchgänge, Kaufpunkte, Einstiege der Zombies,
## Leitlinien, Lagepläne, Lampen, Schilder und den Förderschacht. Lücken sind damit entweder zu oder breit genug für
## das Navigationsnetz, niemand kann sich einmauern. Die Wahl ist je Raum fest gewürfelt (Saat aus dem Raumnamen).
## Orte in echten Metern. Eine neue Gruppe: Eintrag in GRUPPEN, Bauer in _bauen, Name in die THEMEN.

## freier Streifen um jede Gruppe (Laufweg, auch für das Navigationsnetz mit 0,5 m Radius)
const GASSE := 1.5
## Abstand zur Wand, wenn eine Gruppe bündig steht (vor dem Sockel)
const RAND := 0.14
## so viel Grundfläche eines Raums belegen die neuen Gruppen höchstens
const ANTEIL := 0.24
const VERSUCHE := 2500
const GRUPPE := &"dichte_gruppen"

## Grundfläche (Breite x, Tiefe z) und ob die Gruppe auch frei im Raum stehen darf. Die Rückseite (-z) zeigt zur Wand.
const GRUPPEN := {
	"regale2": [3.6, 3.4, true], "regale3": [6.2, 3.4, true], "akten2": [3.6, 3.4, true], "akten3": [6.2, 3.4, true],
	"waffenregale": [3.6, 3.4, true], "kisten": [3.5, 2.6, true], "faesser": [2.2, 1.6, true], "saecke": [3.2, 0.8, true],
	"gitterbox": [2.6, 2.6, true], "maschine": [3.0, 2.0, true], "schaltschraenke": [3.7, 0.75, false],
	"rohre": [1.3, 1.3, true], "trennwand": [3.9, 2.7, true], "betten": [3.3, 2.4, false], "tische": [2.6, 2.7, true],
	"server": [2.6, 1.3, true], "tank": [3.4, 1.6, true], "pult": [2.8, 1.3, true],
	"stapel": [1.2, 1.2, true], "fasspaar": [1.5, 0.8, true], "spinde": [1.3, 0.56, false],
}

## Kleines, das in die Lücken passt (zweiter Durchgang, in jedem Bereich)
const KLEIN := ["stapel", "stapel", "fasspaar", "spinde", "rohre", "saecke", "faesser"]

## Was in welchem Bereich steht (mehrfach genannt = häufiger). Dazu die Hauptfarbe der Maschinen und Tanks.
const THEMEN := {
	BunkerPlan.EINGANG: [["kisten", "saecke", "saecke", "faesser", "rohre", "gitterbox"], Color(0.3, 0.3, 0.28)],
	BunkerPlan.WERKSTATT: [["maschine", "regale2", "gitterbox", "faesser", "schaltschraenke", "kisten"], Color(0.2, 0.32, 0.36)],
	BunkerPlan.LAGER: [["regale3", "regale3", "regale2", "kisten", "kisten", "gitterbox", "faesser"], Color(0.3, 0.3, 0.28)],
	BunkerPlan.LABOR: [["trennwand", "schaltschraenke", "tank", "rohre", "server", "kisten", "pult"], Color(0.62, 0.66, 0.66)],
	BunkerPlan.REAKTOR: [["maschine", "maschine", "tank", "rohre", "rohre", "schaltschraenke", "kisten", "saecke", "gitterbox"], Color(0.36, 0.3, 0.14)],
	BunkerPlan.GENERATOR: [["maschine", "schaltschraenke", "rohre", "tank", "faesser", "kisten", "gitterbox"], Color(0.42, 0.2, 0.12)],
	BunkerPlan.KANTINE: [["tische", "tische", "trennwand", "kisten", "faesser", "saecke"], Color(0.4, 0.4, 0.36)],
	BunkerPlan.KRANKENSTATION: [["betten", "betten", "trennwand", "schaltschraenke", "kisten", "tank"], Color(0.7, 0.74, 0.72)],
	BunkerPlan.UNTERKUENFTE: [["trennwand", "kisten", "saecke", "tische", "faesser"], Color(0.3, 0.34, 0.3)],
	BunkerPlan.PUMPWERK: [["tank", "tank", "rohre", "rohre", "maschine", "faesser", "schaltschraenke", "gitterbox"], Color(0.14, 0.3, 0.4)],
	BunkerPlan.HAENGEBANK: [["kisten", "saecke", "faesser", "gitterbox", "rohre"], Color(0.3, 0.3, 0.28)],
	BunkerPlan.LEITSTAND: [["pult", "pult", "server", "trennwand", "akten2", "schaltschraenke"], Color(0.2, 0.3, 0.26)],
	BunkerPlan.ARCHIV: [["akten3", "akten3", "akten2", "kisten", "trennwand"], Color(0.3, 0.28, 0.24)],
	BunkerPlan.FUNK: [["server", "server", "pult", "trennwand", "schaltschraenke", "rohre", "kisten"], Color(0.18, 0.22, 0.3)],
	BunkerPlan.LUEFTUNG: [["maschine", "maschine", "rohre", "rohre", "tank", "schaltschraenke", "gitterbox"], Color(0.34, 0.36, 0.34)],
	BunkerPlan.WAFFENKAMMER: [["waffenregale", "waffenregale", "gitterbox", "kisten", "saecke"], Color(0.22, 0.25, 0.18)],
}

## Räume, die bleiben, wie sie sind: von Hand gebaut, zu klein oder (Schachthalle) Startplatz mit Korb und allen Leitlinien
const OHNE := ["eingang", "schleuse", "geheimkammer", "ruestkammer", "anzugraum", "kueche"]

var gruppen := 0            ## so viele Gruppen stehen (für den Test)
var _wuerfel := RandomNumberGenerator.new()
var _o := Vector3.ZERO      ## Mitte der Gruppe am Boden
var _b := Basis.IDENTITY
var _winkel := 0.0
var _h := 4.0               ## Höhe des Raums
var _farbe := Color(0.3, 0.3, 0.3)
var _lampen: Array[Vector3] = []
var _schilder: Array[Vector3] = []
var _punkte: Array[Vector3] = []
var _dinge: Array[Vector3] = []


func alles() -> void:
	_blech = Stoffe.metall(Color(0.34, 0.36, 0.36), 0.5, 0.8)
	_dunkel = Stoffe.metall(Color(0.1, 0.1, 0.1), 0.6, 0.7)
	for l in bunker.find_children("*", "Light3D", true, false):
		_lampen.append((l as Node3D).global_position)
	for s in bunker.find_children("*", "Label3D", true, false):
		_schilder.append((s as Node3D).global_position)
	for k in bunker.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE):
		_punkte.append((k as Node3D).global_position)
	for d in bunker.get_tree().get_nodes_in_group(Schiessding.GRUPPE):
		_dinge.append((d as Node3D).global_position)
	for i in BunkerPlan.RAEUME.size():
		var raum: Dictionary = BunkerPlan.RAEUME[i]
		if raum.etage >= BunkerPlan.CHEFETAGE or raum.get("gang", false) or raum.name in OHNE or not THEMEN.has(raum.bereich):
			continue
		_fuellen(i, raum)


# --- Platz suchen --------------------------------------------------------------------------------

func _fuellen(index: int, raum: Dictionary) -> void:
	var r: Rect2 = raum.rechteck
	var y: float = raum.y
	_h = raum.hoehe
	_wuerfel.seed = String(raum.name).hash()
	bau.ebene = Bunker.ebene_von(raum.bereich)
	var thema: Array = THEMEN[raum.bereich]
	_farbe = thema[1]
	var voll := _festes(r, y)
	var frei: Array[Rect2] = []
	var kreise: Array[Vector3] = []   # x, z, Radius
	_freihalten(index, raum, frei, kreise)
	var ziel := r.get_area() * ANTEIL
	var belegt := 0.0
	for v in voll:
		belegt += v.get_area()
	var zahl := {}
	var hoechstens := 1 + int(r.get_area() / 200.0)
	for durchgang in 2:
		var auswahl: Array = thema[0] if durchgang == 0 else KLEIN
		for versuch in VERSUCHE:
			if belegt >= ziel:
				break
			var name: String = auswahl[_wuerfel.randi() % auswahl.size()]
			if durchgang == 0 and zahl.get(name, 0) >= hoechstens + (1 if name == auswahl[0] else 0):
				continue
			var g: Array = GRUPPEN[name]
			var an_wand: bool = not g[2] or _wuerfel.randf() < 0.6
			var seite := _wuerfel.randi() % 4   # 0 Nord, 1 West, 2 Süd, 3 Ost: dorthin zeigt die Rückseite
			var quer := seite % 2 == 1
			var b: float = g[1] if quer else g[0]
			var t: float = g[0] if quer else g[1]
			var mitte := Vector2(_wuerfel.randf_range(r.position.x + RAND + b / 2.0, r.end.x - RAND - b / 2.0),
				_wuerfel.randf_range(r.position.y + RAND + t / 2.0, r.end.y - RAND - t / 2.0))
			if an_wand:
				match seite:
					0: mitte.y = r.position.y + RAND + t / 2.0
					1: mitte.x = r.position.x + RAND + b / 2.0
					2: mitte.y = r.end.y - RAND - t / 2.0
					3: mitte.x = r.end.x - RAND - b / 2.0
			var feld := Rect2(mitte - Vector2(b, t) / 2.0, Vector2(b, t))
			if not _passt(feld, r, voll, frei, kreise):
				continue
			_o = Vector3(mitte.x, y, mitte.y)
			_winkel = seite * 90.0
			_b = Basis(Vector3.UP, deg_to_rad(_winkel))
			_bauen(name)
			var marke := Node3D.new()
			marke.position = _o
			marke.set_meta("feld", feld)
			marke.set_meta("art", name)
			marke.add_to_group(GRUPPE)
			bunker.add_child(marke)
			voll.append(feld)
			belegt += feld.get_area()
			zahl[name] = zahl.get(name, 0) + 1
			gruppen += 1
	if OS.has_environment("S9_DICHTE"):
		print("DICHTE %s %.0f m2: %.1f %% %s" % [raum.name, r.get_area(), belegt / r.get_area() * 100.0, zahl])


## Grundrisse von allem Festen, das im Raum auf dem Boden steht (Wände liegen außerhalb und zählen nicht).
func _festes(r: Rect2, y: float) -> Array[Rect2]:
	var liste: Array[Rect2] = []
	for h: Dictionary in bau.hindernisse:
		var x: Transform3D = h.xform
		var g: Vector3 = h.groesse
		if x.origin.y - g.y / 2.0 > y + 2.3 or x.origin.y + g.y / 2.0 < y + 0.1:
			continue
		if not r.grow(-0.01).has_point(Vector2(x.origin.x, x.origin.z)):
			continue
		var bx := absf(x.basis.x.x) * g.x + absf(x.basis.z.x) * g.z
		var bz := absf(x.basis.x.z) * g.x + absf(x.basis.z.z) * g.z
		liste.append(Rect2(x.origin.x - bx / 2.0, x.origin.z - bz / 2.0, bx, bz))
	return liste


## Sammelt, was frei bleiben muss: Felder (Durchgänge, Leitlinien) und Kreise (x, z, Radius).
func _freihalten(index: int, raum: Dictionary, frei: Array[Rect2], kreise: Array[Vector3]) -> void:
	var r: Rect2 = raum.rechteck
	var y: float = raum.y
	var etage: int = raum.etage
	var nah := r.grow(1.0)
	for seite in BunkerPlan.seiten(r):
		for d in BunkerPlan.durchgaenge(index, seite):
			var n: Vector3 = seite.normale
			var a := BunkerPlan.punkt(seite, d.von - 0.7)
			var e := BunkerPlan.punkt(seite, d.bis + 0.7) - n * 4.2
			frei.append(Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(e.x, e.z)))
	for l: Dictionary in Leitsystem.LINIEN:
		if int(l.etage) != etage:
			continue
		var weg: Array = l.weg
		for i in range(0, weg.size() - 2, 2):
			var feld := Rect2(Vector2(weg[i], weg[i + 1]), Vector2.ZERO).expand(Vector2(weg[i + 2], weg[i + 3])).grow(1.3)
			if feld.intersects(r):
				frei.append(feld)
	for p: Dictionary in Leitsystem.PLAENE:
		if int(p.etage) == etage and nah.has_point(Vector2(p.ort.x, p.ort.z)):
			kreise.append(Vector3(p.ort.x, p.ort.z, 2.6))
	for e: Dictionary in BunkerPlan.EINSTIEGE:
		if BunkerPlan.etage_von(e.ort.y) == etage and nah.has_point(Vector2(e.ort.x, e.ort.z)):
			kreise.append(Vector3(e.ort.x, e.ort.z, 3.2))
	for ort in _punkte:
		if _hier(ort, nah, y, 4.0):
			kreise.append(Vector3(ort.x, ort.z, 2.1))
	for ort in _dinge:
		if _hier(ort, nah, y, 4.0):
			kreise.append(Vector3(ort.x, ort.z, 0.8))
	for ort in _lampen:
		if _hier(ort, nah, y, 3.0):
			kreise.append(Vector3(ort.x, ort.z, 0.9))
	for ort in _schilder:
		if _hier(ort, nah, y, 2.7):
			kreise.append(Vector3(ort.x, ort.z, 1.1))
	for platz: Dictionary in BunkerPlan.PLAETZE.values():
		if etage == 0:
			kreise.append(Vector3(platz.ort.x, platz.ort.z, 3.4))
	if etage < BunkerPlan.CHEFETAGE:
		kreise.append(Vector3(BunkerPlan.SCHACHT.x, BunkerPlan.SCHACHT.z, 5.2))
	if etage == 0:
		var start := BunkerPlan.strecken(BunkerPlan.START_ROH)
		kreise.append(Vector3(start.x, start.z, 3.5))


func _hier(ort: Vector3, r: Rect2, y: float, bis: float) -> bool:
	return ort.y > y - 0.5 and ort.y < y + bis and r.has_point(Vector2(ort.x, ort.z))


func _passt(feld: Rect2, r: Rect2, voll: Array[Rect2], frei: Array[Rect2], kreise: Array[Vector3]) -> bool:
	if not r.grow(-RAND + 0.01).encloses(feld):
		return false
	for abstand in [feld.position.x - r.position.x, r.end.x - feld.end.x, feld.position.y - r.position.y, r.end.y - feld.end.y]:
		if abstand > RAND + 0.02 and abstand < GASSE:
			return false
	var weit := feld.grow(GASSE)
	for v in voll:
		if weit.intersects(v):
			return false
	for f in frei:
		if feld.intersects(f):
			return false
	for k in kreise:
		var p := Vector2(clampf(k.x, feld.position.x, feld.end.x), clampf(k.y, feld.position.y, feld.end.y))
		if p.distance_to(Vector2(k.x, k.y)) < k.z:
			return false
	return true


# --- Bausteine -----------------------------------------------------------------------------------

func _q(p: Vector3, g: Vector3, stoff: Material, schatten := false, dreh := 0.0) -> MeshInstance3D:
	return bau.block(_o + _b * p, g, stoff, false, _winkel + dreh, schatten)


func _fest(p: Vector3, g: Vector3) -> void:
	bau.kollision(Transform3D(_b, _o + _b * p), g)


## Zylinder: stehend oder (liegend) entlang der x-Achse der Gruppe.
func _zyl(p: Vector3, radius: float, laenge: float, stoff: Material, liegend := false, schatten := false) -> void:
	var n := bau.zylinder(_o + _b * p, radius, laenge, stoff, Vector3.UP, false, 12)
	if liegend:
		n.basis = _b * Basis(Vector3.BACK, PI / 2.0)
	if not schatten:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _leuchtstoff(farbe: Color, energie := 2.0) -> Material:
	return Stoffe.leucht(farbe, energie)


func _bauen(name: String) -> void:
	match name:
		"regale2": _regale(2, "kisten")
		"regale3": _regale(3, "kisten")
		"akten2": _regale(2, "akten")
		"akten3": _regale(3, "akten")
		"waffenregale": _regale(2, "waffen")
		"kisten": _kisten()
		"faesser": _faesser()
		"saecke": _saecke()
		"gitterbox": _gitterbox()
		"maschine": _maschine()
		"schaltschraenke": _schaltschraenke()
		"rohre": _rohre()
		"trennwand": _trennwand()
		"betten": _betten()
		"tische": _tische()
		"server": _server()
		"tank": _tank_liegend()
		"pult": _pult()
		"stapel": _stapel()
		"fasspaar": _fasspaar()
		"spinde": _spindpaar()


## Regalreihen mit Gassen dazwischen (1,6 m): Man sieht nicht, was in der nächsten Gasse steht.
func _regale(reihen: int, art: String) -> void:
	var hoch := 3.0 if _h >= 3.8 else 2.3
	var boeden := [0.14, 1.08, 2.02, 2.96] if hoch > 2.5 else [0.14, 1.08, 2.02]
	var pfosten := Stoffe.metall(Color(0.12, 0.2, 0.36) if art == "kisten" else Color(0.2, 0.21, 0.2), 0.55, 0.6)
	var boden := Stoffe.metall(Color(0.3, 0.3, 0.29), 0.6, 0.6)
	var breite := reihen * 1.0 + (reihen - 1) * 1.6
	for i in reihen:
		var x := -breite / 2.0 + 0.5 + i * 2.6
		for px in [-0.46, 0.46]:
			for pz in [-1.66, 1.66]:
				_q(Vector3(x + px, hoch / 2.0, pz), Vector3(0.08, hoch, 0.08), pfosten, true)
		for by in boeden:
			_q(Vector3(x, by, 0), Vector3(1.0, 0.05, 3.4), boden, true)
		_fest(Vector3(x, hoch / 2.0, 0), Vector3(1.0, hoch, 3.4))
		for e in boeden.size() - 1:
			_ladung(art, Vector3(x, boeden[e] + 0.025, 0))


func _ladung(art: String, fuss: Vector3) -> void:
	var z := -1.5
	while z < 1.2:
		var lang := _wuerfel.randf_range(0.5, 0.95)
		if _wuerfel.randf() < 0.82:
			var mitte := fuss + Vector3(_wuerfel.randf_range(-0.06, 0.06), 0, z + lang / 2.0)
			var dreh := _wuerfel.randf_range(-5.0, 5.0)
			match art:
				"akten":
					var grau := _wuerfel.randf_range(0.0, 0.12)
					var hoehe := _wuerfel.randf_range(0.3, 0.72)
					_q(mitte + Vector3(0, hoehe / 2.0, 0), Vector3(0.78, hoehe, lang - 0.06), Stoffe.farbe(Color(0.42 + grau, 0.37 + grau, 0.28 + grau), 0.9), false, dreh)
					_q(mitte + Vector3(0.392, hoehe / 2.0, 0), Vector3(0.01, 0.12, lang * 0.5), Stoffe.farbe(Color(0.85, 0.83, 0.75), 0.8), false, dreh)
				"waffen":
					var oliv := _wuerfel.randf() < 0.6
					var hoehe := 0.26 if oliv else 0.4
					_q(mitte + Vector3(0, hoehe / 2.0, 0), Vector3(0.8, hoehe, lang - 0.06), Stoffe.farbe(Color(0.2, 0.24, 0.15) if oliv else Color(0.1, 0.1, 0.1), 0.8), false, dreh)
					_q(mitte + Vector3(0.402, hoehe / 2.0, 0), Vector3(0.01, 0.08, 0.22), Stoffe.farbe(Color(0.75, 0.6, 0.12), 0.6), false, dreh)
				_:
					var holz := _wuerfel.randf() < 0.55
					var hoehe := _wuerfel.randf_range(0.38, 0.78)
					_q(mitte + Vector3(0, hoehe / 2.0, 0), Vector3(0.8, hoehe, lang - 0.06), Stoffe.holz(Color(0.4, 0.3, 0.19)) if holz else Stoffe.farbe(Color(0.26, 0.3, 0.33), 0.8), true, dreh)
		z += lang + 0.04


## Kistenstapel auf engem Raum, verschieden hoch: Deckung und Sichtschutz.
func _kisten() -> void:
	var holz := Stoffe.holz(Color(0.42, 0.31, 0.2))
	var oliv := Stoffe.farbe(Color(0.2, 0.24, 0.15), 0.8)
	var kante := Stoffe.farbe(Color(0.16, 0.12, 0.08), 0.9)
	for platz in [Vector2(-1.18, -0.7), Vector2(0.0, -0.72), Vector2(1.18, -0.7), Vector2(-0.6, 0.62), Vector2(0.62, 0.66)]:
		var hoch := 1 + _wuerfel.randi() % 3
		if platz.y > 0.0:
			hoch = mini(hoch, 2)
		var stoff: Material = holz if _wuerfel.randf() < 0.65 else oliv
		for e in hoch:
			var dreh := _wuerfel.randf_range(-7.0, 7.0)
			var mitte := Vector3(platz.x, 0.38 + e * 0.76, platz.y)
			_q(mitte, Vector3(1.08, 0.74, 1.08), stoff, true, dreh)
			_q(mitte + Vector3(0, 0.33, 0), Vector3(1.11, 0.07, 1.11), kante, false, dreh)
			_q(mitte + Vector3(0, -0.33, 0), Vector3(1.11, 0.07, 1.11), kante, false, dreh)
		_fest(Vector3(platz.x, hoch * 0.38, platz.y), Vector3(1.14, hoch * 0.76, 1.14))


## Fässer dicht an dicht, eines liegt.
func _faesser() -> void:
	var farben := [Color(0.42, 0.14, 0.1), Color(0.12, 0.22, 0.38), Color(0.22, 0.26, 0.16), Color(0.6, 0.48, 0.1)]
	var ring := Stoffe.metall(Color(0.14, 0.14, 0.14), 0.6, 0.7)
	for i in 5:
		var p := Vector3(-0.72 + (i % 3) * 0.72, 0.48, -0.38 + (i / 3) * 0.74)
		var stoff := Stoffe.metall(farben[_wuerfel.randi() % farben.size()], 0.6, 0.5)
		_zyl(p, 0.32, 0.96, stoff, false, true)
		_zyl(p + Vector3(0, 0.2, 0), 0.335, 0.04, ring)
		_zyl(p + Vector3(0, -0.2, 0), 0.335, 0.04, ring)
	_zyl(Vector3(0.6, 0.32, 0.42), 0.32, 0.96, Stoffe.metall(farben[_wuerfel.randi() % farben.size()], 0.6, 0.5), true, true)
	_fest(Vector3(0, 0.5, 0), Vector3(2.15, 1.0, 1.5))


## Sandsackwall, brusthoch: Deckung, über die man schießen kann.
func _saecke() -> void:
	var sack := Stoffe.farbe(Color(0.5, 0.45, 0.33), 0.95)
	var dunkler := Stoffe.farbe(Color(0.42, 0.38, 0.28), 0.95)
	for lage in 4:
		var versatz := 0.0 if lage % 2 == 0 else 0.31
		var zahl := 5 if lage % 2 == 0 else 4
		for i in zahl:
			for reihe in ([-0.19, 0.19] if lage < 3 else [0.0]):
				_q(Vector3(-1.24 + versatz + i * 0.62, 0.13 + lage * 0.25, reihe), Vector3(0.6, 0.24, 0.36),
					sack if (i + lage) % 3 != 0 else dunkler, lage == 3, _wuerfel.randf_range(-4.0, 4.0))
	_fest(Vector3(0, 0.5, 0), Vector3(3.1, 1.0, 0.76))


## Gitterbox: abgeschlossener Käfig mit Kisten und einem Fass darin.
func _gitterbox() -> void:
	var pfosten := Stoffe.metall(Color(0.2, 0.21, 0.2), 0.5, 0.8)
	for x in [-1.24, 1.24]:
		for z in [-1.24, 1.24]:
			_q(Vector3(x, 1.2, z), Vector3(0.1, 2.4, 0.1), pfosten, true)
	for y in [0.06, 2.36]:
		for s in [-1.24, 1.24]:
			_q(Vector3(0, y, s), Vector3(2.5, 0.08, 0.08), pfosten)
			_q(Vector3(s, y, 0), Vector3(0.08, 0.08, 2.5), pfosten)
	for s in [-1.24, 1.24]:
		_q(Vector3(0, 1.2, s), Vector3(2.4, 2.24, 0.02), Stoffe.gitter())
		_q(Vector3(s, 1.2, 0), Vector3(0.02, 2.24, 2.4), Stoffe.gitter())
	_q(Vector3(0.3, 1.25, 1.27), Vector3(0.14, 0.2, 0.06), Stoffe.metall(Color(0.6, 0.5, 0.15), 0.5, 0.8))
	_q(Vector3(-0.5, 0.38, -0.5), Vector3(1.0, 0.74, 1.0), Stoffe.holz(Color(0.42, 0.31, 0.2)), false, 8.0)
	_q(Vector3(-0.45, 1.05, -0.5), Vector3(0.8, 0.56, 0.8), Stoffe.farbe(Color(0.2, 0.24, 0.15), 0.8), false, -12.0)
	_q(Vector3(0.6, 0.3, 0.45), Vector3(0.9, 0.6, 0.7), Stoffe.farbe(Color(0.26, 0.3, 0.33), 0.8), false, 20.0)
	_zyl(Vector3(0.65, 0.48, -0.6), 0.32, 0.96, Stoffe.metall(Color(0.6, 0.48, 0.1), 0.6, 0.5))
	_fest(Vector3(0, 1.2, 0), Vector3(2.56, 2.4, 2.56))


## Maschine auf Sockel mit Abluftrohr bis zur Decke und Bedienkasten.
func _maschine() -> void:
	var lack := Stoffe.metall(_farbe, 0.55, 0.6)
	var dunkler := Stoffe.metall(_farbe.darkened(0.45), 0.5, 0.7)
	_q(Vector3(0, 0.1, 0), Vector3(2.9, 0.2, 1.9), Stoffe.beton(Color(0.4, 0.4, 0.38), 0.9, 0.5), true)
	_q(Vector3(0, 0.215, 0.955), Vector3(2.9, 0.1, 0.01), Stoffe.warnstreifen())
	_q(Vector3(-0.2, 1.05, -0.1), Vector3(2.3, 1.7, 1.5), lack, true)
	_q(Vector3(-0.5, 2.15, -0.1), Vector3(1.2, 0.5, 1.0), dunkler, true)
	_zyl(Vector3(-0.5, (2.4 + _h) / 2.0, -0.1), 0.24, _h - 2.4, _blech, false, true)
	_zyl(Vector3(1.2, 0.7, 0.1), 0.38, 0.55, dunkler, true, true)
	for i in 4:
		_q(Vector3(-1.0 + i * 0.42, 1.2, 0.655), Vector3(0.3, 0.9, 0.02), dunkler)
	_q(Vector3(0.7, 1.25, 0.7), Vector3(0.6, 0.8, 0.12), _dunkel)
	var farben := [Color(0.3, 1.0, 0.4), Color(1.0, 0.7, 0.15), Color(1.0, 0.2, 0.1)]
	for i in 3:
		_q(Vector3(0.52 + i * 0.18, 1.5, 0.765), Vector3(0.08, 0.08, 0.01), _leuchtstoff(farben[(i + _wuerfel.randi() % 3) % 3], 1.8))
	_q(Vector3(0.7, 1.1, 0.765), Vector3(0.4, 0.22, 0.01), Stoffe.farbe(Color(0.78, 0.76, 0.68), 0.7))
	_fest(Vector3(0, 0.95, 0), Vector3(2.9, 1.9, 1.9))
	_fest(Vector3(-0.5, 2.15, -0.1), Vector3(1.2, 0.5, 1.0))


## Reihe Schaltschränke mit Meldeleuchten, darüber eine Kabelbahn.
func _schaltschraenke() -> void:
	var lack := Stoffe.metall(Color(0.32, 0.37, 0.34), 0.55, 0.5)
	var farben := [Color(0.3, 1.0, 0.4), Color(0.3, 1.0, 0.4), Color(1.0, 0.7, 0.15), Color(1.0, 0.2, 0.1)]
	for i in 4:
		var x := -1.35 + i * 0.9
		_q(Vector3(x, 1.05, 0), Vector3(0.88, 2.1, 0.7), lack, true)
		_q(Vector3(x, 1.05, 0.352), Vector3(0.02, 2.0, 0.01), _dunkel)
		_q(Vector3(x + 0.3, 1.1, 0.36), Vector3(0.04, 0.2, 0.03), _blech)
		for j in 2:
			_q(Vector3(x - 0.24 + j * 0.14, 1.78, 0.354), Vector3(0.07, 0.07, 0.01), _leuchtstoff(farben[_wuerfel.randi() % farben.size()], 1.6))
		_q(Vector3(x - 0.15, 1.5, 0.354), Vector3(0.36, 0.12, 0.01), Stoffe.farbe(Color(0.78, 0.76, 0.68), 0.7))
	_q(Vector3(0, 2.3, -0.05), Vector3(3.7, 0.07, 0.4), _dunkel)
	_q(Vector3(-1.6, (2.3 + _h) / 2.0, -0.05), Vector3(0.12, _h - 2.3, 0.3), _dunkel)
	_fest(Vector3(0, 1.05, 0), Vector3(3.6, 2.1, 0.7))


## Rohrbündel vom Boden bis zur Decke, mit Flanschen und Handrad: schmal, aber es bricht die Sichtlinie.
func _rohre() -> void:
	var rost := Stoffe.metall(Color(0.3, 0.27, 0.22), 0.5, 0.7)
	var farbig := Stoffe.metall(_farbe.lightened(0.1), 0.5, 0.6)
	_q(Vector3(0, 0.08, 0), Vector3(1.25, 0.16, 1.25), Stoffe.beton(Color(0.4, 0.4, 0.38), 0.9, 0.5))
	var orte := [Vector3(-0.28, 0, -0.25), Vector3(0.3, 0, -0.2), Vector3(0.0, 0, 0.32)]
	var radien := [0.22, 0.16, 0.13]
	for i in 3:
		var p: Vector3 = orte[i]
		var radius: float = radien[i]
		_zyl(p + Vector3(0, _h / 2.0, 0), radius, _h, rost if i != 1 else farbig, false, true)
		for y in [0.9, 2.5]:
			_zyl(p + Vector3(0, y + i * 0.25, 0), radius + 0.07, 0.08, _dunkel)
	_zyl(Vector3(0.0, 1.25, 0.5), 0.17, 0.04, Stoffe.farbe(Color(0.6, 0.1, 0.08), 0.6), false)
	_q(Vector3(0.0, 1.25, 0.42), Vector3(0.05, 0.05, 0.12), _dunkel)
	_q(Vector3(0.34, 1.6, -0.02), Vector3(0.16, 0.16, 0.05), Stoffe.farbe(Color(0.85, 0.83, 0.75), 0.6))
	_fest(Vector3(0, _h / 2.0, 0), Vector3(1.2, _h, 1.2))


## Trennwand über Eck mit Schreibtisch und Aktenschrank: eine Nische, in die man nicht hineinsieht.
func _trennwand() -> void:
	var wand := Stoffe.metall(Color(0.36, 0.4, 0.38), 0.7, 0.3)
	var rahmen := Stoffe.metall(Color(0.16, 0.17, 0.17), 0.5, 0.8)
	_q(Vector3(0, 1.15, -1.3), Vector3(3.9, 2.1, 0.06), wand, true)
	_q(Vector3(0, 2.23, -1.3), Vector3(3.9, 0.07, 0.1), rahmen)
	_q(Vector3(-1.91, 1.15, 0), Vector3(0.06, 2.1, 2.7), wand, true)
	_q(Vector3(-1.91, 2.23, 0), Vector3(0.1, 0.07, 2.7), rahmen)
	for x in [-1.91, 0.0, 1.91]:
		_q(Vector3(x, 1.13, -1.3), Vector3(0.1, 2.26, 0.1), rahmen)
	_q(Vector3(-1.91, 1.13, 1.31), Vector3(0.1, 2.26, 0.1), rahmen)
	_fest(Vector3(0, 1.13, -1.3), Vector3(3.9, 2.26, 0.1))
	_fest(Vector3(-1.91, 1.13, 0), Vector3(0.1, 2.26, 2.7))
	# Schreibtisch an der Rückwand, daneben der Aktenschrank
	_q(Vector3(-1.0, 0.74, -0.88), Vector3(1.7, 0.05, 0.75), Stoffe.holz(Color(0.36, 0.27, 0.18)), true)
	_q(Vector3(-1.0, 0.36, -0.88), Vector3(1.6, 0.72, 0.68), rahmen)
	_q(Vector3(-1.2, 1.0, -1.05), Vector3(0.5, 0.36, 0.06), _dunkel)
	_q(Vector3(-1.2, 1.0, -1.018), Vector3(0.44, 0.3, 0.01), _leuchtstoff(Color(0.3, 0.8, 0.5), 0.7))
	_q(Vector3(-0.55, 0.8, -0.8), Vector3(0.3, 0.04, 0.22), Stoffe.farbe(Color(0.85, 0.83, 0.75), 0.8), false, 14.0)
	_q(Vector3(0.2, 0.65, -0.95), Vector3(0.55, 1.3, 0.6), Stoffe.metall(Color(0.3, 0.32, 0.3), 0.6, 0.5), true)
	for y in [0.35, 0.75, 1.1]:
		_q(Vector3(0.2, y, -0.645), Vector3(0.2, 0.04, 0.02), _blech)
	_fest(Vector3(-0.6, 0.65, -0.9), Vector3(2.5, 1.3, 0.75))
	# umgekippter Stuhl
	_q(Vector3(-0.9, 0.22, 0.2), Vector3(0.45, 0.06, 0.45), rahmen, false, 30.0)
	_q(Vector3(-0.7, 0.24, 0.42), Vector3(0.45, 0.45, 0.05), rahmen, false, 30.0)


## Zwei Krankenbetten mit Vorhang dazwischen und Stellwand, Nachttisch, Tropf.
func _betten() -> void:
	var gestell := Stoffe.metall(Color(0.62, 0.64, 0.62), 0.5, 0.6)
	var laken := Stoffe.farbe(Color(0.72, 0.72, 0.66), 0.95)
	var vorhang := Stoffe.farbe(Color(0.36, 0.5, 0.46), 0.95)
	for s in [-1.0, 1.0]:
		var x: float = s * 0.56
		_q(Vector3(x, 0.42, 0), Vector3(0.96, 0.12, 2.05), gestell, true)
		_q(Vector3(x, 0.55, 0.03), Vector3(0.9, 0.16, 1.9), laken)
		_q(Vector3(x, 0.66, -0.72), Vector3(0.6, 0.1, 0.36), Stoffe.farbe(Color(0.8, 0.8, 0.76), 0.95))
		_q(Vector3(x, 0.6, -1.03), Vector3(0.96, 0.75, 0.04), gestell)
		for z in [-0.95, 0.95]:
			for px in [-0.44, 0.44]:
				_q(Vector3(x + px, 0.18, z), Vector3(0.05, 0.36, 0.05), gestell)
	_q(Vector3(-0.2, 0.585, 0.35), Vector3(0.5, 0.012, 0.6), Stoffe.farbe(Color(0.3, 0.05, 0.04), 0.9), false, 20.0)
	_q(Vector3(0, 1.0, 0), Vector3(0.03, 1.7, 2.2), vorhang, true)
	_q(Vector3(0, 1.9, 0), Vector3(0.05, 0.05, 2.3), gestell)
	_q(Vector3(-1.12, 1.0, 0), Vector3(0.03, 1.7, 2.2), vorhang, true)
	_q(Vector3(-1.12, 1.9, 0), Vector3(0.05, 0.05, 2.3), gestell)
	_q(Vector3(1.35, 0.35, -0.85), Vector3(0.5, 0.7, 0.5), Stoffe.metall(Color(0.7, 0.72, 0.7), 0.5, 0.4), true)
	_q(Vector3(1.3, 0.95, 0.4), Vector3(0.04, 1.9, 0.04), gestell)
	_q(Vector3(1.3, 1.7, 0.4), Vector3(0.14, 0.26, 0.06), Stoffe.glas(Color(0.8, 0.9, 0.85, 0.3)))
	_fest(Vector3(-0.03, 0.9, 0), Vector3(2.25, 1.8, 2.25))
	_fest(Vector3(1.35, 0.35, -0.85), Vector3(0.5, 0.7, 0.5))


## Kantinentisch mit Bänken, dahinter ein hochkant gestellter Tisch als Barrikade.
func _tische() -> void:
	var platte := Stoffe.farbe(Color(0.55, 0.5, 0.4), 0.6)
	var bein := Stoffe.metall(Color(0.2, 0.21, 0.2), 0.5, 0.8)
	_q(Vector3(0, 0.74, 0.3), Vector3(2.0, 0.06, 0.85), platte, true)
	for x in [-0.85, 0.85]:
		_q(Vector3(x, 0.36, 0.3), Vector3(0.06, 0.72, 0.7), bein)
	for z in [-0.42, 1.02]:
		_q(Vector3(0, 0.44, z), Vector3(1.9, 0.05, 0.32), platte)
		for x in [-0.8, 0.8]:
			_q(Vector3(x, 0.21, z), Vector3(0.05, 0.42, 0.28), bein)
	_q(Vector3(-0.4, 0.79, 0.25), Vector3(0.42, 0.03, 0.3), Stoffe.metall(Color(0.55, 0.56, 0.55), 0.4, 0.8), false, 12.0)
	_q(Vector3(0.5, 0.82, 0.4), Vector3(0.09, 0.1, 0.09), Stoffe.farbe(Color(0.8, 0.8, 0.76), 0.6))
	_q(Vector3(0, 0.5, -1.15), Vector3(2.0, 0.9, 0.07), platte, true, 4.0)
	for x in [-0.85, 0.85]:
		_q(Vector3(x, 0.5, -0.95), Vector3(0.06, 0.06, 0.4), bein, false, 4.0)
	_fest(Vector3(0, 0.4, 0.3), Vector3(2.05, 0.8, 1.8))
	_fest(Vector3(0, 0.5, -1.12), Vector3(2.1, 1.0, 0.3))


## Rechnerschränke Rücken an Rücken mit Leuchtreihen.
func _server() -> void:
	var schwarz := Stoffe.metall(Color(0.07, 0.08, 0.09), 0.5, 0.7)
	var farben := [Color(0.3, 1.0, 0.45), Color(0.3, 0.6, 1.0), Color(1.0, 0.65, 0.15)]
	for i in 3:
		var x := -0.84 + i * 0.84
		_q(Vector3(x, 1.05, 0), Vector3(0.8, 2.1, 1.24), schwarz, true)
		for s in [-1.0, 1.0]:
			for reihe in 4:
				if _wuerfel.randf() < 0.85:
					_q(Vector3(x, 0.5 + reihe * 0.4, s * 0.622), Vector3(0.56, 0.035, 0.01), _leuchtstoff(farben[_wuerfel.randi() % farben.size()], 1.3))
			_q(Vector3(x, 1.05, s * 0.624), Vector3(0.66, 1.9, 0.004), Stoffe.gitter())
	_q(Vector3(0, 2.25, 0), Vector3(2.6, 0.07, 0.4), _dunkel)
	_q(Vector3(1.1, (2.25 + _h) / 2.0, 0), Vector3(0.12, _h - 2.25, 0.3), _dunkel)
	_fest(Vector3(0, 1.05, 0), Vector3(2.5, 2.1, 1.24))


## Liegender Tank auf Sätteln mit Steigleitung zur Decke.
func _tank_liegend() -> void:
	var lack := Stoffe.metall(_farbe.lightened(0.08), 0.5, 0.6)
	_zyl(Vector3(0, 0.98, 0), 0.7, 2.9, lack, true, true)
	for x in [-1.5, 1.5]:
		_zyl(Vector3(x, 0.98, 0), 0.6, 0.12, Stoffe.metall(_farbe.darkened(0.4), 0.5, 0.7), true)
	for x in [-0.95, 0.95]:
		_q(Vector3(x, 0.22, 0), Vector3(0.3, 0.44, 1.3), Stoffe.beton(Color(0.4, 0.4, 0.38), 0.9, 0.5), true)
		_zyl(Vector3(x, 0.98, 0), 0.715, 0.1, _dunkel, true)
	_zyl(Vector3(0.4, (1.6 + _h) / 2.0, 0), 0.12, _h - 1.6, _blech, false, true)
	_q(Vector3(-0.5, 1.2, 0.69), Vector3(0.24, 0.24, 0.05), Stoffe.farbe(Color(0.85, 0.83, 0.75), 0.6))
	_q(Vector3(0.3, 0.95, 0.705), Vector3(0.7, 0.3, 0.01), Stoffe.warnstreifen())
	_fest(Vector3(0, 0.85, 0), Vector3(3.2, 1.7, 1.42))


## Bedienpult mit Schirmen und Tastenleiste.
func _pult() -> void:
	var lack := Stoffe.metall(Color(0.24, 0.27, 0.26), 0.55, 0.6)
	_q(Vector3(0, 0.4, 0.1), Vector3(2.6, 0.8, 0.95), lack, true)
	_q(Vector3(0, 0.83, 0.2), Vector3(2.66, 0.05, 0.8), _dunkel)
	_q(Vector3(0, 1.15, -0.4), Vector3(2.6, 0.66, 0.3), lack, true)
	var bild := [Color(0.25, 0.9, 0.5), Color(0.3, 0.6, 1.0), Color(1.0, 0.6, 0.15)]
	for i in 3:
		_q(Vector3(-0.85 + i * 0.85, 1.18, -0.246), Vector3(0.66, 0.42, 0.01), _leuchtstoff(bild[_wuerfel.randi() % bild.size()], 0.8) if _wuerfel.randf() < 0.75 else Stoffe.dunkel())
	for i in 9:
		_q(Vector3(-1.0 + i * 0.25, 0.862, 0.3), Vector3(0.1, 0.02, 0.1), _leuchtstoff(Color(1.0, 0.25, 0.1) if i % 4 == 0 else Color(0.9, 0.8, 0.4), 0.9))
	_fest(Vector3(0, 0.74, -0.08), Vector3(2.6, 1.48, 1.26))


## Einzelner Kistenstapel für die Lücken.
func _stapel() -> void:
	var holz := Stoffe.holz(Color(0.42, 0.31, 0.2))
	var kante := Stoffe.farbe(Color(0.16, 0.12, 0.08), 0.9)
	var hoch := 1 + _wuerfel.randi() % 3
	for e in hoch:
		var dreh := _wuerfel.randf_range(-8.0, 8.0)
		var kleiner := 1.0 - e * 0.08
		var mitte := Vector3(0, 0.38 + e * 0.76, 0)
		_q(mitte, Vector3(1.08, 0.74, 1.08) * Vector3(kleiner, 1, kleiner), holz if e != 1 else Stoffe.farbe(Color(0.2, 0.24, 0.15), 0.8), true, dreh)
		_q(mitte + Vector3(0, 0.33, 0), Vector3(1.11, 0.07, 1.11) * Vector3(kleiner, 1, kleiner), kante, false, dreh)
	_fest(Vector3(0, hoch * 0.38, 0), Vector3(1.14, hoch * 0.76, 1.14))


func _fasspaar() -> void:
	var farben := [Color(0.42, 0.14, 0.1), Color(0.12, 0.22, 0.38), Color(0.22, 0.26, 0.16), Color(0.6, 0.48, 0.1)]
	for x in [-0.36, 0.36]:
		_zyl(Vector3(x, 0.48, 0), 0.32, 0.96, Stoffe.metall(farben[_wuerfel.randi() % farben.size()], 0.6, 0.5), false, true)
		_zyl(Vector3(x, 0.68, 0), 0.335, 0.04, _dunkel)
		_zyl(Vector3(x, 0.28, 0), 0.335, 0.04, _dunkel)
	_fest(Vector3(0, 0.5, 0), Vector3(1.4, 1.0, 0.7))


## Zwei Spinde an der Wand, eine Tür steht einen Spalt offen.
func _spindpaar() -> void:
	var lack := Stoffe.metall(Color(0.3, 0.37, 0.34), 0.5, 0.6)
	_q(Vector3(0, 0.95, 0), Vector3(1.24, 1.9, 0.52), lack, true)
	_q(Vector3(0, 0.95, 0.262), Vector3(0.02, 1.86, 0.01), _dunkel)
	for x in [-0.31, 0.31]:
		_q(Vector3(x, 1.62, 0.262), Vector3(0.4, 0.1, 0.01), _dunkel)
		_q(Vector3(x + 0.2, 1.0, 0.27), Vector3(0.03, 0.12, 0.02), _blech)
	_q(Vector3(0, 1.93, 0), Vector3(1.28, 0.05, 0.56), _dunkel)
	_fest(Vector3(0, 0.95, 0), Vector3(1.24, 1.9, 0.52))
