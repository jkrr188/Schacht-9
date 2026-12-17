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
		# --- Implantate (Der Stuhl) ---
		"lazarus":
			var herz := _herz(m + Vector2(0, 0.05) * r, r * 0.86)
			ci.draw_colored_polygon(herz, hell)
			_umriss(ci, herz, f, b)
			ci.draw_polyline(_p(m, r, [Vector2(-0.95, 0.05), Vector2(-0.42, 0.05), Vector2(-0.24, -0.4), Vector2(-0.02, 0.5),
				Vector2(0.18, -0.12), Vector2(0.3, 0.05), Vector2(0.95, 0.05)]), Color.WHITE.lerp(f, 0.4), b * 0.85, true)
		"phantom":
			var geist := PackedVector2Array()
			for i in 13:
				geist.append(m + Vector2(0, -0.2) * r + Vector2.from_angle(PI + PI * i / 12.0) * r * 0.62)
			for i in 7:
				geist.append(_q(m, r, Vector2(0.62 - i * 0.207, 0.78 + (0.14 if i % 2 == 1 else 0.0))))
			ci.draw_colored_polygon(geist, Color(f, 0.16))
			_umriss(ci, geist, Color(f, 0.85), b)
			for s in [-1.0, 1.0]:
				ci.draw_colored_polygon(_p(m, r, [Vector2(0.24 * s, -0.3), Vector2(0.12 * s, -0.12), Vector2(0.24 * s, 0.02), Vector2(0.36 * s, -0.12)]), f)
			for y in [0.28, 0.46]:
				ci.draw_line(_q(m, r, Vector2(-0.95, y)), _q(m, r, Vector2(-0.7, y)), Color(f, 0.5), b * 0.5, true)
				ci.draw_line(_q(m, r, Vector2(0.7, y - 0.1)), _q(m, r, Vector2(0.95, y - 0.1)), Color(f, 0.5), b * 0.5, true)
		"blutreaktor":
			for i in 8:
				var a := TAU * i / 8.0
				ci.draw_line(m + Vector2.from_angle(a) * r * 0.72, m + Vector2.from_angle(a) * r * 0.94, f, b * 1.3, true)
			ci.draw_arc(m, r * 0.74, 0, TAU, 36, f, b, true)
			var tropfen := PackedVector2Array([_q(m, r, Vector2(0, -0.56))])
			for i in 15:
				tropfen.append(m + Vector2(0, 0.14) * r + Vector2.from_angle(-PI * 0.17 + PI * 1.34 * i / 14.0) * r * 0.32)
			ci.draw_colored_polygon(tropfen, Color(f, 0.75))
			_umriss(ci, tropfen, f, b * 0.7)
		"chronos":
			var glas := _p(m, r, [Vector2(-0.52, -0.82), Vector2(0.52, -0.82), Vector2(0.08, 0), Vector2(0.52, 0.82), Vector2(-0.52, 0.82), Vector2(-0.08, 0)])
			ci.draw_colored_polygon(glas, Color(f, 0.12))
			ci.draw_colored_polygon(_p(m, r, [Vector2(-0.3, -0.52), Vector2(0.3, -0.52), Vector2(0.06, -0.06), Vector2(-0.06, -0.06)]), Color(f, 0.7))
			ci.draw_colored_polygon(_p(m, r, [Vector2(0, 0.42), Vector2(0.44, 0.74), Vector2(-0.44, 0.74)]), Color(f, 0.7))
			ci.draw_line(_q(m, r, Vector2(0, 0)), _q(m, r, Vector2(0, 0.42)), Color(f, 0.7), b * 0.5, true)
			_umriss(ci, glas, f, b)
			for y in [-0.9, 0.9]:
				ci.draw_line(_q(m, r, Vector2(-0.72, y)), _q(m, r, Vector2(0.72, y)), f, b * 1.3, true)
		"schwarzes_herz":
			var herz := _herz(m + Vector2(0, 0.05) * r, r * 0.92)
			ci.draw_colored_polygon(herz, Color(0.05, 0.04, 0.04, 0.95))
			_umriss(ci, herz, f, b)
			ci.draw_polyline(_p(m, r, [Vector2(0.05, -0.42), Vector2(-0.12, -0.12), Vector2(0.12, 0.12), Vector2(-0.06, 0.44)]), f, b * 0.7, true)
			ci.draw_circle(_q(m, r, Vector2(-0.38, -0.3)), b * 0.9, Color(f, 0.8))
		"quantenanker":
			ci.draw_arc(_q(m, r, Vector2(0, -0.7)), r * 0.18, 0, TAU, 16, f, b, true)
			ci.draw_line(_q(m, r, Vector2(0, -0.52)), _q(m, r, Vector2(0, 0.84)), f, b * 1.1, true)
			ci.draw_line(_q(m, r, Vector2(-0.4, -0.3)), _q(m, r, Vector2(0.4, -0.3)), f, b, true)
			ci.draw_arc(_q(m, r, Vector2(0, 0.24)), r * 0.62, PI * 0.12, PI * 0.88, 18, f, b * 1.1, true)
			for s in [-1.0, 1.0]:
				var spitze := _q(m, r, Vector2(0.6 * s, 0.4))
				ci.draw_colored_polygon(PackedVector2Array([spitze + Vector2(0, -0.26) * r, spitze + Vector2(0.18 * s, 0.02) * r, spitze + Vector2(-0.14 * s, 0.06) * r]), f)
			for i in 3:
				ci.draw_arc(m, r * (0.98 - i * 0.0), -PI * 0.95 + i * 0.5, -PI * 0.75 + i * 0.5, 6, Color(f, 0.4), b * 0.5, true)
		"grubenauge":
			var auge := PackedVector2Array()
			for i in 17:
				auge.append(m + Vector2(cos(PI * i / 16.0) * 0.92, -sin(PI * i / 16.0) * 0.5) * r)
			for i in range(1, 16):
				auge.append(m + Vector2(cos(PI + PI * i / 16.0) * 0.92, -sin(PI + PI * i / 16.0) * 0.5) * r)
			ci.draw_colored_polygon(auge, hell)
			_umriss(ci, auge, f, b)
			var raute := _p(m, r, [Vector2(0, -0.34), Vector2(0.24, 0), Vector2(0, 0.34), Vector2(-0.24, 0)])
			ci.draw_colored_polygon(raute, f)
			for a in [-PI * 0.75, -PI * 0.5, -PI * 0.25]:
				ci.draw_line(m + Vector2.from_angle(a) * r * 0.66, m + Vector2.from_angle(a) * r * 0.95, Color(f, 0.6), b * 0.6, true)
		"akkordlohn":
			ci.draw_circle(m, r * 0.86, hell)
			ci.draw_arc(m, r * 0.86, 0, TAU, 40, f, b, true)
			for i in 4:
				var x := -0.42 + i * 0.24
				ci.draw_line(_q(m, r, Vector2(x, -0.4)), _q(m, r, Vector2(x, 0.4)), f, b * 0.9, true)
			ci.draw_line(_q(m, r, Vector2(-0.6, 0.32)), _q(m, r, Vector2(0.5, -0.32)), Color.WHITE.lerp(f, 0.3), b * 0.9, true)
		"adrenalin":
			var dreh := -PI * 0.25
			var rohr := PackedVector2Array()
			for p: Vector2 in [Vector2(-0.2, -0.5), Vector2(0.2, -0.5), Vector2(0.2, 0.42), Vector2(-0.2, 0.42)]:
				rohr.append(m + p.rotated(dreh) * r)
			ci.draw_colored_polygon(rohr, Color(f, 0.2))
			var fuell := PackedVector2Array()
			for p: Vector2 in [Vector2(-0.2, -0.05), Vector2(0.2, -0.05), Vector2(0.2, 0.42), Vector2(-0.2, 0.42)]:
				fuell.append(m + p.rotated(dreh) * r)
			ci.draw_colored_polygon(fuell, Color(f, 0.8))
			_umriss(ci, rohr, f, b)
			ci.draw_line(m + Vector2(0, -0.5).rotated(dreh) * r, m + Vector2(0, -0.82).rotated(dreh) * r, f, b, true)
			ci.draw_line(m + Vector2(-0.24, -0.82).rotated(dreh) * r, m + Vector2(0.24, -0.82).rotated(dreh) * r, f, b * 1.2, true)
			ci.draw_line(m + Vector2(0, 0.42).rotated(dreh) * r, m + Vector2(0, 0.95).rotated(dreh) * r, f, b * 0.5, true)
			ci.draw_colored_polygon(_p(m, r, [Vector2(0.5, -0.9), Vector2(0.3, -0.5), Vector2(0.45, -0.5), Vector2(0.35, -0.2), Vector2(0.62, -0.62), Vector2(0.47, -0.62)]),
				Color.WHITE.lerp(f, 0.3))
		"stahlsehne":
			for s in [-1.0, 1.0]:
				var platte := _p(m, r, [Vector2(-0.7, 0.62 * s - 0.1), Vector2(0.7, 0.62 * s - 0.1), Vector2(0.7, 0.62 * s + 0.1), Vector2(-0.7, 0.62 * s + 0.1)])
				ci.draw_colored_polygon(platte, hell)
				_umriss(ci, platte, f, b)
			var feder := PackedVector2Array()
			for i in 11:
				feder.append(_q(m, r, Vector2(0.36 if i % 2 == 1 else -0.36, -0.52 + i * 0.104)))
			feder[0] = _q(m, r, Vector2(0, -0.52))
			feder[10] = _q(m, r, Vector2(0, 0.52))
			ci.draw_polyline(feder, f, b * 1.1, true)
		"splitterhaut":
			var kern := PackedVector2Array()
			for i in 6:
				kern.append(m + Vector2.from_angle(-PI * 0.5 + i * TAU / 6.0) * r * 0.46)
			ci.draw_colored_polygon(kern, hell)
			_umriss(ci, kern, f, b)
			for i in 6:
				var a := -PI * 0.5 + (i + 0.5) * TAU / 6.0
				var seite := Vector2.from_angle(a + PI * 0.5) * r * 0.1
				var fuss := m + Vector2.from_angle(a) * r * 0.42
				ci.draw_colored_polygon(PackedVector2Array([fuss + seite, m + Vector2.from_angle(a) * r * 0.95, fuss - seite]), Color(f, 0.85))
		"wuenschelrute":
			ci.draw_polyline(_p(m, r, [Vector2(-0.62, -0.82), Vector2(0, 0.0), Vector2(0.62, -0.82)]), f, b * 1.1, true)
			ci.draw_line(_q(m, r, Vector2(0, 0.0)), _q(m, r, Vector2(0, 0.36)), f, b * 1.1, true)
			var stein := _p(m, r, [Vector2(0, 0.36), Vector2(0.2, 0.56), Vector2(0, 0.95), Vector2(-0.2, 0.56)])
			ci.draw_colored_polygon(stein, Color(f, 0.55))
			_umriss(ci, stein, f, b * 0.7)
			for i in 2:
				ci.draw_arc(_q(m, r, Vector2(0, 0.62)), r * (0.38 + i * 0.2), -0.2, PI * 0.35, 6, Color(f, 0.5 - i * 0.2), b * 0.5, true)
				ci.draw_arc(_q(m, r, Vector2(0, 0.62)), r * (0.38 + i * 0.2), PI * 0.65, PI + 0.2, 6, Color(f, 0.5 - i * 0.2), b * 0.5, true)
		"stuhl":
			ci.draw_polyline(_p(m, r, [Vector2(-0.3, -0.9), Vector2(-0.42, 0.1), Vector2(0.55, 0.1)]), f, b * 1.2, true)
			var sitz := _p(m, r, [Vector2(-0.5, 0.02), Vector2(0.62, 0.02), Vector2(0.62, 0.2), Vector2(-0.5, 0.2)])
			ci.draw_colored_polygon(sitz, hell)
			_umriss(ci, sitz, f, b)
			for x in [-0.36, 0.5]:
				ci.draw_line(_q(m, r, Vector2(x, 0.2)), _q(m, r, Vector2(x, 0.88)), f, b, true)
			ci.draw_line(_q(m, r, Vector2(-0.2, -0.9)), _q(m, r, Vector2(0.4, -0.9)), f, b * 0.8, true)
			ci.draw_line(_q(m, r, Vector2(0.3, -0.9)), _q(m, r, Vector2(0.3, -0.62)), f, b * 0.6, true)
			ci.draw_circle(_q(m, r, Vector2(0.3, -0.56)), r * 0.09, Color.WHITE.lerp(f, 0.4))
		_:
			Skillbilder.zeichnen(ci, motiv, m, r, f, b)


