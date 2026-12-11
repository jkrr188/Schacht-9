class_name Modulleiste
extends Control
## Anzugmodule im HUD: unten links unter dem Punktestand ein Feld je Anzugplatz, eingebaute Module mit kleinem
## Symbol. Der Notfallinjektor pulsiert rot, solange er bereit ist, und wird nach Gebrauch grau.
## Die Kopflampe leuchtet hell, solange sie brennt. Rechts daneben stehen die Ladungen des Prallschilds als Waben;
## zerbricht er, flammen sie kurz rot auf.
## Erscheint erst, wenn ein Modul eingebaut oder der Schild geladen ist. Gezeichnet wird nur, wenn sich etwas ändert
## (und für Puls und Bruch).

const FELD := 34.0
const ABSTAND := 8.0
const LINKS := 44.0
const UNTEN := 246.0      ## Oberkante der Felder über dem unteren Rand (unter dem Punktestand)
const WEISS := Color(0.93, 0.91, 0.86)
const FARBEN := {
	"panzerplatte": Color(0.75, 0.8, 0.85),
	"handschuh": Color(0.4, 0.75, 1.0),
	"leisesohlen": Color(0.35, 0.9, 0.85),
	"kopflampe": Color(1.0, 0.86, 0.55),
	"injektor": Color(1.0, 0.3, 0.22),
	"rueckenhalfter": Color(0.85, 0.6, 0.3),
}

var anzug: Anzug
var _stand := ""
var _puls := 0.0
var _bruch := 0.0         ## Sekunden, die die zerbrochenen Waben noch rot aufflammen
var _schrift: Font


func verbinden(a: Anzug) -> void:
	anzug = a
	anzug.schild_zerbrochen.connect(_zerbrochen)


func _zerbrochen(_von: Vector3) -> void:
	_bruch = 0.8


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_schrift = ThemeDB.fallback_font


func _process(delta: float) -> void:
	if anzug == null:
		return
	var stand := "%s|%d|%s|%d|%s" % [",".join(anzug.belegt), anzug.plaetze, anzug.injektor_bereit, anzug.schild, anzug.lampe_an]
	var pulst := (anzug.hat("injektor") and anzug.injektor_bereit) or anzug.schild == 1
	if pulst:
		_puls = fmod(_puls + delta, 1.6)
	var bricht := _bruch > 0.0
	_bruch = maxf(_bruch - delta, 0.0)
	if stand != _stand or pulst or bricht:
		_stand = stand
		queue_redraw()


func _draw() -> void:
	if anzug == null or (anzug.belegt.is_empty() and anzug.schild <= 0 and _bruch <= 0.0):
		return
	var oben := size.y - UNTEN
	_schild_zeichnen(Vector2(LINKS + anzug.plaetze * (FELD + ABSTAND) + 6.0, oben))
	if anzug.belegt.is_empty():
		return
	for i in anzug.plaetze:
		var r := Rect2(LINKS + i * (FELD + ABSTAND), oben, FELD, FELD)
		draw_rect(r, Color(0, 0, 0, 0.35))
		if i >= anzug.belegt.size():
			draw_rect(r, Color(1, 1, 1, 0.18), false, 1.5)
			continue
		var id := anzug.belegt[i]
		var f: Color = FARBEN.get(id, WEISS)
		if id == "injektor":
			f = f.lerp(Color.WHITE, 0.35 * (0.5 + 0.5 * sin(_puls / 1.6 * TAU))) if anzug.injektor_bereit else Color(0.45, 0.42, 0.42)
		elif id == "kopflampe" and not anzug.lampe_an:
			f = f.darkened(0.55)
		draw_rect(r, Color(f, 0.75), false, 1.5)
		_symbol(id, r.get_center(), f)
	draw_string(_schrift, Vector2(LINKS, oben + FELD + 16), tr("Anzug %d/%d") % [anzug.belegt.size(), anzug.plaetze],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(WEISS, 0.5))


