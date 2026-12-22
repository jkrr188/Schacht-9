class_name Foerderkorb
extends Node3D
## Förderkorb im Schacht der Schachthalle: fährt zwischen der unteren Etage, der Hängebank und der Empfangshalle der
## Chefetage (je BunkerPlan.ETAGE_HOEHE höher). Am Anfang steht er verriegelt unten. Wer ihn instand setzt (viele
## Punkte, braucht Strom), öffnet damit die obere Etage; danach fährt er kostenlos: E am Fahrpult im Korb fährt eine
## Etage hoch, F eine Etage runter, dazu Ruftaster an jeder Haltestelle. Zur Chefetage fährt er erst mit dem Ausweis
## der Bunkerleitung (ausweis, liegt im Leitstand; im Freien Modus hat man ihn schon) – bis dahin wechselt E wie
## früher zwischen den beiden unteren Haltestellen.
##
## Aufbau: Fest im Schacht stehen je Etage vier Eckpfosten, Gitter auf West-, Ost- und Nordseite und ein Schachttor
## im Süden. Das Tor ist nur offen, solange der Korb an dieser Haltestelle steht – niemand fällt in den Schacht oder
## steht unter dem Korb. Der Korb selbst ist eine Plattform mit Dach, Geländer und eigener Gittertür, die während der
## Fahrt zu ist. Alle Gitter sind Sperren nur für den Spieler (Ebene 16): Schüsse gehen hindurch, Zombies hält das
## Navigationsnetz draußen (nav_quader), außer der Korb steht offen da – dann kommen sie hinein.

signal instandgesetzt
signal abgefahren(nach: int)
signal angekommen(etage: int)
signal ausweis_genommen

enum Zustand { GESPERRT, STEHT, FAEHRT }

const HALB := 1.5             ## Abstand der Eckpfosten von der Schachtmitte
const KORB_HALB := 1.4        ## halbe Breite der Plattform
const HOEHE := 3.1            ## lichte Höhe von Korb und Schachttor
const TEMPO := 2.6            ## m/s in voller Fahrt
const TOR_DAUER := 0.7

var bunker: Bunker
var zustand := Zustand.GESPERRT
var etage := 0                ## Haltestelle, an der der Korb steht oder zu der er fährt
var ausweis := false          ## Ausweis der Bunkerleitung: schaltet die Chefetage frei
var kabine: Node3D            ## alles Sichtbare des Korbs; fährt mit
var kauf: Kaufpunkt           ## Instandsetzung am Tor unten
var fahrt: Kaufpunkt          ## Fahrpult im Korb
var rufe: Array[Kaufpunkt] = []   ## Ruftaster je Haltestelle

var _boden: AnimatableBody3D      ## Plattform (Welt-Ebene: trägt Spieler und Zombies)
var _kaefig: AnimatableBody3D     ## Geländer und Tür des Korbs (Sperre nur für den Spieler)
var _tuer_form: CollisionShape3D
var _tuer: Node3D                 ## Gittertür des Korbs (sichtbar, wenn zu)
var _tore: Array[Dictionary] = [] ## Schachttor je Haltestelle: {knoten, form, lampe}
var _schilder: Array[Label3D] = []
var _motor: AudioStreamPlayer3D
var _hoehe := 0.0                 ## Höhe der Plattform über der unteren Haltestelle
var _start := 0.0
var _ebenen := 0


## Baut Schachtgerüst, Tore und Korb. ort = Schachtmitte auf dem Boden der unteren Etage (BunkerPlan.SCHACHT).
func bauen(b: Bunker, ort: Vector3) -> void:
	bunker = b
	position = ort
	var unten := Bunker.ebene_von(BunkerPlan.EINGANG)
	var oben := Bunker.ebene_von(BunkerPlan.HAENGEBANK)
	var chef := Bunker.ebene_von(BunkerPlan.EMPFANG)
	_ebenen = unten | oben | chef
	ausweis = Steuerung.frei and Steuerung.modus != Steuerung.RUN
	_haltestelle(0, unten, float(BunkerPlan.raum("eingang").hoehe))
	_haltestelle(1, oben, float(BunkerPlan.raum("haengebank").hoehe))
	_haltestelle(2, chef, float(BunkerPlan.raum("empfang").hoehe))
	_kabine_bauen()
	_kaufpunkte()
	_tore_stellen(false)


