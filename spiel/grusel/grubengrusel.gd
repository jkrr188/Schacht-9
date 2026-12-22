class_name Grubengrusel
extends Node
## Regie des Grusels in der Kristallgrube (Zahlen und Rechenlogik in Grusel, grusel/grusel.gd). Hängt am Bunker,
## außerhalb des Raumschlafs, und kümmert sich um vier Dinge, alle nur auf der unteren Etage:
##   Lauernde         zu Beginn einer Welle (im Run: eines Abschnitts) legt sie Zombies wie Leichen in offene Räume
##                    oder stellt sie reglos an eine Wand (Zombie.lauern, Lauern), nie im Blick eines Spielers
##   Schreckmomente   in langen Abständen einer, passend zur Lage (Grusel.schreck_fuer): Stille, Atem im Nacken,
##                    Flüstern aus dem Dunkeln, Klopfzeichen aus dem Berg – nur Klang, nie ein billiger Schaden
##   Ereignisse       die Grube lebt: Steinschlag, Grubengas, singende Kristalle, steigendes Wasser (Grubenereignis)
##   Strom-Show       beim Hauptschalter springt das Licht Station für Station an, jedes Schütz schlägt hörbar ein
## Tests schalten das Gewürfelte mit Grubengrusel.an = false ab und lösen einzeln aus.

static var an := true              ## Lauernde, Schreckmomente und Ereignisse von selbst (die Strom-Show läuft immer)

const DUNKEL := 0.12               ## gemessenes Licht am Spieler (Tarnung.licht), unter dem er „im Dunkeln“ steht
const STILLE_BUSSE: Array[StringName] = [&"Raum", &"Musik"]
const STILLE_DB := -30.0
const VERSUCHE := 60

var bunker: Bunker
var lauerer: Array[Zombie] = []
var ereignis: Grubenereignis
var schreck_in := Grusel.SCHRECK_ERSTER
var ereignis_in := Grusel.EREIGNIS_ERSTES
var letzter_schreck := ""
var stoerung: ColorRect
var _bildlauf: Tween
var letztes_ereignis := ""
var _raeume: Array[Dictionary] = []       ## Räume der unteren Etage, in denen gelauert wird
var _rang := {}                           ## Bereich → Rang in der Strom-Show
var _mitten := {}                         ## Bereich → Mitte seines größten Raums
var _busse := {}                          ## während der Stille: Bus → Lautstärke davor
var _zufall := RandomNumberGenerator.new()


func einrichten(b: Bunker) -> Grubengrusel:
	bunker = b
	_zufall.randomize()
	for raum: Dictionary in BunkerPlan.RAEUME:
		if raum.etage != 0:
			continue
		var r: Rect2 = raum.rechteck
		var flaeche := r.get_area()
		if not _mitten.has(raum.bereich) or flaeche > float(_mitten[raum.bereich].flaeche):
			_mitten[raum.bereich] = {"flaeche": flaeche, "ort": Vector3(r.get_center().x, float(raum.get("y", 0.0)) + 2.2, r.get_center().y)}
		if not raum.get("kaverne", false) and not raum.get("rampe", false) and minf(r.size.x, r.size.y) >= 3.0 and not String(raum.name).contains("geheim"):
			_raeume.append(raum)
	b.regie.welle_beginnt.connect(_welle)
	if b.regie.has_signal(&"abschnitt_beginnt"):
		b.regie.connect(&"abschnitt_beginnt", _abschnitt)
	_strom_einrichten()
	return self


func _exit_tree() -> void:
	_stille_loesen()   # die Busse gehören allen: nie leise zurücklassen


func _physics_process(delta: float) -> void:
	if not an or bunker.regie == null or bunker.regie.vorbei:
		return
	var sp := bunker.spieler
	if sp == null or sp.tot or BunkerPlan.etage_von(sp.global_position.y) != 0:
		return
	schreck_in -= delta
	if schreck_in <= 0.0:
		schreck_in = _zufall.randf_range(Grusel.SCHRECK_PAUSE.x, Grusel.SCHRECK_PAUSE.y)
		schreck(schreck_waehlen(sp))
	if ereignis == null or not is_instance_valid(ereignis):
		ereignis_in -= delta
		if ereignis_in <= 0.0:
			ereignis_in = _zufall.randf_range(Grusel.EREIGNIS_PAUSE.x, Grusel.EREIGNIS_PAUSE.y)
			ereignis_schicken(ereignis_waehlen(sp), sp)


