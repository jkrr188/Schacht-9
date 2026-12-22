class_name Menuetuer
extends Control
## Bild am Haupteintrag des Menüs: eine genietete Schiebetür. Mit Fokus fällt sie zu und rollt wieder auf, und jedes Mal
## steht ein anderer Raum dahinter (Straße, Kristallgarten, Albtraum). Ohne Fokus bleibt sie einen Spalt offen.
## Gezeichnet, keine Textur; läuft nur, solange der Eintrag den Fokus hat.

const SPALT := 0.24            ## so weit steht sie ohne Fokus offen
const PAUSE := 2.6             ## Sekunden, die ein Raum mit Fokus zu sehen ist
const STAHL := Color(0.15, 0.165, 0.175)
## Räume hinter der Tür: Farbe der Rückwand, der Wände und des Bodens, dazu das Licht
const RAEUME := [
	{"licht": Color(1.0, 0.72, 0.34), "wand": Color(0.34, 0.2, 0.11), "boden": Color(0.2, 0.15, 0.11)},
	{"licht": Color(0.27, 0.92, 0.85), "wand": Color(0.05, 0.27, 0.27), "boden": Color(0.04, 0.15, 0.16)},
	{"licht": Color(0.95, 0.2, 0.12), "wand": Color(0.3, 0.05, 0.04), "boden": Color(0.13, 0.03, 0.03)},
]

var offen := SPALT:
	set(wert):
		offen = wert
		queue_redraw()
