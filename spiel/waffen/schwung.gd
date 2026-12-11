class_name Schwung
extends RefCounted
## Bewegungen der Nahkampfwaffen als Schlüsselposen im Raum der Kamera (x rechts, y oben, -z nach vorn).
## Eine Pose ist der Ort der rechten Faust am Stiel ("o"), die Richtung des Stiels zur Klinge bzw. zum Kopf ("a") und
## die Richtung, in die die Schneide zeigt ("s"). Ein Schlag beginnt bei der Pose, in der die Waffe gerade ist, holt aus,
## schlägt durch (beschleunigt bis zum Treffer), schwingt nach und kehrt in die Deckung zurück.
## Ort: Catmull-Rom durch die Posen (runde Bögen statt Ecken), Drehung: Quaternion, beides mit eigener Kurve je
## Abschnitt ("aus" = abbremsen, "ein" = beschleunigen, "weich"). Dazu der Fächer der Trefferstrahlen (Grad, Gier nach
## rechts und Nick nach oben), über den der Schlag streicht. Reine Rechnung, headless getestet.

## Deckung zwischen zwei Schlägen: einhändig vor der rechten Schulter, Klinge schräg nach vorn …
const RUHE := {"o": Vector3(0.19, -0.1, -0.33), "a": Vector3(-0.1, 0.75, -0.65), "s": Vector3(-0.1, -0.6, -0.5)}
## … zweihändig schräg vor der rechten Seite, Kopf rechts oben, die linke Hand weiter unten am Stiel
const RUHE_ZWEI := {"o": Vector3(0.21, -0.12, -0.42), "a": Vector3(0.4, 0.82, -0.4), "s": Vector3(0.85, -0.35, -0.4)}
## außer Sicht unten rechts: von hier kommt die Waffe ins Bild und hierhin verschwindet sie wieder
const UNTEN := {"o": Vector3(0.3, -0.62, -0.22), "a": Vector3(-0.2, 0.55, -0.8), "s": Vector3(0.0, -0.8, 0.5)}

