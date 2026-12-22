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
const DURCHFAHRT := Vector3(4.2, 3.2, 0.0)   ## Toreinfahrt der hausdurchfahrt (blender/bunker/kolonie.py), bleibt begehbar
const HAUSFENSTER := {"warm": [Color(1.0, 0.7, 0.38), 1.25], "hell": [Color(1.0, 0.84, 0.6), 1.7],
	"fernseh": [Color(0.55, 0.72, 1.0), 0.9], "dunkel": [Color(0.14, 0.12, 0.1), 0.15]}

## Die Kolonie kippt mit dem Akt (Wandel, je Mk): I warm, II Brand und Notlicht, III Kristall.
const VIOLETT := Color(0.62, 0.36, 1.0)       ## Kristall der Kolonie in Akt III (wie die Armory 09 Mk III)
const MK_FENSTER := {"warm": [[Color(1.0, 0.7, 0.38), 1.25], [Color(1.0, 0.3, 0.1), 0.8], [Color(0.7, 0.44, 1.0), 1.35]],
	"hell": [[Color(1.0, 0.84, 0.6), 1.7], [Color(1.0, 0.36, 0.14), 0.9], [Color(0.82, 0.64, 1.0), 1.6]],
	"fernseh": [[Color(0.55, 0.72, 1.0), 0.9], [Color(1.0, 0.25, 0.18), 0.8], [Color(0.56, 0.4, 1.0), 1.1]]}
const MK_AUSLAGE := [[Color(1.0, 0.82, 0.58), 1.6], [Color(1.0, 0.34, 0.12), 0.95], [Color(0.78, 0.6, 1.0), 1.4]]
const MK_LATERNE := [LATERNE, Color(1.0, 0.42, 0.16), Color(0.8, 0.6, 1.0)]
const MK_LATERNE_HELL := [1.0, 0.85, 0.8]
const MK_FUELL := [Color(1.0, 0.74, 0.5), Color(1.0, 0.3, 0.14), Color(0.56, 0.38, 1.0)]
const MK_FUELL_HELL := [1.0, 2.0, 1.6]
const MK_KETTE := [Color(1.0, 0.72, 0.38), Color(1.0, 0.22, 0.06), Color(0.7, 0.45, 1.0)]

const SCHEIBEN := {"fenster": "vorhang", "auslage": "auslage"}   ## Leuchtbild hinter Fenstern und Schaufenstern

static var _stoffe := {}


## Leuchtender Stoff, je Art einmal (Fenster, Laternen, Neon teilen sich ihr Material).
static func leucht(name: String, farbe: Color, energie: float) -> StandardMaterial3D:
	var k := "%s|%s|%.2f" % [name, farbe, energie]
	if not _stoffe.has(k):
		var s := Stoffe.leucht(farbe, energie)
		if SCHEIBEN.has(name):
			# hinter der Scheibe hängt ein Vorhang bzw. steht das Regal des Ladens (blender/werkstoffe.py, in Weltmetern)
			s = s.duplicate() as StandardMaterial3D
			s.emission_texture = Stoffe.bild(SCHEIBEN[name])
			s.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			s.uv1_triplanar = true
			s.uv1_world_triplanar = true
			s.uv1_scale = Vector3.ONE / 3.0
			s.roughness = 0.12
		_stoffe[k] = s
	return _stoffe[k]


## Hausfront an der Wand des aktuellen Raums (Mitte t Meter entlang der Wand). fenster: warm, hell, fernseh, dunkel.
func _haus(modell: String, seite: String, t: float, fenster := "warm") -> MeshInstance3D:
	var f: Array = HAUSFENSTER[fenster]
	var farben := {"leucht-fenster": leucht("fenster", f[0], f[1]), "leucht-auslage": leucht("auslage", Color(1.0, 0.82, 0.58), 1.6)}
	var kollision := AABB(Vector3(-HAUS.x / 2.0, 0, 0), HAUS)
	var w := _wandel()
	if w and MK_FENSTER.has(fenster):
		var mk: Array = MK_FENSTER[fenster]
		w.stoff(farben["leucht-fenster"], [mk[0][0], mk[1][0], mk[2][0]], [mk[0][1], mk[1][1], mk[2][1]], 0.0)
	_auslage_wandeln(farben["leucht-auslage"])
	if modell != "hausdurchfahrt":
		return _req(modell, _wand(seite, t), _dreh(_normale(seite)), farben, true, Vector3.ONE, kollision)
	# Durchfahrt: Die Toreinfahrt (DURCHFAHRT breit und hoch) bleibt frei, nur Pfeiler und Obergeschoss sind fest.
	var ort := _wand(seite, t)
	var drehung := _dreh(_normale(seite))
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	var pfeiler := (HAUS.x - DURCHFAHRT.x) / 2.0
	for teil: AABB in [AABB(Vector3(-HAUS.x / 2.0, 0, 0), Vector3(pfeiler, HAUS.y, HAUS.z)),
			AABB(Vector3(DURCHFAHRT.x / 2.0, 0, 0), Vector3(pfeiler, HAUS.y, HAUS.z)),
			AABB(Vector3(-DURCHFAHRT.x / 2.0, DURCHFAHRT.y, 0), Vector3(DURCHFAHRT.x, HAUS.y - DURCHFAHRT.y, HAUS.z))]:
		bau.kollision(Transform3D(b, ort + b * teil.get_center()), teil.size)
	return _req(modell, ort, drehung, farben, false)


