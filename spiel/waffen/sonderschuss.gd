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
##   schlund (Zwillingsschlund): Zwei Schüsse kurz hintereinander, der zweite wird zum Feuerstoß (takt = Bild des ersten).
##   vermessen (Markscheider): Treffer vermessen (Meta VERMESSEN), beim dritten teilt das Lichtnetz alle drei.
##   heften (Vernieter): Jeder Treffer nietet fest (Meta NIETEN zählt), kurz darauf platzen die Nieten.
##   splitter (Schwarm): Treffer in Folge (takt) wecken Kristallsplitter, die mitschießen.
##   gaswolke (Grubenbrand): Jeder Stoß lässt eine Wolke stehen (Meta GASWOLKE an der Waffe), der nächste zündet sie.
##   teufe (Die Teufe): Der Bohrer bleibt stehen und frisst weiter (Bohrgeschoss).

const WEISS := Color(0.95, 0.95, 1.0)
const GEBLENDET := &"geblendet_bis"     ## Meta am Zombie: Physikbild, bis zu dem die Laterne ihn blendet
const GENAEHT := &"genaeht_bis"         ## Meta am Zombie: Physikbild, bis zu dem der Faden der Näherin hält
const LATERNE := Color(1.0, 0.78, 0.42)
const FADEN := Color(0.95, 0.3, 0.38)
const VERMESSEN := &"vermessen_bis"     ## Meta am Zombie: Physikbild, bis zu dem die Vermessung hält
const NIETEN := &"nieten"               ## Meta am Zombie: so viele Nieten stecken, bis sie platzen
const MESSLICHT := Color(0.3, 1.0, 0.85)
const GASWOLKE := &"gaswolke"           ## Meta an der Waffe: [Ort, Physikbild bis, Instanz-Id des Bilds]
const GASFARBE := Color(0.75, 0.8, 0.35)
const NIETGLUT := Color(1.0, 0.62, 0.25)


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
		"splitter":
			w.takt = Endbilder.splitter_serie(w.takt, traf)
			var n := Endbilder.splitter(w.takt)
			if traf and n > 0 and w.takt % Endbilder.SPLITTER_ALLE == 0:
				_splitter_feuer(w, n, start, mitte)
		"gaswolke":
			_gas(w, start, mitte)
		"schlund":
			var jetzt := Engine.get_physics_frames()
			if Endbilder.schlund(w.takt, jetzt, Engine.physics_ticks_per_second):
				w.takt = 0
				_feuerstoss(w, start, mitte)
			else:
				w.takt = jetzt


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
		"vermessen":
			_vermessen(w, z, e, jetzt, tps)
		"heften":
			_heften(w, z)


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


## Zwillingsschlund: Feuerstoß aus beiden Kehlen. Alles im Kegel nimmt Schaden und fliegt, der Schütze fliegt zurück.
static func _feuerstoss(w: Waffe, start: Vector3, mitte: Vector3) -> void:
	var welt := w.get_tree().current_scene
	var menge := w.werte.schaden * maxi(w.werte.schrot, 1) * Endbilder.SCHLUND_SCHADEN
	Waffe.schiesst = w
	for z in w.get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if not (z is Zombie) or z.ist_tot() or not Endbilder.in_kegel(start, mitte, z.global_position, Endbilder.SCHLUND_WEITE,
				Endbilder.SCHLUND_WINKEL):
			continue
		var hin: Vector3 = (z.global_position - start).normalized()
		var punkt: Vector3 = z.global_position + Vector3(0, 1.1, 0)
		var tot: bool = z.treffer(menge, &"koerper", punkt, hin)
		if tot:
			w.abschuss(false)
		else:
			z.wegblasen(hin, Endbilder.SCHLUND_TEMPO)
		Effekte.schadenszahl(welt, punkt, menge, false)
	Waffe.schiesst = null
	var sp := w.spieler
	if sp and sp.platz == null:
		var zurueck := Vector3(-mitte.x, 0.0, -mitte.z).normalized() * Endbilder.SCHLUND_RUECKSTOSS
		sp.velocity += zurueck + Vector3(0, 2.0, 0)
	_wow(w, 1.2)
	var farbe := Resonanz.farbe_von(w.resonanz) if w.resonanz != "" else Color(1.0, 0.6, 0.25)
	var von := w._muendung.global_position
	for i in 4:
		Schussspur.ring(welt, start + mitte * (0.7 + i * 1.3), mitte, 0.35 + 0.45 * i, farbe, 0.6, 2.4 + i, 0.28 + 0.06 * i)
	Effekte.funken(welt, von, mitte, 30)
	Effekte.lichtblitz(welt, start + mitte * 3.0, farbe, 8.0, 9.0, 0.4)