func halt_y(e: int) -> float:
	return e * BunkerPlan.ETAGE_HOEHE


## Steht der Korb offen an dieser Haltestelle (man kann ein- und aussteigen)?
func offen_bei(e: int) -> bool:
	return zustand == Zustand.STEHT and etage == e


## Steht der Ort im Korb (auf der Plattform, zwischen den Geländern)?
func im_korb(ort: Vector3) -> bool:
	var d := ort - (global_position + Vector3(0, _hoehe, 0))
	return absf(d.x) < KORB_HALB and absf(d.z) < KORB_HALB and d.y > -0.6 and d.y < HOEHE


## Feste Quader für das Navigationsnetz: Der Schacht ist an jeder Haltestelle zu, an der der Korb nicht offen steht.
## Steht er oben, schließt seine Plattform das Loch im Boden der Hängebank.
func nav_quader() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for e in BunkerPlan.ETAGEN:
		var fuss := global_position + Vector3(0, halt_y(e), 0)
		if not offen_bei(e):
			liste.append({"xform": Transform3D(Basis.IDENTITY, fuss + Vector3(0, 1.7, 0)), "groesse": Vector3(2 * HALB + 0.2, 3.4, 2 * HALB + 0.2)})
		elif e >= 1:
			liste.append({"xform": Transform3D(Basis.IDENTITY, fuss + Vector3(0, -0.15, 0)),
				"groesse": Vector3(BunkerPlan.BODENLOCH_GROESSE, 0.3, BunkerPlan.BODENLOCH_GROESSE)})
	return liste


# --- Benutzen -----------------------------------------------------------------------------------

## Instandsetzung: Tür auf, obere Etage gilt als geöffnet.
func instandsetzen() -> void:
	if zustand != Zustand.GESPERRT:
		return
	zustand = Zustand.STEHT
	kauf.aktiv = false
	for s in _schilder:
		s.visible = false
	_tore_stellen(true)
	_kaufpunkte_stellen()
	Effekte.klang_bei(bunker, Klang.schott_ende(), global_position + Vector3(0, 1.5, HALB), -4.0, 1.2)
	instandgesetzt.emit()


## Höchste Haltestelle, die der Korb anfährt: die Chefetage nur mit dem Ausweis der Bunkerleitung.
func hoechste() -> int:
	return BunkerPlan.CHEFETAGE if ausweis else 1


## Wohin E am Fahrpult fährt: eine Etage hoch, von der höchsten Haltestelle eine runter.
func ziel_hoch() -> int:
	return etage + 1 if etage < hoechste() else etage - 1


## Ausweis der Bunkerleitung eingesteckt: Der Korb fährt ab jetzt bis zur Chefetage.
func ausweis_nehmen() -> void:
	ausweis = true
	_kaufpunkte_stellen()
	ausweis_genommen.emit()


## Schickt den Korb los: ohne Ziel eine Etage hoch (bzw. von ganz oben eine runter), sonst zur genannten Haltestelle.
## Gibt false zurück, wenn er gerade nicht fahren kann.
func fahren(ziel := -1) -> bool:
	if zustand != Zustand.STEHT:
		return false
	if ziel < 0:
		ziel = ziel_hoch()
	if ziel == etage or ziel < 0 or ziel > hoechste():
		return false
	etage = ziel
	zustand = Zustand.FAEHRT
	_start = _hoehe
	_tore_stellen(true)
	_kaufpunkte_stellen()
	var ort := kabine.global_position + Vector3(0, 1.5, 0)
	Effekte.klang_bei(bunker, Klang.schott(), ort, -6.0, 1.3)
	Tarnung.laerm(get_tree(), ort, 20.0)
	if _motor.stream:
		_motor.play()
	bunker.navigation_backen()
	abgefahren.emit(etage)
	return true


