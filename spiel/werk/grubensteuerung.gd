class_name Grubensteuerung
extends Node
## Die Grubenwarte steuert die Grube (Werk): Am Steuerpult wählt man mit dem Wahlschalter eine Station der Kristallgrube,
## das Grubenbild an der Nordwand zeigt mit acht Lampen, wie viele Zombies in jeder Station sind (rot = viele, die
## gewählte blinkt weiß). Zwei Tasten wirken auf die gewählte Station: Wettertüren schließen (Zombies dort werden langsam)
## und Schlagwetter zünden (Warnung über die Lautsprecher, dann fliegt die Station in die Luft, einmal je Welle).
## Ohne Strom bleibt die Warte stumm. Im Koop hilft einer in der Warte denen unten.
## Ein Node ohne Ort: Die Logik schläft nicht mit der Warte (Raumschlaf), die Teile am Pult und am Bild schon.

signal geschaltet(art: String, station: int)

var bunker: Bunker
var wahl := 0                      ## gewählte Station (Index in Werk.STATIONEN)
var wahlschalter: Kaufpunkt
var wettertueren: Kaufpunkt
var schlagwetter: Kaufpunkt
var zuendet := false               ## zwischen Warnung und Knall
var letzte_welle := -1             ## in dieser Welle wurde gesprengt
var gebremst := {}                 ## Instanz-Id des Zombies → Spielzeit, bis zu der er gebremst ist
var _lampen: Array[StandardMaterial3D] = []
var _knebel: Node3D
var _zeit := 0.0
var _takt := 0.0
var _anzahl: Array[int] = []


## Baut die Bedienung: pult = Mitte des Fernsteuerfelds auf dem Pult (schräg, Blick nach +z), bild = Fuß des Grubenbilds
## an der Wand (Vorderseite +z), masz_x = Stauchung des Bilds in x, ebene = Render-Ebene der Warte.
func aufbauen(b: Bunker, wurzel: Node3D, pult: Transform3D, bild: Vector3, masz_x: float, ebene: int) -> Grubensteuerung:
	bunker = b
	name = "Grubensteuerung"
	b.add_child(self)
	b.anker["grubensteuerung"] = self
	_anzahl.resize(Werk.STATIONEN.size())
	# Fernsteuerfeld mit Wahlschalter, Wettertürhebel und Schlagwettertaste
	var feld := Node3D.new()
	feld.transform = pult
	wurzel.add_child(feld)
	feld.add_child(Requisit.teil("fernsteuerung", {}, ebene))
	_knebel = Requisit.teil("fernsteuerung_knebel", {}, ebene)
	if _knebel:
		_knebel.position = Vector3(-0.34, 0.039, -0.02)
		feld.add_child(_knebel)
	for paar: Array in [[-0.34, "STATION"], [0.03, "WETTERTÜREN"], [0.38, "SCHLAGWETTER"]]:
		var schild := Label3D.new()
		schild.text = tr(String(paar[1]))
		schild.font = Schilder.schrift("druck")
		schild.font_size = 48
		schild.pixel_size = 0.0006
		schild.modulate = Color(0.12, 0.11, 0.1)
		schild.outline_size = 0
		schild.layers = ebene
		schild.position = Vector3(float(paar[0]), 0.035, 0.165)
		schild.rotation.x = -PI / 2.0
		feld.add_child(schild)
	wahlschalter = _punkt(feld, Vector3(-0.34, 0.1, 0.0), "", 0, _waehlen)
	wahlschalter.pruefung = func(_sp: Spieler) -> String: return "" if _strom() else "Die Warte hat keinen Strom"
	wettertueren = _punkt(feld, Vector3(0.03, 0.1, 0.0), "", Werk.WETTERTUER_PREIS, _tueren)
	wettertueren.pruefung = func(_sp: Spieler) -> String: return hindernis(false)
	schlagwetter = _punkt(feld, Vector3(0.38, 0.1, 0.0), "", Werk.SCHLAG_PREIS, _zuenden)
	schlagwetter.pruefung = func(_sp: Spieler) -> String: return hindernis(true)
	# Stationslampen auf dem Grubenbild, darunter der Name in Messing
	for i in Werk.STATIONEN.size():
		var st: Dictionary = Werk.STATIONEN[i]
		var p: Vector2 = st.lampe
		var ort := bild + Vector3(p.x * masz_x, p.y, 0.13)
		var stoff := StandardMaterial3D.new()
		stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stoff.albedo_color = Color(0.25, 0.08, 0.05)
		_lampen.append(stoff)
		var lampe := MeshInstance3D.new()
		var zyl := CylinderMesh.new()
		zyl.top_radius = 0.09
		zyl.bottom_radius = 0.09
		zyl.height = 0.03
		zyl.material = stoff
		lampe.mesh = zyl
		lampe.rotation.x = PI / 2.0
		lampe.layers = ebene
		lampe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lampe.position = ort
		wurzel.add_child(lampe)
		var schrift := Label3D.new()
		schrift.text = String(st.name).to_upper()
		schrift.font = Schilder.schrift("messing")
		schrift.font_size = 36
		schrift.pixel_size = 0.0014
		schrift.modulate = Color(0.95, 0.85, 0.55)
		schrift.outline_size = 0
		schrift.layers = ebene
		schrift.position = ort + Vector3(0, -0.15, 0.0)
		wurzel.add_child(schrift)
	_texte_neu()
	return self