## Spielkarte in rechteck: rang 1–13 (Ass bis König), 0 = verdeckt (Rücken mit Siegel). farbe 0–3: Herz, Karo, Pik, Kreuz.
## Wie ein echtes Blatt: Index (Rang und Farbe) oben links und auf dem Kopf unten rechts, Zahlkarten mit ihren Augen im
## üblichen Bild, Bube/Dame/König im Rahmen mit Krone, das Ass mit einem großen Zeichen. So erkennt man eine Karte schon
## am Bild, bevor man den Index liest (vorher hatte jede Karte ein großes Zeichen in der Mitte und sah aus wie ein Ass).
## Klein (unter KARTE_KLEIN Bildpunkten breit) nur großer Index und ein Zeichen, damit sie im Menü lesbar bleibt.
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
	var r := clampi(rang, 1, 13)
	var name := rang_name(r)
	var w := rechteck.size.x
	if w < KARTE_KLEIN:
		# klein: großer Index, darunter die Farbe, unten rechts ein Zeichen
		var g := int(w * (0.44 if name.length() < 2 else 0.36))
		ci.draw_string(schrift, rechteck.position + Vector2(w * 0.1, w * 0.08 + g * 0.82), name, HORIZONTAL_ALIGNMENT_LEFT, -1, g, f)
		_zeichen(ci, farbe, rechteck.position + Vector2(w * 0.24, w * 0.1 + g * 1.12), w * 0.11, f)
		_zeichen(ci, farbe, rechteck.end - Vector2(w * 0.3, w * 0.34), w * 0.2, f)
		return
	# Index oben links und gedreht unten rechts
	for ecke in 2:
		var t := Transform2D(0.0, rechteck.position) if ecke == 0 else Transform2D(PI, rechteck.end)
		ci.draw_set_transform_matrix(t)
		var g := int(w * (0.25 if name.length() < 2 else 0.2))
		ci.draw_string(schrift, Vector2(w * 0.06, w * 0.05 + g * 0.8), name, HORIZONTAL_ALIGNMENT_LEFT, -1, g, f)
		_zeichen(ci, farbe, Vector2(w * 0.06 + w * 0.075, w * 0.07 + g * 1.05), w * 0.07, f)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	var feld := Rect2(rechteck.position + Vector2(w * 0.34, rechteck.size.y * 0.19), Vector2(w * 0.32, rechteck.size.y * 0.62))
	if r == 1:
		var m := rechteck.get_center()
		ci.draw_arc(m, w * 0.3, 0, TAU, 48, Color(f, 0.22), maxf(1.0, w * 0.012), true)
		_zeichen(ci, farbe, m, w * 0.21, f)
	elif r >= 11:
		_bildkarte(ci, Rect2(rechteck.position + Vector2(w * 0.22, rechteck.size.y * 0.1), Vector2(w * 0.56, rechteck.size.y * 0.8)), r,
			farbe, f, schrift)
	else:
		for auge: Vector2 in augen(r):
			var m := feld.position + Vector2(auge.x * feld.size.x, auge.y * feld.size.y)
			ci.draw_set_transform(m, PI if auge.y > 0.5 else 0.0)   # untere Hälfte auf dem Kopf wie im echten Blatt
			_zeichen(ci, farbe, Vector2.ZERO, w * 0.095, f)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Unter so vielen Bildpunkten Breite zeichnet spielkarte die kleine Form (nur Index und ein Zeichen).