## Schrift auf der Schildleiste eines Hauses (Laden: 3,66 m hoch, 0,47 m vor der Wand; Durchfahrt: 3,76 m und 0,6 m), Messing auf Schwarz.
func _hausschild(text: String, seite: String, t: float, hoehe: float, tiefe := 0.43, groesse := 0.0062, farbe := MESSING) -> Label3D:
	var n := _normale(seite)
	return _schild(text, _wand(seite, t, hoehe) + n * tiefe, n, groesse, farbe, "messing")


## Gaslaterne mit warmem Licht am Netz (Kopf in 4 m Höhe).
func _laterne(fuss: Vector3, energie := 3.4, weite := 13.0, schatten := false, flackert := false) -> void:
	var glas := leucht("laterne", LATERNE, 3.0).duplicate() as StandardMaterial3D   # eigenes Glas: es schaltet mit seiner Lampe
	_req("gaslaterne", fuss, fposmod(fuss.x * 13.0 + fuss.z * 7.0, 60.0), {"leucht-laterne": glas}, true, Vector3.ONE,
		AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 4.2, 0.4)))
	var l := _lampe(fuss + Vector3(0, 3.95, 0), energie, weite, flackert, schatten, LATERNE, glas)
	var w := _wandel()
	if w:
		w.licht_faktor(l, MK_LATERNE, MK_LATERNE_HELL)
		w.stoff(glas, MK_LATERNE)


## Fülllicht hoch unter dem Fels (ohne Schatten, am Netz, ein Rest glimmt auch ohne Strom): hellt Straßen und Höfe auf.
func _fuell(ort: Vector3, energie := 0.7, weite := 18.0, farbe := Color(1.0, 0.74, 0.5)) -> void:
	var l := _glimmen(ort, farbe, energie, weite, null, 0.25)
	l.set_meta("fuell", true)
	var w := _wandel()
	if w:
		w.licht_faktor(l, [farbe, MK_FUELL[1], MK_FUELL[2]], MK_FUELL_HELL)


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
	var kette := leucht("kette", Color(1.0, 0.72, 0.38), 2.6)
	_viele_req("boerse_birne", warm, {"leucht-kette": kette})
	if _wandel():
		_wandel().stoff(kette, MK_KETTE, [], 0.0)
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


## Dunkler Blechkasten hinter einer Leuchtschrift, damit sie an einer Hausfront nicht über den Fenstern schwebt.
func _schildkasten(ort: Vector3, normale: Vector3, masz: Vector2) -> void:
	var quer := absf(normale.x) > 0.5
	var blech := Stoffe.metall(Color(0.07, 0.07, 0.08), 0.55, 0.6)
	bau.block(ort, Vector3(0.14, masz.y, masz.x) if quer else Vector3(masz.x, masz.y, 0.14), blech, false, 0.0, false)
	for s: float in [-1.0, 1.0]:   # Rahmenleisten oben und unten, zwei Halter zur Wand
		bau.block(ort + normale * 0.03 + Vector3(0, s * masz.y / 2.0, 0), Vector3(0.2, 0.06, masz.x + 0.06) if quer else Vector3(masz.x + 0.06, 0.06, 0.2), blech, false, 0.0, false)
		var seite := normale.cross(Vector3.UP) * s * masz.x * 0.36
		bau.block(ort - normale * 0.24 + seite, Vector3(0.45, 0.07, 0.07) if quer else Vector3(0.07, 0.07, 0.45), blech, false, 0.0, false)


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


# --- Wandel: was die Kolonie je Akt verändert ----------------------------------------------------------------------