## Prallschild: eine Wabe je Ladung (voll hell, verbraucht nur Umriss); die letzte pulsiert, beim Bruch flammen alle rot.
func _schild_zeichnen(links_oben: Vector2) -> void:
	if anzug.schild <= 0 and _bruch <= 0.0:
		return
	var f := Anzug.SCHILD_FARBE
	for i in Anzug.SCHILD_LADUNGEN:
		var m := links_oben + Vector2(11.0 + i * 20.0, FELD / 2.0 + (5.0 if i % 2 == 1 else -5.0))
		var punkte := PackedVector2Array()
		for k in 7:
			punkte.append(m + Vector2.from_angle(TAU * k / 6.0) * 9.5)
		var farbe := f
		if _bruch > 0.0:
			farbe = Color(1.0, 0.35, 0.25, _bruch / 0.8)
		elif i >= anzug.schild:
			farbe = Color(f, 0.25)
		elif anzug.schild == 1:
			farbe = f.lerp(Color.WHITE, 0.4 * (0.5 + 0.5 * sin(_puls / 1.6 * TAU * 2.0)))
		if i < anzug.schild and _bruch <= 0.0:
			draw_colored_polygon(punkte.slice(0, 6), Color(farbe, 0.35))
		draw_polyline(punkte, farbe, 1.5)
	draw_string(_schrift, links_oben + Vector2(0, FELD + 16), tr("Schild %d/%d") % [anzug.schild, Anzug.SCHILD_LADUNGEN],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(f, 0.6))


## Kleine Strichzeichnung je Modul (etwa 20 px).
func _symbol(id: String, m: Vector2, f: Color) -> void:
	match id:
		"panzerplatte":
			var schild := PackedVector2Array([m + Vector2(-9, -10), m + Vector2(9, -10), m + Vector2(9, 1), m + Vector2(0, 10),
				m + Vector2(-9, 1), m + Vector2(-9, -10)])
			draw_polyline(schild, f, 2.0)
			draw_line(m + Vector2(-5, -4), m + Vector2(5, -4), f, 1.5)
			draw_line(m + Vector2(-5, 0), m + Vector2(5, 0), f, 1.5)
		"handschuh":
			draw_rect(Rect2(m + Vector2(-7, -1), Vector2(14, 10)), f, false, 2.0)
			for k in 4:
				draw_line(m + Vector2(-6 + k * 4, -1), m + Vector2(-6 + k * 4, -9), f, 2.0)
			draw_line(m + Vector2(7, 3), m + Vector2(10, -3), f, 2.0)
		"leisesohlen":
			for x in [-5.0, 5.0]:
				draw_rect(Rect2(m + Vector2(x - 3.5, -10), Vector2(7, 20)), f, false, 2.0)
		"kopflampe":
			draw_arc(m + Vector2(-3, 2), 8.0, PI * 0.95, PI * 2.05, 16, Color(f, 0.55), 2.0)   # Kopfband
			draw_rect(Rect2(m + Vector2(-7, -4), Vector2(8, 7)), f, false, 2.0)
			if anzug.lampe_an:
				for k in 3:
					draw_line(m + Vector2(3, -2 + (k - 1) * 4), m + Vector2(10, -4 + (k - 1) * 7), f, 1.5)
		"injektor":
			draw_rect(Rect2(m + Vector2(-8, -3.5), Vector2(13, 7)), f, false, 2.0)
			draw_rect(Rect2(m + Vector2(-6, -1.5), Vector2(9, 3)), f)
			draw_line(m + Vector2(5, 0), m + Vector2(11, 0), f, 1.5)
			draw_line(m + Vector2(-8, 0), m + Vector2(-11, 0), f, 2.0)
			draw_line(m + Vector2(-11, -4), m + Vector2(-11, 4), f, 2.0)
		"rueckenhalfter":
			draw_line(m + Vector2(-9, 9), m + Vector2(9, -9), f, 2.0)
			draw_line(m + Vector2(-9, -9), m + Vector2(9, 9), Color(f, 0.6), 2.0)
			draw_string(_schrift, m + Vector2(4, 11), "3", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, f)
		_:
			draw_circle(m, 6.0, f)