## Markscheider: vermisst den Getroffenen; sind drei vermessen, teilt das Netz aus Licht alle drei.
static func _vermessen(w: Waffe, z: Zombie, e: Dictionary, jetzt: int, tps: int) -> void:
	z.set_meta(VERMESSEN, jetzt + int(Endbilder.MARK_DAUER * tps))
	Resonanztreffer.aufleuchten(z, MESSLICHT, 1.0, 0.4)
	var welt := w.get_tree().current_scene
	var vermessen: Array[Zombie] = [z]
	for k in w.get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if k != z and k is Zombie and not k.ist_tot() and k.has_meta(VERMESSEN) and int(k.get_meta(VERMESSEN)) > jetzt:
			vermessen.append(k)
	if vermessen.size() < Endbilder.MARK_ZIELE:
		# Messlinie vom Schützen zum Vermessenen: man sieht, wer schon im Netz ist
		if w._muendung:
			Schussspur.spur(welt, [w._muendung.global_position, z.global_position + Vector3(0, 1.2, 0)], 0.008,
				Wirkung._leucht(MESSLICHT, 0.7), 0.25)
		return
	vermessen = vermessen.slice(0, Endbilder.MARK_ZIELE)
	var orte: Array[Vector3] = []
	for k in vermessen:
		orte.append(k.global_position + Vector3(0, 1.2, 0))
	# das Netz: ein Dreieck aus Licht, dann schneidet es
	Schussspur.spur(welt, orte + [orte[0]], 0.03, Wirkung._leucht(MESSLICHT.lerp(Color.WHITE, 0.3), 0.95), 0.5)
	var menge := float(e.menge) * Endbilder.MARK_SCHADEN
	Waffe.schiesst = w
	for i in vermessen.size():
		var k := vermessen[i]
		k.remove_meta(VERMESSEN)
		var tot: bool = k.treffer(menge, &"koerper", orte[i], Vector3.UP)
		if tot:
			w.abschuss(false)
		Effekte.schadenszahl(welt, orte[i], menge, false)
		Effekte.lichtblitz(welt, orte[i], MESSLICHT, 2.5, 3.0, 0.25)
	Waffe.schiesst = null
	_wow(w, 0.8)


## Vernieter: Niete rein, festgeheftet; die erste Niete stellt die Uhr, bis alle platzen.
static func _heften(w: Waffe, z: Zombie) -> void:
	var nieten := int(z.get_meta(NIETEN)) if z.has_meta(NIETEN) else 0
	z.set_meta(NIETEN, nieten + 1)
	z.festnieten(Endbilder.NIET_FEST)
	Resonanztreffer.aufleuchten(z, NIETGLUT, 0.8, 0.3)
	if nieten == 0:
		w.get_tree().create_timer(Endbilder.NIET_PLATZEN, false).timeout.connect(
			Sonderschuss.platzen.bind(w.get_instance_id(), z.get_instance_id()))


## Die Nieten platzen: Schaden im Umkreis nach Anzahl der Nieten (auch wenn der Zombie schon tot ist).
static func platzen(waffe_id: int, zombie_id: int) -> void:
	var z := instance_from_id(zombie_id) as Zombie
	var w := instance_from_id(waffe_id) as Waffe
	if z == null or w == null or not z.is_inside_tree() or not w.is_inside_tree():
		return
	var nieten := int(z.get_meta(NIETEN)) if z.has_meta(NIETEN) else 0
	z.remove_meta(NIETEN)
	var mitte := z.global_position + Vector3(0, 1.0, 0)
	var welt := w.get_tree().current_scene
	Effekte.funken(welt, mitte, Vector3.UP, 12 + 4 * nieten)
	Effekte.lichtblitz(welt, mitte, NIETGLUT, 4.0, 5.0, 0.3)
	Schussspur.ring(welt, mitte, Vector3.UP, 0.3, NIETGLUT, 0.5, 3.5, 0.3, 0.6)
	Tarnung.laerm(w.get_tree(), mitte, 18.0)
	Waffe.schiesst = w
	for k in w.get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if not (k is Zombie) or k.ist_tot():
			continue
		var brust: Vector3 = k.global_position + Vector3(0, 1.0, 0)
		var menge := Endbilder.niet_schaden(w.werte.schaden, nieten, brust.distance_to(mitte))
		if menge <= 0.0:
			continue
		var tot: bool = k.treffer(menge, &"koerper", brust, (brust - mitte).normalized())
		if tot:
			w.abschuss(false)
		Effekte.schadenszahl(welt, brust, menge, false)
	Waffe.schiesst = null