const KARTE_KLEIN := 80.0


## Rang als Zeichen auf der Karte: deutsch Bube, Dame, König (B, D, K), englisch J, Q, K.
static func rang_name(rang: int) -> String:
	var namen := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"] if Sprache.englisch() \
		else ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "B", "D", "K"]
	return namen[clampi(rang, 1, 13) - 1]


## Wo die Augen einer Zahlkarte (2–10) liegen: x und y von 0 bis 1 im Feld zwischen den Indizes, wie im echten Blatt.
static func augen(rang: int) -> Array[Vector2]:
	var l := 0.0
	var mi := 0.5
	var rr := 1.0
	var a: Array[Vector2] = []
	match rang:
		2: a = [Vector2(mi, 0), Vector2(mi, 1)]
		3: a = [Vector2(mi, 0), Vector2(mi, 0.5), Vector2(mi, 1)]
		4: a = [Vector2(l, 0), Vector2(rr, 0), Vector2(l, 1), Vector2(rr, 1)]
		5: a = [Vector2(l, 0), Vector2(rr, 0), Vector2(mi, 0.5), Vector2(l, 1), Vector2(rr, 1)]
		6: a = [Vector2(l, 0), Vector2(rr, 0), Vector2(l, 0.5), Vector2(rr, 0.5), Vector2(l, 1), Vector2(rr, 1)]
		7: a = [Vector2(l, 0), Vector2(rr, 0), Vector2(mi, 0.25), Vector2(l, 0.5), Vector2(rr, 0.5), Vector2(l, 1), Vector2(rr, 1)]
		8: a = [Vector2(l, 0), Vector2(rr, 0), Vector2(mi, 0.25), Vector2(l, 0.5), Vector2(rr, 0.5), Vector2(mi, 0.75), Vector2(l, 1),
			Vector2(rr, 1)]
		9: a = [Vector2(l, 0), Vector2(rr, 0), Vector2(l, 1.0 / 3.0), Vector2(rr, 1.0 / 3.0), Vector2(mi, 0.5), Vector2(l, 2.0 / 3.0),
			Vector2(rr, 2.0 / 3.0), Vector2(l, 1), Vector2(rr, 1)]
		10: a = [Vector2(l, 0), Vector2(rr, 0), Vector2(mi, 1.0 / 6.0), Vector2(l, 1.0 / 3.0), Vector2(rr, 1.0 / 3.0),
			Vector2(l, 2.0 / 3.0), Vector2(rr, 2.0 / 3.0), Vector2(mi, 5.0 / 6.0), Vector2(l, 1), Vector2(rr, 1)]
	return a