## F im Korb: eine Etage runter.
func _process(_delta: float) -> void:
	if zustand != Zustand.STEHT or etage == 0 or not Input.is_action_just_pressed("korb_runter"):
		return
	var sp := bunker.spieler
	if sp and is_instance_valid(sp) and not sp.tot and im_korb(sp.global_position):
		fahren(etage - 1)


func _physics_process(delta: float) -> void:
	if zustand != Zustand.FAEHRT:
		return
	var ziel := halt_y(etage)
	var rest := absf(ziel - _hoehe)
	# sanft anfahren und abbremsen
	var tempo := clampf(minf(absf(_hoehe - _start), rest) * 1.6 + 0.35, 0.35, TEMPO)
	_setze_hoehe(move_toward(_hoehe, ziel, tempo * delta))
	_mitnehmen()
	if is_equal_approx(_hoehe, ziel):
		_ankommen()


func _ankommen() -> void:
	zustand = Zustand.STEHT
	_motor.stop()
	_tore_stellen(true)
	_kaufpunkte_stellen()
	var ort := kabine.global_position + Vector3(0, 1.5, 0)
	Effekte.klang_bei(bunker, Klang.schott_ende(), ort, -3.0, 0.9)
	Tarnung.laerm(get_tree(), ort, 20.0)
	bunker.navigation_backen()
	angekommen.emit(etage)


func _setze_hoehe(h: float) -> void:
	_hoehe = h
	kabine.position.y = h
	_boden.position.y = h
	_kaefig.position.y = h


## Sicherung: Wer im Korb steht, bleibt auf der Plattform (falls die Physik ihn einmal durchrutschen lässt).
func _mitnehmen() -> void:
	var sp := bunker.spieler
	if sp == null or not is_instance_valid(sp):
		return
	var d := sp.global_position - (global_position + Vector3(0, _hoehe, 0))
	if absf(d.x) < KORB_HALB and absf(d.z) < KORB_HALB and d.y < -0.25 and d.y > -2.5:
		sp.global_position.y = global_position.y + _hoehe + 0.05
		sp.velocity.y = 0.0


## Tore und Korbtür passend zum Zustand: offen nur dort, wo der Korb betriebsbereit steht.
func _tore_stellen(bewegt: bool) -> void:
	for e in _tore.size():
		var tor: Dictionary = _tore[e]
		var auf := offen_bei(e)
		(tor.form as CollisionShape3D).set_deferred("disabled", auf)
		var knoten: Node3D = tor.knoten
		var ziel := HOEHE if auf else 0.0
		if bewegt and is_inside_tree():
			create_tween().tween_property(knoten, "position:y", ziel, TOR_DAUER).set_trans(Tween.TRANS_SINE)
		else:
			knoten.position.y = ziel
		var lampe: StandardMaterial3D = tor.lampe
		var farbe := Color(0.2, 1.0, 0.3) if auf else Color(1.0, 0.12, 0.05)
		lampe.albedo_color = farbe
		lampe.emission = farbe
	var tuer_auf := zustand == Zustand.STEHT
	_tuer_form.set_deferred("disabled", tuer_auf)
	_tuer.visible = not tuer_auf


func _kaufpunkte_stellen() -> void:
	fahrt.aktiv = zustand == Zustand.STEHT
	if etage == 0:
		fahrt.text = "Nach oben fahren"
	elif etage >= hoechste():
		fahrt.text = "Nach unten fahren"
	else:
		fahrt.text = "Nach oben fahren  ·  {korb_runter} nach unten"   # Taste setzt das HUD ein (Steuerung.tasten_einsetzen)
	for e in rufe.size():
		rufe[e].aktiv = zustand == Zustand.STEHT and etage != e and e <= hoechste()