## Schwarm: Die wachen Splitter schießen auf die nächsten Zombies vor dem Schützen, die sie frei sehen.
static func _splitter_feuer(w: Waffe, anzahl: int, start: Vector3, mitte: Vector3) -> void:
	var raum := w.get_world_3d().direct_space_state
	var ziele: Array = []
	for z in w.get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if z is Zombie and not z.ist_tot() and Endbilder.in_kegel(start, mitte, z.global_position, Endbilder.SPLITTER_WEITE, 35.0):
			ziele.append([start.distance_to(z.global_position), z])
	if ziele.is_empty():
		return
	ziele.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var welt := w.get_tree().current_scene
	var farbe := Resonanz.farbe_von(w.resonanz) if w.resonanz != "" else Sondermodell.FARBEN.wespe
	var von := w._muendung.global_position
	var menge := w.werte.schaden * Endbilder.SPLITTER_SCHADEN
	Waffe.schiesst = w
	for i in anzahl:
		var z: Zombie = ziele[i % ziele.size()][1]
		if z.ist_tot():
			continue
		var brust := z.global_position + Vector3(0, 1.2, 0)
		var a := TAU * i / anzahl
		var abflug := von + (w.kamera.global_basis.x * cos(a) + w.kamera.global_basis.y * sin(a)) * 0.12
		var frei := PhysicsRayQueryParameters3D.create(abflug, brust - (brust - abflug).normalized() * 0.6, 1, [z.get_rid()])
		if not raum.intersect_ray(frei).is_empty():
			continue
		Schussspur.spur(welt, [abflug, brust], 0.01, Wirkung._leucht(farbe.lerp(Color.WHITE, 0.3), 0.9), 0.12)
		var tot: bool = z.treffer(menge, &"koerper", brust, (brust - abflug).normalized())
		if tot:
			w.abschuss(false)
		Effekte.schadenszahl(welt, brust, menge, false)
	Waffe.schiesst = null


## Grubenbrand: die alte Wolke zünden (wenn sie noch steht), dann eine neue vor die Mündung legen.
static func _gas(w: Waffe, start: Vector3, mitte: Vector3) -> void:
	var jetzt := Engine.get_physics_frames()
	if w.has_meta(GASWOLKE):
		var alt: Array = w.get_meta(GASWOLKE)
		w.remove_meta(GASWOLKE)
		var bild := instance_from_id(int(alt[2])) as Node3D
		if is_instance_valid(bild):
			bild.queue_free()
		if int(alt[1]) > jetzt:
			_gas_zuenden(w, alt[0])
	var raum := w.get_world_3d().direct_space_state
	var wand := raum.intersect_ray(PhysicsRayQueryParameters3D.create(start, start + mitte * Endbilder.GAS_ABSTAND, 1))
	var ort: Vector3 = (wand.position - mitte * 0.6) if not wand.is_empty() else start + mitte * Endbilder.GAS_ABSTAND
	var wolke := _gaswolke_bild(w.get_tree().current_scene, ort)
	w.set_meta(GASWOLKE, [ort, jetzt + int(Endbilder.GAS_DAUER * Engine.physics_ticks_per_second), wolke.get_instance_id()])


static func _gas_zuenden(w: Waffe, ort: Vector3) -> void:
	var welt := w.get_tree().current_scene
	var ladung := w.werte.schaden * maxi(w.werte.schrot, 1)
	Effekte.explosion(welt, ort)
	Effekte.lichtblitz(welt, ort, Color(1.0, 0.55, 0.2), 9.0, 10.0, 0.5)
	Schussspur.ring(welt, ort, Vector3.UP, 0.6, Color(1.0, 0.5, 0.15), 0.5, 5.0, 0.4, 0.6)
	Tarnung.laerm(w.get_tree(), ort, 30.0)
	Waffe.schiesst = w
	for z in w.get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if not (z is Zombie) or z.ist_tot():
			continue
		var brust: Vector3 = z.global_position + Vector3(0, 1.0, 0)
		var menge := Endbilder.gas_schaden(ladung, brust.distance_to(ort))
		if menge <= 0.0:
			continue
		var tot: bool = z.treffer(menge, &"koerper", brust, (brust - ort).normalized())
		if tot:
			w.abschuss(false)
		else:
			z.wegblasen((brust - ort).normalized(), 5.0)
		Effekte.schadenszahl(welt, brust, menge, false)
	Waffe.schiesst = null
	_wow(w, 0.9)


## Bild der Wolke: drei trübe Kugeln, die langsam wabern und vergehen.
static func _gaswolke_bild(welt: Node, ort: Vector3) -> Node3D:
	var wolke := Node3D.new()
	welt.add_child(wolke)
	wolke.global_position = ort
	var stoff := StandardMaterial3D.new()
	stoff.albedo_color = Color(GASFARBE, 0.22)
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.emission_enabled = true
	stoff.emission = GASFARBE * 0.3
	for i in 3:
		var kugel := MeshInstance3D.new()
		var form := SphereMesh.new()
		form.radius = 0.9 + 0.3 * i
		form.height = form.radius * 1.4
		form.radial_segments = 12
		form.rings = 6
		kugel.mesh = form
		kugel.material_override = stoff
		kugel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kugel.position = Vector3(randf_range(-0.4, 0.4), 0.2 * i, randf_range(-0.4, 0.4))
		wolke.add_child(kugel)
	var tw := wolke.create_tween()
	tw.tween_property(wolke, "scale", Vector3.ONE * 1.3, Endbilder.GAS_DAUER)
	tw.parallel().tween_property(stoff, "albedo_color:a", 0.0, Endbilder.GAS_DAUER).set_ease(Tween.EASE_IN)
	tw.tween_callback(wolke.queue_free)
	return wolke
