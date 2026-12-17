class_name Koloniebau
extends Zechenbau
## Baukasten der Zechenkolonie unter Tage (doku/kolonie.md): Häuserfronten an den Felswänden der Halle, Gaslaternen,
## Lichterketten quer über die Straße, Ausbaubögen unter der Felsdecke. Die Modelle stehen in blender/bunker/kolonie.py.
## Jede Klasse dieses Ordners baut einen Teil der Kolonie, aufgerufen von Kolonie.alles().

const LATERNE := Color(1.0, 0.76, 0.42)
const NEON := Color(0.27, 0.92, 0.85)         ## Türkis von Schacht 09 (wie Klub 09 und die Börse)
const KOHLE := Color(1.0, 0.45, 0.12)        ## Glut der Leuchtschrift (Grubenbau.GLUT ist das Glühen der Grube)
## Häuser: Breite und Tiefe der Kollision (die Fronten sind 7 m breit, Stufen und Vordächer ragen nicht in die Kollision)
const HAUS := Vector3(7.0, 8.4, 0.55)
const HAUSFENSTER := {"warm": [Color(1.0, 0.7, 0.38), 1.25], "hell": [Color(1.0, 0.84, 0.6), 1.7],
	"fernseh": [Color(0.55, 0.72, 1.0), 0.9], "dunkel": [Color(0.14, 0.12, 0.1), 0.15]}

static var _stoffe := {}


## Leuchtender Stoff, je Art einmal (Fenster, Laternen, Neon teilen sich ihr Material).
static func leucht(name: String, farbe: Color, energie: float) -> StandardMaterial3D:
	var k := "%s|%s|%.2f" % [name, farbe, energie]
	if not _stoffe.has(k):
		_stoffe[k] = Stoffe.leucht(farbe, energie)
	return _stoffe[k]


## Hausfront an der Wand des aktuellen Raums (Mitte t Meter entlang der Wand). fenster: warm, hell, fernseh, dunkel.
func _haus(modell: String, seite: String, t: float, fenster := "warm") -> MeshInstance3D:
	var f: Array = HAUSFENSTER[fenster]
	var farben := {"leucht-fenster": leucht("fenster", f[0], f[1]), "leucht-auslage": leucht("auslage", Color(1.0, 0.82, 0.58), 1.6)}
	var kollision := AABB(Vector3(-HAUS.x / 2.0, 0, 0), HAUS)
	return _req(modell, _wand(seite, t), _dreh(_normale(seite)), farben, true, Vector3.ONE, kollision)


## Schrift auf der Schildleiste eines Hauses (Laden: 3,66 m hoch, Durchfahrt: 3,77 m), Messing auf Schwarz.
func _hausschild(text: String, seite: String, t: float, hoehe: float, tiefe := 0.43, groesse := 0.0062, farbe := MESSING) -> Label3D:
	var n := _normale(seite)
	return _schild(text, _wand(seite, t, hoehe) + n * tiefe, n, groesse, farbe, "messing")


## Gaslaterne mit warmem Licht am Netz (Kopf in 4 m Höhe).
func _laterne(fuss: Vector3, energie := 3.4, weite := 13.0, schatten := false, flackert := false) -> void:
	var glas := leucht("laterne", LATERNE, 3.0)
	_req("gaslaterne", fuss, fposmod(fuss.x * 13.0 + fuss.z * 7.0, 60.0), {"leucht-laterne": glas}, true, Vector3.ONE,
		AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 4.2, 0.4)))
	_lampe(fuss + Vector3(0, 3.95, 0), energie, weite, flackert, schatten, LATERNE, glas)


## Fülllicht hoch unter dem Fels (ohne Schatten, am Netz, ein Rest glimmt auch ohne Strom): hellt Straßen und Höfe auf.
func _fuell(ort: Vector3, energie := 0.7, weite := 18.0, farbe := Color(1.0, 0.74, 0.5)) -> void:
	var l := _glimmen(ort, farbe, energie, weite, null, 0.25)
	l.set_meta("fuell", true)


