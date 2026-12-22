class_name Umbau
extends Node
## Raumtausch der Zechenkolonie (doku/kolonie.md, „Selbe Tür, anderer Raum“, bunker.anker.umbau). Beim Laden baut er auf
## jedem Bauplatz alle Räume übereinander (Raumsatz) und schaltet danach nur noch um, darum geht das in einem Bild.
## Zwei Dinge macht er in der Partie (nur Wellenmodus, Zahlen in Raumvorrat):
##   Der falsche Raum: Wer unter Druck auf eine Raumtuer zuläuft, findet dahinter manchmal einen Raum, den es nicht gibt
##     (LAUERT; am Schild ist die 9 zur 6 gerutscht). Wer hineingeht, ist drin, bis er genug Zombies erledigt oder die
##     Zeit übersteht (TRAUM), dann kippt das Bild (Riss) und er steht wieder im echten Raum, vielleicht in einem anderen.
##     Seltener kippt der Raum, in dem man schon steht (WARNUNG: das Licht zuckt).
##   Der stille Tausch: Zwischen den Wellen wird aus einem Bauplatz, den niemand sieht, ein anderer Raum; nach dem
##     Schichtwechsel alle.
## Fremde Bereiche bekommen nur Stellschrauben: Regie.umgeleitet/traum_zombie, Schott.umbenennen, Bau.hindernisse „satz“.

signal getauscht(platz: String, raum: String)
signal traum_beginnt(platz: String, raum: String)
signal traum_endet(geschafft: bool)

enum Phase { RUHE, LAUERT, WARNUNG, KIPPT, TRAUM }

const TAKT := 0.2
const DRIN := 1.2              ## m: so tief im Raum gilt man als drin (die Tür fällt hinter einem zu)
const UNGESEHEN := 14.0        ## m: so weit weg muss man für den stillen Tausch sein
const LOCH_NAH := 4.5          ## m: näher wächst kein Zombie aus dem Boden
const WARTEN_ERSTER := 1.6     ## s Ruhe nach dem Betreten: erst staunen, dann rennen
const FARBE := Color(1.0, 0.34, 0.26)
const FARBE_WACH := Color(0.62, 0.95, 0.86)

var bunker: Bunker
var plaetze := {}              ## Bauplatz → {index, raum, bereich, saetze, aussen, tueren, jetzt, normal}
var phase := Phase.RUHE
var platz := ""                ## wo gerade der falsche Raum steht (alle Phasen außer RUHE)
var kills := 0
var ziel := 0
var rest := 0.0
var riss: Riss
var traeume := 0               ## so oft war man in der Partie schon im falschen Raum
var an := false                ## Regeln laufen (Wellenmodus); Tests und Fotos schalten selbst
static var regeln_an := true   ## Tests: kein Umbau von selbst
var wurf_fest := -1.0          ## Tests: jeder Wurf fällt so

var _zufall := RandomNumberGenerator.new()
var _uhr := 0.0
var _takt := 0.0
var _traum_ab := 0.0           ## vorher kommt kein falscher Raum
var _vergeblich := 0
var _nah := {}                 ## Bauplatz → schon gewürfelt, solange man in der Nähe bleibt
var _kippt_diese_welle := false
var _drin_seit := 0.0
var _loch_in := 0.0
var _loch: Traumloch
var _klang: AudioStreamPlayer


# --- Bau ---------------------------------------------------------------------------------------------------------------

func anlegen(b: Bunker) -> Umbau:
	bunker = b
	name = "Umbau"
	_zufall.randomize()
	b.anker["umbau"] = self
	b.add_child(self)
	for p: String in Raumvorrat.PLAETZE:
		for i in BunkerPlan.RAEUME.size():
			var r: Dictionary = BunkerPlan.RAEUME[i]
			if r.name == p:
				plaetze[p] = {"index": i, "raum": r, "bereich": int(r.bereich), "saetze": {}, "aussen": {}, "tueren": [],
					"jetzt": Raumvorrat.raum(p), "normal": Raumvorrat.raum(p)}
	return self