## Alle Spieler der Partie (die Gruppe der Zielwahl ist ohne Koop leer).
func alle_spieler() -> Array:
	var liste := get_tree().get_nodes_in_group(Zielwahl.GRUPPE)
	if bunker.spieler != null and is_instance_valid(bunker.spieler) and not liste.has(bunker.spieler):
		liste.append(bunker.spieler)
	return liste


# --- Lauernde ----------------------------------------------------------------------------------------

func _welle(nummer: int) -> void:
	if an:
		lauerer_setzen(Grusel.lauerer_fuer(nummer, lauernde().size()))


func _abschnitt(nummer: int) -> void:
	if an and nummer <= 2:   # Akt 1 des Runs spielt in der Kristallgrube
		lauerer_setzen(Grusel.lauerer_fuer(Grusel.LAUER_AB + nummer * 2, lauernde().size()))


## Die Zombies, die gerade noch lauern.
func lauernde() -> Array[Zombie]:
	var noch: Array[Zombie] = []
	for z in lauerer:
		if is_instance_valid(z) and z.lauert and not z.ist_tot():
			noch.append(z)
	lauerer = noch
	return noch


## Setzt bis zu anzahl Lauernde in offene Räume der unteren Etage. Gibt zurück, wie viele es wurden.
func lauerer_setzen(anzahl: int) -> int:
	if anzahl <= 0 or _raeume.is_empty() or not bunker.navigation_bereit():
		return 0
	var gesetzt := 0
	for versuch in VERSUCHE:
		if gesetzt >= anzahl:
			break
		var raum: Dictionary = _raeume[_zufall.randi() % _raeume.size()]
		if not bunker.offen.get(raum.bereich, false):
			continue
		var liegend := _zufall.randf() < 0.55
		var platz := _platz_in(raum, liegend)
		if platz.is_empty():
			continue
		lauerer_stellen(platz.ort, platz.blick, liegend)
		gesetzt += 1
	return gesetzt


## Ein Lauernder genau hier (Tests, Foto): liegt wie tot oder steht reglos.
func lauerer_stellen(ort: Vector3, blick: float, liegend: bool) -> Zombie:
	var regie := bunker.regie
	var gangart := Wellen.gang(maxi(regie.welle, 1), regie.stufe, _zufall.randf())
	var werte := {
		"sorte": ZombieKoerper.zufall_etage(_zufall, 0),
		"verwest": true,
		"leben": Wellen.leben(maxi(regie.welle, 1), regie.stufe),
		"tempo": Wellen.tempo(gangart, _zufall.randf()),
		"gang": gangart,
		"schaden": Wellen.schaden(regie.stufe),
		"ziel": bunker.spieler,
	}
	var z := Zombie.new().einrichten(regie.zombie_werte(werte))
	bunker.add_child(z)
	z.lauern(ort, blick, liegend)
	z.add_child(Lauern.new().einrichten(z, alle_spieler))
	regie.lauerer_anmelden(z)
	lauerer.append(z)
	return z


## Ein Platz im Raum: Liegende irgendwo am Weg, Stehende dicht an einer Wand, das Gesicht meist zur Wand.
func _platz_in(raum: Dictionary, liegend: bool) -> Dictionary:
	var r: Rect2 = (raum.rechteck as Rect2).grow(-0.9)
	if r.size.x <= 0.2 or r.size.y <= 0.2:
		return {}
	var y := float(raum.get("y", 0.0))
	var p := Vector3(_zufall.randf_range(r.position.x, r.end.x), y, _zufall.randf_range(r.position.y, r.end.y))
	var blick := _zufall.randf() * TAU
	if not liegend:
		# an die nächste Wand rücken
		var zur_wand := [p.x - r.position.x, r.end.x - p.x, p.z - r.position.y, r.end.y - p.z]
		var seite := zur_wand.find(zur_wand.min())
		var normale: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD][seite]   # zeigt in den Raum
		match seite:
			0: p.x = r.position.x
			1: p.x = r.end.x
			2: p.z = r.position.y
			_: p.z = r.end.y
		var hin := -normale if _zufall.randf() < 0.6 else normale   # meist mit dem Rücken zum Raum
		blick = atan2(hin.x, hin.z)
	var karte := bunker.get_world_3d().navigation_map
	var nah := NavigationServer3D.map_get_closest_point(karte, p)
	if Vector2(nah.x - p.x, nah.z - p.z).length() > 0.5 or absf(nah.y - y) > 0.6:
		return {}
	p = Vector3(nah.x, nah.y, nah.z)
	var orte: Array = []
	for sp: Spieler in alle_spieler():
		orte.append(sp.global_position)
	var andere: Array = []
	for z in lauernde():
		andere.append(z.global_position)
	var einstiege: Array = []
	for e in bunker.einstiege:
		einstiege.append(e.ausgang)
	for s in bunker.schotte:
		einstiege.append(s.global_position)   # auch nicht im Tor liegen
	if not Grusel.platz_taugt(p, orte, andere, einstiege, BunkerPlan.gleis_punkte()):
		return {}
	if not _frei(p, liegend, blick) or _im_blick(p):
		return {}
	return {"ort": p, "blick": blick}


