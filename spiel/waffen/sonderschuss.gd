class_name Sonderschuss
extends RefCounted
## Was die Sonderschüsse der Endbilder im Spiel tun (Zahlen und Rechenlogik in Endbilder). Die Waffe ruft an festen
## Stellen: vor dem Schuss (feuerrate, tonhoehe, werte_fuer, richtung), danach (nach) und beim Durchladen. Ihr Zustand
## steht an der Waffe: takt (Register, Trefferserie, Schüsse am Stück) und sonder_geladen (der Bohrschuss wartet).
##   register (Schrotorgel): Jedes Durchladen zieht das nächste Register: Fächer, Schlag, Druckwelle.
##   schwarm (Hornisse): Dauerfeuer wird schneller, die Kugeln biegen zum nächsten Kopf im Kegel.
##   stempel (Schichtende): Die Stempeluhr zählt Treffer in Folge; voll = der nächste Schuss ist ein Bohrschuss.
##   instanz (Letzte Instanz): Jeder fünfzehnte Schuss geht als Doppelschuss durch alles (sonder_geladen = die Marke glüht).
##   laterne (Nachtwächter): Kopftreffer blenden (Meta GEBLENDET am Zombie), Geblendete nehmen doppelten Schaden.
##   naht (Näherin): Treffer nähen an (Meta GENAEHT), trifft sie einen Angenähten, springt Schaden auf die anderen.
##   urteil (Richter): Die sechste Kammer ist das Urteil: Explosion am Einschlag.

const WEISS := Color(0.95, 0.95, 1.0)
const GEBLENDET := &"geblendet_bis"     ## Meta am Zombie: Physikbild, bis zu dem die Laterne ihn blendet
const GENAEHT := &"genaeht_bis"         ## Meta am Zombie: Physikbild, bis zu dem der Faden der Näherin hält
const LATERNE := Color(1.0, 0.78, 0.42)
const FADEN := Color(0.95, 0.3, 0.38)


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
		"stempel", "instanz":
			return 0.78 if w.sonder_geladen else 1.0
		"urteil":
			return 0.72 if w.sonder_geladen else 1.0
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
		"instanz", "urteil":
			var war := w.sonder_geladen
			var r := Endbilder.zaehlen(w.takt, art(w), war)
			w.takt = r[0]
			w.sonder_geladen = r[1]
			if war:
				if art(w) == "instanz":
					_doppelschuss(w, mitte)
				else:
					_urteil(w, w._einschlag)
			elif w.sonder_geladen:
				w._spiele_klein(Klang.schlitten(), 0.8)   # die Marke rastet ein, die letzte Kammer dreht vor
				if is_instance_valid(w._endbild):
					w._endbild.wow(0.3)


## Vor dem Treffer auf einen Gegner: Schaden für genau ihn (Nachtwächter: Geblendete doppelt).
static func vor_treffer(w: Waffe, gegner: Object, menge: float) -> float:
	if art(w) == "laterne" and gegner is Node and (gegner as Node).has_meta(GEBLENDET):
		return Endbilder.laterne_schaden(menge, int((gegner as Node).get_meta(GEBLENDET)), Engine.get_physics_frames())
	return menge


## Nach dem Treffer auf einen Gegner (e: Treffer aus Waffe._strahlen mit menge, zone, punkt, richtung).
static func treffer(w: Waffe, gegner: Object, e: Dictionary, tot: bool) -> void:
	if tot or not (gegner is Zombie) or not w.is_inside_tree():
		return
	var z := gegner as Zombie
	var jetzt := Engine.get_physics_frames()
	var tps := Engine.physics_ticks_per_second
	match art(w):
		"laterne":
			if e.zone == &"kopf":
				var neu := not (z.has_meta(GEBLENDET) and int(z.get_meta(GEBLENDET)) > jetzt)
				z.set_meta(GEBLENDET, jetzt + int(Endbilder.LATERNE_DAUER * tps))
				if neu:
					Wirkung._laehmen(z, Endbilder.LATERNE_TAUMELN, LATERNE)
					var welt := w.get_tree().current_scene
					Effekte.lichtblitz(welt, z.global_position + Vector3(0, 1.6, 0), LATERNE, 3.0, 3.0, 0.35)
					if is_instance_valid(w._endbild):
						w._endbild.wow(0.25)
		"naht":
			_naehen(w, z, e, jetzt, tps)