func _kaufpunkte() -> void:
	kauf = Kaufpunkt.new()
	kauf.einrichten("Förderkorb instand setzen", BunkerPlan.FOERDERKORB_KOSTEN, bunker.konto, 2.6)
	kauf.position = Vector3(0, 1.4, HALB + 0.1)
	kauf.pruefung = func(_sp: Spieler) -> String:
		if Steuerung.modus == Steuerung.RUN:
			return "Außer Betrieb"
		return "" if bunker.licht.strom else "Kein Strom"
	kauf.benutzt.connect(func(_sp: Spieler): instandsetzen())
	add_child(kauf)
	fahrt = Kaufpunkt.new()
	fahrt.einrichten("Nach oben fahren", 0, bunker.konto, 2.6)
	fahrt.position = Vector3(0.75, 1.25, -KORB_HALB + 0.15)
	fahrt.pruefung = func(sp: Spieler) -> String:
		return "" if im_korb(sp.global_position) else "Erst einsteigen"
	fahrt.benutzt.connect(func(_sp: Spieler): fahren())
	kabine.add_child(fahrt)
	for e in BunkerPlan.ETAGEN:
		var ruf := Kaufpunkt.new()
		ruf.einrichten("Förderkorb rufen", 0, bunker.konto, 2.2)
		ruf.position = Vector3(HALB + 0.32, halt_y(e) + 1.3, HALB + 0.12)
		ruf.benutzt.connect(func(_sp: Spieler): fahren(e))
		add_child(ruf)
		rufe.append(ruf)
	_kaufpunkte_stellen()
	fahrt.aktiv = false
	for r in rufe:
		r.aktiv = false


# --- Bauen --------------------------------------------------------------------------------------

