extends RefCounted
## Die Bilder der Menüs im Klub 09, nur aus Linien und Flächen gezeichnet (wie die Skillbilder, aber kräftiger:
## Umriss plus durchscheinende Füllung, damit sie auch klein auf einer Münze lesbar bleiben).
## zeichnen(ci, motiv, mitte, r, farbe, breite): r ist der halbe Platz des Bildes. Unbekannte Motive zeichnet Skillbilder.
## Dazu Spielkarten (Blackjack, Rot oder Schwarz) und die Druckuhr des Grubendrucks.

const KARTE := Color("efe6cf")
const ROT := Color("b3261e")
const SCHWARZ := Color("17191b")
const DRUCK_GUT := Color("6fe799")
const DRUCK_KNAPP := Color("ffb448")
const DRUCK_ROT := Color("ff4d31")

static var _stempel: Font


## Schablonenschrift für Titel und Siegel (Big Shoulders Stencil, kräftig geschnitten).
static func stempelschrift() -> Font:
	if not _stempel:
		var v := FontVariation.new()
		v.base_font = load("res://assets/schriften/big_shoulders_stencil.ttf")
		v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
		_stempel = v
	return _stempel


static func zeichnen(ci: CanvasItem, motiv: String, m: Vector2, r: float, f: Color, b: float) -> void:
	var hell := Color(f, 0.22)
	match motiv:
		"punkte":
			ci.draw_circle(m, r * 0.86, hell)
			ci.draw_arc(m, r * 0.86, 0, TAU, 40, f, b, true)
			ci.draw_arc(m, r * 0.6, 0, TAU, 32, Color(f, 0.55), b * 0.55, true)
			_buchstabe(ci, "P", m, r * 1.0, f)
		"kristall":
			var stein := _p(m, r, [Vector2(0, -0.95), Vector2(0.55, -0.38), Vector2(0.4, 0.92), Vector2(-0.4, 0.92), Vector2(-0.55, -0.38)])
			ci.draw_colored_polygon(stein, Color(f, 0.28))
			_umriss(ci, stein, f, b)
			ci.draw_polyline(_p(m, r, [Vector2(-0.55, -0.38), Vector2(0, -0.12), Vector2(0.55, -0.38)]), f, b * 0.7, true)
			ci.draw_line(_q(m, r, Vector2(0, -0.12)), _q(m, r, Vector2(0, 0.92)), Color(f, 0.6), b * 0.6, true)
		"kern":
			var sechs := PackedVector2Array()
			for i in 6:
				sechs.append(m + Vector2.from_angle(PI / 6.0 + i * PI / 3.0) * r * 0.92)
			_umriss(ci, sechs, f, b * 0.85)
			ci.draw_circle(m, r * 0.46, Color(f, 0.4))
			ci.draw_arc(m, r * 0.46, 0, TAU, 28, f, b * 0.8, true)
			ci.draw_circle(m, r * 0.16, f)
		"resonanz":
			ci.draw_circle(m, r * 0.42, Color(f, 0.35))
			ci.draw_arc(m, r * 0.42, 0, TAU, 28, f, b, true)
			ci.draw_circle(m, r * 0.13, f)
			for i in 3:
				var a := -PI * 0.5 + i * TAU / 3.0
				ci.draw_arc(m, r * 0.78, a - 0.55, a + 0.55, 12, Color(f, 0.85), b * 0.8, true)
		"stern", "stern_leer":
			var zacken := PackedVector2Array()
			for i in 10:
				zacken.append(m + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * r * (0.95 if i % 2 == 0 else 0.42))
			if motiv == "stern":
				ci.draw_colored_polygon(zacken, f)
			else:
				_umriss(ci, zacken, Color(f, 0.45), b * 0.7)
		"waage":
			ci.draw_line(_q(m, r, Vector2(0, -0.85)), _q(m, r, Vector2(0, 0.78)), f, b, true)
			ci.draw_line(_q(m, r, Vector2(-0.82, -0.55)), _q(m, r, Vector2(0.82, -0.55)), f, b, true)
			ci.draw_line(_q(m, r, Vector2(-0.45, 0.82)), _q(m, r, Vector2(0.45, 0.82)), f, b, true)
			for s in [-1.0, 1.0]:
				var mitte := Vector2(0.66 * s, 0.12)
				var schale := PackedVector2Array([_q(m, r, mitte + Vector2(-0.32, 0))])
				for i in 9:
					schale.append(m + (mitte + Vector2.from_angle(PI * i / 8.0) * Vector2(0.32, 0.24)) * r)
				ci.draw_colored_polygon(schale, hell)
				ci.draw_polyline(schale, f, b * 0.8, true)
				ci.draw_line(_q(m, r, Vector2(0.82 * s, -0.55)), _q(m, r, mitte + Vector2(-0.32, 0)), Color(f, 0.7), b * 0.5, true)
				ci.draw_line(_q(m, r, Vector2(0.82 * s, -0.55)), _q(m, r, mitte + Vector2(0.32, 0)), Color(f, 0.7), b * 0.5, true)
		"blase":
			var blase := PackedVector2Array()
			for i in 25:
				blase.append(m + Vector2(0, -0.12 * r) + Vector2.from_angle(PI * 0.62 + TAU * 0.9 * i / 24.0) * Vector2(0.9, 0.66) * r)
			blase.append(_q(m, r, Vector2(-0.62, 0.86)))
			ci.draw_colored_polygon(blase, hell)
			_umriss(ci, blase, f, b)
			for i in 3:
				ci.draw_circle(_q(m, r, Vector2(-0.38 + i * 0.38, -0.12)), b * 0.95, f)
		"rohrpost":
			var kapsel := _stadion(m + Vector2(0, 0.3) * r, r * 0.78, r * 0.3)
			ci.draw_colored_polygon(kapsel, hell)
			_umriss(ci, kapsel, f, b)
			for s in [-1.0, 1.0]:
				ci.draw_line(_q(m, r, Vector2(0.34 * s, 0.02)), _q(m, r, Vector2(0.34 * s, 0.58)), f, b * 0.7, true)
			ci.draw_line(_q(m, r, Vector2(0, -0.95)), _q(m, r, Vector2(0, -0.3)), f, b, true)
			ci.draw_polyline(_p(m, r, [Vector2(-0.24, -0.52), Vector2(0, -0.28), Vector2(0.24, -0.52)]), f, b, true)
		"schloss":
			var koerper := _p(m, r, [Vector2(-0.62, -0.08), Vector2(0.62, -0.08), Vector2(0.62, 0.88), Vector2(-0.62, 0.88)])
			ci.draw_colored_polygon(koerper, hell)
			_umriss(ci, koerper, f, b)
			ci.draw_arc(_q(m, r, Vector2(0, -0.38)), r * 0.36, PI, TAU, 14, f, b, true)
			for s in [-1.0, 1.0]:
				ci.draw_line(_q(m, r, Vector2(0.36 * s, -0.38)), _q(m, r, Vector2(0.36 * s, -0.08)), f, b, true)
			ci.draw_circle(_q(m, r, Vector2(0, 0.32)), b * 1.1, f)
			ci.draw_line(_q(m, r, Vector2(0, 0.32)), _q(m, r, Vector2(0, 0.6)), f, b * 0.8, true)
		"tuer":
			var tuer := _p(m, r, [Vector2(-0.5, -0.9), Vector2(0.5, -0.9), Vector2(0.5, 0.86), Vector2(-0.5, 0.86)])
			ci.draw_colored_polygon(tuer, hell)
			_umriss(ci, tuer, f, b)
			ci.draw_circle(_q(m, r, Vector2(0.28, 0.06)), b * 1.1, f)
			ci.draw_line(_q(m, r, Vector2(-0.9, 0.9)), _q(m, r, Vector2(0.9, 0.9)), f, b, true)
			ci.draw_colored_polygon(_p(m, r, [Vector2(0.5, -0.9), Vector2(0.9, -0.6), Vector2(0.9, 0.9), Vector2(0.5, 0.86)]), Color(f, 0.12))
		"schaedel":
			var kopf := PackedVector2Array()
			for i in 19:
				kopf.append(m + Vector2(0, -0.18 * r) + Vector2.from_angle(PI * 0.78 + PI * 1.44 * i / 18.0) * r * 0.74)
			kopf.append_array(_p(m, r, [Vector2(0.42, 0.44), Vector2(0.42, 0.86), Vector2(-0.42, 0.86), Vector2(-0.42, 0.44)]))
			ci.draw_colored_polygon(kopf, hell)
			_umriss(ci, kopf, f, b)
			for s in [-1.0, 1.0]:
				ci.draw_circle(_q(m, r, Vector2(0.27 * s, -0.12)), r * 0.17, f)
			ci.draw_colored_polygon(_p(m, r, [Vector2(0, 0.12), Vector2(0.09, 0.3), Vector2(-0.09, 0.3)]), f)
			for x in [-0.14, 0.14]:
				ci.draw_line(_q(m, r, Vector2(x, 0.6)), _q(m, r, Vector2(x, 0.86)), f, b * 0.6, true)
		"haken":
			ci.draw_polyline(_p(m, r, [Vector2(-0.78, 0.02), Vector2(-0.24, 0.6), Vector2(0.82, -0.6)]), f, b * 1.3, true)
		"kreuz":
			ci.draw_line(_q(m, r, Vector2(-0.62, -0.62)), _q(m, r, Vector2(0.62, 0.62)), f, b * 1.2, true)
			ci.draw_line(_q(m, r, Vector2(0.62, -0.62)), _q(m, r, Vector2(-0.62, 0.62)), f, b * 1.2, true)
		"pfeil", "zurueck":
			var s := 1.0 if motiv == "pfeil" else -1.0
			ci.draw_line(_q(m, r, Vector2(-0.82 * s, 0)), _q(m, r, Vector2(0.72 * s, 0)), f, b * 1.2, true)
			ci.draw_polyline(_p(m, r, [Vector2(0.3 * s, -0.46), Vector2(0.8 * s, 0), Vector2(0.3 * s, 0.46)]), f, b * 1.2, true)
		"karte":
			var blatt := _p(m, r, [Vector2(-0.58, -0.88), Vector2(0.58, -0.88), Vector2(0.58, 0.88), Vector2(-0.58, 0.88)])
			ci.draw_colored_polygon(blatt, hell)
			_umriss(ci, blatt, f, b)
			_buchstabe(ci, "A", m, r * 1.05, f)
		"rad":
			for s in 2:
				var haelfte := PackedVector2Array([m])
				for i in 17:
					haelfte.append(m + Vector2.from_angle(-PI * 0.5 + PI * s + PI * i / 16.0) * r * 0.86)
				ci.draw_colored_polygon(haelfte, ROT if s == 0 else SCHWARZ.lightened(0.08))
			ci.draw_arc(m, r * 0.86, 0, TAU, 40, f, b, true)
			ci.draw_line(_q(m, r, Vector2(0, -0.86)), _q(m, r, Vector2(0, 0.86)), f, b * 0.6, true)
			ci.draw_circle(m, r * 0.22, f)
		"rot", "schwarz":
			var blatt := _p(m, r, [Vector2(-0.62, -0.9), Vector2(0.62, -0.9), Vector2(0.62, 0.9), Vector2(-0.62, 0.9)])
			ci.draw_colored_polygon(blatt, KARTE)
			_umriss(ci, blatt, f, b * 0.7)
			_zeichen(ci, 0 if motiv == "rot" else 2, m, r * 0.48, ROT if motiv == "rot" else SCHWARZ)
		"kiste":
			var kasten := _p(m, r, [Vector2(-0.86, -0.28), Vector2(0.86, -0.28), Vector2(0.86, 0.82), Vector2(-0.86, 0.82)])
			ci.draw_colored_polygon(kasten, hell)
			_umriss(ci, kasten, f, b)
			ci.draw_polyline(_p(m, r, [Vector2(-0.86, -0.28), Vector2(-0.64, -0.74), Vector2(0.64, -0.74), Vector2(0.86, -0.28)]), f, b, true)
			ci.draw_line(_q(m, r, Vector2(-0.86, 0.27)), _q(m, r, Vector2(0.86, 0.27)), Color(f, 0.5), b * 0.6, true)
			ci.draw_circle(_q(m, r, Vector2(0, 0.24)), r * 0.2, Color("c84a35"))
		"druck":
			var a0 := PI * 0.82
			var a1 := PI * 2.18
			ci.draw_arc(m + Vector2(0, 0.18) * r, r * 0.8, a0, a0 + (a1 - a0) * 0.65, 16, DRUCK_GUT, b, true)
			ci.draw_arc(m + Vector2(0, 0.18) * r, r * 0.8, a0 + (a1 - a0) * 0.65, a0 + (a1 - a0) * 0.9, 8, DRUCK_KNAPP, b, true)
			ci.draw_arc(m + Vector2(0, 0.18) * r, r * 0.8, a0 + (a1 - a0) * 0.9, a1, 6, DRUCK_ROT, b, true)
			var zeiger := m + Vector2(0, 0.18) * r
			ci.draw_line(zeiger, zeiger + Vector2.from_angle(PI * 1.78) * r * 0.66, f, b, true)
			ci.draw_circle(zeiger, b * 1.3, f)
		"patrone":
			for x in [-0.3, 0.3]:
				var huelle := _p(m, r, [Vector2(x - 0.18, 0.9), Vector2(x - 0.18, -0.22), Vector2(x, -0.88), Vector2(x + 0.18, -0.22), Vector2(x + 0.18, 0.9)])
				ci.draw_colored_polygon(huelle, Color(f, 0.3))
				_umriss(ci, huelle, f, b * 0.85)
				ci.draw_line(_q(m, r, Vector2(x - 0.18, -0.16)), _q(m, r, Vector2(x + 0.18, -0.16)), f, b * 0.7, true)
		"ampulle":
			var glas := _p(m, r, [Vector2(-0.2, -0.9), Vector2(0.2, -0.9), Vector2(0.2, -0.56), Vector2(0.44, -0.3), Vector2(0.44, 0.86),
				Vector2(-0.44, 0.86), Vector2(-0.44, -0.3), Vector2(-0.2, -0.56)])
			ci.draw_colored_polygon(glas, Color(f, 0.12))
			ci.draw_colored_polygon(_p(m, r, [Vector2(-0.44, 0.12), Vector2(0.44, 0.12), Vector2(0.44, 0.86), Vector2(-0.44, 0.86)]), Color(f, 0.75))
			_umriss(ci, glas, f, b)
		"granate":
			var koerper := PackedVector2Array()
			for i in 32:
				koerper.append(m + Vector2(0, 0.2) * r + Vector2.from_angle(TAU * i / 32.0) * Vector2(0.56, 0.66) * r)
			ci.draw_colored_polygon(koerper, hell)
			_umriss(ci, koerper, f, b)
			ci.draw_line(_q(m, r, Vector2(-0.56, 0.2)), _q(m, r, Vector2(0.56, 0.2)), Color(f, 0.55), b * 0.6, true)
			ci.draw_line(_q(m, r, Vector2(0, -0.46)), _q(m, r, Vector2(0, 0.86)), Color(f, 0.55), b * 0.6, true)
			ci.draw_colored_polygon(_p(m, r, [Vector2(-0.2, -0.82), Vector2(0.2, -0.82), Vector2(0.2, -0.46), Vector2(-0.2, -0.46)]), f)
			ci.draw_arc(_q(m, r, Vector2(0.42, -0.7)), r * 0.2, 0, TAU, 14, f, b * 0.7, true)
		"blitz":
			var blitz := _p(m, r, [Vector2(0.18, -0.95), Vector2(-0.6, 0.12), Vector2(-0.06, 0.12), Vector2(-0.22, 0.95), Vector2(0.6, -0.2), Vector2(0.06, -0.2)])
			ci.draw_colored_polygon(blitz, Color(f, 0.4))
			_umriss(ci, blitz, f, b)
		"beutel":
			var sack := _p(m, r, [Vector2(-0.38, -0.42), Vector2(-0.72, 0.12), Vector2(-0.66, 0.66), Vector2(-0.3, 0.9), Vector2(0.3, 0.9),
				Vector2(0.66, 0.66), Vector2(0.72, 0.12), Vector2(0.38, -0.42)])
			ci.draw_colored_polygon(sack, Color(f, 0.28))
			_umriss(ci, sack, f, b)
			ci.draw_polyline(_p(m, r, [Vector2(-0.38, -0.42), Vector2(-0.48, -0.82), Vector2(-0.12, -0.6), Vector2(0, -0.9),
				Vector2(0.12, -0.6), Vector2(0.48, -0.82), Vector2(0.38, -0.42)]), f, b * 0.8, true)
			for p: Vector2 in [Vector2(-0.24, 0.3), Vector2(0.2, 0.5), Vector2(0.08, 0.12)]:
				ci.draw_circle(_q(m, r, p), r * 0.1, Color(f, 0.7))
		"phasenkern":
			ci.draw_circle(m, r * 0.3, Color(f, 0.6))
			for i in 3:
				var bahn := PackedVector2Array()
				for j in 33:
					bahn.append(m + (Vector2.from_angle(TAU * j / 32.0) * Vector2(0.9, 0.34)).rotated(i * PI / 3.0) * r)
				ci.draw_polyline(bahn, Color(f, 0.9 - i * 0.2), b * 0.7, true)
		"daempfer":
			var rohr := _p(m, r, [Vector2(-0.92, -0.26), Vector2(0.7, -0.26), Vector2(0.7, 0.26), Vector2(-0.92, 0.26)])
			ci.draw_colored_polygon(rohr, hell)
			_umriss(ci, rohr, f, b)
			for x in [-0.5, -0.15, 0.2]:
				ci.draw_line(_q(m, r, Vector2(x, -0.26)), _q(m, r, Vector2(x, 0.26)), Color(f, 0.6), b * 0.6, true)
			ci.draw_line(_q(m, r, Vector2(0.7, 0)), _q(m, r, Vector2(0.95, 0)), f, b * 1.4, true)
			for i in 3:
				ci.draw_arc(_q(m, r, Vector2(0.95, 0)), r * (0.25 + i * 0.18), -0.5, 0.5, 6, Color(f, 0.5 - i * 0.14), b * 0.5, true)
		_:
			Skillbilder.zeichnen(ci, motiv, m, r, f, b)


