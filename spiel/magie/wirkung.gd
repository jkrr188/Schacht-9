class_name Wirkung
extends RefCounted
## Die sichtbaren Effekte der Resonanzen: Waffe.treffer_resonanz ruft ausloesen() für jeden getroffenen Gegner auf.
## Alles leuchtet ohne Schatten (unshaded, additiv) und lebt nur kurz, damit die Bildrate hält.
## Ziele sind alle Knoten in Resonanz.GRUPPE_ZIELE mit treffer(menge, zone, punkt, richtung).

const PAUSE_META := &"resonanz_pause"     ## an der Waffe: bis wann Singularität/Zeitriss ruhen (Spielzeit in ms)
const ZAEHLER_META := &"resonanz_zaehler" ## an der Waffe: [Resonanz, Treffer] bis zum nächsten Loch bzw. Zeitriss
const LADUNG_META := &"resonanz_ladung"   ## am Ziel: Ladung der Überspannung
const KRISTALL_META := &"resonanz_kristall"
const ZEITLUPE_META := &"zeitlupe"        ## am Zombie: Tempo-Faktor, solange er in einem Zeitriss steht

const GRUPPE_DAUER := &"resonanz_dauer"  ## Soglöcher, Kristalle und Seelenlichter, die länger leben (Tests räumen sie ab)
const SCHWER := 1.5                       ## ab dieser Größe (Zombie.groesse) lähmt und zieht keine Resonanz (Boss)

static var immer := false                 ## Tests: Effekte mit Zufallschance oder Ladung lösen immer aus


static func _glueck(chance: float) -> bool:
	return immer or randf() < chance


## Nach einem Treffer der Waffe. menge = Schaden dieses Treffers, tot = der Treffer hat getötet.
static func ausloesen(waffe: Waffe, ziel: Node3D, menge: float, zone: StringName, punkt: Vector3, richtung: Vector3, tot: bool) -> void:
	var art := waffe.resonanz
	var grad := waffe.resonanz_grad()   # Waffenstufe I bis X: alles wächst mit (Resonanz.werte, Resonanz.pracht)
	if art == "" or grad <= 0 or not waffe.is_inside_tree() or not is_instance_valid(ziel):
		return
	var welt := waffe.get_tree().current_scene
	if not is_instance_valid(welt):
		return
	var farbe := Resonanz.farbe_von(art)
	var basis := waffe.werte.schaden
	var w := Resonanz.werte(art, grad)
	Resonanztreffer.treffer(welt, ziel, art, grad, punkt, richtung, tot, waffe.spieler)
	match art:
		"singularitaet":
			if _geladen(waffe, art, int(w.ladung), float(w.pause)):
				singularitaet(welt, punkt, w, basis, farbe)
		"ueberspannung":
			if not is_instance_valid(ziel):
				return
			if tot:
				# Kurzschluss: ein aufgeladener Zombie entlädt sich im Sterben (ab Form II: jeder Kill)
				var ladung := int(ziel.get_meta(LADUNG_META, 0))
				if ladung > 0 or int(w.stufe) >= Resonanz.STUFEN:
					ziel.set_meta(LADUNG_META, 0)
					var k := w.duplicate()
					k.schaden = float(w.schaden) * float(w.kurzschluss)
					ueberspannung(welt, ziel, k, basis, farbe)
				return
			var r := Resonanz.laden(int(ziel.get_meta(LADUNG_META, 0)), int(w.ladung))
			ziel.set_meta(LADUNG_META, r[0])
			_funken(welt, punkt, farbe, 3 + grad)
			if r[1]:
				var ort := ziel.global_position
				ueberspannung(welt, ziel, w, basis, farbe)
				if int(w.get("kugelblitz", 0)) > 0:
					Kugelblitz.rufen(welt, ort + Vector3(0, Kugelblitz.HOEHE, 0), w, basis, farbe)
				if int(w.get("schlaege", 0)) > 0:
					gewitter(welt, ort, w, basis, farbe)
		"echo":
			echo(welt, waffe, ziel, menge * float(w.anteil), zone, richtung, float(w.verzug), farbe, grad, float(w.sprung),
				float(w.nachhall), int(w.get("kette", 0)))
			if tot and float(w.rache) > 0.0 and welt is Node3D:
				# ab Form II: der Geisterschütze rächt den Kill am nächsten Zombie
				var neu := _naechstes(welt as Node3D, ziel.global_position + Vector3(0, 1.0, 0), float(w.sprung), ziel)
				if neu:
					_echo_schuss(welt, _echo_ursprung(waffe), weakref(neu), neu.global_position, basis * float(w.rache), &"koerper",
						(neu.global_position - ziel.global_position).normalized(), 0.12, farbe, grad, float(w.sprung), 0.0, weakref(waffe),
						int(w.get("kette", 0)))
		"kristallsaat":
			if not tot and _glueck(float(w.chance)):
				kristall(welt, ziel, punkt, w, basis, farbe)
		"seelenfaden":
			var sp := waffe.spieler
			if tot:
				seelenfaden(welt, punkt, sp, float(w.heilung), farbe, grad)
				Seelenlicht.rufen(welt, punkt, sp, w, basis, farbe)
			elif is_instance_valid(sp) and float(w.raub) > 0.0:
				sp.gesundheit.heilen(menge * float(w.raub))
		"zeitriss":
			if _geladen(waffe, art, int(w.ladung), float(w.pause)):
				zeitriss(welt, punkt, w, farbe)