## Bube, Dame, König: Rahmen mit Goldkante, Krone oben und auf dem Kopf unten, großer Buchstabe und zwei Zeichen.
static func _bildkarte(ci: CanvasItem, feld: Rect2, rang: int, farbe: int, f: Color, schrift: Font) -> void:
	var w := feld.size.x
	var gold := Color("b8862f")
	ci.draw_rect(feld, Color(f, 0.07))
	ci.draw_rect(feld, gold, false, maxf(1.0, w * 0.025))
	ci.draw_rect(feld.grow(-w * 0.05), Color(f, 0.45), false, maxf(1.0, w * 0.012))
	for oben in 2:
		var m := Vector2(feld.get_center().x, feld.position.y + feld.size.y * 0.17) if oben == 0 \
			else Vector2(feld.get_center().x, feld.end.y - feld.size.y * 0.17)
		ci.draw_set_transform(m, 0.0 if oben == 0 else PI)
		_krone(ci, rang, w * 0.3, f, gold)
		_zeichen(ci, farbe, Vector2(-w * 0.3, -w * 0.02), w * 0.08, f)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	_buchstabe(ci, rang_name(rang), feld.get_center(), w * 0.62, f, schrift)


## Krone um (0, 0), halbe Breite b: König mit drei Zacken, Dame mit Perlen, Bube mit einer Kappe.
static func _krone(ci: CanvasItem, rang: int, b: float, f: Color, gold: Color) -> void:
	match rang:
		13:
			var zacken := PackedVector2Array([Vector2(-b, b * 0.35), Vector2(-b, -b * 0.25), Vector2(-b * 0.5, b * 0.1), Vector2(0, -b * 0.45),
				Vector2(b * 0.5, b * 0.1), Vector2(b, -b * 0.25), Vector2(b, b * 0.35)])
			ci.draw_colored_polygon(zacken, gold)
			for x: float in [-1.0, 0.0, 1.0]:
				ci.draw_circle(Vector2(x * b * (1.0 if x != 0.0 else 0.0), -b * (0.25 if x != 0.0 else 0.45)), b * 0.11, f)
		12:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-b * 0.9, b * 0.35), Vector2(-b * 0.75, -b * 0.05), Vector2(b * 0.75, -b * 0.05),
				Vector2(b * 0.9, b * 0.35)]), gold)
			for i in 5:
				ci.draw_circle(Vector2(-b * 0.7 + i * b * 0.35, -b * 0.12 - (b * 0.12 if i == 2 else 0.0)), b * 0.1, f)
		_:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-b * 0.8, b * 0.35), Vector2(-b * 0.55, -b * 0.25), Vector2(b * 0.45, -b * 0.3),
				Vector2(b * 0.8, b * 0.35)]), gold)
			ci.draw_line(Vector2(b * 0.3, -b * 0.25), Vector2(b * 0.75, -b * 0.6), f, maxf(1.0, b * 0.08), true)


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