## Spielkarte in rechteck: rang 1–13 (Ass bis König), 0 = verdeckt (Rücken mit Siegel). farbe 0–3: Herz, Karo, Pik, Kreuz.
static func spielkarte(ci: CanvasItem, rechteck: Rect2, rang: int, farbe: int, schrift: Font) -> void:
	var grund := StyleBoxFlat.new()
	grund.set_corner_radius_all(int(rechteck.size.x * 0.09))
	grund.shadow_color = Color(0, 0, 0, 0.45)
	grund.shadow_size = int(rechteck.size.x * 0.08)
	grund.shadow_offset = Vector2(0, rechteck.size.x * 0.05)
	if rang <= 0:
		grund.bg_color = Color("4a1612")
		grund.border_color = Color("d9a55a")
		grund.set_border_width_all(maxi(2, int(rechteck.size.x * 0.035)))
		ci.draw_style_box(grund, rechteck)
		var innen := rechteck.grow(-rechteck.size.x * 0.12)
		var schritt := rechteck.size.x * 0.14
		var x := innen.position.x - innen.size.y
		while x < innen.end.x:
			var a := Vector2(maxf(x, innen.position.x), innen.position.y + maxf(0.0, innen.position.x - x))
			var e := Vector2(minf(x + innen.size.y, innen.end.x), innen.position.y + minf(innen.size.y, innen.end.x - x))
			ci.draw_line(a, e, Color("6b231b"), rechteck.size.x * 0.035)
			x += schritt
		ci.draw_circle(rechteck.get_center(), rechteck.size.x * 0.2, Color("d9a55a"))
		_buchstabe(ci, "09", rechteck.get_center(), rechteck.size.x * 0.26, Color("4a1612"), stempelschrift())
		return
	grund.bg_color = KARTE
	grund.border_color = Color(1, 1, 1, 0.6)
	grund.set_border_width_all(1)
	ci.draw_style_box(grund, rechteck)
	var f := ROT if farbe < 2 else SCHWARZ
	var name: String = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][clampi(rang, 1, 13) - 1]
	var w := rechteck.size.x
	var ecke := rechteck.position + Vector2(w * 0.08, w * 0.08)
	ci.draw_string(schrift, ecke + Vector2(0, w * 0.3), name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(w * 0.32), f)
	_zeichen(ci, farbe, ecke + Vector2(w * 0.1, w * 0.46), w * 0.09, f)
	_zeichen(ci, farbe, rechteck.get_center() + Vector2(0, w * 0.1), w * 0.24, f)


