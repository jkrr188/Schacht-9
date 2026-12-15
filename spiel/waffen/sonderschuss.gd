class_name Sonderschuss
extends RefCounted
## Was die Sonderschüsse der Endbilder im Spiel tun (Zahlen und Rechenlogik in Endbilder). Die Waffe ruft an festen
## Stellen: vor dem Schuss (feuerrate, tonhoehe, werte_fuer, richtung), danach (nach) und beim Durchladen. Ihr Zustand
## steht an der Waffe: takt (Register, Trefferserie, Schüsse am Stück) und sonder_geladen (der Bohrschuss wartet).
##   register (Schrotorgel): Jedes Durchladen zieht das nächste Register: Fächer, Schlag, Druckwelle.
##   schwarm (Hornisse): Dauerfeuer wird schneller, die Kugeln biegen zum nächsten Kopf im Kegel.
##   stempel (Schichtende): Die Stempeluhr zählt Treffer in Folge; voll = der nächste Schuss ist ein Bohrschuss.

const WEISS := Color(0.95, 0.95, 1.0)


static func art(w: Waffe) -> String:
	return Endbilder.sonder(Arsenal.kennung(w.daten), w.stufe) if w.relikt.is_empty() else ""


## Faktor auf die Feuerrate für den Schuss, der gerade fällt (zählt dabei das Dauerfeuer der Hornisse).
static func feuerrate(w: Waffe) -> float:
	if art(w) != "schwarm":
		return 1.0
	var jetzt := Engine.get_physics_frames()
	var pause := int(Endbilder.SCHWARM_PAUSE * Engine.physics_ticks_per_second)
	w.takt = w.takt + 1 if jetzt - w._letzter_schuss <= pause else 0
	w._letzter_schuss = jetzt
	if w.takt == Endbilder.SCHWARM_SCHUESSE:
		_wow(w, 0.5)   # volles Tempo: der Schwarm ist los
	return Endbilder.schwarm_faktor(w.takt)


## Tonhöhe des Schusses: Die Schrotorgel spielt je Register einen Ton, die Hornisse sirrt höher, je schneller sie wird.
static func tonhoehe(w: Waffe) -> float:
	match art(w):
		"register":
			return Endbilder.REGISTER_TON[posmod(w.takt, Endbilder.REGISTER.size())]
		"schwarm":
			return lerpf(1.0, 1.14, (Endbilder.schwarm_faktor(w.takt) - 1.0) / Endbilder.SCHWARM_TEMPO)
		"stempel":
			return 0.78 if w.sonder_geladen else 1.0
	return 1.0


## Werte für genau diesen Schuss.
static func werte_fuer(w: Waffe) -> WaffenDaten:
	return Endbilder.schuss_werte(w.werte, art(w), w.takt, w.sonder_geladen)


## Schussrichtung: Die Hornisse sucht den nächsten Kopf, den sie frei sieht.
static func richtung(w: Waffe, start: Vector3, mitte: Vector3) -> Vector3:
	if art(w) != "schwarm" or not w.is_inside_tree():
		return mitte
	var raum := w.get_world_3d().direct_space_state
	var koepfe: Array[Vector3] = []
	for z in w.get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if not (z is Zombie) or z.ist_tot():
			continue
		var kopf: Vector3 = z.global_position + Vector3(0, 1.55, 0)
		if (kopf - start).length() > Endbilder.SCHWARM_WEITE or (kopf - start).normalized().dot(mitte) < 0.99:
			continue
		var sicht := PhysicsRayQueryParameters3D.create(start, kopf, 1)
		if raum.intersect_ray(sicht).is_empty():
			koepfe.append(kopf)
	return Endbilder.kopf_suchen(start, mitte, koepfe)