## Lichterkette von a nach b mit Durchhang: Kabel und Birnen ohne eigenes Licht (jede vierte bunt).
func _lichterkette(a: Vector3, b: Vector3, durchhang := 0.8) -> void:
	var paare := _seil(a, b, durchhang, maxi(4, int(a.distance_to(b) / 0.8)))
	var warm := []
	var bunt := [[], [], []]
	for i in range(1, paare.size()):
		var lage := Transform3D(Basis.IDENTITY, paare[i][0])
		if i % 4 == 0:
			bunt[(i / 4) % 3].append(lage)
		else:
			warm.append(lage)
	_staebe(paare, 0.011, Stoffe.farbe(Color(0.03, 0.03, 0.03), 0.8), 4)
	_viele_req("boerse_birne", warm, {"leucht-kette": leucht("kette", Color(1.0, 0.72, 0.38), 2.6)})
	var farben := [Color(0.95, 0.2, 0.12), NEON, Color(1.0, 0.62, 0.15)]
	for i in 3:
		if not bunt[i].is_empty():
			_viele_req("boerse_birne", bunt[i], {"leucht-kette": leucht("kette", farben[i], 2.4)})


## Ausbaubogen aus Stahl unter der Felsdecke quer über den Raum (Grubenausbau: Kappe mit zwei Stempeln an den Wänden),
## bei z (bzw. x, wenn laengs_x) im aktuellen Raum. Darunter hängen Kabel.
func _ausbau(t: float, laengs_x := false) -> void:
	var h: float = _raum.hoehe
	var stahl := Stoffe.metall(Color(0.16, 0.16, 0.15), 0.6, 0.7)
	var breite := _r.size.y if laengs_x else _r.size.x
	var mitte := Vector3(_r.position.x + t, _y, _r.get_center().y) if laengs_x else Vector3(_r.get_center().x, _y, _r.position.y + t)
	var quer := Vector3(0, 0, 1) if laengs_x else Vector3(1, 0, 0)
	var dreh := 90.0 if laengs_x else 0.0
	bau.block(mitte + Vector3(0, h - 0.55, 0), Vector3(breite, 0.3, 0.2), stahl, false, dreh, true)
	for s: float in [-1.0, 1.0]:
		var aussen := mitte + quer * s * (breite / 2.0 - 0.15)
		bau.block(aussen + Vector3(0, h - 1.6, 0) - quer * s * 0.6, Vector3(1.9, 0.22, 0.18), stahl, false, dreh + s * 35.0, false)
		bau.block(aussen + Vector3(0, h - 1.5, 0), Vector3(0.2, 2.0, 0.2), stahl, false, dreh, false)
		for k in 3:
			bau.block(mitte + quer * s * (breite / 2.0 - 2.0 - k * 2.3) + Vector3(0, h - 0.72, 0), Vector3(0.05, 0.04, 0.3), stahl, false, dreh, false)
	# Kabelbündel unter der Kappe
	var kabel := Stoffe.farbe(Color(0.05, 0.05, 0.05), 0.7)
	for k in 3:
		var a := mitte - quer * (breite / 2.0 - 0.3) + Vector3(0, h - 0.78 - k * 0.07, 0.06 * k)
		var b := mitte + quer * (breite / 2.0 - 0.3) + Vector3(0, h - 0.78 - k * 0.07, 0.06 * k)
		_staebe(_seil(a, b, 0.25 + k * 0.08, 10), 0.018, kabel, 5)


## Leuchtschrift (Neon, ohne Kasten) mit etwas Licht davor. ort = Mitte auf der Wand.
func _neonschrift(text: String, ort: Vector3, normale: Vector3, groesse: float, farbe := NEON, licht_an := true) -> Label3D:
	var s := _schild(text, ort + normale * 0.06, normale, groesse, Color(farbe, 1.0), "druck")
	s.shaded = false
	s.modulate = Color(farbe.lightened(0.35), 1.0)
	s.outline_size = 18
	s.outline_modulate = Color(farbe, 0.55)
	if licht_an:
		_glimmen(ort + normale * 0.9, farbe, 0.9, 5.0)
	return s


## Die Felswände der Halle bekommen Felsnasen in der Höhe über den Häusern (nur Bild, keine Kollision).
func _felsnasen(seite: String, anzahl: int, hoehe: float) -> void:
	var n := _normale(seite)
	var lang := _r.size.y if seite in ["w", "o"] else _r.size.x
	for i in anzahl:
		var t := (i + 0.5) * lang / anzahl + _zufall.randf_range(-1.0, 1.0)
		var ort := _wand(seite, t, hoehe + _zufall.randf_range(-0.3, 0.9)) + n * 0.1
		var m := _req("felsnase_%d" % (1 + i % 3), ort, _dreh(n) + _zufall.randf_range(-20, 20), {}, false,
			Vector3.ONE * _zufall.randf_range(0.8, 1.3))
		if m:
			m.position = ort
