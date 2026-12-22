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


## Überspannung: der Zombie zuckt gelähmt und knistert, bis die Lähmung vorbei ist.
static func _laehmen(z: Node3D, dauer: float, farbe: Color) -> void:
	if not (z is Zombie) or (z as Zombie).ist_tot() or (z as Zombie).groesse >= SCHWER or dauer <= 0.0:
		return
	var zombie := z as Zombie
	zombie.festnieten(dauer)
	Resonanztreffer.aufleuchten(zombie, farbe, 1.5, 0.6, true)
	var t := zombie.create_tween()
	t.tween_interval(dauer)
	t.tween_callback(func():
		if not zombie.ist_tot():
			Resonanztreffer.aufleuchten(zombie, farbe, 0.6))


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
		blitz(welt, letzter, nach, farbe, 0.22 + 0.04 * p, 0.012 + 0.006 * p)
		if not _schaden(z, schaden * 0.75, nach, (nach - letzter).normalized(), welt, farbe, "ueberspannung", stufe):
			_laehmen(z, float(w.get("laehmung", 0.0)), farbe)
		letzter = nach
		anzahl += 1
		if anzahl >= int(w.ziele):
			break
	_funken(welt, von, farbe, int(5 + 3 * p))
	if p >= 2.0:
		Schussspur.ring(welt, von - Vector3(0, 1.0, 0), Vector3.UP, 0.3, farbe, minf(0.4 + 0.15 * p, 1.0), radius * 0.5 / 0.3, 0.3, 0.94)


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
	var hell := farbe.lerp(Color.WHITE, 0.55)
	for eintrag: Array in nahe:
		var z: Node3D = eintrag[1]
		var boden := z.global_position
		var oben := boden + Vector3(randf_range(-0.6, 0.6), 6.0, randf_range(-0.6, 0.6))
		var decke := raum.intersect_ray(PhysicsRayQueryParameters3D.create(boden + Vector3(0, 1.6, 0), oben, 1))
		if not decke.is_empty():
			oben = (decke.position as Vector3) - Vector3(0, 0.05, 0)
		var ref: WeakRef = weakref(z)
		var schlag := func():
			var opfer := ref.get_ref() as Node3D
			if not is_instance_valid(opfer) or not opfer.is_inside_tree():
				return
			var fuss := opfer.global_position
			blitz(welt, oben, fuss + Vector3(0, 0.05, 0), hell, 0.32, 0.05)
			blitz(welt, oben, fuss + Vector3(0, 1.0, 0), farbe, 0.22, 0.02)
			Schussspur.ring(welt, fuss + Vector3(0, 0.06, 0), Vector3.UP, 0.25, farbe, 1.0, 9.0, 0.35, 0.92)
			Effekte.lichtblitz(welt, fuss + Vector3(0, 1.2, 0), farbe, 3.0, 5.0)
			_funken(welt, fuss + Vector3(0, 0.2, 0), hell, 16)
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


## Gezackter, leuchtender Strahl von a nach b, der nach dauer verschwindet.
static func blitz(welt: Node, a: Vector3, b: Vector3, farbe: Color, dauer: float, dicke := 0.018) -> void:
	var wurzel := Node3D.new()
	welt.add_child(wurzel)
	var stoff := _leucht(farbe, 1.0)
	var punkte: Array[Vector3] = [a]
	var schritte := 7
	var quer := (b - a).cross(Vector3.UP).normalized()
	if a.distance_to(b) > 3.0:
		schritte = 12
		quer = (b - a).cross(Vector3.RIGHT).normalized() if absf((b - a).normalized().y) > 0.9 else quer
	for i in range(1, schritte):
		var t := float(i) / schritte
		var zacke := quer * randf_range(-0.25, 0.25) + Vector3.UP * randf_range(-0.2, 0.2)
		if absf((b - a).normalized().y) > 0.9:
			zacke = Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
		punkte.append(a.lerp(b, t) + zacke)
	punkte.append(b)
	_bogen(wurzel, punkte, dicke, stoff)
	var t2 := wurzel.create_tween()
	t2.tween_interval(dauer)
	t2.tween_callback(wurzel.queue_free)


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