## Steht dort nichts im Weg (Möbel, Maschinen)? Der Liegende braucht Platz in seiner Länge.
func _frei(p: Vector3, liegend: bool, blick: float) -> bool:
	var raum := bunker.get_world_3d().direct_space_state
	var kugel := SphereShape3D.new()
	kugel.radius = 0.42
	var frage := PhysicsShapeQueryParameters3D.new()
	frage.shape = kugel
	frage.collision_mask = 1
	var punkte := [p + Vector3(0, 0.95, 0)]
	if liegend:
		var laengs := Vector3(sin(blick), 0, cos(blick))
		punkte = [p + Vector3(0, 0.6, 0), p + Vector3(0, 0.6, 0) - laengs * 0.9, p + Vector3(0, 0.6, 0) - laengs * 1.7]
	for q: Vector3 in punkte:
		frage.transform = Transform3D(Basis.IDENTITY, q)
		if not raum.intersect_shape(frage, 1).is_empty():
			return false
	return true


## Kann ein Spieler den Punkt gerade sehen (freie Linie vom Auge)? Dann taucht dort niemand auf.
func _im_blick(p: Vector3) -> bool:
	var raum := bunker.get_world_3d().direct_space_state
	for sp: Spieler in alle_spieler():
		var auge: Vector3 = sp.kamera.global_position if sp.kamera else sp.global_position + Vector3(0, 1.6, 0)
		for hoch: float in [0.4, 1.5]:
			if raum.intersect_ray(PhysicsRayQueryParameters3D.create(auge, p + Vector3(0, hoch, 0), 1)).is_empty():
				return true
	return false


# --- Schreckmomente ----------------------------------------------------------------------------------

## Der Schreck, der gerade passt ("" = keiner): nach Abstand des nächsten Zombies, Licht und Jagd.
func schreck_waehlen(sp: Spieler) -> String:
	var nah := INF
	for z in get_tree().get_nodes_in_group(Tarnung.GRUPPE_HOERER):
		var zombie := z as Zombie
		if zombie != null and not zombie.ist_tot():
			nah = minf(nah, zombie.global_position.distance_to(sp.global_position))
	var art := Grusel.schreck_fuer(nah, sp.tarnung.umgebungslicht < DUNKEL, sp.tarnung.gejagt(sp.tarnung.uhr), _zufall.randf())
	if art == letzter_schreck and art != "":   # nie zweimal derselbe hintereinander
		art = "klopfen" if art != "klopfen" else "fluestern"
	return art


# Kein Bildschirmkopieren: nur während einer Störung eine transparente Ebene unter dem HUD.
func bildrauschen(dauer: float, staerke: float) -> void:
	if not Einstellungen.bodycam or bunker.hud == null:
		return
	bunker.hud.linse.stoeren(staerke * 0.6, dauer + 0.3)   # dazu reißt das Bild selbst (nur mit Forward+)
	if stoerung == null:
		stoerung = ColorRect.new()
		stoerung.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stoerung.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var material := ShaderMaterial.new()
		material.shader = preload("res://grusel/bodycam.gdshader")
		stoerung.material = material
		bunker.hud.add_child(stoerung)
		bunker.hud.move_child(stoerung,0)
	if _bildlauf and _bildlauf.is_valid():
		_bildlauf.kill()
	var mat := stoerung.material as ShaderMaterial
	mat.set_shader_parameter("detail",0.0 if Steuerung.grafik_stufe >= Grafik.MITTEL else 1.0)
	stoerung.show()
	_bildlauf = stoerung.create_tween()
	var setzen := func(wert: float): mat.set_shader_parameter("staerke",wert)
	_bildlauf.tween_method(setzen,0.0,staerke,0.31)
	_bildlauf.tween_interval(dauer)
	_bildlauf.tween_method(setzen,staerke,0.0,0.82)
	_bildlauf.tween_callback(stoerung.hide)