## Zählt einen Treffer der Waffe; true bei jedem noetig-ten Treffer, wenn die Pause vorbei ist (sonst wartet die volle
## Ladung auf den nächsten Treffer). Der Zähler gilt je Resonanz und beginnt nach einem Wechsel neu.
static func _geladen(waffe: Waffe, art: String, noetig: int, pause: float) -> bool:
	var alt: Array = waffe.get_meta(ZAEHLER_META) if waffe.has_meta(ZAEHLER_META) else []
	var stand := int(alt[1]) if alt.size() == 2 and alt[0] == art else 0
	var r := Resonanz.laden(stand, noetig)
	if (not r[1] and not immer) or not _bereit(waffe, pause):
		waffe.set_meta(ZAEHLER_META, [art, r[0] if not r[1] else noetig - 1])
		return false
	waffe.set_meta(ZAEHLER_META, [art, 0])
	return true


static func _bereit(waffe: Waffe, pause: float) -> bool:
	var jetzt := int(waffe.spieler.tarnung.uhr * 1000.0) if is_instance_valid(waffe.spieler) else Time.get_ticks_msec()
	if jetzt < int(waffe.get_meta(PAUSE_META, 0)):
		return false
	waffe.set_meta(PAUSE_META, jetzt + int(pause * 1000.0))
	return true


static func ziele(baum: SceneTree) -> Array:
	return baum.get_nodes_in_group(Resonanz.GRUPPE_ZIELE).filter(func(z): return is_instance_valid(z) and not (z.has_method("ist_tot") and z.ist_tot()))


## art und stufe (Grad 1 bis 10): tötet der Effekt, stirbt das Ziel den Tod dieser Resonanz (Resonanztod).
## Gibt true zurück, wenn dieser Schaden tötet.
static func _schaden(ziel: Node, menge: float, punkt: Vector3, richtung: Vector3, welt: Node, farbe: Color, art := "", stufe := 1) -> bool:
	if not is_instance_valid(ziel) or (ziel.has_method("ist_tot") and ziel.ist_tot()):
		return false
	var tot: bool = ziel.treffer(menge, &"koerper", punkt, richtung)
	Effekte.schadenszahl(welt, punkt, menge, false)
	if tot and art != "":
		Resonanztod.ausloesen(welt, ziel, art, stufe, richtung)
	elif not tot and art != "":
		Resonanztreffer.aufleuchten(ziel, farbe, 0.9)
	return tot


## Nächstes lebendes Ziel um ort (ohne ausser), frei zu sehen; null, wenn keins im Umkreis ist.
static func _naechstes(welt: Node3D, ort: Vector3, radius: float, ausser: Node = null) -> Node3D:
	var nahe: Array = []
	for z in ziele(welt.get_tree()):
		if z == ausser:
			continue
		var d := (z as Node3D).global_position.distance_squared_to(ort)
		if d <= radius * radius:
			nahe.append([d, z])
	nahe.sort_custom(func(a, b): return a[0] < b[0])
	var raum := welt.get_world_3d().direct_space_state
	for eintrag: Array in nahe:
		var z: Node3D = eintrag[1]
		if raum.intersect_ray(PhysicsRayQueryParameters3D.create(ort, z.global_position + Vector3(0, 1.0, 0), 1)).is_empty():
			return z
	return null


