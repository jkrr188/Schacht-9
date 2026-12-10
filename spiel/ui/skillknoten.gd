class_name Skillknoten
extends Button
## Ein Knoten auf der Skilltree-Seite (ui/skillmenue.gd): Sechseck mit Bild, Stufen-Punkten und Namen darunter.
## Zustand und Farbe setzt die Seite (zeigen); gezeichnet wird alles hier, ohne Texturen.
## Kernstücke sind größer, tragen einen Ring, der zeigt, wie viele Splitter schon im Zweig stecken, und glühen,
## auch solange sie gesperrt sind: das Ziel soll man immer sehen.

enum Zustand { GESPERRT, TEUER, LERNBAR, GELERNT, VOLL }

signal umlegen   ## Rechtsklick: Perk der Tiefenschicht an- oder ablegen

var id := ""
var farbe := Color.WHITE
var zustand := Zustand.GESPERRT
var stufe := 0
var stufen := 1
var kern := false
var schalter := false           ## Kuriosität: zeigt AN/AUS statt Stufen-Punkten
var aus := false                ## Schalter ist verfügbar, aber ausgeschaltet
var fortschritt := 0.0          ## Kernstück: Anteil der nötigen Splitter im Zweig (0 … 1)
var masstab := 1.0              ## Bildschirmhöhe / 1080
var _zeit := randf() * 10.0
var _hover := 0.0
var _feier := -1.0              ## läuft nach dem Lernen von 0 bis 1
var _funken: Array[Vector2] = []


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var leer := StyleBoxEmpty.new()
	for art in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(art, leer)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		grab_focus()
		umlegen.emit()


func radius() -> float:
	return (56.0 if kern else 38.0) * masstab


## Mitte des Sechsecks in Koordinaten des Knopfs.
func mitte() -> Vector2:
	return Vector2(size.x * 0.5, radius() * 1.12)


func zeigen(neuer_zustand: Zustand, neue_stufe: int, max_stufe: int, neuer_fortschritt: float) -> void:
	zustand = neuer_zustand
	stufe = neue_stufe
	stufen = max_stufe
	fortschritt = clampf(neuer_fortschritt, 0.0, 1.0)
	queue_redraw()


## Kleines Feuerwerk nach dem Lernen einer Stufe.
func feiern() -> void:
	_feier = 0.0
	_funken.clear()
	for i in 16:
		_funken.append(Vector2.from_angle(TAU * i / 16.0 + randf_range(-0.15, 0.15)) * randf_range(0.8, 1.3))


func _process(delta: float) -> void:
	_zeit += delta
	var ziel := 1.0 if (is_hovered() or has_focus()) else 0.0
	_hover = move_toward(_hover, ziel, delta * 7.0)
	if _feier >= 0.0:
		_feier += delta * 1.6
		if _feier >= 1.0:
			_feier = -1.0
	queue_redraw()