## Schläge: Anteil des Treffers, Fächer der Trefferstrahlen (von, nach; Grad), seitliche Breite (Grad), was die linke
## Hand einer einhändigen Waffe tut, und die Posen [Anteil, Ort, Stiel, Schneide, Kurve bis dorthin].
const ARTEN := {
	"hieb_rechts": {   # Vorhand: von rechts oben quer nach links unten
		"treffer": 0.46, "von": Vector2(55, 3), "nach": Vector2(-50, -12), "breite": 0.0, "links": "deckung",
		"folge": [
			[0.3, Vector3(0.28, 0.03, -0.38), Vector3(0.6, 0.7, 0.2), Vector3(-0.6, 0.3, -0.7), "aus"],
			[0.46, Vector3(0.1, -0.13, -0.44), Vector3(-0.35, 0.28, -0.9), Vector3(-0.95, -0.2, 0.2), "ein"],
			[0.64, Vector3(-0.16, -0.21, -0.4), Vector3(-0.8, -0.35, -0.5), Vector3(-0.3, -0.4, 0.85), "aus"],
		],
	},
	"hieb_links": {   # Rückhand: von links quer nach rechts
		"treffer": 0.44, "von": Vector2(-50, 3), "nach": Vector2(55, -12), "breite": 0.0, "links": "deckung",
		"folge": [
			[0.28, Vector3(-0.12, -0.05, -0.3), Vector3(-0.65, 0.55, 0.3), Vector3(0.6, 0.3, -0.7), "aus"],
			[0.44, Vector3(0.08, -0.13, -0.45), Vector3(0.25, 0.28, -0.93), Vector3(0.95, -0.15, 0.25), "ein"],
			[0.62, Vector3(0.28, -0.2, -0.38), Vector3(0.85, -0.15, -0.45), Vector3(0.2, -0.3, 0.9), "aus"],
		],
	},
	"stich": {   # zurückziehen und gerade nach vorn stoßen
		"treffer": 0.42, "von": Vector2(0, 0), "nach": Vector2(0, -4), "breite": 5.0, "links": "deckung",
		"folge": [
			[0.3, Vector3(0.18, -0.15, -0.26), Vector3(-0.15, 0.2, -0.97), Vector3(0.0, -1.0, 0.15), "aus"],
			[0.42, Vector3(0.05, -0.1, -0.6), Vector3(-0.05, 0.1, -1.0), Vector3(0.0, -1.0, 0.1), "ein"],
			[0.62, Vector3(0.07, -0.12, -0.55), Vector3(-0.06, 0.12, -1.0), Vector3(0.0, -1.0, 0.12), "aus"],
		],
	},
	"spalten": {   # über den Kopf ausholen und senkrecht durchziehen
		"treffer": 0.52, "von": Vector2(0, 40), "nach": Vector2(0, -35), "breite": 8.0, "links": "deckung",
		"folge": [
			[0.36, Vector3(0.36, 0.3, -0.45), Vector3(-0.1, 0.4, 0.9), Vector3(0.0, 0.85, -0.5), "aus"],
			[0.52, Vector3(0.12, -0.15, -0.45), Vector3(-0.5, 0.45, -0.75), Vector3(-0.1, -1.0, -0.3), "ein"],
			[0.68, Vector3(0.05, -0.3, -0.42), Vector3(-0.2, -0.5, -0.85), Vector3(0.0, -0.85, 0.5), "aus"],
		],
	},
	"schwung": {   # Hammer: weit rechts hinten ausholen, flach durch das Rudel
		"treffer": 0.55, "von": Vector2(70, 0), "nach": Vector2(-70, -10), "breite": 0.0, "links": "deckung",
		"folge": [
			[0.38, Vector3(0.26, -0.1, -0.34), Vector3(0.96, 0.26, -0.08), Vector3(-0.09, 0.0, -1.0), "aus"],
			[0.55, Vector3(0.08, -0.16, -0.45), Vector3(-0.5, 0.14, -0.86), Vector3(-0.87, 0.0, 0.5), "ein"],
			[0.72, Vector3(-0.18, -0.22, -0.4), Vector3(-0.94, -0.09, 0.34), Vector3(0.34, 0.0, 0.94), "aus"],
		],
	},
	"meucheln": {   # von hinten: linke Hand packt zu, die rechte sticht von oben in den Nacken
		"treffer": 0.5, "von": Vector2(0, -2), "nach": Vector2(0, -18), "breite": 6.0, "links": "greifen",
		"folge": [
			[0.32, Vector3(0.14, 0.1, -0.34), Vector3(0.05, -0.85, -0.5), Vector3(0.0, 0.5, -0.85), "aus"],
			[0.5, Vector3(0.04, -0.2, -0.6), Vector3(0.05, -0.85, -0.5), Vector3(0.0, 0.5, -0.85), "ein"],
			[0.74, Vector3(0.07, -0.24, -0.52), Vector3(0.15, -0.8, -0.55), Vector3(0.0, 0.55, -0.85), "aus"],
		],
	},
}

## Linke Hand einer einhändigen Waffe: Deckung unten links, beim Meucheln greift sie nach vorn in den Nacken.
const LINKS_DECKUNG := Vector3(-0.2, -0.27, -0.36)
const LINKS_GREIFEN := Vector3(-0.08, -0.1, -0.6)


## Stiel und Schneide als Drehung: +Y zeigt den Stiel entlang zur Klinge, -Z in Richtung der Schneide.
static func basis_von(achse: Vector3, schneide: Vector3) -> Basis:
	var y := achse.normalized()
	var s := schneide - y * schneide.dot(y)
	if s.length() < 0.001:
		s = Vector3.FORWARD - y * Vector3.FORWARD.dot(y)
		if s.length() < 0.001:
			s = Vector3.RIGHT
	var z := -s.normalized()
	return Basis(y.cross(z), y, z).orthonormalized()


## Pose als Dictionary aus Ort, Stiel und Schneide.
static func pose_aus(o: Vector3, a: Vector3, s: Vector3) -> Dictionary:
	return {"o": o, "a": a, "s": s}