## Überspannung: der Zombie zuckt gelähmt, Pulse laufen durch die eingebrannten Adern, ab und zu schlägt es von ihm in den Boden.
static func _laehmen(z: Node3D, dauer: float, farbe: Color) -> void:
	if not (z is Zombie) or (z as Zombie).ist_tot() or (z as Zombie).groesse >= SCHWER or dauer <= 0.0:
		return
	var zombie := z as Zombie
	zombie.festnieten(dauer)
	Resonanztreffer.aufleuchten(zombie, farbe, 1.5, 0.6, true)
	var t := zombie.create_tween()
	for i in 2:
		t.tween_interval(dauer * randf_range(0.25, 0.4))
		t.tween_callback(_knistern.bind(zombie, farbe))
	t.tween_interval(dauer * 0.2)
	t.tween_callback(func():
		if not zombie.ist_tot():
			Resonanztreffer.aufleuchten(zombie, farbe, 0.6))


## Kurze Entladung von einem Gelähmten in den Boden neben ihm.
static func _knistern(zombie: Zombie, farbe: Color) -> void:
	if zombie.ist_tot() or zombie.schlaeft or not zombie.is_inside_tree():
		return
	var winkel := randf() * TAU
	var seite := Vector3(cos(winkel), 0, sin(winkel))
	var von := zombie.global_position + seite * 0.25 + Vector3(0, randf_range(0.5, 1.4), 0)
	blitz(zombie.get_parent(), von, zombie.global_position + seite * randf_range(0.45, 0.9) + Vector3(0, 0.02, 0), farbe, 0.1, 0.008)


# --- Singularität: schwarzes Loch, das einfängt, zusammenzieht und kollabiert (magie/sogloch.gd) ----------

static func singularitaet(welt: Node, ort: Vector3, w: Dictionary, basis: float, farbe: Color) -> Sogloch:
	return Sogloch.oeffnen(welt, ort + Vector3(0, 0.3, 0), w, basis, farbe)


# --- Überspannung: Energiebogen auf die Nächsten --------------------------------------------------------

static func ueberspannung(welt: Node, quelle: Node3D, w: Dictionary, basis: float, farbe: Color) -> void:
	var von := quelle.global_position + Vector3(0, 1.1, 0)
	var nahe: Array = []
	var radius := float(w.radius)
	for z in ziele(welt.get_tree()):
		if z == quelle:
			continue
		var d := (z as Node3D).global_position.distance_squared_to(quelle.global_position)
		if d <= radius * radius:
			nahe.append([d, z])
	nahe.sort_custom(func(a, b): return a[0] < b[0])
	var schaden: float = basis * float(w.schaden)
	var stufe := int(w.get("grad", Resonanz.grad_von_form(int(w.get("stufe", 1)))))
	var p := Resonanz.pracht(stufe)
	_schaden(quelle, schaden, von, Vector3.ZERO, welt, farbe, "ueberspannung", stufe)
	_laehmen(quelle, float(w.get("laehmung", 0.0)), farbe)
	var letzter := von
	var anzahl := 0
	var raum := (welt as Node3D).get_world_3d().direct_space_state
	for eintrag: Array in nahe:
		var z: Node3D = eintrag[1]
		var nach := z.global_position + Vector3(0, 1.1, 0)
		if not raum.intersect_ray(PhysicsRayQueryParameters3D.create(letzter, nach, 1)).is_empty():
			continue
		_ueberschlag(welt, letzter, nach, z.global_position, farbe, p, anzahl)
		if not _schaden(z, schaden * 0.75, nach, (nach - letzter).normalized(), welt, farbe, "ueberspannung", stufe):
			_laehmen(z, float(w.get("laehmung", 0.0)), farbe)
		letzter = nach
		anzahl += 1
		if anzahl >= int(w.ziele):
			break
	# Quelle: Der Strom fährt durch ihn in den Boden, die Blitzfigur brennt sich ein
	var fuss := quelle.global_position
	Effektwerk.brandfleck(welt, fuss, Vector3.UP, "brand_blitz", {"breit": 1.1 + 0.45 * p, "kraft": 1.4 + 0.7 * p, "kuehlen": 1.4 + 0.3 * p, "bleibt": 5.0 + p})
	Effektwerk.funken(welt, von, {"menge": int(6 + 5 * p), "laenge": 0.12, "dicke": 0.010, "tempo": Vector2(1.5, 5.0), "dauer": 0.8})
	Effekte.lichtblitz(welt, von + Vector3(0, 0.4, 0), farbe, 1.2 + 0.7 * p, 4.5, 0.22)
	if p >= 2.0:
		rauch(welt, fuss + Vector3(0, 0.15, 0), {"menge": 4, "dauer": 1.8, "gross": Vector2(0.3, 0.6), "deckung": 0.45, "radius": 0.35, "farbe": Color(0.30, 0.32, 0.34)})