func _punkt(feld: Node3D, ort: Vector3, text: String, kosten: int, ruf: Callable) -> Kaufpunkt:
	var p := Kaufpunkt.new()
	p.einrichten(text, kosten, bunker.konto, 2.2)
	p.position = ort
	p.benutzt.connect(func(_sp: Spieler) -> void: ruf.call())
	feld.add_child(p)
	return p


func station_name() -> String:
	return Sprache.t(String(Werk.STATIONEN[wahl].name))


func _texte_neu() -> void:
	wahlschalter.text = Sprache.t("Station wählen: %s") % station_name()
	wettertueren.text = Sprache.t("Wettertüren schließen: %s") % station_name()
	schlagwetter.text = Sprache.t("Schlagwetter zünden: %s") % station_name()


func _strom() -> bool:
	return bunker.licht == null or bunker.licht.strom


func _welle() -> int:
	return bunker.regie.welle if bunker.regie else 0


func hindernis(schlag: bool) -> String:
	return Werk.hindernis_warte(_strom(), schlag, _welle(), letzte_welle, zuendet)


## Wahlschalter eine Raste weiter.
func _waehlen() -> void:
	waehlen(Werk.naechste(wahl))


func waehlen(i: int) -> void:
	wahl = clampi(i, 0, Werk.STATIONEN.size() - 1)
	if _knebel:
		var t := _knebel.create_tween()
		t.tween_property(_knebel, "rotation:y", -wahl * TAU / Werk.STATIONEN.size(), 0.15).set_trans(Tween.TRANS_BACK)
		Effekte.klang_bei(bunker, Klang.maschine("raste"), _knebel.global_position, -4.0, 0.9)
	_texte_neu()
	geschaltet.emit("wahl", wahl)


## Lebende Zombies in einer Station (Etage 0, nach Bereich).
func zombies_in(i: int) -> Array[Zombie]:
	var liste: Array[Zombie] = []
	if bunker.regie == null:
		return liste
	var bereich := int(Werk.STATIONEN[i].bereich)
	for z: Zombie in bunker.regie.lebend:
		if is_instance_valid(z) and not z.ist_tot() and BunkerPlan.etage_von(z.global_position.y) == 0 \
				and BunkerPlan.bereich_nahe(z.global_position) == bereich:
			liste.append(z)
	return liste


## Zählt alle Stationen in einem Durchgang, je Zombie einmal nach dem Bereich gefragt.
func _zaehlen() -> void:
	var je := {}
	if bunker.regie != null:
		for z: Zombie in bunker.regie.lebend:
			if is_instance_valid(z) and not z.ist_tot() and BunkerPlan.etage_von(z.global_position.y) == 0:
				var b := BunkerPlan.bereich_nahe(z.global_position)
				je[b] = int(je.get(b, 0)) + 1
	for i in _anzahl.size():
		_anzahl[i] = int(je.get(int(Werk.STATIONEN[i].bereich), 0))


## Wettertüren der gewählten Station schließen: Zombies dort laufen eine Weile langsam (bezahlt ist schon).
func _tueren() -> void:
	tueren(wahl)


func tueren(i: int) -> int:
	var bis := _uhr() + Werk.WETTERTUER_DAUER
	var n := 0
	for z in zombies_in(i):
		z.bremse = Werk.WETTERTUER_BREMSE
		gebremst[z.get_instance_id()] = bis
		n += 1
	_durchsage(Sprache.t("Wettertüren %s geschlossen") % Sprache.t(String(Werk.STATIONEN[i].name)), Color(0.6, 0.9, 1.0))
	geschaltet.emit("tueren", i)
	return n


## Schlagwetter: Warnung, nach Werk.SCHLAG_ZUENDEN Sekunden fliegt die gewählte Station in die Luft.
func _zuenden() -> void:
	zuenden(wahl)


