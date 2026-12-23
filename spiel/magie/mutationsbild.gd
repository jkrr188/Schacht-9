class_name Mutationsbild
extends RefCounted
## Kleine Bilder der Mutationen (Wirkung: Mutation), alle aus dem Effektwerk. Sie fallen im Dauerfeuer: höchstens zwei Knoten je Treffer,
## der Kernschmelze reicht ein Bild alle paar Physikbilder. Die Ausraster dürfen größer sein.

static var _letzte_schmelze := 0


## Splitterkopf: Der Schädel zerspringt wie Kristall, die Splitter fliegen so weit, wie sie verletzen.
static func splitterkopf(welt: Node, ort: Vector3, farbe: Color, radius: float) -> void:
	Knall.stern(welt, ort, 0.6, farbe, 0.05, 7.0)
	Effektwerk.scherben(welt, ort, {"farbe": farbe, "menge": 24, "breit": 0.10, "glut": 0.45, "tempo": Vector2(1.2, 2.2) * radius, "schwer": 8.0, "dauer": 0.9})
	Effektwerk.rauch(welt, ort, {"menge": 3, "dauer": 1.1, "tempo": Vector2(0.3, 1.2), "gross": Vector2(0.2, 0.42), "farbe": Color(0.16, 0.02, 0.02), "deckung": 0.6, "gegenlicht": 2.0})


## Überschlag: Wo der Bogen einschlägt, sprühen Funken.
static func ueberschlag(welt: Node, dort: Vector3, farbe: Color) -> void:
	Effektwerk.funken(welt, dort, {"farbe": farbe, "menge": 8, "tempo": Vector2(1.2, 4.0), "laenge": 0.1, "dicke": 0.01, "dauer": 0.35})


## Blutzoll: Ein dünner Faden Blut fliegt vom Toten zum Schützen und verschwindet vor seiner Brust.
static func blutzoll(welt: Node, von: Vector3, sp: Spieler) -> void:
	var nach := sp.global_position + Vector3(0, 1.0, 0) - sp.global_basis.z * 0.5
	var bahnen := []
	for i in 2:
		var bauch := (von + nach) * 0.5 + Vector3(randf_range(-0.5, 0.5), randf_range(0.1, 0.6), randf_range(-0.5, 0.5))
		var punkte: Array[Vector3] = []
		for k in 12:
			var t := k / 11.0
			punkte.append(von.lerp(bauch, t).lerp(bauch.lerp(nach, t), t))
		bahnen.append(punkte)
	Effektwerk.strahlen(welt, bahnen, [Vector2(1.0, 0.4), Vector2(0.7, 0.3)], {"farbe": Color(0.75, 0.02, 0.03), "kernfarbe": Color(1.0, 0.16, 0.12), "breite": 0.034, "kern": 0.24, "kraft": 1.8, "hof": 0.35, "unruhe": 0.9, "korn": 2.4,
		"dauer": 0.25, "flug": 0.34, "stueck": 0.5})


## Kristallernte: Der Körper gibt einen Kristall frei, kleine Splitter springen mit heraus.
static func ernte(welt: Node, ort: Vector3) -> void:
	Effektwerk.scherben(welt, ort, {"farbe": Resonanz.farbe_von("kristallsaat"), "menge": 9, "breit": 0.05, "formen": ["scherbe_2"], "glut": 0.5, "tempo": Vector2(1.0, 2.8), "richtung": Vector3.UP, "streu": 60.0})


## Rausch: Die Waffe läuft heiß, Glut und Rauch steigen aus der Mündung.
static func rausch(welt: Node, muendung: Vector3) -> void:
	Effektwerk.flocken(welt, muendung, {"menge": 9, "richtung": Vector3.UP, "streu": 50.0, "tempo": Vector2(0.2, 0.9), "schwer": -0.5, "dauer": 0.9, "breit": 0.01, "glut": 6.0, "farbe": Color(0.05, 0.04, 0.035)})