## Ein Sprung der Kette: verästelter Blitz von Körper zu Körper. Die ersten schlagen dazu in den Boden durch (Brandfigur, glühende Tropfen).
static func _ueberschlag(welt: Node, von: Vector3, nach: Vector3, fuss: Vector3, farbe: Color, p: float, nr: int) -> void:
	blitz(welt, von, nach, farbe, 0.20 + 0.04 * p, 0.010 + 0.004 * p)
	if nr >= 1 + int(p):
		return
	var winkel := randf() * TAU
	var boden := fuss + Vector3(cos(winkel), 0, sin(winkel)) * randf_range(0.3, 0.8)
	blitz(welt, nach, boden + Vector3(0, 0.02, 0), farbe, 0.14, 0.007 + 0.002 * p)
	Effektwerk.brandfleck(welt, boden, Vector3.UP, "brand_blitz", {"breit": randf_range(0.7, 1.0) + 0.15 * p, "kraft": 1.4 + 0.6 * p, "kuehlen": 1.2, "bleibt": 4.0})
	Effektwerk.funken(welt, nach, {"menge": int(4 + 3 * p), "laenge": 0.10, "dicke": 0.010, "tempo": Vector2(0.6, 3.2), "dauer": 0.9, "streu": 110.0})


## Krone der Überspannung „Gewitter“: Blitzschläge fahren von der Decke (oder aus 6 m Höhe) in die Zombies um ort.
static func gewitter(welt: Node, ort: Vector3, w: Dictionary, basis: float, farbe: Color) -> void:
	if not (welt is Node3D):
		return
	var raum := (welt as Node3D).get_world_3d().direct_space_state
	var nahe: Array = []
	var radius := float(w.radius)
	for z in ziele(welt.get_tree()):
		var d := (z as Node3D).global_position.distance_squared_to(ort)
		if d <= radius * radius:
			nahe.append([d, z])
	nahe.sort_custom(func(a, b): return a[0] < b[0])
	var schlaege := 0
	var grad := int(w.get("grad", Resonanz.GRADE))
	for eintrag: Array in nahe:
		var z: Node3D = eintrag[1]
		var boden := z.global_position
		var oben := boden + Vector3(randf_range(-0.6, 0.6), 6.0, randf_range(-0.6, 0.6))
		var decke := raum.intersect_ray(PhysicsRayQueryParameters3D.create(boden + Vector3(0, 1.6, 0), oben, 1))
		var an_decke := not decke.is_empty()
		if an_decke:
			oben = (decke.position as Vector3) - Vector3(0, 0.05, 0)
		var ref: WeakRef = weakref(z)
		var schlag := func():
			var opfer := ref.get_ref() as Node3D
			if not is_instance_valid(opfer) or not opfer.is_inside_tree():
				return
			var fuss := opfer.global_position
			_einschlag(welt, oben, fuss, farbe, an_decke)
			Effekte.klang_bei(welt, Klang.resonanz_klang("blitz"), fuss, 0.0, randf_range(0.55, 0.7))
			if not _schaden(opfer, basis * float(w.get("schlag_schaden", 2.5)), fuss + Vector3(0, 1.1, 0), Vector3.DOWN, welt,
					farbe, "ueberspannung", grad):
				_laehmen(opfer, float(w.get("laehmung", 1.0)), farbe)
		if schlaege == 0:
			schlag.call()
		else:
			var t := welt.create_tween()
			t.tween_interval(0.07 * schlaege)
			t.tween_callback(schlag)
		schlaege += 1
		if schlaege >= int(w.get("schlaege", 0)):
			break