## Druckuhr: Halbkreis grün bis 65 %, orange bis 90 %, dann rot; Zeiger bei wert (0 … 1), zittern wackelt ihn.
static func druckuhr(ci: CanvasItem, rechteck: Rect2, wert: float, zittern: float, schrift: Font) -> void:
	var r := minf(rechteck.size.x * 0.42, rechteck.size.y * 0.56)
	var m := Vector2(rechteck.get_center().x, rechteck.position.y + rechteck.size.y * 0.6)
	var b := r * 0.15
	var a0 := PI * 0.82
	var a1 := PI * 2.18
	var stufen := [[0.0, 0.65, DRUCK_GUT], [0.65, 0.9, DRUCK_KNAPP], [0.9, 1.0, DRUCK_ROT]]
	ci.draw_arc(m, r, a0, a1, 48, Color(1, 1, 1, 0.07), b * 1.5, true)
	for s: Array in stufen:
		ci.draw_arc(m, r, a0 + (a1 - a0) * float(s[0]), a0 + (a1 - a0) * float(s[1]), 24, Color(s[2] as Color, 0.85), b, true)
	for i in 11:
		var a := a0 + (a1 - a0) * i / 10.0
		ci.draw_line(m + Vector2.from_angle(a) * r * 0.74, m + Vector2.from_angle(a) * r * 0.82, Color(1, 1, 1, 0.35), b * 0.25, true)
	var w := clampf(wert, 0.0, 1.0)
	var a := a0 + (a1 - a0) * w + zittern
	var farbe: Color = DRUCK_GUT if w < 0.65 else (DRUCK_KNAPP if w < 0.9 else DRUCK_ROT)
	ci.draw_line(m, m + Vector2.from_angle(a) * r * 0.86, KARTE, b * 0.55, true)
	ci.draw_circle(m, b * 0.9, KARTE)
	ci.draw_string(schrift, m + Vector2(-r, r * 0.62), "%d %%" % roundi(w * 100), HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(r * 0.4), farbe)