## Festes Schachtgerüst einer Haltestelle: Eckpfosten bis zur Decke, Gitter auf drei Seiten, Tor im Süden, Ruftaster.
func _haltestelle(e: int, ebene: int, raumhoehe: float) -> void:
	var bau := bunker.bau
	bau.ebene = ebene
	var fuss := position + Vector3(0, halt_y(e), 0)
	var rahmen := Stoffe.metall(Color(0.36, 0.3, 0.16), 0.6, 0.7)
	var dunkel := Stoffe.metall(Color(0.14, 0.14, 0.14), 0.6, 0.8)
	for x in [-HALB, HALB]:
		for z in [-HALB, HALB]:
			bau.block(fuss + Vector3(x, raumhoehe / 2.0, z), Vector3(0.16, raumhoehe, 0.16), rahmen)
	# West, Ost, Nord: Gitter bis zur Decke mit Querholmen; Sperre nur für den Spieler
	for seite in [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)]:
		var laengs: bool = seite.z != 0.0
		var ort: Vector3 = fuss + seite * HALB
		var groesse := Vector3(2 * HALB - 0.16, raumhoehe, 0.03) if laengs else Vector3(0.03, raumhoehe, 2 * HALB - 0.16)
		bau.block(ort + Vector3(0, raumhoehe / 2.0, 0), groesse, Stoffe.gitter(), false, 0.0, true)
		var y := 0.1
		while y < raumhoehe:
			bau.block(ort + Vector3(0, y, 0), Vector3(2 * HALB, 0.08, 0.08) if laengs else Vector3(0.08, 0.08, 2 * HALB), rahmen, false, 0.0, false)
			y += 1.05
		bau.kollision(Transform3D(Basis.IDENTITY, ort + Vector3(0, raumhoehe / 2.0, 0)),
			Vector3(2 * HALB, raumhoehe, 0.1) if laengs else Vector3(0.1, raumhoehe, 2 * HALB), Spieler.EBENE_SPERRE)
	# Süd: Sturz über dem Tor, darüber Gitter bis zur Decke
	bau.block(fuss + Vector3(0, HOEHE + 0.12, HALB), Vector3(2 * HALB + 0.16, 0.2, 0.14), rahmen, false)
	if raumhoehe > HOEHE + 0.4:
		var rest := raumhoehe - HOEHE - 0.22
		bau.block(fuss + Vector3(0, HOEHE + 0.22 + rest / 2.0, HALB), Vector3(2 * HALB - 0.16, rest, 0.03), Stoffe.gitter(), false, 0.0, true)
	# Schachttor: Gitterblatt mit Rahmen, fährt nach oben weg
	var tor := Node3D.new()
	add_child(tor)
	var blatt := Node3D.new()
	blatt.position = Vector3(0, halt_y(e), HALB + 0.09)
	tor.add_child(blatt)
	_teil(blatt, Vector3(0, HOEHE / 2.0, 0), Vector3(2 * HALB - 0.2, HOEHE - 0.1, 0.03), Stoffe.gitter(), ebene)
	var holm := Stoffe.metall(Color(0.14, 0.14, 0.14), 0.6, 0.8, false)
	for y in [0.08, 1.1, 2.1, HOEHE - 0.08]:
		_teil(blatt, Vector3(0, y, 0), Vector3(2 * HALB - 0.18, 0.07, 0.06), holm, ebene)
	for x in [-HALB + 0.12, HALB - 0.12]:
		_teil(blatt, Vector3(x, HOEHE / 2.0, 0), Vector3(0.06, HOEHE - 0.06, 0.06), holm, ebene)
	_teil(blatt, Vector3(0, 0.45, 0.02), Vector3(2 * HALB - 0.2, 0.3, 0.02), Stoffe.warnstreifen(), ebene)
	var koerper := StaticBody3D.new()
	koerper.collision_layer = Spieler.EBENE_SPERRE
	koerper.collision_mask = 0
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2 * HALB, HOEHE + 0.3, 0.12)
	form.shape = box
	koerper.position = Vector3(0, halt_y(e) + (HOEHE + 0.3) / 2.0, HALB + 0.09)
	koerper.add_child(form)
	add_child(koerper)
	# Signallampe über dem Tor (rot = Korb nicht da), Ruftaster am rechten Pfosten
	var lampe := Stoffe.leucht(Color(1.0, 0.12, 0.05), 3.5).duplicate() as StandardMaterial3D
	bau.block(fuss + Vector3(0, HOEHE + 0.34, HALB + 0.06), Vector3(0.3, 0.12, 0.08), lampe, false, 0.0, false)
	bau.block(fuss + Vector3(HALB + 0.32, 1.3, HALB + 0.02), Vector3(0.22, 0.34, 0.1), dunkel, false, 0.0, false)
	bau.block(fuss + Vector3(HALB + 0.32, 1.36, HALB + 0.08), Vector3(0.08, 0.08, 0.03), Stoffe.leucht(Color(1.0, 0.7, 0.15), 2.0), false, 0.0, false)
	bau.block(fuss + Vector3(HALB + 0.2, 0.65, HALB + 0.02), Vector3(0.04, 1.3, 0.04), dunkel, false, 0.0, false)
	_tore.append({"knoten": tor, "form": form, "lampe": lampe})