## Baut alle Räume aller Bauplätze und ihre Türen (aus Kolonie.alles; der Wandel muss schon da sein).
func bauen() -> void:
	for p: String in plaetze:
		var d: Dictionary = plaetze[p]
		var r: Dictionary = d.raum
		for name_raum: String in Raumvorrat.PLAETZE[p] + Raumvorrat.TRAEUME[p]:
			_plan(r, name_raum)
			var satz := Raumsatz.new(bunker, name_raum, d.bereich)
			Stoffe.boden = Stoffe.boden_von(r)
			satz.sammeln(bunker, bunker._raum.bind(int(d.index)), true)
			Stoffe.boden = NAN
			satz.sammeln(bunker, _einrichten.bind(p, name_raum), false,
				Kopfstand.lage(r) if name_raum == "kopfstand" else Transform3D.IDENTITY)
			if not Raumvorrat.ist_traum(name_raum):
				satz.sammeln(bunker, Spuren.im_raum.bind(bunker, int(d.index), Bunker.ebene_von(d.bereich)))
			satz.setzen(name_raum == d.jetzt)
			d.saetze[name_raum] = satz
		_plan(r, d.jetzt)
		_tueren(p)


func _einrichten(p: String, name_raum: String) -> void:
	match name_raum:
		"lohnbuero":
			Barbarastrasse.new(bunker).lohnbuero()
		"sprengmeisterei":
			Sprengmeisterei.new(bunker).alles()
		"schaltwarte":
			Schaltwarte.new(bunker).alles()
		"herzkammer":
			Herzkammer.new(bunker).alles()
		"lichtspiele":
			Lichtspiele.new(bunker).alles()
		"kristallgarten":
			Kristallgarten.new(bunker).alles()
		"riesenstube":
			Riesenstube.new(bunker).alles()
		"kopfstand":
			Kopfstand.new(bunker).alles(p)


## Schild und Reklame draußen an der Straße: baue(raum) je echtem Raum, sichtbar mit ihm. Der falsche Raum hat draußen nichts.
func aussen(p: String, baue: Callable) -> void:
	var d: Dictionary = plaetze[p]
	for name_raum: String in Raumvorrat.PLAETZE[p]:
		var satz := Raumsatz.new(bunker, "aussen_" + name_raum, d.bereich)
		satz.sammeln(bunker, baue.bind(name_raum))
		satz.setzen(name_raum == d.normal)
		d.aussen[name_raum] = satz


func _tueren(p: String) -> void:
	var d: Dictionary = plaetze[p]
	for seite in BunkerPlan.seiten(d.raum.rechteck):
		for o in BunkerPlan.durchgaenge(d.index, seite):
			var t := Raumtuer.new()
			bunker.add_child(t)
			t.bauen(bunker, p, seite, o, float(d.raum.y), Bunker.ebene_von(d.bereich))
			d.tueren.append(t)


static func _plan(r: Dictionary, name_raum: String) -> void:
	r["variante"] = name_raum
	r["boden"] = Raumvorrat.RAEUME[name_raum].boden


## Wenn die Map fertig ist (Ende von Bunker._ready): Zustand noch einmal setzen (Halter haben umgehängt), Regeln anwerfen.
func starten() -> void:
	riss = Riss.new()
	bunker.add_child(riss)
	_loch = Traumloch.new().anlegen(bunker, 1)
	_klang = AudioStreamPlayer.new()
	_klang.stream = Klang.kolonie("traum")
	_klang.volume_db = -60.0
	add_child(_klang)
	_nachziehen()
	bunker.licht.strom_ist_an.connect(_nachziehen)
	bunker.regie.welle_beginnt.connect(_welle_beginnt)
	bunker.regie.kill.connect(_kill)
	an = Steuerung.modus == Steuerung.WELLEN
	if bunker.schichtwechsel:
		bunker.schichtwechsel.akt_beginnt.connect(_akt_beginnt)