static func _zeichen(ci: CanvasItem, farbe: int, m: Vector2, r: float, f: Color) -> void:
	match farbe:
		0:
			var herz := PackedVector2Array()
			for i in 32:
				var t := TAU * i / 32.0
				herz.append(m + Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) - 2.0) / 17.0 * r)
			ci.draw_colored_polygon(herz, f)
		1:
			ci.draw_colored_polygon(_p(m, r, [Vector2(0, -1), Vector2(0.7, 0), Vector2(0, 1), Vector2(-0.7, 0)]), f)
		2:
			var pik := PackedVector2Array()
			for i in 32:
				var t := TAU * i / 32.0
				pik.append(m + Vector2(16.0 * pow(sin(t), 3), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t) - 4.0) / 17.0 * r)
			ci.draw_colored_polygon(pik, f)
			ci.draw_colored_polygon(_p(m, r, [Vector2(0, 0.2), Vector2(0.3, 0.95), Vector2(-0.3, 0.95)]), f)
		_:
			for p: Vector2 in [Vector2(0, -0.45), Vector2(-0.45, 0.12), Vector2(0.45, 0.12)]:
				ci.draw_circle(m + p * r, r * 0.36, f)
			ci.draw_colored_polygon(_p(m, r, [Vector2(0, 0.0), Vector2(0.28, 0.95), Vector2(-0.28, 0.95)]), f)