# --- Zeitriss: goldene Blase, darin Zeitlupe ---------------------------------------------------------------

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
	# Dünne Ringe zeigen den Wirkungsbereich ohne die ganze Sicht einzufärben.
	var sicht := Node3D.new()
	feld.add_child(sicht)
	var p := Resonanz.pracht(feld.stufe)
	var ringe := 2 + int((p - 1.0) * 1.5)   # Grad I zwei Ringe, X sechs
	for i in ringe:
		var netz := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.outer_radius = feld.radius * (1.0 - i * 0.075)
		ring.inner_radius = ring.outer_radius - (0.035 if i < 2 else 0.022)
		ring.rings = 32
		ring.ring_segments = 6
		ring.material = _leucht(farbe, maxf(0.84 - i * 0.4, 0.3) if i < 2 else 0.35)
		netz.mesh = ring
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		netz.position.y = -0.5 + i * 0.12 if i < 2 else -0.5 + 0.35 * (i - 1)
		netz.rotation.x = i * 0.065 if i < 2 else 0.25 * (i - 1)
		netz.rotation.z = 0.0 if i < 2 else 0.4 * (i - 1)
		sicht.add_child(netz)
		if i >= 2:
			# höhere Grade: schräge Ringe kreisen um die Blase wie Zeiger einer großen Uhr
			var dreh := netz.create_tween().set_loops()
			dreh.tween_property(netz, "rotation:y", TAU * (1.0 if i % 2 == 0 else -1.0), 3.0 + i).as_relative()
	if feld.stillstand > 0.0:
		_zifferblatt(sicht, feld, farbe)
	if p >= 2.5:
		# Sand der Zeit rieselt in der Blase nach oben
		var sand := CPUParticles3D.new()
		sand.amount = int(10 * p)
		sand.lifetime = 1.6
		sand.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sand.emission_sphere_radius = feld.radius * 0.8
		var korn := BoxMesh.new()
		korn.size = Vector3.ONE * 0.03
		korn.material = _leucht(farbe.lightened(0.3), 0.8)
		sand.mesh = korn
		sand.gravity = Vector3(0, 0.6, 0)
		sand.initial_velocity_max = 0.2
		sand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sicht.add_child(sand)
	sicht.scale = Vector3.ONE * 0.05
	var t := feld.create_tween()
	t.tween_property(sicht, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(feld.dauer - 0.55)
	t.tween_property(sicht, "scale", Vector3.ONE * 0.04, 0.3)
	Effekte.klang_bei(welt, Klang.resonanz_klang("zeit"), ort, -2.0)
	return feld


## Zeitriss II: Zifferblatt am Boden der Blase. Der Zeiger steht während des Stillstands und läuft danach rasend nach.
static func _zifferblatt(sicht: Node3D, feld: Zeitfeld, farbe: Color) -> void:
	var blatt := Node3D.new()
	blatt.position.y = -0.95
	sicht.add_child(blatt)
	var stoff := _leucht(farbe.lightened(0.2), 0.9)
	var r := feld.radius * 0.55
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.outer_radius = r
	torus.inner_radius = r - 0.05
	torus.rings = 36
	torus.ring_segments = 4
	torus.material = stoff
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blatt.add_child(ring)
	var marken := SurfaceTool.new()
	marken.begin(Mesh.PRIMITIVE_TRIANGLES)
	marken.set_material(stoff)
	for k in 12:
		var winkel := TAU * k / 12.0
		var box := BoxMesh.new()
		box.size = Vector3(0.05, 0.03, 0.28 if k % 3 == 0 else 0.15)
		marken.append_from(box, 0, Transform3D(Basis(Vector3.UP, PI / 2.0 - winkel), Vector3(cos(winkel), 0, sin(winkel)) * (r - 0.22)))
	var striche := MeshInstance3D.new()
	striche.mesh = marken.commit()
	striche.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blatt.add_child(striche)
	var zeiger := Node3D.new()
	blatt.add_child(zeiger)
	var hand := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.06, 0.03, r * 0.8)
	box.material = _leucht(Color.WHITE.lerp(farbe, 0.3), 1.0)
	hand.mesh = box
	hand.position.z = -r * 0.4
	hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zeiger.add_child(hand)
	var t := zeiger.create_tween()
	t.tween_interval(feld.stillstand)
	t.tween_property(zeiger, "rotation:y", -TAU * 3.0, maxf(feld.dauer - feld.stillstand, 0.1)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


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


static var _funken_netze := {}

static func _funken(welt: Node, ort: Vector3, farbe: Color, menge: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = menge
	p.lifetime = 0.5
	var kennung := farbe.to_rgba32()
	if not _funken_netze.has(kennung):   # je Farbe ein Netz statt eines je Treffer
		var box := BoxMesh.new()
		box.size = Vector3(0.014, 0.07, 0.014)
		box.material = _leucht(farbe, 1.0)
		_funken_netze[kennung] = box
	p.mesh = _funken_netze[kennung]
	p.particle_flag_align_y = true   # Funken strecken sich in ihre Flugrichtung
	p.scale_amount_curve = Effekte.schwund()
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -6.0, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false   # erst an den Ort, dann los: sonst entstehen alle Funken im Ursprung der Map
	welt.add_child(p)
	p.global_position = ort
	p.emitting = true
	welt.get_tree().create_timer(0.9).timeout.connect(p.queue_free)