## Jeder Raumsatz noch einmal in seinen Zustand: Was seither neu entstand (Nachschub, Lampen am Netz), zieht mit.
func _nachziehen() -> void:
	for p: String in plaetze:
		var d: Dictionary = plaetze[p]
		for n: String in d.saetze:
			(d.saetze[n] as Raumsatz).setzen(n == d.jetzt)
		for n: String in d.aussen:
			(d.aussen[n] as Raumsatz).setzen(n == d.normal)


# --- Umschalten ----------------------------------------------------------------------------------------------------------

## Selber Bauplatz, anderer Raum, sofort. Was darin steht, wird nicht angefasst (befreien).
func schalten(p: String, name_raum: String) -> void:
	var d: Dictionary = plaetze[p]
	if not d.saetze.has(name_raum) or d.jetzt == name_raum:
		return
	var alt: Raumsatz = d.saetze[d.jetzt]
	var neu: Raumsatz = d.saetze[name_raum]
	alt.setzen(false)
	alt.weg_seit = bunker.regie.welle
	neu.setzen(true)
	if bunker.regie.welle > neu.weg_seit:
		neu.nachwachsen()
	d.jetzt = name_raum
	_plan(d.raum, name_raum)
	if not Raumvorrat.ist_traum(name_raum) and d.normal != name_raum:
		d.normal = name_raum
		Raumvorrat.gewaehlt[p] = name_raum
		for n: String in d.aussen:
			(d.aussen[n] as Raumsatz).setzen(n == name_raum)
		BunkerPlan.NAMEN = KoloniePlan.namen()
		for s in bunker.schotte:
			s.umbenennen()
	Effekte.spuren_wischen(kasten(p))   # Einschusslöcher hingen sonst in der Luft
	if bunker.lichtblick:
		bunker.lichtblick.alle_an(0.4, 10)   # die Spiegelungssonde sieht nur Lampen, die an sind
	bunker.navigation_backen()
	befreien(p)
	getauscht.emit(p, name_raum)


## Raum des Bauplatzes als Kasten in der Welt.
func kasten(p: String) -> AABB:
	var r: Dictionary = plaetze[p].raum
	var f: Rect2 = r.rechteck
	return AABB(Vector3(f.position.x, float(r.y) - 0.5, f.position.y), Vector3(f.size.x, float(r.hoehe) + 0.5, f.size.y))


## Steht ort im Raum des Bauplatzes, wenigstens tiefe Meter von der Wand?
func drin(p: String, ort: Vector3, tiefe := 0.0) -> bool:
	var k := kasten(p)
	return ort.x > k.position.x + tiefe and ort.x < k.end.x - tiefe and ort.z > k.position.z + tiefe and ort.z < k.end.z - tiefe \
		and ort.y > k.position.y and ort.y < k.end.y


## Alle Spieler (die Gruppe der Zielwahl ist ohne Koop leer).
static func alle_spieler(b: Bunker) -> Array:
	var liste := b.get_tree().get_nodes_in_group(Zielwahl.GRUPPE).filter(func(s: Node) -> bool: return s is Spieler)
	if is_instance_valid(b.spieler) and not liste.has(b.spieler):
		liste.append(b.spieler)
	return liste


## Wer jetzt in einem Möbel steckt, rückt an den nächsten freien Platz.
func befreien(p: String) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	for sp: Spieler in alle_spieler(bunker):
		if drin(p, sp.global_position) and not sp.tot:
			_freistellen(p, sp, 1 | Spieler.EBENE_SPERRE)
	for z: Zombie in bunker.regie.lebend.duplicate():
		if is_instance_valid(z) and not z.ist_tot() and z.zustand != Zombie.Zustand.AUFTAUCHEN and drin(p, z.global_position):
			_freistellen(p, z, 1)


func _freistellen(p: String, wer: Node3D, maske: int) -> void:
	var ort := wer.global_position
	if frei(ort, maske):
		return
	var boden: float = plaetze[p].raum.y
	for ring in range(1, 17):
		for k in 12:
			var a := TAU * k / 12.0
			var neu := Vector3(ort.x + cos(a) * ring * 0.4, boden + 0.05, ort.z + sin(a) * ring * 0.4)
			if drin(p, neu, 0.5) and frei(neu, maske):
				wer.global_position = neu
				wer.reset_physics_interpolation()
				return