## Blitzschlag von oben: weiß glühender Kanal, der den Boden aufsprengt. Steine fliegen, eine Blitzfigur glüht nach, Staub steht darüber.
static func _einschlag(welt: Node, oben: Vector3, fuss: Vector3, farbe: Color, an_decke: bool) -> void:
	Effektwerk.blitz(welt, oben, fuss, {"farbe": farbe, "breite": 0.26, "kraft": 11.0, "dauer": 0.42, "zucken": 3})
	# kurze weiße Säule am Fuß, wo der Boden verdampft
	Effektwerk.strahl(welt, [fuss, fuss + Vector3(0.02, 0.5, 0), fuss + Vector3(0, 1.3, 0.02)], {"farbe": farbe, "breite": 0.34, "kern": 0.2, "kraft": 5.0, "hof": 0.5,
		"unruhe": 1.0, "korn": 1.4, "lauf": 7.0, "spitz": 1.0, "dauer": 0.16})
	Effektwerk.brandfleck(welt, fuss, Vector3.UP, "brand_blitz", {"breit": randf_range(2.3, 2.9), "kraft": 5.0, "kuehlen": 2.8, "bleibt": 7.0})
	if an_decke:
		Effektwerk.brandfleck(welt, oben, Vector3.DOWN, "brand_blitz", {"breit": 1.2, "kraft": 2.5, "kuehlen": 1.2, "bleibt": 5.0})
	Effekte.lichtblitz(welt, fuss + Vector3(0, 1.2, 0), farbe.lerp(Color.WHITE, 0.4), 3.5, 5.0, 0.3)
	Effektwerk.scherben(welt, fuss + Vector3(0, 0.08, 0), {"stoff": _bruchstein(), "formen": ["brocken_1"], "breit": 0.11, "menge": 14, "richtung": Vector3.UP, "streu": 55.0,
		"tempo": Vector2(2.0, 5.5), "dauer": 1.0, "strecken": false})
	Effektwerk.funken(welt, fuss + Vector3(0, 0.1, 0), {"menge": 28, "laenge": 0.2, "dicke": 0.012, "richtung": Vector3.UP, "streu": 75.0, "tempo": Vector2(2.5, 8.0),
		"dauer": 0.8})
	rauch(welt, fuss + Vector3(0, 0.2, 0), {"menge": 4, "dauer": 2.0, "gross": Vector2(0.5, 0.9), "deckung": 0.55, "radius": 0.3, "tempo": Vector2(0.4, 1.4),
		"farbe": Color(0.34, 0.32, 0.30)})


## Rauch über einer Brandfigur: auf der Ebene der Zombies, sonst malt der Decal am Boden seine Glut als Streifen in die Wolken.
static func rauch(welt: Node, ort: Vector3, w: Dictionary) -> void:
	var r := Effektwerk.rauch(welt, ort, w)
	if r:
		r.layers = Zombie.EBENE_ZOMBIE


static var _stein: StandardMaterial3D

static func _bruchstein() -> StandardMaterial3D:
	if _stein == null:
		_stein = StandardMaterial3D.new()
		_stein.albedo_color = Color(0.20, 0.19, 0.175)
		_stein.roughness = 0.95
	return _stein


## Verästelter Blitz von a nach b, der in dauer Sekunden nachzuckt und verglimmt (Effektwerk.blitz). dicke: Radius des hellen Kerns.
static func blitz(welt: Node, a: Vector3, b: Vector3, farbe: Color, dauer: float, dicke := 0.018) -> void:
	Effektwerk.blitz(welt, a, b, {"farbe": farbe, "breite": dicke * 4.2, "dauer": dauer * 1.3, "aeste": a.distance_to(b) > 0.45})


# --- Echo: Geisterschuss kommt zurück, springt weiter, wenn das Ziel schon tot ist -------------------------

static func echo(welt: Node, waffe: Waffe, ziel: Node3D, menge: float, zone: StringName, richtung: Vector3, verzug: float, farbe: Color,
		stufe := 1, sprung := 0.0, nachhall := 0.0, kette := 0) -> void:
	if not is_instance_valid(waffe.kamera) or not is_instance_valid(ziel):
		return
	_echo_schuss(welt, _echo_ursprung(waffe), weakref(ziel), ziel.global_position, menge, zone, richtung, verzug, farbe,
		stufe, sprung, nachhall, weakref(waffe), kette)