## Pose eines Schlags beim Anteil t (0..1), ausgehend von der Pose, in der die Waffe zu Beginn war, zurück nach ruhe.
## Ergebnis: {"o": Ort, "b": Basis, "a": Stiel, "s": Schneide}.
static func pose(art: String, t: float, start: Dictionary, ruhe: Dictionary) -> Dictionary:
	var schluessel := schluesselposen(art, start, ruhe)
	var p := clampf(t, 0.0, 1.0)
	var i := 0
	while i < schluessel.size() - 2 and p >= float(schluessel[i + 1][0]):
		i += 1
	var k1: Array = schluessel[i]
	var k2: Array = schluessel[i + 1]
	var k0: Array = schluessel[maxi(i - 1, 0)]
	var k3: Array = schluessel[mini(i + 2, schluessel.size() - 1)]
	var u := (p - float(k1[0])) / maxf(float(k2[0]) - float(k1[0]), 0.0001)
	var w := kurve(String(k2[4]), u)
	var o := catmull(k0[1], k1[1], k2[1], k3[1], w)
	var q1 := Quaternion(basis_von(k1[2], k1[3]))
	var q2 := Quaternion(basis_von(k2[2], k2[3]))
	var b := Basis(q1.slerp(q2, w))
	return {"o": o, "b": b, "a": b.y, "s": -b.z}


## Alle Posen eines Schlags: [Anteil, Ort, Stiel, Schneide, Kurve], vorn die Startpose, hinten die Deckung.
static func schluesselposen(art: String, start: Dictionary, ruhe: Dictionary) -> Array:
	var liste: Array = [[0.0, start.o, start.a, start.s, "weich"]]
	var eintrag: Dictionary = ARTEN.get(art, ARTEN.hieb_rechts)
	for k: Array in eintrag.folge:
		liste.append(k)
	liste.append([1.0, ruhe.o, ruhe.a, ruhe.s, "weich"])
	return liste


## Anteil des Schlags, an dem er trifft.
static func treffer_anteil(art: String) -> float:
	return float((ARTEN.get(art, ARTEN.hieb_rechts) as Dictionary).treffer)


## Was die linke Hand einer einhändigen Waffe tut: "deckung" oder "greifen".
static func links(art: String) -> String:
	return String((ARTEN.get(art, ARTEN.hieb_rechts) as Dictionary).links)


static func kurve(art: String, u: float) -> float:
	var x := clampf(u, 0.0, 1.0)
	match art:
		"aus":
			return 1.0 - pow(1.0 - x, 2.4)
		"ein":
			return pow(x, 2.2)
	return smoothstep(0.0, 1.0, x)


static func catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


## Richtungen der Trefferstrahlen im Raum der Kamera, in der Reihenfolge, in der der Schlag sie überstreicht.
## faktor verbreitert den Fächer (Hammer), anzahl Strahlen je Spalte, die Breite gibt links und rechts eine Spalte dazu.
static func strahlen(art: String, anzahl := 9, faktor := 1.0) -> Array[Vector3]:
	var e: Dictionary = ARTEN.get(art, ARTEN.hieb_rechts)
	var von: Vector2 = e.von * faktor
	var nach: Vector2 = e.nach * faktor
	var breite: float = float(e.breite) * faktor
	var spalten: Array[float] = [0.0]
	if breite > 0.0:
		spalten.append_array([-breite, breite])
	var liste: Array[Vector3] = []
	var n := maxi(anzahl, 2)
	for i in n:
		var w := von.lerp(nach, float(i) / float(n - 1))
		for seite in spalten:
			liste.append(richtung(w.x + seite, w.y))
	return liste


## Richtung aus Gier (Grad nach rechts) und Nick (Grad nach oben) im Raum der Kamera.
static func richtung(gier: float, nick: float) -> Vector3:
	return (Basis(Vector3.UP, deg_to_rad(-gier)) * Basis(Vector3.RIGHT, deg_to_rad(nick)) * Vector3.FORWARD).normalized()


## Richtung, in die der Schlag den Getroffenen stößt (Raum der Kamera): quer zur Bewegung und etwas nach vorn.
static func stossrichtung(art: String) -> Vector3:
	var e: Dictionary = ARTEN.get(art, ARTEN.hieb_rechts)
	var a := richtung(float(e.von.x), float(e.von.y))
	var b := richtung(float(e.nach.x), float(e.nach.y))
	return ((b - a) * 0.6 + Vector3.FORWARD).normalized()