## Der Korb: Plattform, Dach, Eckstiele, Geländer mit Fußblech, Fahrpult, Lampe, Seile und die Gittertür.
func _kabine_bauen() -> void:
	kabine = Node3D.new()
	kabine.name = "Kabine"
	add_child(kabine)
	var k := KORB_HALB
	var stahl := Stoffe.metall(Color(0.2, 0.2, 0.2), 0.7, 0.6, false)
	var rahmen := Stoffe.metall(Color(0.36, 0.3, 0.16), 0.6, 0.7, false)
	var dunkel := Stoffe.metall(Color(0.12, 0.12, 0.12), 0.6, 0.8, false)
	_teil(kabine, Vector3(0, -0.03, 0), Vector3(2 * k, 0.1, 2 * k), stahl, _ebenen)
	_teil(kabine, Vector3(0, 0.022, 0), Vector3(2 * k - 0.3, 0.01, 2 * k - 0.3), Stoffe.gitter(), _ebenen, false)
	_teil(kabine, Vector3(0, HOEHE + 0.05, 0), Vector3(2 * k, 0.1, 2 * k), rahmen, _ebenen)
	for x in [-k + 0.05, k - 0.05]:
		for z in [-k + 0.05, k - 0.05]:
			_teil(kabine, Vector3(x, HOEHE / 2.0, z), Vector3(0.09, HOEHE, 0.09), rahmen, _ebenen)
	for seite in [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)]:
		var laengs: bool = seite.z != 0.0
		var ort: Vector3 = seite * (k - 0.05)
		for y in [0.55, 1.1]:
			_teil(kabine, ort + Vector3(0, y, 0), Vector3(2 * k - 0.1, 0.06, 0.06) if laengs else Vector3(0.06, 0.06, 2 * k - 0.1), rahmen, _ebenen, false)
		_teil(kabine, ort + Vector3(0, 0.15, 0), Vector3(2 * k - 0.1, 0.26, 0.03) if laengs else Vector3(0.03, 0.26, 2 * k - 0.1), stahl, _ebenen, false)
	# Fahrpult an der Nordseite: Kasten mit zwei Leuchttasten
	_teil(kabine, Vector3(0.75, 1.25, -k + 0.12), Vector3(0.34, 0.46, 0.14), dunkel, _ebenen, false)
	_teil(kabine, Vector3(0.75, 1.36, -k + 0.2), Vector3(0.1, 0.1, 0.03), Stoffe.leucht(Color(0.3, 1.0, 0.4), 2.5), _ebenen, false)
	_teil(kabine, Vector3(0.75, 1.16, -k + 0.2), Vector3(0.1, 0.1, 0.03), Stoffe.leucht(Color(1.0, 0.7, 0.15), 2.5), _ebenen, false)
	_teil(kabine, Vector3(0.75, 0.55, -k + 0.1), Vector3(0.05, 1.0, 0.05), dunkel, _ebenen, false)
	# Tragseile vom Dach nach oben (verschwinden im Schachtkopf)
	var seil := Stoffe.metall(Color(0.1, 0.1, 0.1), 0.6, 0.6, false)
	for x in [-0.45, 0.45]:
		var s := MeshInstance3D.new()
		var z := CylinderMesh.new()
		z.top_radius = 0.045
		z.bottom_radius = 0.045
		z.height = 18.0
		z.radial_segments = 6
		z.material = seil
		s.mesh = z
		s.position = Vector3(x, HOEHE + 9.1, 0)
		s.layers = _ebenen
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kabine.add_child(s)
	_teil(kabine, Vector3(0, HOEHE + 0.2, 0), Vector3(1.2, 0.2, 0.3), dunkel, _ebenen)
	# Birne im Drahtkorb unter dem Dach (Akku, brennt immer): die einzige Lampe des Korbs, fährt mit
	var birne := MeshInstance3D.new()
	var kugel := SphereMesh.new()
	kugel.radius = 0.06
	kugel.height = 0.14
	kugel.material = Stoffe.leucht(Beleuchtung.WARM, 6.0)
	birne.mesh = kugel
	birne.position = Vector3(0, HOEHE - 0.25, 0)
	birne.layers = _ebenen
	birne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kabine.add_child(birne)
	var licht := OmniLight3D.new()
	licht.position = Vector3(0, HOEHE - 0.35, 0)
	licht.light_color = Beleuchtung.WARM
	licht.light_energy = 1.6
	licht.omni_range = 5.5
	licht.omni_attenuation = 1.3
	licht.light_size = 0.05
	licht.light_volumetric_fog_energy = 1.5
	licht.light_cull_mask = _ebenen | Beleuchtung.ALLGEMEIN
	Bau.ausblenden(licht)
	kabine.add_child(licht)
	# Gittertür im Süden: zu, solange der Korb gesperrt ist oder fährt. Am Anfang hängen Kette und Schilder daran.
	_tuer = Node3D.new()
	_tuer.position = Vector3(0, 0, k - 0.03)
	kabine.add_child(_tuer)
	_teil(_tuer, Vector3(0, HOEHE / 2.0, 0), Vector3(2 * k - 0.2, HOEHE - 0.1, 0.03), Stoffe.gitter(), _ebenen)
	for y in [0.1, 1.1, 2.2, HOEHE - 0.1]:
		_teil(_tuer, Vector3(0, y, 0), Vector3(2 * k - 0.2, 0.07, 0.06), rahmen, _ebenen, false)
	_teil(_tuer, Vector3(0, 1.3, 0.05), Vector3(0.08, 0.5, 0.06), dunkel, _ebenen, false)
	_teil(_tuer, Vector3(0, 1.05, 0.07), Vector3(0.12, 0.14, 0.08), Stoffe.metall(Color(0.55, 0.45, 0.18), 0.4, 0.9, false), _ebenen, false)
	_schild("FÖRDERKORB 2", Vector3(0, 2.75, HALB + 0.2), 0.0024, Color(0.9, 0.82, 0.55, 0.9), false)
	_schild("AUSSER BETRIEB", Vector3(0, 1.62, HALB + 0.2), 0.0019, Color(0.95, 0.35, 0.2, 0.9), true)
	_schild(tr("INSTANDSETZUNG · %d PUNKTE") % BunkerPlan.FOERDERKORB_KOSTEN, Vector3(0, 1.48, HALB + 0.2), 0.0011, Color(0.95, 0.88, 0.62, 0.9), true)
	# Körper: Plattform trägt (Ebene 1), Käfig hält nur den Spieler (Ebene 16)
	_boden = AnimatableBody3D.new()
	_boden.sync_to_physics = false
	_boden.collision_layer = 1
	_boden.collision_mask = 0
	_boden.add_child(_form(Vector3(0, -0.1, 0), Vector3(2 * k, 0.24, 2 * k)))
	add_child(_boden)
	_kaefig = AnimatableBody3D.new()
	_kaefig.sync_to_physics = false
	_kaefig.collision_layer = Spieler.EBENE_SPERRE
	_kaefig.collision_mask = 0
	for seite in [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)]:
		var laengs: bool = seite.z != 0.0
		_kaefig.add_child(_form(seite * k + Vector3(0, HOEHE / 2.0, 0), Vector3(2 * k, HOEHE, 0.1) if laengs else Vector3(0.1, HOEHE, 2 * k)))
	_tuer_form = _form(Vector3(0, HOEHE / 2.0, k), Vector3(2 * k, HOEHE, 0.1))
	_kaefig.add_child(_tuer_form)
	add_child(_kaefig)
	_motor = AudioStreamPlayer3D.new()
	_motor.position = Vector3(0, HOEHE, 0)
	_motor.stream = Klang.schleife("res://assets/klang/spaceEngineLow_000.ogg")
	_motor.pitch_scale = 1.7
	_motor.volume_db = -8.0
	_motor.unit_size = 5.0
	_motor.max_distance = 40.0
	_motor.bus = &"Raum"
	kabine.add_child(_motor)


func _form(ort: Vector3, groesse: Vector3) -> CollisionShape3D:
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = groesse
	form.shape = box
	form.position = ort
	return form


## Schild am Schachttor unten (Südseite). weg: verschwindet mit der Instandsetzung.
func _schild(text: String, ort: Vector3, groesse: float, farbe: Color, weg: bool) -> void:
	var s := Label3D.new()
	s.text = text
	s.font_size = 96
	s.pixel_size = groesse
	s.modulate = farbe
	s.outline_size = 0
	s.position = ort
	s.layers = Bunker.ebene_von(BunkerPlan.EINGANG)
	s.shaded = true
	s.double_sided = false
	Schilder.gestalten(s, "druck" if weg else "email", farbe)
	add_child(s)
	if weg:
		_schilder.append(s)


static func _teil(eltern: Node3D, ort: Vector3, groesse: Vector3, stoff: Material, ebenen: int, schatten := true) -> MeshInstance3D:
	var netz := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = groesse
	box.material = stoff
	netz.mesh = box
	netz.position = ort
	netz.layers = ebenen
	if not schatten:
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(netz)
	return netz