## Woher die Echos kommen: Stufe II aus dem Geisterschützen neben der Waffe (ResonanzOptik), sonst aus der Mündung.
## feuern: der Geisterschütze schießt jetzt (Rückstoß und Mündungsring).
static func _echo_ursprung(waffe: Waffe, feuern := false) -> Vector3:
	if is_instance_valid(waffe._optik):
		return waffe._optik.echo_ursprung(feuern)
	return waffe._muendung.global_position


## Ein Geisterschuss von von auf das Ziel hinter ref (zuletzt bei ort). Ist es tot, springt er vom Toten zum nächsten
## Zombie im Umkreis sprung. nachhall > 0: danach kommt noch ein Echo mit diesem Anteil (das selbst nicht nachhallt).
## quelle: die Waffe, aus der es kommt (dann startet es dort, wo sie bzw. ihr Geisterschütze beim Abfeuern ist).
## stufe = Grad 1 bis 10 (Dicke der Spur, Funken). kette > 0 (Krone „Geisterchor“): tötet das Echo, hallt es noch
## kette Mal zum nächsten Zombie weiter.
static func _echo_schuss(welt: Node, von: Vector3, ref: WeakRef, ort: Vector3, menge: float, zone: StringName, richtung: Vector3,
		verzug: float, farbe: Color, stufe: int, sprung: float, nachhall: float, quelle: WeakRef = null, kette := 0) -> void:
	var warten := welt.create_tween()
	warten.tween_interval(verzug)
	warten.tween_callback(func():
		var ziel := ref.get_ref() as Node3D
		var zuletzt := ziel.global_position if is_instance_valid(ziel) else ort
		var start := von
		var schuetze := quelle.get_ref() as Waffe if quelle != null else null
		if is_instance_valid(schuetze) and schuetze.is_inside_tree() and is_instance_valid(ziel) and not ziel.ist_tot():
			start = _echo_ursprung(schuetze, true)
		var weg := richtung
		if not is_instance_valid(ziel) or ziel.ist_tot():
			if sprung <= 0.0 or not (welt is Node3D):
				return
			# Abpraller: vom Toten zum Nächsten, der Weg des Echos beginnt am Toten
			start = zuletzt + Vector3(0, 1.0, 0)
			ziel = _naechstes(welt as Node3D, start, sprung, ziel)
			if ziel == null:
				return
			weg = (ziel.global_position - zuletzt).normalized()
			Schussspur.ring(welt, start, weg, 0.12, farbe, 0.5, 2.6, 0.22)
		var nach := ziel.global_position + Vector3(0, 1.3 if zone == &"kopf" else 1.0, 0)
		var p := Resonanz.pracht(stufe)
		var spur := _faden(start, nach, 0.004 + 0.004 * p, _leucht(farbe * Color(1, 1, 1, 0.55), minf(0.4 + 0.15 * p, 0.95)))
		welt.add_child(spur)
		var t := spur.create_tween()
		t.tween_property(spur, "scale", Vector3(0.1, 1.0, 0.1), 0.14 + 0.03 * p)
		t.tween_callback(spur.queue_free)
		if p >= 2.5:
			Schussspur.ring(welt, nach, -weg, 0.08, farbe, 0.6, 1.5 + p, 0.25)
		var getoetet: bool = ziel.treffer(menge, zone, nach, weg)
		if getoetet:
			Resonanztod.ausloesen(welt, ziel, "echo", stufe, weg)
		else:
			Resonanztreffer.aufleuchten(ziel, farbe, 1.0)
		Effekte.schadenszahl(welt, nach, menge, zone == &"kopf")
		_funken(welt, nach, farbe, int(4 + 2 * p))
		Effekte.klang_bei(welt, Klang.resonanz_klang("echo"), nach, -6.0, randf_range(0.95, 1.1))
		if getoetet and kette > 0 and welt is Node3D:
			# Geisterchor: das Echo hallt vom Toten zum Nächsten weiter, mit voller Wucht
			var weiter := _naechstes(welt as Node3D, nach, maxf(sprung, 6.0), ziel)
			if weiter:
				Schussspur.ring(welt, nach, (weiter.global_position - ziel.global_position).normalized(), 0.12, farbe.lightened(0.3), 0.8, 3.0, 0.25)
				_echo_schuss(welt, nach, weakref(weiter), weiter.global_position, menge, zone,
					(weiter.global_position - ziel.global_position).normalized(), 0.1, farbe, stufe, sprung, 0.0, null, kette - 1)
		if nachhall > 0.0:
			_echo_schuss(welt, nach + Vector3(0, 0.3, 0), weakref(ziel), ziel.global_position, menge * nachhall, zone, weg, verzug,
				farbe, stufe, sprung, 0.0, null, kette))