## Passt am Ort (Boden) eine Figur hin?
func frei(ort: Vector3, maske := 1) -> bool:
	var frage := PhysicsShapeQueryParameters3D.new()
	var kapsel := CapsuleShape3D.new()
	kapsel.radius = 0.42
	kapsel.height = 1.7
	frage.shape = kapsel
	frage.collision_mask = maske
	frage.transform = Transform3D(Basis.IDENTITY, ort + Vector3(0, 0.95, 0))
	return bunker.get_world_3d().direct_space_state.intersect_shape(frage, 1).is_empty()


# --- Regeln --------------------------------------------------------------------------------------------------------------

## Darf gerade etwas passieren? Nicht im Schichtwechsel, nicht mit dem Boss, nicht im Finale.
func erlaubt() -> bool:
	var r := bunker.regie
	return r.laeuft and not r.vorbei and not r.endkampf and not Wellen.ist_bosswelle(r.welle) and not bunker.spieler.tot \
		and (bunker.schichtwechsel == null or bunker.schichtwechsel.phase == Schichtwechsel.Phase.AKT)


func _wurf() -> float:
	return wurf_fest if wurf_fest >= 0.0 else _zufall.randf()


func _welle_beginnt(nummer: int) -> void:
	_nachziehen.call_deferred()   # frischer Nachschub in weggeschalteten Räumen
	if not (an and regeln_an):
		return
	_kippt_diese_welle = nummer > Raumvorrat.AB_WELLE and _wurf() < Raumvorrat.KIPP_CHANCE * _faktor("traum")
	if phase == Phase.RUHE and nummer > 1 and _tauscht_immer():
		for p: String in plaetze:   # Schichtbefehl Wechselschicht
			if ungesehen(p):
				schalten(p, Raumvorrat.naechster(p, plaetze[p].jetzt, _zufall))
	elif phase == Phase.RUHE and nummer > 1 and _wurf() < Raumvorrat.TAUSCH_CHANCE:
		var p: String = plaetze.keys()[_zufall.randi() % plaetze.size()]
		if ungesehen(p):
			schalten(p, Raumvorrat.naechster(p, plaetze[p].jetzt, _zufall))


func _tauscht_immer() -> bool:
	return bunker.schichtwechsel != null and Akte.BEFEHLE.get(bunker.schichtwechsel.befehl, {}).get("tausch", false)


## Umbaukarte und Schichtbefehl: wie oft falsche Räume kommen („traum“), was das Aufwachen bringt („traumlohn“).
func _faktor(wirkung: String) -> float:
	return bunker.schichtwechsel.faktor(wirkung) if bunker.schichtwechsel else 1.0


func _akt_beginnt(_akt: int) -> void:
	if not (an and regeln_an) or phase != Phase.RUHE:
		return
	for p: String in plaetze:
		if ungesehen(p):
			schalten(p, Raumvorrat.naechster(p, plaetze[p].jetzt, _zufall))


## Niemand drin, niemand in der Nähe, alle Türen zu.
func ungesehen(p: String) -> bool:
	return tueren_zu(p) and alle_spieler(bunker).all(func(s: Spieler) -> bool:
		return not drin(p, s.global_position) and _tuer_abstand(p, s.global_position) > UNGESEHEN)


func tueren_zu(p: String) -> bool:
	return plaetze[p].tueren.all(func(t: Raumtuer) -> bool: return t.ist_zu())


func _tuer_abstand(p: String, ort: Vector3) -> float:
	var d := INF
	for t: Raumtuer in plaetze[p].tueren:
		d = minf(d, t.abstand(ort))
	return d