static func _buchstabe(ci: CanvasItem, zeichen: String, m: Vector2, hoehe: float, f: Color, schrift: Font = null) -> void:
	var s := schrift if schrift else Schilder.schrift("druck")
	var groesse := maxi(6, int(hoehe))
	var breite := s.get_string_size(zeichen, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse)
	ci.draw_string(s, m + Vector2(-breite.x * 0.5, groesse * 0.36), zeichen, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse, f)


static func _q(m: Vector2, r: float, p: Vector2) -> Vector2:
	return m + p * r


static func _p(m: Vector2, r: float, punkte: Array) -> PackedVector2Array:
	var aus := PackedVector2Array()
	for p: Vector2 in punkte:
		aus.append(m + p * r)
	return aus


static func _stadion(m: Vector2, halb: float, r: float) -> PackedVector2Array:
	var aus := PackedVector2Array()
	for i in 13:
		aus.append(m + Vector2(halb - r, 0) + Vector2.from_angle(-PI * 0.5 + PI * i / 12.0) * r)
	for i in 13:
		aus.append(m - Vector2(halb - r, 0) + Vector2.from_angle(PI * 0.5 + PI * i / 12.0) * r)
	return aus


static func _umriss(ci: CanvasItem, punkte: PackedVector2Array, f: Color, b: float) -> void:
	var linie := punkte.duplicate()
	linie.append(punkte[0])
	ci.draw_polyline(linie, f, b, true)