# --- Kristallsaat: Kristalle wachsen aus der Wunde, bremsen und platzen (magie/kristallkeim.gd) -------------

static func kristall(welt: Node, ziel: Node3D, punkt: Vector3, w: Dictionary, basis: float, farbe: Color) -> bool:
	return Kristallkeim.saeen(welt, ziel, punkt, w, basis, farbe)


# --- Seelenfaden: Kill zieht einen roten Faden zum Spieler und heilt --------------------------------------

static func seelenfaden(welt: Node, ort: Vector3, sp: Spieler, heilung: float, farbe: Color, grad := 1) -> void:
	if sp == null or not is_instance_valid(sp):
		return
	var brust := sp.global_position + Vector3(0, 1.1, 0)
	var stoff := _leucht(farbe, 0.8)
	var wurzel := Node3D.new()
	welt.add_child(wurzel)
	# Bogen aus Abschnitten, leicht nach oben gewölbt
	var punkte: Array[Vector3] = [ort]
	for i in range(1, 9):
		var t := i / 8.0
		punkte.append(ort.lerp(brust, t) + Vector3(0, sin(t * PI) * 0.8, 0))
	var p := Resonanz.pracht(grad)
	_bogen(wurzel, punkte, 0.008 + 0.004 * p, stoff)
	if p >= 2.0:
		# ab Form II ein zweiter, gegenläufiger Faden: der Strang dreht sich zum Spieler
		var zwei: Array[Vector3] = [ort]
		for i in range(1, 9):
			var t := i / 8.0
			zwei.append(ort.lerp(brust, t) + Vector3(0, sin(t * PI) * 0.5, 0) + (brust - ort).cross(Vector3.UP).normalized() * sin(t * TAU) * 0.25)
		_bogen(wurzel, zwei, 0.006 + 0.003 * p, stoff)
	var tw := wurzel.create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(stoff, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(wurzel.queue_free)
	sp.gesundheit.heilen(heilung)
	Effekte.klang_bei(welt, Klang.resonanz_klang("seele"), ort, -4.0)


# --- Zeitriss: angehaltene Zeit über einem Zifferblatt (magie/zeitfeld.gd, zeitbild.gd) ---------------------------------------------------------------

static func zeitriss(welt: Node, ort: Vector3, w: Dictionary, farbe: Color) -> Zeitfeld:
	var feld := Zeitfeld.new()
	feld.dauer = w.dauer
	feld.faktor = w.faktor
	feld.radius = w.radius
	feld.schuld = float(w.get("schuld", 0.0))
	feld.stufe = int(w.get("grad", Resonanz.grad_von_form(int(w.get("stufe", 1)))))
	feld.stillstand = float(w.get("stillstand", 0.0))
	feld.bruch = float(w.get("bruch", 0.0))
	feld.bruch_anteil = float(w.get("bruch_anteil", 0.0))
	feld.farbe = farbe
	welt.add_child(feld)
	feld.global_position = ort
	feld.bild = Zeitbild.bauen(feld)
	Effekte.klang_bei(welt, Klang.resonanz_klang("zeit"), ort, -2.0)
	return feld


static func niete(welt: Node3D, von: Vector3, wand: Vector3) -> void:
	var spur := _faden(von, wand, 0.018, _leucht(Sondermodell.FARBEN.nietkanone, 0.95))
	welt.add_child(spur)
	_funken(welt, wand, Sondermodell.FARBEN.nietkanone, 7)
	var t := spur.create_tween()
	t.tween_interval(1.7)
	t.tween_callback(spur.queue_free)


static func zerlegen(welt: Node3D, ursprung: Node3D, punkt: Vector3, menge: float) -> void:
	var farbe: Color = Sondermodell.FARBEN.zerleger
	if ursprung is Zombie:
		ursprung.zerfallen()
	var mitte := ursprung.global_position + Vector3.UP
	var stoff := _leucht(farbe.darkened(0.2), 0.92)
	for i in 8:
		var splitter := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.1, 0.14, 0.1) * randf_range(0.65, 1.7)
		box.material = stoff
		splitter.mesh = box
		splitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		welt.add_child(splitter)
		splitter.global_position = mitte + Vector3.UP * randf_range(-0.45, 0.45)
		var winkel := TAU * i / 8.0
		var weg := Vector3(cos(winkel), randf_range(0.02, 0.75), sin(winkel)) * randf_range(0.6, 1.35)
		var flug := splitter.create_tween().set_parallel()
		flug.tween_property(splitter, "global_position", splitter.global_position + weg, 0.36).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		flug.tween_property(splitter, "rotation", weg * PI, 0.36)
		flug.tween_property(splitter, "scale", Vector3.ONE * 0.05, 0.2).set_delay(0.16)
		flug.chain().tween_callback(splitter.queue_free)
	var nahe: Array = []
	for z: Node3D in ziele(welt.get_tree()):
		var d := z.global_position.distance_squared_to(ursprung.global_position)
		if d < 16.0:
			nahe.append([d, z])
	nahe.sort_custom(func(a, b): return a[0] < b[0])
	var getroffen := 0
	var raum := welt.get_world_3d().direct_space_state
	for eintrag: Array in nahe:
		var ziel: Node3D = eintrag[1]
		var nach := ziel.global_position + Vector3.UP
		if not raum.intersect_ray(PhysicsRayQueryParameters3D.create(punkt, nach, 1)).is_empty():
			continue
		var spur := _faden(punkt, nach, 0.026, _leucht(farbe, 0.8))
		welt.add_child(spur)
		var t := spur.create_tween()
		t.tween_interval(0.12)
		t.tween_callback(spur.queue_free)
		_schaden(ziel, menge * 0.32, nach, (nach - punkt).normalized(), welt, farbe)
		getroffen += 1
		if getroffen >= 3:
			break