func schreck(art: String) -> void:
	var sp := bunker.spieler
	if art == "" or sp == null:
		return
	letzter_schreck = art
	if art in ["stille","atem","fluestern"]:
		bildrauschen(Grusel.STILLE_DAUER if art=="stille" else 0.75,0.78 if art=="stille" else 0.55)
	match art:
		"stille":
			_stille(sp)
		"atem":
			_atem(sp)
		"fluestern":
			Effekte.klang_bei(bunker, Klang.grusel("fluestern"), _hinter(sp, _zufall.randf_range(5.0, 8.0), 1.5), -3.0, _zufall.randf_range(0.92, 1.06))
		"klopfen":
			var w := _zufall.randf() * TAU
			var fern := sp.global_position + Vector3(cos(w), 0.0, sin(w)) * _zufall.randf_range(10.0, 15.0) + Vector3(0, 1.4, 0)
			Effekte.klang_bei(bunker, Klang.grusel("klopfen"), fern, 4.0, _zufall.randf_range(0.94, 1.04))


## Punkt hinter dem Spieler (flach), so weit entfernt und so hoch über dem Boden.
func _hinter(sp: Spieler, weit: float, hoch: float) -> Vector3:
	var nach_hinten: Vector3 = sp.kamera.global_basis.z
	nach_hinten.y = 0.0
	if nach_hinten.length() < 0.01:
		nach_hinten = Vector3.BACK
	var seitlich := nach_hinten.normalized().rotated(Vector3.UP, _zufall.randf_range(-0.5, 0.5))
	return sp.global_position + seitlich * weit + Vector3(0, hoch, 0)


## Stille vor dem Angriff: Welt und Musik sinken weg, dann schwillt ein Sog an und reißt ab – und wer in der Nähe
## noch sucht, kommt jetzt nachsehen.
func _stille(sp: Spieler) -> void:
	if not _busse.is_empty():
		return
	for bus in STILLE_BUSSE:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0:
			_busse[bus] = AudioServer.get_bus_volume_db(i)
	var t := create_tween()
	t.tween_method(_stille_setzen, 0.0, 1.0, 0.6)
	t.tween_interval(Grusel.STILLE_DAUER)
	t.tween_callback(func() -> void:
		var sog := AudioStreamPlayer.new()
		sog.stream = Klang.grusel("sog")
		sog.volume_db = -5.0
		add_child(sog)
		sog.play()
		sog.finished.connect(sog.queue_free))
	t.tween_interval(float(Gruselklang.ARTEN["sog"]) - 0.05)
	t.tween_callback(func() -> void:
		_stille_loesen()
		if is_instance_valid(sp) and not sp.tot:
			sp.erschuettern(0.12)
			Tarnung.locken(get_tree(), sp.global_position, 14.0))


func _stille_setzen(anteil: float) -> void:
	for bus: StringName in _busse:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0:
			AudioServer.set_bus_volume_db(i, float(_busse[bus]) + STILLE_DB * anteil)


func _stille_loesen() -> void:
	for bus: StringName in _busse:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0:
			AudioServer.set_bus_volume_db(i, float(_busse[bus]))
	_busse.clear()


## Atem im Nacken: dicht hinter dem Ohr, die Lampe zuckt.
func _atem(sp: Spieler) -> void:
	var atem := AudioStreamPlayer3D.new()
	atem.stream = Klang.grusel("atem")
	atem.volume_db = -3.0
	atem.unit_size = 2.0
	atem.max_distance = 8.0
	atem.pitch_scale = _zufall.randf_range(0.9, 1.02)
	sp.kamera.add_child(atem)
	atem.position = Vector3(0.22 if _zufall.randf() < 0.5 else -0.22, -0.08, Grusel.ATEM_ABSTAND)
	atem.play()
	atem.finished.connect(atem.queue_free)
	if sp.kopflampe != null and is_instance_valid(sp.kopflampe):
		sp.kopflampe.stoeren(0.45)


# --- Ereignisse der Grube ----------------------------------------------------------------------------

func ereignis_waehlen(sp: Spieler) -> String:
	var ort := sp.global_position
	var raum := _raum_bei(ort)
	var fels: bool = raum.get("fels", false) or raum.get("kaverne", false)
	var grund := BunkerPlan.bereich_von(ort) == BunkerPlan.KRATER and ort.y < -BunkerPlan.KRATER_TIEFE + 3.0
	return Grusel.ereignis_fuer(fels, grund, not _kristall_nahe(ort).is_empty(), letztes_ereignis, _zufall.randf())