## Wie eng es gerade für den Spieler ist (Raumvorrat.druck).
func druck() -> float:
	var sp := bunker.spieler
	var nah := 0
	for z in bunker.regie.lebend:
		if is_instance_valid(z) and z.global_position.distance_to(sp.global_position) < Raumvorrat.DRUCK_WEITE:
			nah += 1
	return Raumvorrat.druck(nah, sp.gesundheit.wert / maxf(sp.gesundheit.maximum, 1.0))


func _physics_process(delta: float) -> void:
	if riss == null:
		return
	_uhr += delta
	match phase:
		Phase.WARNUNG:
			_warnen(delta)
		Phase.TRAUM:
			_traeumen(delta)
	_takt -= delta
	if _takt > 0.0:
		return
	_takt = TAKT
	if phase == Phase.RUHE and an and regeln_an:
		_ruhe()
	elif phase == Phase.LAUERT:
		_lauern()


func _ruhe() -> void:
	if not erlaubt():
		return
	var ort := bunker.spieler.global_position
	var hier := ""
	for p: String in plaetze:
		if drin(p, ort):
			hier = p
	_drin_seit = _drin_seit + TAKT if hier != "" else 0.0
	if hier != "":
		_nah[hier] = true   # wer herauskommt und umdreht, zählt nicht als neue Annäherung
		if _kippt_diese_welle and _drin_seit > Raumvorrat.KIPP_NACH and _uhr >= _traum_ab and druck() >= Raumvorrat.DRUCK_AB:
			kippen_lassen(hier)
		return
	for p: String in plaetze:
		var weit := _tuer_abstand(p, ort)
		if weit > Raumvorrat.TUER_WEITE + 3.0:
			_nah[p] = false
		elif weit < Raumvorrat.TUER_WEITE and not _nah.get(p, false) and _uhr >= _traum_ab and tueren_zu(p):
			var chance := Raumvorrat.traum_chance(bunker.regie.welle, druck(), _vergeblich) * _faktor("traum")
			if chance <= 0.0:
				continue   # noch nicht eng genug: Der Wurf bleibt offen, bis es eng wird
			_nah[p] = true
			if _wurf() < chance:
				lauern_lassen(p)
				return
			_vergeblich += 1


## Hinter der geschlossenen Tür steht ab jetzt der falsche Raum; nur das Schild verrät ihn.
func lauern_lassen(p: String, name_raum := "") -> void:
	if phase != Phase.RUHE:
		return
	platz = p
	phase = Phase.LAUERT
	schalten(p, name_raum if name_raum != "" else Raumvorrat.naechster(p, "", _zufall, true))
	for t: Raumtuer in plaetze[p].tueren:
		t.falsch_setzen(true)


func _lauern() -> void:
	var weit := INF
	for sp: Spieler in alle_spieler(bunker):
		if drin(platz, sp.global_position, DRIN) and not sp.tot and erlaubt():
			_betreten()
			return
		weit = minf(weit, 0.0 if drin(platz, sp.global_position) else _tuer_abstand(platz, sp.global_position))
	if tueren_zu(platz) and (weit > Raumvorrat.TUER_WEITE + 4.0 or not erlaubt() and weit > Raumtuer.WEITE_ZU):
		_zuruecknehmen()


## Niemand ging hinein: Hinter der Tür steht wieder, was dort hingehört.
func _zuruecknehmen() -> void:
	schalten(platz, plaetze[platz].normal)
	for t: Raumtuer in plaetze[platz].tueren:
		t.falsch_setzen(false, false)
	phase = Phase.RUHE
	platz = ""
	_traum_ab = _uhr + Raumvorrat.TRAUM_PAUSE * 0.3


func _betreten() -> void:
	riss.zucken(1.4)
	bunker.spieler.erschuettern(0.3)
	_licht_neu()
	_traum_beginnt()


## Der Raum, in dem man steht, kippt gleich weg: Erst zuckt das Licht.
func kippen_lassen(p: String) -> void:
	if phase != Phase.RUHE:
		return
	platz = p
	phase = Phase.WARNUNG
	rest = Raumvorrat.KIPP_WARNUNG
	_kippt_diese_welle = false
	riss.zucken(0.5)
	Effekte.klang_bei(bunker, Klang.kolonie("schild"), bunker.spieler.global_position + Vector3(0, 2.0, 0), -4.0, 0.7)