## Herzform um m, groesse = halbe Breite.
static func _herz(m: Vector2, groesse: float) -> PackedVector2Array:
	var aus := PackedVector2Array()
	for i in 32:
		var t := TAU * i / 32.0
		aus.append(m + Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) / 17.0 * groesse)
	return aus


## Der Körper am Stuhl: Umriss eines Menschen und drei Steckplätze (Kopf, Herz, Hand). belegt: Platz → [motiv, farbe, stufe]
## (fehlt = frei). puls 0 … 1 lässt die belegten Plätze atmen.
static func koerper(ci: CanvasItem, rechteck: Rect2, belegt: Dictionary, puls: float, schrift: Font) -> void:
	var h := rechteck.size.y
	var m := rechteck.position + Vector2(rechteck.size.x * 0.5, 0)
	var linie := Color(0.9, 0.86, 0.76, 0.32)
	var flaeche := Color(0.9, 0.86, 0.76, 0.05)
	var kopf := m + Vector2(0, h * 0.14)
	ci.draw_circle(kopf, h * 0.085, flaeche)
	ci.draw_arc(kopf, h * 0.085, 0, TAU, 32, linie, 2.0, true)
	var rumpf := PackedVector2Array()
	for p: Vector2 in [Vector2(-0.05, 0.235), Vector2(0.05, 0.235), Vector2(0.05, 0.26), Vector2(0.19, 0.29), Vector2(0.23, 0.33),
			Vector2(0.27, 0.62), Vector2(0.21, 0.63), Vector2(0.17, 0.4), Vector2(0.15, 0.62), Vector2(0.15, 0.97), Vector2(0.03, 0.97),
			Vector2(0.0, 0.66), Vector2(-0.03, 0.97), Vector2(-0.15, 0.97), Vector2(-0.15, 0.62), Vector2(-0.17, 0.4), Vector2(-0.21, 0.63),
			Vector2(-0.27, 0.62), Vector2(-0.23, 0.33), Vector2(-0.19, 0.29), Vector2(-0.05, 0.26)]:
		rumpf.append(m + p * h)
	ci.draw_colored_polygon(rumpf, flaeche)
	_umriss(ci, rumpf, linie, 2.0)
	# feine Leitungen vom Rückgrat zu den Plätzen
	var orte := {"kopf": kopf + Vector2(h * 0.04, -h * 0.01), "herz": m + Vector2(-h * 0.06, h * 0.37), "hand": m + Vector2(h * 0.24, h * 0.63)}
	var mark := m + Vector2(0, h * 0.45)
	for p: String in orte:
		var ziel: Vector2 = orte[p]
		var an := belegt.has(p)
		var f: Color = (belegt[p][1] as Color) if an else Color(0.9, 0.86, 0.76, 0.3)
		ci.draw_line(mark, ziel, Color(f, 0.45 if an else 0.15), 1.5, true)
		var r := h * 0.062
		if an:
			ci.draw_circle(ziel, r * (1.7 + 0.25 * puls), Color(f, 0.1 + 0.08 * puls))
			ci.draw_circle(ziel, r * 1.15, Color(0.04, 0.05, 0.06, 0.95))
			zeichnen(ci, String(belegt[p][0]), ziel, r * 0.95, f, maxf(1.4, r * 0.14))
			if int(belegt[p][2]) >= 2:
				_buchstabe(ci, "II", ziel + Vector2(r * 1.15, r * 1.05), r * 0.8, f, schrift)
		else:
			ci.draw_circle(ziel, r * 1.15, Color(0.04, 0.05, 0.06, 0.9))
			for i in 8:
				var a := TAU * i / 8.0
				ci.draw_arc(ziel, r * 1.15, a, a + TAU / 16.0, 3, f, 2.0, true)
		ci.draw_arc(ziel, r * 1.15, 0, TAU, 24, Color(f, 0.9 if an else 0.0), 2.0, true)
		var name := Sprache.t(String(Implantate.PLATZ_NAME[p])).to_upper()
		var groesse := maxi(8, int(h * 0.04))
		var breite := schrift.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x
		var links := p == "herz"
		var stelle := ziel + Vector2(-r * 1.6 - breite if links else r * 1.6, groesse * 0.36)
		ci.draw_string(schrift, stelle, name, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse, Color(f, 0.95) if an else Color(0.9, 0.86, 0.76, 0.45))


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