func _draw() -> void:
	var m := mitte()
	var r := radius() * (1.0 + 0.07 * _hover)
	var hell := stufe > 0 and not aus
	var puls := 0.5 + 0.5 * sin(_zeit * (2.2 if kern else 3.2))
	var kante := farbe
	var deckung := 1.0
	match zustand:
		Zustand.GESPERRT:
			kante = Color(farbe.darkened(0.55), 0.7)
			deckung = 0.55
			if kern:   # das Ziel soll man immer sehen
				kante = Color(farbe.darkened(0.2), 0.9)
				deckung = 0.85
		Zustand.TEUER:
			kante = Color(farbe.darkened(0.25), 0.85)
			deckung = 0.8
		Zustand.LERNBAR:
			kante = farbe.lerp(Color.WHITE, 0.35 * puls)
	# Schein hinter dem Knoten
	var schein := 0.0
	if hell:
		schein = 0.28
	if zustand == Zustand.LERNBAR:
		schein = 0.18 + 0.22 * puls
	if kern:
		schein = maxf(schein, 0.08 + 0.12 * puls)
	schein += 0.15 * _hover
	for i in 5:
		draw_circle(m, r * (1.55 - i * 0.12), Color(farbe, schein * 0.09 * (i + 1) / 5.0))
	# Kernstück: Ring mit dem Einsatz im Zweig
	if kern:
		var ring := r * 1.32
		draw_arc(m, ring, 0, TAU, 72, Color(farbe, 0.16), 3.0 * masstab, true)
		if fortschritt > 0.0:
			draw_arc(m, ring, -PI * 0.5, -PI * 0.5 + TAU * fortschritt, 72, Color(farbe, 0.9), 4.0 * masstab, true)
		for i in 6:
			var winkel := TAU * i / 6.0 + _zeit * 0.25
			draw_circle(m + Vector2.from_angle(winkel) * ring, 2.5 * masstab, Color(farbe, 0.35 + 0.4 * puls))
	# Sechseck
	var ecken := _sechseck(m, r)
	var grund := Color(0.035, 0.04, 0.05, 0.96)
	if hell:
		grund = Color(farbe.darkened(0.78), 0.97)
	draw_colored_polygon(ecken, grund)
	var innen := _sechseck(m, r * 0.86)
	if hell:
		draw_colored_polygon(innen, Color(farbe.darkened(0.6), 0.6))
	var linie := ecken.duplicate()
	linie.append(ecken[0])
	draw_polyline(linie, Color(kante, deckung), (3.5 if hell or kern else 2.0) * masstab, true)
	var innen_linie := innen.duplicate()
	innen_linie.append(innen[0])
	draw_polyline(innen_linie, Color(kante, 0.18 * deckung), 1.0 * masstab, true)
	# Bild
	var bild_farbe := Color.WHITE if hell else Color(farbe.lerp(Color(0.75, 0.75, 0.78), 0.5), deckung)
	if zustand == Zustand.LERNBAR:
		bild_farbe = farbe.lerp(Color.WHITE, 0.5 + 0.3 * puls)
	Skillbilder.zeichnen(self, String(Skilltree.KNOTEN[id].get("symbol", "")), m, r * 0.5, bild_farbe, 2.6 * masstab)
	if zustand == Zustand.GESPERRT:
		_schloss(m + Vector2(r * 0.62, r * 0.55), r * 0.2, Color(0.8, 0.8, 0.85, 0.75))
	# Schalter: AN / AUS statt Stufen-Punkten
	if schalter and stufe > 0:
		var schrift_klein := get_theme_default_font()
		var wort := tr("AUS") if aus else tr("AN")
		draw_string(schrift_klein, Vector2(0, m.y + r * 0.8), wort, HORIZONTAL_ALIGNMENT_CENTER, size.x,
			int(13 * masstab), Color(0.7, 0.7, 0.74, 0.8) if aus else farbe.lightened(0.3))
	# Stufen-Punkte
	elif stufen > 1 or not kern:
		var abstand := 13.0 * masstab
		var start := m + Vector2(-abstand * (stufen - 1) * 0.5, r + 11.0 * masstab)
		for i in stufen:
			var p := start + Vector2(abstand * i, 0)
			if i < stufe:
				draw_circle(p, 4.2 * masstab, farbe)
				draw_circle(p, 7.0 * masstab, Color(farbe, 0.18))
			else:
				draw_arc(p, 4.0 * masstab, 0, TAU, 16, Color(1, 1, 1, 0.3 * deckung), 1.5 * masstab, true)
	# Name
	var schrift := get_theme_default_font()
	var groesse := int(round((19.0 if kern else 16.0) * masstab))
	var name := tr(Skilltree.KNOTEN[id].name)
	var y := m.y + r + 31.0 * masstab
	var text_farbe := Color(0.93, 0.9, 0.84, 0.95 if hell or kern or zustand == Zustand.LERNBAR else 0.55 * deckung + 0.1)
	draw_string_outline(schrift, Vector2(0, y), name, HORIZONTAL_ALIGNMENT_CENTER, size.x, groesse, 5, Color(0, 0, 0, 0.85))
	draw_string(schrift, Vector2(0, y), name, HORIZONTAL_ALIGNMENT_CENTER, size.x, groesse, text_farbe)
	# Feier nach dem Lernen
	if _feier >= 0.0:
		var t := _feier
		draw_arc(m, r * (1.0 + t * 1.4), 0, TAU, 48, Color(farbe.lightened(0.4), 1.0 - t), (6.0 - 4.0 * t) * masstab, true)
		draw_colored_polygon(ecken, Color(1, 1, 1, 0.5 * (1.0 - t) * (1.0 - t)))
		for f in _funken:
			var p := m + f * r * (0.9 + 1.6 * t)
			draw_circle(p, 3.0 * masstab * (1.0 - t), Color(farbe.lightened(0.5), 1.0 - t))


static func _sechseck(m: Vector2, r: float) -> PackedVector2Array:
	var punkte := PackedVector2Array()
	for i in 6:
		punkte.append(m + Vector2.from_angle(TAU * i / 6.0 - PI * 0.5) * r)
	return punkte


func _schloss(m: Vector2, r: float, f: Color) -> void:
	draw_rect(Rect2(m - Vector2(r, r * 0.2), Vector2(r * 2.0, r * 1.5)), Color(0.04, 0.04, 0.05, 0.95))
	draw_rect(Rect2(m - Vector2(r, r * 0.2), Vector2(r * 2.0, r * 1.5)), f, false, 1.5 * masstab)
	draw_arc(m - Vector2(0, r * 0.2), r * 0.62, PI, TAU, 12, f, 1.8 * masstab, true)