func _warnen(delta: float) -> void:
	rest -= delta
	var satz: Raumsatz = plaetze[platz].saetze[plaetze[platz].jetzt]
	# Aussetzer werden zum Ende hin dichter
	var t := Raumvorrat.KIPP_WARNUNG - rest
	satz.lampen.visible = fposmod(t * t * 1.3, 1.0) > 0.28
	if not drin(platz, bunker.spieler.global_position) or bunker.spieler.tot:
		satz.lampen.visible = true
		phase = Phase.RUHE
		platz = ""
		return
	if rest <= 0.0:
		satz.lampen.visible = true
		if not erlaubt():   # die Welle endete im letzten Moment: Nur das Licht hat gezuckt
			phase = Phase.RUHE
			platz = ""
			return
		phase = Phase.KIPPT
		for tuer: Raumtuer in plaetze[platz].tueren:
			tuer.sperren(true)
		_kippklang("kippen")
		riss.kippen(_kipp_dunkel)


func _kipp_dunkel() -> void:
	schalten(platz, Raumvorrat.naechster(platz, "", _zufall, true))
	for t: Raumtuer in plaetze[platz].tueren:
		t.falsch_setzen(true, false)
	_licht_neu()
	_traum_beginnt()


func _kippklang(art: String) -> void:
	var q := AudioStreamPlayer.new()
	q.stream = Klang.kolonie(art)
	q.volume_db = -3.0
	add_child(q)
	q.play()
	q.finished.connect(q.queue_free)


# --- Der falsche Raum ------------------------------------------------------------------------------------------------------

func _traum_beginnt() -> void:
	phase = Phase.TRAUM
	traeume += 1
	kills = 0
	ziel = Raumvorrat.traum_ziel(bunker.regie.welle)
	rest = Raumvorrat.TRAUM_DAUER
	_loch_in = WARTEN_ERSTER
	_vergeblich = 0
	for t: Raumtuer in plaetze[platz].tueren:
		t.sperren(true)
	befreien(platz)   # wer gerade in der Tür stand
	bunker.regie.umgeleitet = true
	riss.traum(true)
	_klang.volume_db = -40.0
	_klang.play()
	create_tween().tween_property(_klang, "volume_db", -7.0, 1.2)
	_herz(0.0)
	bunker.hud.ansage(tr("Hier warst du noch nie"), FARBE)
	traum_beginnt.emit(platz, plaetze[platz].jetzt)


func _herz(anteil: float) -> void:
	var h: Herzschlag = bunker.anker.get("herzschlag")
	if h and platz == "lohnbuero":
		h.fuellung = anteil


func _traeumen(delta: float) -> void:
	var sp := bunker.spieler
	if sp.tot or bunker.regie.vorbei:
		_abbrechen()
		return
	if not drin(platz, sp.global_position):
		_verlassen()   # herausgesprungen (Resonanzsprung): Hinter ihm fällt der Traum in sich zusammen
		return
	rest -= delta
	_loch_in -= delta
	if _loch_in <= 0.0:
		_loch_in = Raumvorrat.TRAUM_TAKT
		if traumzombies().size() < Raumvorrat.TRAUM_GLEICHZEITIG:
			var ort := loch_ort()
			if ort != Vector3.INF:
				_loch.hinlegen(ort)
				bunker.regie.traum_zombie(_loch)
	if kills >= ziel or rest <= 0.0:
		aufwachen()


func traumzombies() -> Array:
	if platz == "":
		return []
	return bunker.regie.lebend.filter(func(z: Zombie) -> bool: return is_instance_valid(z) and not z.ist_tot() and drin(platz, z.global_position + Vector3.UP * 2.0))