## Zwilling: Der zweite Schuss liegt als blasse Spur neben dem ersten.
static func zwilling(welt: Node, von: Vector3, nach: Vector3, farbe: Color) -> void:
	var quer := (nach - von).cross(Vector3.UP).normalized() * (0.09 if randf() < 0.5 else -0.09)
	Effektwerk.strahl(welt, [von + quer, nach + quer], {"farbe": farbe, "breite": 0.022, "kern": 0.12, "kraft": 3.0, "hof": 0.5, "unruhe": 0.9, "dauer": 0.2, "flug": 0.06, "stueck": 0.8})


## Kernschmelze: Der Treffer schmilzt, weiße Glut spritzt und tropft.
static func schmelze(welt: Node, ort: Vector3, farbe: Color) -> void:
	var jetzt := Engine.get_physics_frames()
	if absi(jetzt - _letzte_schmelze) < 4:
		return
	_letzte_schmelze = jetzt
	Knall.feuerball(welt, ort, {"menge": 3, "dauer": 0.5, "tempo": Vector2(0.6, 2.4), "bremse": 4.0, "gross": Vector2(0.35, 0.7), "kraft": 1.6, "glutfarbe": farbe, "farbe": Color(0.07, 0.07, 0.08)})
	Effektwerk.funken(welt, ort, {"menge": 12, "tempo": Vector2(1.5, 5.5), "schwer": 13.0, "laenge": 0.09, "dicke": 0.022, "dauer": 0.6, "richtung": Vector3.UP, "streu": 80.0})


## Der Ausraster bricht los: Druckwelle um den Schützen, Staub fliegt vom Boden, Glut steigt auf.
static func ausraster(welt: Node, ort: Vector3, farbe: Color) -> void:
	var grund := Knall.boden(welt, ort + Vector3(0, 0.6, 0), 2.4)
	Effektwerk.welle(welt, grund + Vector3(0, 0.12, 0), Vector3.UP, Vector2(0.5, 3.4), {"farbe": farbe, "dauer": 0.4, "kraft": 0.9, "dicke": 0.08, "schweif": 1.0, "brechung": 0.02})
	Knall.staubring(welt, grund, 3.0, {"menge": 8, "ring": Vector2(0.7, 1.0)})
	Effektwerk.flocken(welt, grund + Vector3(0, 0.2, 0), {"menge": 22, "ring": Vector2(0.9, 1.7), "richtung": Vector3.UP, "streu": 14.0, "tempo": Vector2(0.8, 2.6), "schwer": -0.4, "bremse": 0.8, "dauer": 1.6, "breit": 0.035,
		"glut": 6.0, "glutfarbe": farbe, "farbe": Color(0.05, 0.05, 0.055)})


## Chorschrei: Stimmen fahren als Schleier nach allen Seiten aus, der Schall läuft über den Boden, aus jedem Getroffenen stäubt es.
static func chorschrei(welt: Node, ort: Vector3, farbe: Color, radius: float, getroffene: PackedVector3Array) -> void:
	var grund := Knall.boden(welt, ort + Vector3(0, 0.6, 0), 2.4)
	for i in 2:
		Knall.spaeter(welt, 0.11 * i, Mutationsbild._schall.bind(welt, grund, farbe, radius * (1.0 - 0.3 * i)))
	Effektwerk.schleier(welt, ort + Vector3(0, 1.2, 0), {"farbe": farbe.lerp(Color.WHITE, 0.3), "menge": 12, "dauer": 0.95, "ring": Vector2(0.9, 1.3), "richtung": Vector3.RIGHT, "streu": 180.0, "flach": 0.75, "tempo": Vector2(6.0, 12.0), "bremse": 9.0, "schwer": -0.6,
		"gross": Vector2(0.7, 1.3), "kraft": 0.8})
	if getroffene.is_empty():
		return
	Effektwerk.flocken(welt, ort, {"menge": mini(getroffene.size() * 6, 30), "punkte": getroffene, "tempo": Vector2(1.0, 3.6), "dauer": 1.5, "breit": 0.05, "farbe": Color(0.3, 0.31, 0.32), "glut": 1.5, "glutfarbe": farbe})


static func _schall(welt: Node, grund: Vector3, farbe: Color, weit: float) -> void:
	Effektwerk.welle(welt, grund + Vector3(0, 0.12, 0), Vector3.UP, Vector2(0.6, weit), {"farbe": farbe, "dauer": 0.6, "kraft": 1.2, "dicke": 0.05, "schweif": 1.6, "brechung": 0.02})