func zuenden(i: int) -> void:
	zuendet = true
	letzte_welle = _welle()
	_durchsage(Sprache.t("Achtung! Schlagwetter in der Station %s · Zündung in drei Sekunden") % Sprache.t(String(Werk.STATIONEN[i].name)),
		Color(1.0, 0.5, 0.3))
	if _knebel:
		Effekte.klang_bei(bunker, Klang.maschine("wecker"), _knebel.global_position + Vector3(0, 0.6, 0), -3.0)
	var unten := _station_ort(i)
	Effekte.klang_bei(bunker, Klang.maschine("wecker"), unten + Vector3(0, 2.5, 0), 2.0, 0.9)
	var t := create_tween()
	t.tween_interval(Werk.SCHLAG_ZUENDEN)
	t.tween_callback(sprengen.bind(i))
	geschaltet.emit("zuenden", i)


## Der Knall: Explosionen über die Station verteilt, normale Zombies fallen, Bosse verlieren einen Teil.
func sprengen(i: int) -> int:
	zuendet = false
	if not is_inside_tree():
		return 0
	var bereich := int(Werk.STATIONEN[i].bereich)
	var opfer := zombies_in(i)
	var orte: Array[Vector3] = []
	for z in opfer:
		if orte.size() < 5:
			orte.append(z.global_position + Vector3(0, 0.6, 0))
	if orte.is_empty():
		orte.append(_station_ort(i) + Vector3(0, 0.6, 0))
	for o in orte:
		Effekte.explosion(bunker, o)
		Tarnung.laerm(get_tree(), o, 30.0)
	var normal := Wellen.leben(maxi(_welle(), 1), bunker.regie.stufe) if bunker.regie else 100.0
	var n := 0
	for z in opfer:
		if not is_instance_valid(z) or z.ist_tot():
			continue
		var menge := Werk.schlag_schaden(normal, z.max_leben, z.boss)
		z.treffer(menge, &"koerper", z.global_position + Vector3(0, 1.0, 0), Vector3.UP)
		n += 1
	var sp := bunker.spieler
	if is_instance_valid(sp) and not sp.tot and BunkerPlan.etage_von(sp.global_position.y) == 0:
		if BunkerPlan.bereich_nahe(sp.global_position) == bereich:
			sp.schaden_nehmen(Werk.SCHLAG_SPIELER, sp.global_position + Vector3(0, 0.5, 0))
			sp.erschuettern(0.9)
		else:
			sp.erschuettern(0.25)
	geschaltet.emit("knall", i)
	return n


## Mitte des größten Raums einer Station (Boden).
func _station_ort(i: int) -> Vector3:
	var bereich := int(Werk.STATIONEN[i].bereich)
	var groesster := Rect2()
	var y := 0.0
	for raum: Dictionary in BunkerPlan.RAEUME:
		var r: Rect2 = raum.rechteck
		if int(raum.bereich) == bereich and int(raum.get("etage", 0)) == 0 and not raum.get("gang", false) \
				and r.get_area() > groesster.get_area():
			groesster = r
			y = float(raum.get("boden_y", 0.0))
	return Vector3(groesster.get_center().x, y, groesster.get_center().y)


func _durchsage(text: String, farbe: Color) -> void:
	if bunker.hud:
		bunker.hud.ansage(text, farbe)


func _uhr() -> float:
	var sp := bunker.spieler
	return sp.tarnung.uhr if is_instance_valid(sp) else _zeit


func _process(delta: float) -> void:
	_zeit += delta
	# gebremste Zombies wieder loslassen
	if not gebremst.is_empty():
		var jetzt := _uhr()
		for id: int in gebremst.keys():
			if jetzt >= float(gebremst[id]):
				var z := instance_from_id(id) as Zombie
				if z != null and is_instance_valid(z) and is_equal_approx(z.bremse, Werk.WETTERTUER_BREMSE):
					z.bremse = 1.0
				gebremst.erase(id)
	# Lampen des Grubenbilds: zwei Mal je Sekunde zählen, die gewählte blinkt
	_takt -= delta
	if _takt <= 0.0:
		_takt = 0.5
		_zaehlen()
	var an := _strom()
	for i in _lampen.size():
		var rot := Werk.lampe(_anzahl[i]) if an else 0.0
		var f := Color(0.25, 0.08, 0.05).lerp(Color(1.0, 0.18, 0.08), rot) if rot > 0.0 else (Color(0.2, 0.85, 0.35) if an else Color(0.08, 0.1, 0.08))
		if i == wahl and an and fmod(_zeit, 1.0) < 0.5:
			f = f.lerp(Color.WHITE, 0.6)
		if _lampen[i].albedo_color != f:
			_lampen[i].albedo_color = f