## Näherin: Faden an den Getroffenen; war er schon angenäht, springt Schaden auf die anderen Angenähten.
static func _naehen(w: Waffe, z: Zombie, e: Dictionary, jetzt: int, tps: int) -> void:
	var war := z.has_meta(GENAEHT) and int(z.get_meta(GENAEHT)) > jetzt
	z.set_meta(GENAEHT, jetzt + int(Endbilder.NAHT_DAUER * tps))
	var welt := w.get_tree().current_scene
	var hier := z.global_position + Vector3(0, 1.1, 0)
	var andere: Array[Zombie] = []
	var orte: Array[Vector3] = []
	for k in w.get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if k == z or not (k is Zombie) or k.ist_tot() or not k.has_meta(GENAEHT) or int(k.get_meta(GENAEHT)) <= jetzt:
			continue
		andere.append(k)
		orte.append(k.global_position + Vector3(0, 1.1, 0))
	var ziele := Endbilder.naht_ziele(hier, orte)
	if ziele.is_empty():
		return
	var anteil := float(e.menge) * Endbilder.NAHT_ANTEIL if war else 0.0
	for i in ziele:
		var k := andere[i]
		# der Faden spannt sich zwischen beiden (auch beim ersten Stich: man sieht, wer zusammenhängt)
		var mitte := (hier + orte[i]) * 0.5 + Vector3(0, 0.25, 0)
		Schussspur.spur(welt, [hier, mitte, orte[i]], 0.012, Wirkung._leucht(FADEN, 0.9), 0.35 if anteil > 0.0 else 0.2)
		if anteil <= 0.0:
			continue
		var tot: bool = k.treffer(anteil, &"koerper", orte[i], (orte[i] - hier).normalized())
		if tot:
			w.abschuss(false)
		Effekte.schadenszahl(welt, orte[i], anteil, false)
		Resonanztreffer.aufleuchten(k, FADEN, 1.2, 0.3)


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


## Letzte Instanz: Der zweite Lauf feuert mit, die Dienstmarke blitzt.
static func _doppelschuss(w: Waffe, mitte: Vector3) -> void:
	var welt := w.get_tree().current_scene
	var farbe := Resonanz.farbe_von(w.resonanz) if w.resonanz != "" else WEISS
	var von := w._muendung.global_position
	var unten := -w.kamera.global_basis.y * 0.035
	for versatz in [Vector3.ZERO, unten]:
		Schussspur.spur(welt, [von + versatz, w._einschlag + versatz], 0.02, Wirkung._leucht(farbe.lerp(Color.WHITE, 0.5), 0.95), 0.3)
	Schussspur.ring(welt, von + mitte * 0.3, mitte, 0.06, farbe, 0.6, 3.0, 0.25)
	Effekte.funken(welt, w._einschlag, -mitte, 16)
	_wow(w, 0.9)


## Richter: Das Urteil schlägt am Einschlag ein: Explosion in der Farbe der Resonanz, Schaden nach Abstand.
static func _urteil(w: Waffe, ort: Vector3) -> void:
	var welt := w.get_tree().current_scene
	var farbe := Resonanz.farbe_von(w.resonanz) if w.resonanz != "" else Color(1.0, 0.7, 0.3)
	var mitte := ort - (ort - w.kamera.global_position).normalized() * 0.3
	Effekte.explosion(welt, mitte)
	Effekte.lichtblitz(welt, mitte, farbe, 9.0, 9.0, 0.5)
	for i in 2:
		Schussspur.ring(welt, mitte, Vector3.UP, 0.4 + 0.5 * i, farbe, 0.5, 4.0 + 2.0 * i, 0.35 + 0.1 * i, 0.6)
	Tarnung.laerm(w.get_tree(), ort, 30.0)
	Waffe.schiesst = w
	for z in w.get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if not (z is Zombie) or z.ist_tot():
			continue
		var brust: Vector3 = z.global_position + Vector3(0, 1.0, 0)
		var menge := Endbilder.urteil_schaden(w.werte.schaden, brust.distance_to(mitte))
		if menge <= 0.0:
			continue
		var hin := (brust - mitte).normalized()
		var tot: bool = z.treffer(menge, &"koerper", brust, hin)
		if tot:
			w.abschuss(false)
		else:
			z.wegblasen(hin, 6.0)
		Effekte.schadenszahl(welt, brust, menge, false)
	Waffe.schiesst = null
	_wow(w, 1.0)
