class_name Pruefstrecke
extends Node3D
## Prüfstrecke für Schubdüsen im Anzugraum: eine Bahn mit drei Lichttoren (Start, Mitte, Ziel) und einer Prallwand am
## Ende. Wer durch das Starttor läuft, wird gestoppt: Die Tore schalten auf grün, die Zeittafel zeigt die Zeit und die
## Bestzeit der Partie. Heute ein Wettlauf zu Fuß, mit den Schubdüsen (Mark II) die Messstrecke für den
## Ausweichsprung: Signale gestartet und gemessen(zeit), bestzeit, start_ort()/ziel_ort().
## Die Strecke läuft vom Ursprung (Starttor, Mitte am Boden) LAENGE Meter nach lokal −z. Gemessen wird in Spielzeit
## (Physikbilder). Die Logik steckt in messen(ort, delta) und braucht keinen Spieler (Tests führen einen Punkt hindurch).
## Modelle: blender/bunker/anzugraum.py (anzug_lichttor, anzug_prallwand, anzug_zeittafel).

signal gestartet
signal gemessen(zeit: float)

const LAENGE := 9.0
const BREITE := 3.0
const TORE := [0.0, -4.5, -9.0]            ## Start, Mitte, Ziel (lokales z)
const ZU_LANG := 20.0                      ## Sekunden: danach gilt der Lauf als abgebrochen
const WAND := -11.0                        ## Vorderkante der Prallwand
const FARBE_RUHE := Color(1.0, 0.6, 0.15)
const FARBE_SCHARF := Color(0.85, 0.93, 1.0)
const FARBE_DURCH := Color(0.3, 1.0, 0.45)

var laeuft := false
var zeit := 0.0
var bestzeit := 0.0                        ## 0 = noch keine
var _tor := 0                              ## nächstes Tor
var _alt := Vector3.INF
var _stoffe: Array[StandardMaterial3D] = []
var _anzeige: Label3D
var _beste: Label3D
var _welt: Node


## start = Mitte des Starttors am Boden, richtung = wohin die Strecke läuft, tafel_seite = −1 (links) oder 1: an
## dieser Seite hängt die Zeittafel an der Wand (wandabstand Meter neben der Bahnmitte).
func aufstellen(bau: Bau, welt: Node, start: Vector3, richtung: Vector3, ebene: int, tafel_seite := -1.0, wandabstand := 2.6) -> void:
	_welt = welt
	position = start
	rotation.y = atan2(-richtung.x, -richtung.z)
	var b := Basis(Vector3.UP, rotation.y)
	# Bahn: Gummimatte, Randlinien, Meterstriche, Startfeld
	var matte := Stoffe.farbe(Color(0.07, 0.075, 0.08), 0.92)
	var gelb := Stoffe.farbe(Color(0.8, 0.6, 0.1), 0.6)
	var weiss := Stoffe.farbe(Color(0.8, 0.8, 0.76), 0.6)
	var dreh := rad_to_deg(rotation.y)
	bau.block(start + b * Vector3(0, 0.008, (WAND + 1.2) / 2.0), Vector3(BREITE, 0.016, absf(WAND) + 1.2), matte, false, dreh, false)
	for s in [-1.0, 1.0]:
		bau.block(start + b * Vector3(s * (BREITE / 2.0 - 0.06), 0.018, (WAND + 1.2) / 2.0), Vector3(0.08, 0.006, absf(WAND) + 1.2), gelb, false, dreh, false)
	for i in int(LAENGE) + 1:
		var lang := i % 3 == 0
		bau.block(start + b * Vector3(0, 0.018, -float(i)), Vector3(BREITE - 0.3 if lang else 0.5, 0.006, 0.05), weiss, false, dreh, false)
	bau.block(start + b * Vector3(0, 0.018, 0.75), Vector3(1.2, 0.006, 0.7), Stoffe.warnstreifen(), false, dreh, false)
	for i in TORE.size():
		var stoff := Stoffe.leucht(FARBE_RUHE, 1.4)
		_stoffe.append(stoff)
		var tor := Requisit.teil("anzug_lichttor", {"leucht-tor": stoff}, ebene)
		if tor:
			tor.position = Vector3(0, 0, TORE[i])
			add_child(tor)
		for s in [-1.0, 1.0]:
			bau.kollision(Transform3D(b, start + b * Vector3(s * 1.6, 1.3, TORE[i])), Vector3(0.16, 2.6, 0.16))
		_schrift(["START", "4,5 m", "ZIEL"][i], Vector3(0, 2.5, float(TORE[i]) + 0.115), 0.0022, Color(0.9, 0.86, 0.7), ebene)
	var wand := Requisit.teil("anzug_prallwand", {}, ebene)
	if wand:
		wand.position = Vector3(0, 0, WAND - 0.42)
		add_child(wand)
	bau.kollision(Transform3D(b, start + b * Vector3(0, 1.2, WAND - 0.2)), Vector3(3.4, 2.4, 0.44))
	# Zeittafel an der Wand neben der Bahn, zur Bahn gedreht
	var tafel := Node3D.new()
	tafel.position = Vector3(tafel_seite * wandabstand, 2.9, -LAENGE / 2.0)
	tafel.rotation.y = -tafel_seite * PI / 2.0
	add_child(tafel)
	var kasten := Requisit.teil("anzug_zeittafel", {}, ebene)
	if kasten:
		tafel.add_child(kasten)
	_anzeige = _schrift("", Vector3(0, 0.17, 0.27), 0.0052, Color(1.0, 0.72, 0.25), ebene, tafel)
	_beste = _schrift("", Vector3(0, -0.2, 0.27), 0.0026, Color(0.5, 0.95, 0.6), ebene, tafel)
	_zeigen()
	_tore_faerben()