## Freier Ort auf dem Boden des falschen Raums, nicht direkt vor den Füßen.
func loch_ort() -> Vector3:
	var k := kasten(platz)
	var y: float = plaetze[platz].raum.y
	var karte := bunker.get_world_3d().navigation_map
	for i in 24:
		var o := Vector3(_zufall.randf_range(k.position.x + 1.2, k.end.x - 1.2), y + 0.02, _zufall.randf_range(k.position.z + 1.2, k.end.z - 1.2))
		if o.distance_to(bunker.spieler.global_position) < LOCH_NAH or not frei(o):
			continue
		var n := NavigationServer3D.map_get_closest_point(karte, o)
		if Vector2(n.x - o.x, n.z - o.z).length() < 0.4 and absf(n.y - y) < 0.6:
			return o
	return Vector3.INF


func _kill(z: Zombie, _zone: StringName) -> void:
	if phase == Phase.TRAUM and drin(platz, z.global_position + Vector3.UP):
		kills += 1
		_herz(float(kills) / maxf(ziel, 1.0))


## Genug erledigt (oder die Zeit überstanden): Das Bild kippt, dahinter liegt wieder die Kolonie.
func aufwachen() -> void:
	if phase != Phase.TRAUM:
		return
	phase = Phase.KIPPT
	_leise()
	_kippklang("aufwachen")
	riss.traum(false)
	riss.kippen(_wach_dunkel.bind(kills >= ziel))


func _wach_dunkel(geschafft: bool) -> void:
	_leeren()
	var p := platz
	var wohin: String = plaetze[p].normal
	if _wurf() < 0.5:
		wohin = Raumvorrat.naechster(p, wohin, _zufall)   # aufgewacht, aber nicht dort, wo man eingeschlafen ist
	_aufraeumen(wohin)
	_licht_neu()
	var lohn := roundi(Raumvorrat.traum_lohn(bunker.regie.welle) * _faktor("traumlohn"))
	if geschafft:
		if bunker.schicht:
			bunker.schicht.kristall_fallen(bunker.spieler.global_position, lohn)
		bunker.hud.ansage(tr("Aufgewacht · +%d Rohkristalle") % lohn, FARBE_WACH)
	else:
		bunker.hud.ansage(tr("Aufgewacht"), FARBE_WACH)
	traum_endet.emit(geschafft)


## Zombies verschwinden mit dem Raum, die Regie schickt sie später durch die Einstiege. Ein Boss wird nur versetzt.
func _leeren() -> void:
	for z: Zombie in traumzombies():
		if z.boss:
			bunker.regie._boss_umsetzen(z)
		else:
			z.zurueckziehen()


func _verlassen() -> void:
	_leise()
	riss.traum(false)
	_leeren()
	_aufraeumen(plaetze[platz].normal)
	traum_endet.emit(false)


## Der Spieler ist im Traum gestorben: Bild und Klang enden, der Raum bleibt fürs letzte Bild stehen.
func _abbrechen() -> void:
	phase = Phase.KIPPT
	_leise()
	riss.traum(false)
	bunker.regie.umgeleitet = false
	traum_endet.emit(false)


func _aufraeumen(wohin: String) -> void:
	schalten(platz, wohin)
	for t: Raumtuer in plaetze[platz].tueren:
		t.sperren(false)
		t.falsch_setzen(false, false)
	bunker.regie.umgeleitet = false
	phase = Phase.RUHE
	platz = ""
	_traum_ab = _uhr + Raumvorrat.TRAUM_PAUSE / _faktor("traum")
	_drin_seit = 0.0


func _leise() -> void:
	var t := create_tween()
	t.tween_property(_klang, "volume_db", -60.0, 0.5)
	t.tween_callback(_klang.stop)


## Das berechnete Umgebungslicht (SDFGI) kennt noch den alten Raum: einmal neu, solange das Bild ohnehin reißt.
func _licht_neu() -> void:
	var u := bunker.umgebung
	if u == null or not u.sdfgi_enabled:
		return
	u.sdfgi_enabled = false
	await get_tree().process_frame
	if is_instance_valid(bunker):
		u.sdfgi_enabled = true