## Schickt ein Ereignis zum Spieler: ort leer = die Regie sucht den Platz selbst. Gibt es zurück (null: kein Platz).
func ereignis_schicken(art: String, sp: Spieler, wo := Vector3.INF) -> Grubenereignis:
	if ereignis != null and is_instance_valid(ereignis):
		return null
	var daten := {}
	match art:
		"steinschlag":
			if wo == Vector3.INF:
				var voraus := Vector3(sp.velocity.x, 0.0, sp.velocity.z)
				voraus = voraus.normalized() * 2.2 if voraus.length() > 1.0 else Vector3.ZERO
				wo = _boden_nahe(sp.global_position + voraus, 0.0, 1.2)
			if wo != Vector3.INF:
				daten = {"hoehe": float(_raum_bei(wo).get("hoehe", Grubenereignis.FALLHOEHE))}
		"grubengas":
			if wo == Vector3.INF:
				wo = _boden_nahe(sp.global_position, 5.0, 9.0)
		"kristallsingen":
			daten = _kristall_nahe(sp.global_position)
			if daten.is_empty():
				return null
			wo = daten.ort
		"wasser":
			var m := BunkerPlan.krater_mitte()
			wo = Vector3(m.x, -BunkerPlan.KRATER_TIEFE, m.z)
		_:
			return null
	if wo == Vector3.INF:
		return null
	letztes_ereignis = art
	ereignis = Grubenereignis.neu(bunker, art, wo, alle_spieler, daten)
	return ereignis


## Punkt auf dem Boden im Umkreis (von–bis Meter) um einen Ort, auf dem Navigationsnetz; INF, wenn keiner passt.
func _boden_nahe(um: Vector3, von: float, bis: float) -> Vector3:
	var karte := bunker.get_world_3d().navigation_map
	for versuch in 12:
		var w := _zufall.randf() * TAU
		var p := um + Vector3(cos(w), 0.0, sin(w)) * _zufall.randf_range(von, bis)
		var nah := NavigationServer3D.map_get_closest_point(karte, p)
		if Vector2(nah.x - p.x, nah.z - p.z).length() < 0.8 and absf(nah.y - um.y) < 1.5:
			return nah
	return Vector3.INF


## Der nächste leuchtende Kristall in passender Entfernung (nicht direkt vor der Nase, nicht zu weit).
func _kristall_nahe(ort: Vector3) -> Dictionary:
	var bester := {}
	var beste := 24.0
	for k: Dictionary in bunker.anker.get("kristalle", []):
		var d := (k.ort as Vector3).distance_to(ort)
		if d > 5.0 and d < beste and absf((k.ort as Vector3).y - ort.y) < 5.0:
			beste = d
			bester = k
	return bester


func _raum_bei(ort: Vector3) -> Dictionary:
	for raum: Dictionary in BunkerPlan.RAEUME:
		if raum.etage == 0 and (raum.rechteck as Rect2).has_point(Vector2(ort.x, ort.z)):
			return raum
	return {}


# --- Strom-Show --------------------------------------------------------------------------------------

## Reihenfolge der Stationen: die des Generators zuerst, dann nach Schritten durch die Tore, bei Gleichstand die nähere.
func _strom_einrichten() -> void:
	var generator := bunker.licht.generator
	var start := BunkerPlan.bereich_nahe(generator, 6.0)
	if start < 0:
		return
	var bereiche: Array = _mitten.keys()
	bereiche.sort_custom(func(a: int, b: int) -> bool:
		var sa := BunkerPlan.abstand(start, a)
		var sb := BunkerPlan.abstand(start, b)
		if sa != sb:
			return sa < sb
		return (_mitten[a].ort as Vector3).distance_to(generator) < (_mitten[b].ort as Vector3).distance_to(generator))
	for i in bereiche.size():
		_rang[bereiche[i]] = i
	bunker.licht.verzug_fuer = _strom_verzug
	bunker.licht.strom_kommt.connect(_strom_show)


func _strom_verzug(ort: Vector3) -> float:
	if BunkerPlan.etage_von(ort.y) != 0:
		return -1.0
	var b := BunkerPlan.bereich_nahe(ort, 4.0)
	return Grusel.strom_verzug(_rang[b]) if _rang.has(b) else -1.0


func _strom_show() -> void:
	for b: int in _rang:
		var t := create_tween()
		t.tween_interval(Grusel.strom_verzug(_rang[b]))
		t.tween_callback(_schuetz.bind(b))


## Das Schütz einer Station zieht an: ein Schlag im Schaltschrank, in der eigenen Station spürt man ihn.
func _schuetz(b: int) -> void:
	var ort: Vector3 = _mitten[b].ort
	var sp := bunker.spieler
	var hier := sp != null and is_instance_valid(sp) and BunkerPlan.bereich_nahe(sp.global_position) == b
	Effekte.klang_bei(bunker, Klang.grusel("schuetz"), sp.global_position + Vector3(0, 2.5, 0) if hier else ort, 3.0 if hier else 6.0,
		_zufall.randf_range(0.9, 1.08))
	if hier:
		sp.erschuettern(0.1)