## Schaufenster und Auslagen (Läden, Trinkhalle) färben sich mit dem Akt.
func _auslage_wandeln(s: StandardMaterial3D) -> void:
	if _wandel():
		var a := MK_AUSLAGE
		_wandel().stoff(s, [a[0][0], a[1][0], a[2][0]], [a[0][1], a[1][1], a[2][1]], 0.0)


func _wandel() -> Wandel:
	return bunker.anker.get("wandel")


## Alles, was baue() als Kind der Map anlegt, erscheint nur in den Akten ab … bis (ohne Kollision: Das Navigationsnetz
## bleibt, wie es ist). Gibt die neuen Knoten zurück.
func _ab_akt(ab: int, bis: int, baue: Callable) -> Array[Node3D]:
	var vorher := bau.wurzel.get_child_count()
	baue.call()
	var neu: Array[Node3D] = []
	var w := _wandel()
	for i in range(vorher, bau.wurzel.get_child_count()):
		var k := bau.wurzel.get_child(i)
		if k is Node3D and not k is Light3D:
			neu.append(k as Node3D)
			if w:
				w.sichtbar(k as Node3D, ab, bis)
	return neu


## Kristall bricht durchs Pflaster (ab Akt ab): Risse im Boden, ein Büschel violetter Kristalle mit eigenem Schein
## (brennt ohne Strom). masz 0,6 = ein Keim, 1,4 = mannshoch. An der Wand (drehung zeigt aus der Wand) mit wand = true.
func _kristallbruch(ort: Vector3, masz := 1.0, ab := 3, drehung := -1.0, wand := false) -> void:
	_gruppe("kristall")
	var dreh := drehung if drehung >= 0.0 else fposmod(ort.x * 47.0 + ort.z * 23.0, 360.0)
	var stoff := Stoffe.kristall(VIOLETT)
	var riss := Stoffe.farbe(Color(0.03, 0.025, 0.03), 1.0)
	_ab_akt(ab, 99, func():
		for k in 5:
			var w := dreh + k * 72.0 + _zufall.randf_range(-20.0, 20.0)
			var lang := masz * _zufall.randf_range(0.9, 1.9)
			var mitte := ort + Basis(Vector3.UP, deg_to_rad(w)) * Vector3(0, 0.008, -lang * 0.5)
			bau.block(mitte, Vector3(0.06 + 0.05 * masz, 0.014, lang), riss, false, w, false)
		bau.block(ort + Vector3(0, 0.006, 0), Vector3(1.1, 0.012, 1.1) * masz, riss, false, dreh + 20.0, false)
		if wand:
			_req("kristall_wand", ort, dreh, {"leucht-kristall": stoff}, false, Vector3.ONE * masz)
		else:
			_req("kristall_%d" % (1 + int(dreh) % 3), ort, dreh, {"leucht-kristall": stoff}, false, Vector3.ONE * masz)
		for k in 3:
			var neben := ort + Basis(Vector3.UP, deg_to_rad(dreh + 40.0 + k * 115.0)) * Vector3(0, 0, -0.55 * masz)
			_req("kristall_%d" % (1 + k), neben, dreh + k * 77.0, {"leucht-kristall": stoff}, false, Vector3.ONE * masz * _zufall.randf_range(0.3, 0.5)))
	var schein := _schein(ort + Vector3(0, 0.8 * masz, 0), VIOLETT, 0.0, 3.5 + 3.0 * masz)
	if _wandel():
		var e := 0.7 + 0.6 * masz
		_wandel().licht(schein, [VIOLETT, VIOLETT, VIOLETT], [0.0, e if ab <= 2 else 0.0, e])
	_gruppe("")


## Rundumleuchte (Notlicht, brennt ohne Strom) nur in den Akten ab … bis.
func _rotlicht(ort: Vector3, ab := 2, bis := 2, energie := 9.0) -> void:
	_gruppe("brand")
	_ab_akt(ab, bis, func(): licht.rundumlicht(ort, energie))
	_gruppe("")
	# die Spots hängen am Drehkörper, die sichtbar() mit ausschaltet


## Brandherd (Brand, mit Schaden) in den Akten ab … bis; glut = nur Glut und Qualm.
func _brand(ort: Vector3, radius: float, ab: int, bis: int, glut := false) -> Brand:
	var b := Brand.new().bauen(bunker, ort, radius, bau.ebene, glut)
	bau.wurzel.add_child(b)
	if _wandel():
		_gruppe("brand")
		_wandel().sichtbar(b, ab, bis)
		_gruppe("")
	return b


## Gruppe des Wandels für die nächsten Anmeldungen (Schichtbefehle ziehen sie vor).
func _gruppe(name: String) -> void:
	if _wandel():
		_wandel().gruppe = name