## Nach dem Schuss: Stempeluhr weiterstellen, Druckwelle der Schrotorgel loslassen.
static func nach(w: Waffe, traf: bool, start: Vector3, mitte: Vector3) -> void:
	match art(w):
		"stempel":
			if w.sonder_geladen:
				w.sonder_geladen = false   # der Bohrschuss ist raus, die Uhr beginnt von vorn
				w.takt = 0
				_bohrspur(w, start, mitte)
				return
			var r := Endbilder.stempeln(w.takt, traf)
			w.takt = r[0]
			if r[1]:
				w.sonder_geladen = true
				w._spiele_klein(Klang.schlitten(), 0.7)   # die Uhr stempelt
				if is_instance_valid(w._endbild):
					w._endbild.wow(0.4)
		"register":
			if posmod(w.takt, Endbilder.REGISTER.size()) == 2:
				_druckwelle(w, start, mitte)


## Pumpgun durchgeladen: Die Schrotorgel zieht das nächste Register.
static func durchgeladen(w: Waffe) -> void:
	if art(w) == "register":
		w.takt = Endbilder.register_weiter(w.takt)
		w.munition_geaendert.emit(w.magazin.inhalt, w.magazin.reserve)   # das HUD nennt das neue Register


## Der Sonderschuss geht los: Bild bebt, Rückstoß tritt, Licht an der Mündung, die Waffe glüht nach.
static func _wow(w: Waffe, staerke: float) -> void:
	if not w.is_inside_tree():
		return
	if is_instance_valid(w._endbild):
		w._endbild.wow(staerke)
	if w.spieler:
		w.spieler.erschuettern(0.32 * staerke)
		w.spieler.rueckstoss_geben(w.rueckstoss.schuss(w.werte) * staerke)
	w._tritt += 70.0 * staerke
	var farbe := Resonanz.farbe_von(w.resonanz) if w.resonanz != "" else WEISS
	Effekte.lichtblitz(w.get_tree().current_scene, w._muendung.global_position, farbe, 7.0 * staerke, 7.0, 0.45)


## Register Druckwelle: Alle im Kegel vor der Mündung fliegen zurück und nehmen Schaden.
static func _druckwelle(w: Waffe, start: Vector3, mitte: Vector3) -> void:
	var welt := w.get_tree().current_scene
	var menge := w.werte.schaden * maxi(w.werte.schrot, 1) * Endbilder.WELLE_SCHADEN
	Waffe.schiesst = w
	for z in w.get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if not (z is Zombie) or z.ist_tot() or not Endbilder.in_welle(start, mitte, z.global_position):
			continue
		var hin: Vector3 = (z.global_position - start).normalized()
		var punkt: Vector3 = z.global_position + Vector3(0, 1.1, 0)
		var tot: bool = z.treffer(menge, &"koerper", punkt, hin)
		if tot:
			w.abschuss(false)
		else:
			z.wegblasen(hin, Endbilder.WELLE_TEMPO)
		Effekte.schadenszahl(welt, punkt, menge, false)
	Waffe.schiesst = null
	_wow(w, 1.0)
	var farbe := Resonanz.farbe_von(w.resonanz) if w.resonanz != "" else WEISS
	# drei Ringe laufen als Kegel von der Mündung weg
	for i in 3:
		Schussspur.ring(welt, start + mitte * (0.8 + i * 0.9), mitte, 0.25 + 0.3 * i, farbe, 0.6, 2.6 + i, 0.3 + 0.08 * i)


## Bohrschuss: ein heller Strahl bis zur Wand.
static func _bohrspur(w: Waffe, start: Vector3, mitte: Vector3) -> void:
	var raum := w.get_world_3d().direct_space_state
	var wand := raum.intersect_ray(PhysicsRayQueryParameters3D.create(start, start + mitte * 80.0, 1))
	var ende: Vector3 = wand.position if not wand.is_empty() else start + mitte * 80.0
	var farbe := Resonanz.farbe_von(w.resonanz) if w.resonanz != "" else WEISS
	var welt := w.get_tree().current_scene
	Schussspur.spur(welt, [w._muendung.global_position, ende], 0.035, Wirkung._leucht(farbe.lerp(Color.WHITE, 0.4), 0.95), 0.4)
	Schussspur.ring(welt, w._muendung.global_position + mitte * 0.4, mitte, 0.12, farbe, 0.5, 3.0, 0.3)
	Effekte.lichtblitz(welt, ende, farbe, 3.0, 5.0, 0.3)
	Effekte.funken(welt, ende, -mitte, 24)
	_wow(w, 1.0)