func start_ort() -> Vector3:
	return to_global(Vector3(0, 0, 1.0))


func ziel_ort() -> Vector3:
	return to_global(Vector3(0, 0, TORE[TORE.size() - 1]))


func _physics_process(delta: float) -> void:
	var kamera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if kamera:
		messen(to_local(kamera.global_position), delta)


## Ein Schritt der Messung: ort = wo der Läufer jetzt ist (lokal), delta = Spielzeit seit dem letzten Schritt.
func messen(ort: Vector3, delta: float) -> void:
	var alt := _alt
	_alt = ort
	if alt == Vector3.INF:
		return
	var in_bahn := absf(ort.x) < BREITE / 2.0 + 0.1
	if not laeuft:
		if in_bahn and alt.z > float(TORE[0]) and ort.z <= float(TORE[0]) and alt.z < 1.5:
			laeuft = true
			zeit = 0.0
			_tor = 1
			_tore_faerben()
			_ton("tor")
			gestartet.emit()
		return
	zeit += delta
	if not in_bahn or ort.z > 0.6 or zeit > ZU_LANG:
		laeuft = false
		_tor = 0
		_tore_faerben()
		_zeigen()
		return
	if ort.z <= float(TORE[_tor]):
		_tor += 1
		if _tor >= TORE.size():
			laeuft = false
			_tor = 0
			if bestzeit <= 0.0 or zeit < bestzeit:
				bestzeit = zeit
			_ton("ziel")
			_stoffe_setzen(FARBE_DURCH, 3.0)
			_zeigen()
			gemessen.emit(zeit)
			return
		_tore_faerben()
		_ton("tor")
	_zeigen()


func _ton(art: String) -> void:
	if is_inside_tree():
		Effekte.klang_bei(_welt, Anzugklang.klang(art), to_global(Vector3(0, 2.0, float(TORE[mini(_tor, TORE.size() - 1)]))), -6.0)


func _tore_faerben() -> void:
	for i in _stoffe.size():
		var f := FARBE_RUHE
		var e := 1.4
		if laeuft:
			f = FARBE_DURCH if i < _tor else FARBE_SCHARF
			e = 2.6
		_stoffe[i].albedo_color = f
		_stoffe[i].emission = f
		_stoffe[i].emission_energy_multiplier = e


func _stoffe_setzen(f: Color, e: float) -> void:
	for s in _stoffe:
		s.albedo_color = f
		s.emission = f
		s.emission_energy_multiplier = e


func _zeigen() -> void:
	if _anzeige == null:
		return
	_anzeige.text = zeit_text(zeit)
	_beste.text = "%s  %s" % [tr("BESTZEIT"), zeit_text(bestzeit) if bestzeit > 0.0 else "–,––"]


## 2.4137 → „2,41“
static func zeit_text(sekunden: float) -> String:
	return ("%.2f" % sekunden).replace(".", ",")


func _schrift(text: String, ort: Vector3, pixel: float, farbe: Color, ebene: int, eltern: Node3D = null) -> Label3D:
	var s := Label3D.new()
	s.font = Schilder.schrift("druck")
	s.text = text
	s.font_size = 64
	s.pixel_size = pixel
	s.modulate = farbe
	s.outline_size = 0
	s.shaded = false
	s.double_sided = false
	s.layers = ebene
	s.position = ort
	(eltern if eltern else self).add_child(s)
	return s
