class_name Modulleiste
extends Control
## Anzugmodule im HUD: unten links unter dem Punktestand ein Feld je Anzugplatz, eingebaute Module mit kleinem
## Symbol. Der Notfallinjektor pulsiert rot, solange er bereit ist, und wird nach Gebrauch grau.
## Mit der Restlichtlinse liegt ein feiner grüner Visierrahmen in den Bildecken.
## Erscheint erst, wenn ein Modul eingebaut ist. Gezeichnet wird nur, wenn sich etwas ändert (und für den Puls).

const FELD := 34.0
const ABSTAND := 8.0
const LINKS := 44.0
const UNTEN := 246.0      ## Oberkante der Felder über dem unteren Rand (unter dem Punktestand)
const WEISS := Color(0.93, 0.91, 0.86)
const FARBEN := {
	"panzerplatte": Color(0.75, 0.8, 0.85),
	"handschuh": Color(0.4, 0.75, 1.0),
	"leisesohlen": Color(0.35, 0.9, 0.85),
	"restlicht": Color(0.4, 1.0, 0.5),
	"injektor": Color(1.0, 0.3, 0.22),
	"rueckenhalfter": Color(0.85, 0.6, 0.3),
}

var anzug: Anzug
var _stand := ""
var _puls := 0.0
var _schrift: Font


func verbinden(a: Anzug) -> void:
	anzug = a


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_schrift = ThemeDB.fallback_font


func _process(delta: float) -> void:
	if anzug == null:
		return
	var stand := "%s|%d|%s" % [",".join(anzug.belegt), anzug.plaetze, anzug.injektor_bereit]
	var pulst := anzug.hat("injektor") and anzug.injektor_bereit
	if pulst:
		_puls = fmod(_puls + delta, 1.6)
	if stand != _stand or pulst:
		_stand = stand
		queue_redraw()


func _draw() -> void:
	if anzug == null or anzug.belegt.is_empty():
		return
	var oben := size.y - UNTEN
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
		draw_rect(r, Color(f, 0.75), false, 1.5)
		_symbol(id, r.get_center(), f)
	draw_string(_schrift, Vector2(LINKS, oben + FELD + 16), tr("Anzug %d/%d") % [anzug.belegt.size(), anzug.plaetze],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(WEISS, 0.5))
	if anzug.hat("restlicht"):
		_visier()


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
		"restlicht":
			draw_line(m + Vector2(-11, 0), m + Vector2(11, 0), Color(f, 0.5), 2.0)
			draw_arc(m + Vector2(-5, 0), 4.5, 0, TAU, 16, f, 2.0)
			draw_arc(m + Vector2(5, 0), 4.5, 0, TAU, 16, f, 2.0)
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


## Restlichtlinse: grüne Winkel in den Ecken, wie der Rahmen einer Brille.
func _visier() -> void:
	var f := Color(0.4, 1.0, 0.5, 0.16)
	var rand := 26.0
	var lang := 70.0
	for ecke in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var p := Vector2(rand + ecke.x * (size.x - 2.0 * rand), rand + ecke.y * (size.y - 2.0 * rand))
		var sx := -1.0 if ecke.x > 0.5 else 1.0
		var sy := -1.0 if ecke.y > 0.5 else 1.0
		draw_line(p, p + Vector2(sx * lang, 0), f, 3.0)
		draw_line(p, p + Vector2(0, sy * lang), f, 3.0)
