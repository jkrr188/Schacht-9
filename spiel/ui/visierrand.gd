class_name Visierrand
extends Control
## Der Rand des Helmvisiers an den Bildkanten, ab Mark II und mit jeder Stufe edler: Eckwinkel und Schatten (II),
## Peilskala oben für die Drohne (III), doppelte Schiene mit Feldmarken an den Seiten (IV), Kristalllinien in den
## Ecken, die mit der Ladung der Überladung heller werden (V). Dezent: dünne Linien, wenig Deckkraft, nichts in der
## Bildmitte. Abschaltbar in den Einstellungen (Einstellungen.visier). Hängt neben dem Anzugzeiger an der Anzugtechnik.

const STAHL := Color(0.72, 0.78, 0.82)
const RAND := 0.022                        ## Abstand der Linien vom Bildrand (Anteil der Bildhöhe)
const ECKE := 0.085                        ## Schenkel der Eckwinkel (Anteil der Bildhöhe)
const DECK := 0.3                          ## Deckkraft der Linien

var sp: Spieler
var _mark := -1
var _ladung := -1.0
var _an := true


func einrichten(spieler: Spieler) -> Visierrand:
	sp = spieler
	return self


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Was gerade zu sehen ist (für Tests).
func stand() -> Dictionary:
	return {"sichtbar": visible, "mark": _mark, "teile": teile(maxi(_mark, 1))}


## Aus welchen Teilen der Rand auf einer Stufe besteht.
static func teile(stufe: int) -> Array[String]:
	var t: Array[String] = []
	if stufe >= 2:
		t.append("ecken")
	if stufe >= 3:
		t.append("peilskala")
	if stufe >= 4:
		t.append("schienen")
	if stufe >= 5:
		t.append("kristall")
	return t


func _process(_delta: float) -> void:
	if sp == null:
		return
	var a := sp.anzug
	var zeigen := Einstellungen.visier and a.mark >= 2 and not sp.tot
	if zeigen != visible:
		visible = zeigen
	if not zeigen:
		return
	var ladung := snappedf(a.ueber_ladung, 0.02) + (2.0 if a.ueber_rest > 0.0 else 0.0)
	if a.mark != _mark or ladung != _ladung or (a.mark >= 5 and (a.ueber_ladung >= 1.0 or a.ueber_rest > 0.0)):
		_mark = a.mark
		_ladung = ladung
		queue_redraw()


func _draw() -> void:
	if sp == null or _mark < 2:
		return
	var g := size
	var h := g.y
	var r := RAND * h
	var e := ECKE * h
	var dick := maxf(h / 540.0, 1.0)
	var linie := Color(STAHL, DECK)
	# Schatten des Visierrahmens: ganz außen ein schmaler dunkler Saum, in den Ecken etwas tiefer
	var saum := Color(0, 0, 0, 0.22 + 0.03 * (_mark - 2))
	var klar := Color(0, 0, 0, 0)
	var tief := 0.05 * h
	draw_polygon([Vector2(0, 0), Vector2(g.x, 0), Vector2(g.x, tief), Vector2(0, tief)], [saum, saum, klar, klar])
	draw_polygon([Vector2(0, g.y), Vector2(g.x, g.y), Vector2(g.x, g.y - tief), Vector2(0, g.y - tief)], [saum, saum, klar, klar])
	draw_polygon([Vector2(0, 0), Vector2(0, g.y), Vector2(tief, g.y), Vector2(tief, 0)], [saum, saum, klar, klar])
	draw_polygon([Vector2(g.x, 0), Vector2(g.x, g.y), Vector2(g.x - tief, g.y), Vector2(g.x - tief, 0)], [saum, saum, klar, klar])
	# Eckwinkel (ab II): je Ecke zwei Schenkel mit abgeschrägter Ecke
	for ecke in 4:
		var sx := 1.0 if ecke % 2 == 0 else -1.0
		var sy := 1.0 if ecke < 2 else -1.0
		var o := Vector2(r if sx > 0.0 else g.x - r, r if sy > 0.0 else g.y - r)
		var fase := 0.012 * h
		var weg := PackedVector2Array([o + Vector2(sx * e, 0), o + Vector2(sx * fase, 0), o + Vector2(0, sy * fase), o + Vector2(0, sy * e)])
		draw_polyline(weg, linie, dick, true)
		if _mark >= 4:
			# zweite, kürzere Linie innen (IV): der Rahmen wirkt gefräst
			var i := o + Vector2(sx, sy) * 0.008 * h
			draw_polyline([i + Vector2(sx * e * 0.55, 0), i + Vector2(sx * fase, 0), i + Vector2(0, sy * fase), i + Vector2(0, sy * e * 0.55)],
				Color(STAHL, DECK * 0.55), dick, true)
		if _mark >= 5:
			# Kristalllinie in der Ecke (V): heller mit der Ladung, gleißt in der Überladung
			var a := sp.anzug
			var puls := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
			var hell := 0.18 + 0.5 * a.ueber_ladung + (0.2 * puls if a.ueber_ladung >= 1.0 else 0.0)
			if a.ueber_rest > 0.0:
				hell = 0.85 + 0.15 * puls
			var k := o + Vector2(sx, sy) * 0.018 * h
			var farbe := Color(Marks.UEBER_FARBE.lerp(Color.WHITE, 0.25), hell)
			draw_polyline([k + Vector2(sx * e * 0.32, 0), k + Vector2(sx * e * 0.12, sy * e * 0.05), k + Vector2(sx * e * 0.05, sy * e * 0.12), k + Vector2(0, sy * e * 0.32)],
				farbe, dick * 1.5, true)
	# kurze Marken in der Mitte der Seiten (ab II)
	for seite: float in [-1.0, 1.0]:
		var x := r if seite < 0.0 else g.x - r
		draw_line(Vector2(x, g.y * 0.5 - 0.012 * h), Vector2(x, g.y * 0.5 + 0.012 * h), linie, dick, true)
		if _mark >= 4:
			# Schienen (IV): lange dünne Linie mit Feldmarken
			draw_line(Vector2(x, g.y * 0.32), Vector2(x, g.y * 0.68), Color(STAHL, DECK * 0.45), dick, true)
			for n in 5:
				var y := lerpf(g.y * 0.34, g.y * 0.66, n / 4.0)
				draw_line(Vector2(x, y), Vector2(x - seite * 0.007 * h, y), Color(Marks.SCHILD_FARBE, DECK * 0.9), dick, true)
	if _mark >= 3:
		# Peilskala oben (III): Striche wie an einem Kompassband, die Mitte bleibt frei
		for n in range(-12, 13):
			if absi(n) < 3:
				continue
			var x := g.x * 0.5 + n * 0.022 * h
			var lang := (0.011 if n % 4 == 0 else 0.006) * h
			draw_line(Vector2(x, r), Vector2(x, r + lang), Color(STAHL, DECK * (0.8 if n % 4 == 0 else 0.5)), dick, true)