var raum := 1                  ## Nummer in RAEUME, der gerade dahintersteht
var _lauf: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Fokus an: zu, nächster Raum, auf, warten, von vorn. Fokus aus: zurück auf den Spalt.
func laufen(an: bool) -> void:
	if _lauf:
		_lauf.kill()
	if not is_inside_tree():
		return
	_lauf = create_tween()
	if not an:
		_lauf.tween_property(self, "offen", SPALT, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		return
	_lauf.set_loops()
	_lauf.tween_property(self, "offen", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_lauf.tween_callback(_naechster).set_delay(0.12)
	_lauf.tween_property(self, "offen", 1.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_lauf.tween_interval(PAUSE)


func _naechster() -> void:
	raum = (raum + 1) % RAEUME.size()


func _draw() -> void:
	var licht: Color = RAEUME[raum].licht
	var g := size
	var rahmen := g.x * 0.09
	var loch := Rect2(rahmen, rahmen, g.x - 2.0 * rahmen, g.y - rahmen)
	# Schein, der aus der Tür auf die Wand daneben fällt
	for i in 5:
		draw_rect(Rect2(Vector2.ZERO, g).grow(2.0 + i * 3.0), Color(licht, 0.035 * (0.25 + 0.75 * offen)))
	draw_rect(Rect2(Vector2.ZERO, g), STAHL.lightened(0.08))
	_raum_malen(loch)
	# Türblatt rollt nach rechts in die Wand
	var blatt := Rect2(loch.position.x + loch.size.x * offen, loch.position.y, loch.size.x * (1.0 - offen), loch.size.y)
	if blatt.size.x > 0.5:
		draw_rect(blatt, STAHL)
		draw_rect(Rect2(blatt.position, Vector2(minf(2.0, blatt.size.x), blatt.size.y)), Color(licht, 0.75))
		for y: float in [0.3, 0.62]:
			draw_rect(Rect2(blatt.position.x, loch.position.y + loch.size.y * y, blatt.size.x, 3.0), STAHL.darkened(0.45))
		var x := blatt.position.x + 7.0
		while x < loch.end.x - 2.0:
			for y: float in [0.05, 0.26, 0.36, 0.58, 0.68]:
				draw_circle(Vector2(x, loch.position.y + loch.size.y * y), 1.4, STAHL.lightened(0.3))
			x += 11.0
		_streifen(Rect2(blatt.position.x, loch.end.y - loch.size.y * 0.2, blatt.size.x, loch.size.y * 0.1))
	# Zarge mit Nieten
	for r: Rect2 in [Rect2(0, 0, rahmen, g.y), Rect2(g.x - rahmen, 0, rahmen, g.y), Rect2(0, 0, g.x, rahmen)]:
		draw_rect(r, STAHL.lightened(0.1))
	for i in 7:
		var y := g.y * (i + 0.5) / 7.0
		draw_circle(Vector2(rahmen * 0.5, y), 1.3, STAHL.lightened(0.4))
		draw_circle(Vector2(g.x - rahmen * 0.5, y), 1.3, STAHL.lightened(0.4))


## Warnstreifen, an den Kanten sauber abgeschnitten.
func _streifen(r: Rect2) -> void:
	draw_rect(r, Color(0.07, 0.07, 0.07))
	var grenze := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var x := r.end.x + r.size.y
	while x > r.position.x - r.size.y:
		var schraeg := PackedVector2Array([Vector2(x, r.position.y), Vector2(x + 6.0, r.position.y), Vector2(x + 6.0 - r.size.y, r.end.y),
			Vector2(x - r.size.y, r.end.y)])
		for teil: PackedVector2Array in Geometry2D.intersect_polygons(schraeg, grenze):
			draw_colored_polygon(teil, Color(0.72, 0.55, 0.12))
		x -= 13.0


## Der Raum hinter der Tür in Zentralperspektive; der Albtraum steht schief.
func _raum_malen(r: Rect2) -> void:
	var stil: Dictionary = RAEUME[raum]
	var licht: Color = stil.licht
	var wand: Color = stil.wand
	var schief := 0.16 if raum == 2 else 0.0
	var m := r.get_center() + Vector2(0, r.size.y * 0.04)
	var h := r.size * Vector2(0.21, 0.19)
	var hinten: Array[Vector2] = []
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		hinten.append(m + (e * h).rotated(schief))
	var vorn: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var farben: Array[Color] = [wand.darkened(0.45), wand.darkened(0.12), stil.boden, wand.darkened(0.25)]
	for i in 4:
		var j := (i + 1) % 4
		# nach hinten heller: dort steht das Licht
		draw_polygon(PackedVector2Array([vorn[i], vorn[j], hinten[j], hinten[i]]),
			PackedColorArray([farben[i].darkened(0.4), farben[i].darkened(0.4), farben[i].lerp(licht, 0.35), farben[i].lerp(licht, 0.35)]))
	draw_colored_polygon(PackedVector2Array(hinten), wand.lerp(licht, 0.62))
	match raum:
		0:   # Straße: erleuchtete Fenster links und rechts, eine Laterne
			for i in 3:
				for seite: float in [-1.0, 1.0]:
					var t := 0.24 + i * 0.24
					var ort := Vector2(lerpf(r.size.x * 0.5, h.x, t) * seite, -r.size.y * lerpf(0.2, 0.06, t))
					draw_rect(Rect2(m + ort - Vector2(2.5, 4.0) * (1.3 - t), Vector2(5.0, 8.0) * (1.3 - t)), licht)
			draw_line(m + Vector2(h.x * 0.35, h.y), m + Vector2(h.x * 0.35, -h.y * 0.5), Color(0.06, 0.05, 0.04), 1.5)
			draw_circle(m + Vector2(h.x * 0.35, -h.y * 0.6), 3.0, Color(1.0, 0.93, 0.75))
		1:   # Kristallgarten: Kristalle wachsen aus dem Boden
			for k: Array in [[-0.36, 0.42, 0.4, -0.25], [-0.17, 0.33, 0.27, 0.12], [0.33, 0.4, 0.46, 0.22], [0.12, 0.3, 0.22, -0.1], [0.42, 0.46, 0.2, 0.5]]:
				var fuss := m + Vector2(r.size.x * float(k[0]), r.size.y * float(k[1]))
				var achse := Vector2(0, -r.size.y * float(k[2])).rotated(float(k[3]))
				var quer := achse.orthogonal() * 0.13
				draw_colored_polygon(PackedVector2Array([fuss - quer, fuss + achse * 0.78 - quer, fuss + achse, fuss]), licht.darkened(0.42))
				draw_colored_polygon(PackedVector2Array([fuss, fuss + achse, fuss + achse * 0.78 + quer, fuss + quer]), licht.lightened(0.15))
		_:   # Albtraum: Einer steht im Licht und schaut her
			var dunkel := Color(0.03, 0.01, 0.01)
			var fuss := m + Vector2(0, h.y * 1.5)
			var k := r.size.y * 0.5
			for t: Rect2 in [Rect2(-0.1, -0.98, 0.2, 0.2), Rect2(-0.13, -0.76, 0.26, 0.4), Rect2(-0.22, -0.76, 0.08, 0.48), Rect2(0.14, -0.76, 0.08, 0.52),
					Rect2(-0.12, -0.36, 0.1, 0.36), Rect2(0.03, -0.36, 0.1, 0.36)]:
				draw_rect(Rect2(fuss + t.position * k, t.size * k), dunkel)
			for x: float in [-0.055, 0.02]:
				draw_rect(Rect2(fuss + Vector2(x, -0.9) * k, Vector2(0.035, 0.035) * k), Color(1.0, 0.85, 0.7))
