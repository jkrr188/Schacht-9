class_name Skillbilder
extends RefCounted
## Die kleinen Bilder in den Knoten des Skilltrees, nur aus Linien und Flächen gezeichnet (keine Texturen).
## zeichnen(ci, name, mitte, r, farbe, breite): r ist der halbe Platz des Bildes. Neues Bild = ein Zweig im match.


static func zeichnen(ci: CanvasItem, name: String, m: Vector2, r: float, f: Color, b: float) -> void:
	match name:
		"visier":
			ci.draw_arc(m, r * 0.72, 0, TAU, 40, f, b, true)
			for i in 4:
				var richtung := Vector2.from_angle(i * PI * 0.5)
				ci.draw_line(m + richtung * r * 0.35, m + richtung * r * 1.05, f, b, true)
			ci.draw_circle(m, b * 0.9, f)
		"magazin":
			var kasten := _drehen(PackedVector2Array([Vector2(-0.32, -0.9), Vector2(0.32, -0.9), Vector2(0.42, 0.9), Vector2(-0.22, 0.9)]), m, r, -0.25)
			_umriss(ci, kasten, f, b)
			for i in 3:
				var y := -0.55 + i * 0.28
				ci.draw_line(_p(m, r, Vector2(-0.2, y), -0.25), _p(m, r, Vector2(0.22, y), -0.25), f, b * 0.8, true)
		"muenze":
			ci.draw_arc(m, r * 0.85, 0, TAU, 40, f, b, true)
			ci.draw_arc(m, r * 0.62, 0, TAU, 40, Color(f, 0.5), b * 0.6, true)
			ci.draw_line(m + Vector2(0, -r * 0.45), m + Vector2(0, r * 0.45), f, b, true)
			ci.draw_arc(m + Vector2(0, -r * 0.14), r * 0.22, PI * 0.5, PI * 1.9, 12, f, b * 0.8, true)
			ci.draw_arc(m + Vector2(0, r * 0.14), r * 0.22, -PI * 0.5, PI * 0.9, 12, f, b * 0.8, true)
		"patrone":
			for i in 2:
				var x := -0.3 + i * 0.6
				var huelle := PackedVector2Array([Vector2(x - 0.17, 0.9), Vector2(x - 0.17, -0.25), Vector2(x, -0.85),
					Vector2(x + 0.17, -0.25), Vector2(x + 0.17, 0.9)])
				_umriss(ci, _drehen(huelle, m, r, 0.0), f, b)
				ci.draw_line(_p(m, r, Vector2(x - 0.17, -0.2)), _p(m, r, Vector2(x + 0.17, -0.2)), f, b * 0.7, true)
		"kiste":
			_umriss(ci, _drehen(PackedVector2Array([Vector2(-0.85, -0.3), Vector2(0.85, -0.3), Vector2(0.85, 0.75), Vector2(-0.85, 0.75)]), m, r, 0.0), f, b)
			_umriss(ci, _drehen(PackedVector2Array([Vector2(-0.85, -0.3), Vector2(-0.6, -0.75), Vector2(0.6, -0.75), Vector2(0.85, -0.3)]), m, r, 0.0), f, b, false)
			ci.draw_rect(Rect2(_p(m, r, Vector2(-0.14, -0.1)), Vector2(r * 0.28, r * 0.3)), f)
		"flamme":
			var flamme := PackedVector2Array([Vector2(0, -0.95), Vector2(0.28, -0.4), Vector2(0.55, 0.05), Vector2(0.55, 0.45),
				Vector2(0.3, 0.82), Vector2(0, 0.92), Vector2(-0.3, 0.82), Vector2(-0.55, 0.45), Vector2(-0.45, -0.05), Vector2(-0.2, 0.15)])
			_umriss(ci, _drehen(flamme, m, r, 0.0), f, b)
			var innen := PackedVector2Array([Vector2(0, -0.15), Vector2(0.24, 0.35), Vector2(0, 0.7), Vector2(-0.24, 0.35)])
			ci.draw_colored_polygon(_drehen(innen, m, r, 0.0), Color(f, 0.8))
		"abpraller":
			var bahn := PackedVector2Array([Vector2(-0.95, -0.65), Vector2(-0.35, 0.55), Vector2(0.2, -0.45), Vector2(0.75, 0.4)])
			var p := _drehen(bahn, m, r, 0.0)
			ci.draw_polyline(p, f, b, true)
			var spitze := (p[3] - p[2]).normalized()
			ci.draw_colored_polygon(PackedVector2Array([p[3] + spitze * r * 0.3, p[3] + spitze.orthogonal() * r * 0.2,
				p[3] - spitze.orthogonal() * r * 0.2]), f)
			for i in [1, 2]:
				ci.draw_circle(p[i], b * 1.3, f)
			ci.draw_arc(_p(m, r, Vector2(-0.35, 0.78)), r * 0.16, 0, TAU, 12, Color(f, 0.6), b * 0.6, true)
		"herz":
			_herz(ci, m, r, f, b, false)
		"doppelherz":
			_herz(ci, m + Vector2(-r * 0.22, r * 0.05), r * 0.8, Color(f, 0.55), b, false)
			_herz(ci, m + Vector2(r * 0.22, -r * 0.05), r * 0.8, f, b, true)
		"pfeile":
			for i in 2:
				var x := -0.45 + i * 0.55
				ci.draw_polyline(_drehen(PackedVector2Array([Vector2(x, -0.65), Vector2(x + 0.45, 0), Vector2(x, 0.65)]), m, r, 0.0), f, b * 1.2, true)
		"funke":
			var stern := PackedVector2Array()
			for i in 8:
				var lang := 0.95 if i % 2 == 0 else 0.28
				stern.append(m + Vector2.from_angle(i * PI / 4.0 - PI * 0.5) * r * lang)
			_umriss(ci, stern, f, b)
			ci.draw_line(m + Vector2(-r * 0.2, 0), m + Vector2(r * 0.2, 0), f, b, true)
			ci.draw_line(m + Vector2(0, -r * 0.2), m + Vector2(0, r * 0.2), f, b, true)
		"tasche":
			_umriss(ci, _drehen(PackedVector2Array([Vector2(-0.75, -0.45), Vector2(0.75, -0.45), Vector2(0.7, 0.8), Vector2(-0.7, 0.8)]), m, r, 0.0), f, b)
			ci.draw_polyline(_drehen(PackedVector2Array([Vector2(-0.75, -0.45), Vector2(0, 0.15), Vector2(0.75, -0.45)]), m, r, 0.0), f, b, true)
			ci.draw_arc(_p(m, r, Vector2(0, -0.45)), r * 0.3, PI, TAU, 12, f, b, true)
		"blitz":
			ci.draw_colored_polygon(_drehen(PackedVector2Array([Vector2(0.15, -0.95), Vector2(-0.5, 0.12), Vector2(-0.02, 0.12),
				Vector2(-0.2, 0.95), Vector2(0.5, -0.15), Vector2(0.04, -0.15)]), m, r, 0.0), f)
		"schild":
			var schild := PackedVector2Array([Vector2(0, -0.9), Vector2(0.75, -0.6), Vector2(0.68, 0.15), Vector2(0, 0.92),
				Vector2(-0.68, 0.15), Vector2(-0.75, -0.6)])
			_umriss(ci, _drehen(schild, m, r, 0.0), f, b)
			ci.draw_line(_p(m, r, Vector2(0, -0.6)), _p(m, r, Vector2(0, 0.6)), Color(f, 0.6), b * 0.8, true)
			ci.draw_line(_p(m, r, Vector2(-0.45, -0.25)), _p(m, r, Vector2(0.45, -0.25)), Color(f, 0.6), b * 0.8, true)
		"kristall":
			var stein := PackedVector2Array([Vector2(0, -0.95), Vector2(0.45, -0.35), Vector2(0.3, 0.75), Vector2(0, 0.95),
				Vector2(-0.3, 0.75), Vector2(-0.45, -0.35)])
			_umriss(ci, _drehen(stein, m, r, 0.0), f, b)
			ci.draw_polyline(_drehen(PackedVector2Array([Vector2(-0.45, -0.35), Vector2(0, -0.1), Vector2(0.45, -0.35)]), m, r, 0.0), Color(f, 0.7), b * 0.7, true)
			ci.draw_line(_p(m, r, Vector2(0, -0.1)), _p(m, r, Vector2(0, 0.95)), Color(f, 0.5), b * 0.6, true)
		"kapsel":
			var hoehe := r * 0.75
			ci.draw_arc(m + Vector2(0, -hoehe * 0.6), r * 0.42, PI, TAU, 16, f, b, true)
			ci.draw_arc(m + Vector2(0, hoehe * 0.6), r * 0.42, 0, PI, 16, f, b, true)
			ci.draw_line(m + Vector2(-r * 0.42, -hoehe * 0.6), m + Vector2(-r * 0.42, hoehe * 0.6), f, b, true)
			ci.draw_line(m + Vector2(r * 0.42, -hoehe * 0.6), m + Vector2(r * 0.42, hoehe * 0.6), f, b, true)
			ci.draw_line(m + Vector2(-r * 0.42, 0), m + Vector2(r * 0.42, 0), f, b, true)
			ci.draw_circle(m + Vector2(0, hoehe * 0.55), r * 0.13, f)
		"magnet":
			ci.draw_arc(m + Vector2(0, r * 0.05), r * 0.55, 0, PI, 20, f, b * 2.2, true)
			for s in [-1, 1]:
				ci.draw_line(m + Vector2(s * r * 0.55, r * 0.05), m + Vector2(s * r * 0.55, -r * 0.6), f, b * 2.2, true)
				ci.draw_line(m + Vector2(s * r * 0.55 - r * 0.15, -r * 0.6), m + Vector2(s * r * 0.55 + r * 0.15, -r * 0.6), Color.WHITE, b * 1.2, true)
			for i in 3:
				ci.draw_circle(m + Vector2((i - 1) * r * 0.32, -r * 0.95), b * 0.9, Color(f, 0.8))
		"zins":
			ci.draw_line(_p(m, r, Vector2(-0.9, 0.85)), _p(m, r, Vector2(0.9, 0.85)), Color(f, 0.5), b * 0.8, true)
			for i in 4:
				var x := -0.75 + i * 0.45
				var h := 0.3 + i * 0.35
				ci.draw_rect(Rect2(_p(m, r, Vector2(x - 0.12, 0.8 - h)), Vector2(r * 0.24, r * h)), Color(f, 0.35 + 0.15 * i))
			ci.draw_polyline(_drehen(PackedVector2Array([Vector2(-0.85, 0.2), Vector2(-0.3, -0.1), Vector2(0.1, 0.05), Vector2(0.8, -0.75)]), m, r, 0.0), f, b, true)
			ci.draw_colored_polygon(_drehen(PackedVector2Array([Vector2(0.95, -0.92), Vector2(0.5, -0.78), Vector2(0.85, -0.45)]), m, r, 0.0), f)
		"bogen":
			var a := _p(m, r, Vector2(-0.85, 0.6))
			var z := _p(m, r, Vector2(0.85, 0.6))
			var zacken := PackedVector2Array([a])
			for i in range(1, 8):
				var t := i / 8.0
				var bogen := -sin(t * PI) * 1.2
				zacken.append(_p(m, r, Vector2(-0.85 + 1.7 * t, 0.6 + bogen + (0.18 if i % 2 == 0 else -0.18))))
			zacken.append(z)
			ci.draw_polyline(zacken, f, b, true)
			ci.draw_circle(a, b * 1.8, f)
			ci.draw_circle(z, b * 1.8, f)
		"uhr":
			ci.draw_arc(m, r * 0.82, 0, TAU, 40, f, b, true)
			ci.draw_line(m, m + Vector2(0, -r * 0.55), f, b, true)
			ci.draw_line(m, m + Vector2(r * 0.38, r * 0.12), f, b, true)
			for i in 12:
				var richtung := Vector2.from_angle(TAU * i / 12.0)
				ci.draw_line(m + richtung * r * (0.66 if i % 3 == 0 else 0.72), m + richtung * r * 0.8, Color(f, 0.7), b * 0.6, true)
			ci.draw_arc(m, r * 1.02, -PI * 0.15, PI * 0.35, 12, Color(f, 0.6), b * 0.7, true)
		"kern":
			ci.draw_circle(m, r * 0.32, f)
			ci.draw_arc(m, r * 0.52, 0, TAU, 32, Color(f, 0.7), b * 0.8, true)
			for i in 8:
				var richtung := Vector2.from_angle(TAU * i / 8.0 + PI / 8.0)
				var lang := 1.0 if i % 2 == 0 else 0.78
				ci.draw_line(m + richtung * r * 0.62, m + richtung * r * lang, f, b, true)
		"stern":
			var zacken := PackedVector2Array()
			for i in 10:
				zacken.append(Vector2.from_angle(TAU * i / 10.0 - PI * 0.5) * (0.95 if i % 2 == 0 else 0.42))
			var stern := _drehen(zacken, m, r, 0.0)
			ci.draw_colored_polygon(stern, Color(f, 0.3))
			_umriss(ci, stern, f, b)
		"salve":
			for i in 3:
				var y := -0.55 + i * 0.55
				ci.draw_line(_p(m, r, Vector2(-0.9, y)), _p(m, r, Vector2(0.45, y)), Color(f, 0.5 + 0.25 * i), b * 0.7, true)
				ci.draw_colored_polygon(_drehen(PackedVector2Array([Vector2(0.45, y - 0.16), Vector2(0.92, y), Vector2(0.45, y + 0.16)]), m, r, 0.0), f)
		"lunge":
			for seite in [-1.0, 1.0]:
				var fluegel := PackedVector2Array([Vector2(0.12 * seite, -0.45), Vector2(0.6 * seite, -0.3), Vector2(0.8 * seite, 0.35),
					Vector2(0.55 * seite, 0.85), Vector2(0.15 * seite, 0.6)])
				_umriss(ci, _drehen(fluegel, m, r, 0.0), f, b)
			ci.draw_line(_p(m, r, Vector2(0, -0.95)), _p(m, r, Vector2(0, -0.3)), f, b, true)
		"spritze":
			var koerper := PackedVector2Array([Vector2(-0.2, -0.55), Vector2(0.2, -0.55), Vector2(0.2, 0.45), Vector2(-0.2, 0.45)])
			_umriss(ci, _drehen(koerper, m, r, 0.6), f, b)
			ci.draw_line(_p(m, r, Vector2(0, 0.45), 0.6), _p(m, r, Vector2(0, 0.95), 0.6), f, b * 0.7, true)
			ci.draw_line(_p(m, r, Vector2(0, -0.55), 0.6), _p(m, r, Vector2(0, -0.85), 0.6), f, b, true)
			ci.draw_line(_p(m, r, Vector2(-0.3, -0.85), 0.6), _p(m, r, Vector2(0.3, -0.85), 0.6), f, b, true)
			ci.draw_colored_polygon(_drehen(PackedVector2Array([Vector2(-0.2, 0.0), Vector2(0.2, 0.0), Vector2(0.2, 0.45), Vector2(-0.2, 0.45)]), m, r, 0.6), Color(f, 0.5))
		"granate":
			ci.draw_arc(m + Vector2(0, r * 0.2), r * 0.62, 0, TAU, 32, f, b, true)
			ci.draw_rect(Rect2(_p(m, r, Vector2(-0.22, -0.68)), Vector2(r * 0.44, r * 0.28)), f)
			ci.draw_arc(_p(m, r, Vector2(0.38, -0.62)), r * 0.2, 0, TAU, 16, f, b * 0.7, true)
			ci.draw_line(_p(m, r, Vector2(-0.4, 0.2)), _p(m, r, Vector2(0.4, 0.2)), Color(f, 0.5), b * 0.6, true)
		"faust":
			_umriss(ci, _drehen(PackedVector2Array([Vector2(-0.6, -0.4), Vector2(0.55, -0.4), Vector2(0.7, 0.1), Vector2(0.5, 0.55),
				Vector2(-0.4, 0.55), Vector2(-0.65, 0.15)]), m, r, 0.0), f, b)
			for i in 3:
				var x := -0.25 + i * 0.3
				ci.draw_line(_p(m, r, Vector2(x, -0.4)), _p(m, r, Vector2(x, -0.05)), f, b * 0.7, true)
			ci.draw_line(_p(m, r, Vector2(-0.3, 0.55)), _p(m, r, Vector2(-0.3, 0.95)), f, b, true)
			ci.draw_line(_p(m, r, Vector2(0.35, 0.55)), _p(m, r, Vector2(0.35, 0.95)), f, b, true)
		"sturm":
			for i in 3:
				ci.draw_arc(m, r * (0.3 + i * 0.28), i * 1.3, i * 1.3 + PI * 1.3, 24, Color(f, 1.0 - i * 0.2), b, true)
			for i in 4:
				ci.draw_circle(m + Vector2.from_angle(TAU * i / 4.0 + 0.4) * r * 0.95, b * 1.2, f)
		"konfetti":
			var stuecke := [[Vector2(-0.6, -0.5), 0.4], [Vector2(0.4, -0.65), -0.5], [Vector2(0.65, 0.2), 0.9], [Vector2(-0.2, 0.1), -0.2],
				[Vector2(-0.6, 0.6), 1.2], [Vector2(0.2, 0.7), 0.1]]
			for s: Array in stuecke:
				var mitte: Vector2 = s[0]
				var dreh: float = s[1]
				ci.draw_colored_polygon(_drehen(PackedVector2Array([Vector2(-0.16, -0.07), Vector2(0.16, -0.07), Vector2(0.16, 0.07),
					Vector2(-0.16, 0.07)]), _p(m, r, mitte), r, dreh), f)
		"ente":
			ci.draw_arc(_p(m, r, Vector2(0.1, 0.3)), r * 0.55, 0, TAU, 32, f, b, true)
			ci.draw_arc(_p(m, r, Vector2(-0.25, -0.4)), r * 0.32, 0, TAU, 24, f, b, true)
			ci.draw_colored_polygon(_drehen(PackedVector2Array([Vector2(-0.55, -0.45), Vector2(-0.95, -0.35), Vector2(-0.55, -0.28)]), m, r, 0.0), f)
			ci.draw_circle(_p(m, r, Vector2(-0.3, -0.48)), b * 0.8, f)
		"megafon":
			_umriss(ci, _drehen(PackedVector2Array([Vector2(-0.7, -0.2), Vector2(0.4, -0.7), Vector2(0.4, 0.7), Vector2(-0.7, 0.2)]), m, r, 0.0), f, b)
			ci.draw_line(_p(m, r, Vector2(-0.5, 0.2)), _p(m, r, Vector2(-0.45, 0.7)), f, b, true)
			for i in 2:
				ci.draw_arc(_p(m, r, Vector2(0.45, 0.0)), r * (0.3 + i * 0.25), -0.7, 0.7, 12, Color(f, 0.8 - i * 0.3), b * 0.7, true)
		"mond":
			var sichel := PackedVector2Array()
			for i in 21:
				sichel.append(Vector2.from_angle(PI * 0.35 + PI * 1.3 * i / 20.0) * 0.85)
			for i in 21:
				sichel.append(Vector2(0.3, 0) + Vector2.from_angle(PI * 1.65 - PI * 1.3 * i / 20.0) * 0.62)
			var p := _drehen(sichel, m, r, 0.0)
			ci.draw_colored_polygon(p, Color(f, 0.3))
			_umriss(ci, p, f, b)
		"leer":
			ci.draw_arc(m, r * 0.8, 0, TAU, 32, f, b, true)
			ci.draw_line(_p(m, r, Vector2(-0.55, 0.55)), _p(m, r, Vector2(0.55, -0.55)), f, b, true)
		"glas":
			var kelch := PackedVector2Array([Vector2(-0.5, -0.85), Vector2(0.5, -0.85), Vector2(0.3, 0.1), Vector2(-0.3, 0.1)])
			_umriss(ci, _drehen(kelch, m, r, 0.0), f, b)
			ci.draw_line(_p(m, r, Vector2(0, 0.1)), _p(m, r, Vector2(0, 0.75)), f, b, true)
			ci.draw_line(_p(m, r, Vector2(-0.35, 0.8)), _p(m, r, Vector2(0.35, 0.8)), f, b, true)
			ci.draw_polyline(_drehen(PackedVector2Array([Vector2(0.1, -0.85), Vector2(-0.05, -0.5), Vector2(0.12, -0.3)]), m, r, 0.0), f, b * 0.7, true)
		"tropfen":
			var tropfen := PackedVector2Array([Vector2(0, -0.95)])
			for i in 17:
				tropfen.append(Vector2(0, 0.25) + Vector2.from_angle(-PI * 0.15 + PI * 1.3 * i / 16.0) * 0.6)
			var t := _drehen(tropfen, m, r, 0.0)
			ci.draw_colored_polygon(t, Color(f, 0.35))
			_umriss(ci, t, f, b)
		_:
			ci.draw_circle(m, r * 0.3, f)


static func _p(m: Vector2, r: float, p: Vector2, drehung := 0.0) -> Vector2:
	return m + p.rotated(drehung) * r


static func _drehen(punkte: PackedVector2Array, m: Vector2, r: float, drehung: float) -> PackedVector2Array:
	var aus := PackedVector2Array()
	for p in punkte:
		aus.append(_p(m, r, p, drehung))
	return aus


static func _umriss(ci: CanvasItem, punkte: PackedVector2Array, f: Color, b: float, zu := true) -> void:
	var linie := punkte.duplicate()
	if zu:
		linie.append(punkte[0])
	ci.draw_polyline(linie, f, b, true)


static func _herz(ci: CanvasItem, m: Vector2, r: float, f: Color, b: float, voll: bool) -> void:
	var punkte := PackedVector2Array()
	for i in 40:
		var t := TAU * i / 40.0
		var x := 16.0 * pow(sin(t), 3)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		punkte.append(m + Vector2(x, -y - 2.0) / 17.0 * r)
	if voll:
		ci.draw_colored_polygon(punkte, Color(f, 0.35))
	_umriss(ci, punkte, f, b)