# --- Bausteine ---------------------------------------------------------------------------------------------

static func _leucht(farbe: Color, deckung: float) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s.albedo_color = Color(farbe.r * 1.6, farbe.g * 1.6, farbe.b * 1.6, deckung)
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	return s


static func _kugel(radius: float, farbe: Color, leuchtend: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = radius
	k.height = radius * 2.0
	k.radial_segments = 24
	k.rings = 12
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.albedo_color = farbe
	if leuchtend:
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
	k.material = s
	m.mesh = k
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m




## Ein Mesh pro Blitz bzw. Bogen, mit Weltkoordinaten als Eckpunkte.
static func _bogen(wurzel: Node3D, punkte: Array, dicke: float, stoff: Material) -> void:
	var spur := MeshInstance3D.new()
	spur.mesh = Schussspur.rohr(punkte, dicke, stoff)
	spur.top_level = true
	spur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wurzel.add_child(spur)


static func _faden_mesh(dicke: float, stoff: Material) -> CylinderMesh:
	var z := CylinderMesh.new()
	z.top_radius = dicke
	z.bottom_radius = dicke
	z.height = 1.0
	z.radial_segments = 5
	z.rings = 1
	z.material = stoff
	return z


static func _faden_transform(a: Vector3, b: Vector3) -> Transform3D:
	var weg := b - a
	var laenge := maxf(weg.length(), 0.001)
	var y := weg.normalized() if weg.length_squared() > 0.0 else Vector3.UP
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x, y * laenge, y.cross(x)), a + weg / 2.0)


## Dünner Zylinder von a nach b (Weltkoordinaten), top_level.
static func _faden(a: Vector3, b: Vector3, dicke: float, stoff: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _faden_mesh(dicke, stoff)
	m.top_level = true
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.transform = _faden_transform(a, b)
	return m


## Funken in der Farbe der Resonanz (Effektwerk.funken).
static func _funken(welt: Node, ort: Vector3, farbe: Color, menge: int) -> void:
	Effektwerk.funken(welt, ort, {"farbe": farbe, "menge": menge, "laenge": 0.13, "dicke": 0.010, "tempo": Vector2(1.5, 5.0), "schwer": 7.0})
