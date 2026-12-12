class_name Seilbahn
extends Node3D
## Die Seilbahn über den Kristallkrater: Eine Gondel für vier pendelt auf dem östlichen Tragseil zwischen Nordbalkon,
## Förderinsel und Südbalkon. An jeder Station steht ein Fahrstand: Hebel umlegen (E) heißt einsteigen und abfahren,
## nach der Glocke haben Mitspieler noch einen Moment zum Zusteigen. Steht die Gondel woanders, ruft derselbe Hebel sie
## her. Am Ziel steigen alle aus (in der Gondel wäre man vor allem sicher). Ohne Strom läuft sie an der Handwinde:
## langsam. Unterwegs hält sie nie an, schießen und umsehen kann man die ganze Fahrt.
## Seilverlauf und Halte stehen hier (seil_bei), der Krater zieht seine Seile nach denselben Zahlen.

signal abgefahren(ziel: int)
signal angekommen(station: int)

enum {NORD, INSEL, SUED}

const SEIL_X := 0.55            ## das Tragseil der Gondel (östlich der Masten)
const SEIL_RAND := 3.55         ## Seilhöhe an den Masten auf den Balkonen
const SEIL_INSEL := 3.45        ## Seilhöhe am Mast der Insel
const DURCHHANG := 0.4
const GEHAENGE := 3.3           ## Laufwerk über dem Gondelboden
const KORB_X := 0.4             ## der Korb hängt so weit neben dem Seil (weg von den Masten)
const HALT_RAND := 1.97         ## Mitte der Gondel vor dem Mast (Balkone): Der Korb steht gerade vor dem Geländer
const HALT_INSEL := 1.5         ## Mitte der Gondel nördlich des Inselmasts
const TEMPO := 3.4              ## m/s mit Strom
const TEMPO_WINDE := 1.3        ## an der Handwinde
const ANZUG := 1.6              ## m/s²
const FRIST := 1.0              ## s zwischen Glocke und Abfahrt (Zusteigen)
const AUSSTIEG := 0.45          ## s nach der Ankunft steigen alle aus
const NAMEN := ["Nordbalkon", "Förderinsel", "Südbalkon"]
const WARM := Color(1.0, 0.82, 0.55)
## Sitzplätze im Korb (Koop: vier) und Plätze, auf die man an der Station aussteigt (x, z ab dem Mastfuß; an der
## Südstation gespiegelt).
const SITZE: Array[Vector3] = [Vector3(-0.22, 0, -0.42), Vector3(0.22, 0, 0.42), Vector3(0.22, 0, -0.42), Vector3(-0.22, 0, 0.42)]
const AUSSTIEGE: Array[Vector2] = [Vector2(1.0, 0.2), Vector2(1.75, 0.2), Vector2(1.0, -0.6), Vector2(1.75, -0.6)]

var bunker: Bunker
var masten: Array[Vector3] = []      ## Mastfüße Nord, Insel, Süd
var halte: Array[float] = []         ## Halte als Weg auf dem Seil (ab dem Nordmast)
var weg := 0.0                       ## Ort der Gondel auf dem Seil
var tempo := 0.0
var tempo_faktor := 1.0              ## Stellschraube der Schicht (Umformer: Schnellgang)
var stand := NORD                    ## Station, an der die Gondel steht (−1: unterwegs)
var ziel := -1                       ## wohin sie fährt oder gleich abfährt (−1: nirgends)
var plaetze: Array[Platz] = []
var punkte: Array[Kaufpunkt] = []    ## [Nord, Insel → Nord, Insel → Süd, Süd]
var fahrten := 0

var _l1 := 0.0
var _l2 := 0.0
var _laufwerk: Node3D
var _korb: Node3D
var _hebel: Array[Node3D] = []       ## je Station
var _frist := 0.0
var _aus := 0.0
var _schwung := 0.0                  ## Pendeln des Korbs (Winkel und Tempo)
var _schwung_tempo := 0.0
var _zeit := 0.0
var _klang: AudioStreamPlayer3D
var _lampe: OmniLight3D
var _takt := 0.0
var _sichtbar := true
var _bereich := -1


## Punkt auf dem Tragseil, weg Meter (waagrecht) hinter dem Nordmast. Für den Krater (Seile) und die Gondel.
static func seil(nord: Vector3, insel: Vector3, sued: Vector3, weg_: float, seite := SEIL_X) -> Vector3:
	var a := nord + Vector3(seite, SEIL_RAND, 0)
	var m := insel + Vector3(seite, SEIL_INSEL, 0)
	var b := sued + Vector3(seite, SEIL_RAND, 0)
	var l1 := Vector2(m.x - a.x, m.z - a.z).length()
	var l2 := Vector2(b.x - m.x, b.z - m.z).length()
	var u := clampf(weg_ / l1, 0.0, 1.0)
	if weg_ > l1:
		a = m
		m = b
		u = clampf((weg_ - l1) / l2, 0.0, 1.0)
	return a.lerp(m, u) - Vector3(0, DURCHHANG * 4.0 * u * (1.0 - u), 0)


## Baut Gondel, Hebel und Kaufpunkte. Die Masten, Seile und Fahrstände (feste Modelle) stellt der Krater auf;
## pulte = Fuß der drei Fahrstände.
func einrichten(b: Bunker, nord: Vector3, insel: Vector3, sued: Vector3, pulte: Array) -> void:
	bunker = b
	masten = [nord, insel, sued]
	_l1 = Vector2(insel.x - nord.x, insel.z - nord.z).length()
	_l2 = Vector2(sued.x - insel.x, sued.z - insel.z).length()
	halte = [HALT_RAND, _l1 - HALT_INSEL, _l1 + _l2 - HALT_RAND]
	_bereich = BunkerPlan.bereich_von(BunkerPlan.krater_mitte() + Vector3(0, 0.5, 0))
	_laufwerk = Node3D.new()
	add_child(_laufwerk)
	_korb = Node3D.new()
	_korb.position = Vector3(KORB_X, -GEHAENGE, 0)
	_laufwerk.add_child(_korb)
	_korb.add_child(Requisit.teil("gondel", {}, Zombie.EBENE_ZOMBIE))
	for i in SITZE.size():
		var p := Platz.new()
		p.titel = "Gondel"
		p.position = SITZE[i]
		_korb.add_child(p)
		plaetze.append(p)
	_lampe = OmniLight3D.new()
	_lampe.position = Vector3(-0.5, 1.9, 0)
	_lampe.light_color = WARM
	_lampe.light_energy = 0.8
	_lampe.omni_range = 4.0
	_lampe.omni_attenuation = 1.5
	_lampe.shadow_enabled = false
	_korb.add_child(_lampe)
	_klang = AudioStreamPlayer3D.new()
	_klang.stream = Klang.bahn("seilbahn")
	_klang.volume_db = -40.0
	_klang.max_distance = 45.0
	_klang.unit_size = 7.0
	if AudioServer.get_bus_index(&"Raum") >= 0:
		_klang.bus = &"Raum"
	_laufwerk.add_child(_klang)
	for i in 3:
		var fuss: Vector3 = pulte[i]
		var hebel := Node3D.new()
		add_child(hebel)
		hebel.global_position = fuss + Vector3(-0.07, 0.45, 0)
		hebel.add_child(Requisit.teil("bahn_fahrhebel", {}, Zombie.EBENE_ZOMBIE))
		_hebel.append(hebel)
		var ziele: Array[int] = [INSEL]
		if i == INSEL:
			ziele = [NORD, SUED]
		for z in ziele:
			var k := Kaufpunkt.new()
			k.einrichten("Seilbahn", 0, null, 2.6)
			add_child(k)
			var seite := 0.0 if i != INSEL else (-0.34 if z == NORD else 0.34)
			k.global_position = fuss + Vector3(-0.07, 1.05, seite)
			k.pruefung = _pruefen.bind(i)
			k.benutzt.connect(hebel_ziehen.bind(i, z))
			k.set_meta(&"station", i)
			k.set_meta(&"ziel", z)
			punkte.append(k)
	weg = halte[NORD]
	_stellen()
	_texte()
	reset_physics_interpolation()


func faehrt() -> bool:
	return stand < 0


func besetzt() -> bool:
	for p in plaetze:
		if not p.frei():
			return true
	return false


func _pruefen(sp: Spieler, station: int) -> String:
	if sp.platz != null:
		return "Du fährst schon mit"
	if faehrt() or _aus > 0.0:
		return "Die Gondel ist unterwegs"
	if stand == station:
		for p in plaetze:
			if p.frei():
				return ""
		return "Kein Platz frei"
	return "Die Gondel fährt gleich ab" if ziel >= 0 else ""


## Hebel am Fahrstand der Station: Steht die Gondel hier, steigt der Spieler ein und sie fährt nach wohin ab;
## sonst kommt sie leer herüber.
func hebel_ziehen(sp: Spieler, station: int, wohin: int) -> bool:
	if _pruefen(sp, station) != "":
		return false
	if stand != station:
		_abfahrt(station, 0.4)
		_hebel_zeigen(station, station)
		return true
	for p in plaetze:
		if p.frei() and p.besetzen(sp):
			if ziel < 0:
				_abfahrt(wohin, FRIST)
				_hebel_zeigen(station, wohin)
			return true
	return false


func _abfahrt(wohin: int, frist: float) -> void:
	ziel = wohin
	_frist = frist
	Effekte.klang_bei(bunker, Klang.bahn("glocke"), _korb.global_position + Vector3(0, 1.2, 0), -6.0, 1.25)
	_texte()


func _hebel_zeigen(station: int, wohin: int) -> void:
	var h := _hebel[station]
	var richtung := signf(masten[wohin].z - h.global_position.z) if wohin != station else 0.0
	var t := h.create_tween()
	t.tween_property(h, "rotation:x", deg_to_rad(24.0) * richtung, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effekte.klang_bei(bunker, Klang.bahn("hebel"), h.global_position, -6.0)


func _physics_process(delta: float) -> void:
	_zeit += delta
	for p in plaetze:
		if not p.frei() and p.spieler.tot:
			p.freigeben()
	var beschleunigt := 0.0
	if _frist > 0.0:
		_frist -= delta
		if _frist <= 0.0 and ziel >= 0:
			stand = -1
			fahrten += 1
			abgefahren.emit(ziel)
			_texte()
	elif ziel >= 0 and stand < 0:
		var rest: float = halte[ziel] - weg
		var hoechst := (TEMPO if bunker.licht.strom else TEMPO_WINDE) * tempo_faktor
		var soll := signf(rest) * minf(hoechst, sqrt(2.0 * ANZUG * absf(rest)) + 0.12)
		var alt := tempo
		tempo = move_toward(tempo, soll, ANZUG * 1.6 * delta)
		beschleunigt = (tempo - alt) / maxf(delta, 0.0001)
		var schritt := tempo * delta
		if absf(rest) <= absf(schritt) + 0.002:
			weg = halte[ziel]
			_ankommen()
		else:
			weg += schritt
	if _aus > 0.0:
		_aus -= delta
		if _aus <= 0.0:
			_aussteigen()
	# Der Korb pendelt am Gehänge: Anfahren und Bremsen stoßen ihn an, dazu ein leises Schaukeln
	_schwung_tempo += (-_schwung * 9.0 - _schwung_tempo * 1.4 - beschleunigt / GEHAENGE * 0.5) * delta
	_schwung += _schwung_tempo * delta
	_stellen()
	_klingen(delta)
	_takt -= delta
	if _takt <= 0.0:
		_takt = 0.25
		_bereich_pruefen()


func _ankommen() -> void:
	tempo = 0.0
	stand = ziel
	ziel = -1
	_aus = AUSSTIEG
	Effekte.klang_bei(bunker, Klang.bahn("anschlag"), _laufwerk.global_position, -12.0, 1.4)
	Tarnung.locken(get_tree(), _korb.global_position, 10.0)
	for h in _hebel:
		if absf(h.rotation.x) > 0.01:
			h.create_tween().tween_property(h, "rotation:x", 0.0, 0.2)
	angekommen.emit(stand)
	_texte()


## Alle steigen an der Station aus, an der die Gondel steht.
func _aussteigen() -> void:
	if stand < 0:
		return
	var fuss := masten[stand]
	var spiegel := -1.0 if stand == SUED else 1.0
	for i in plaetze.size():
		var p := plaetze[i]
		if p.frei():
			continue
		var a := AUSSTIEGE[i]
		# auf der Insel steht der Korb über der Plattform: dort südlich davon aussteigen
		var z := a.y * spiegel if stand != INSEL else 0.3 - a.y
		p.raeumen(fuss + Vector3(a.x, 0.04, z))


func _stellen() -> void:
	_laufwerk.global_position = seil(masten[NORD], masten[INSEL], masten[SUED], weg)
	_laufwerk.rotation.x = _schwung + sin(_zeit * 1.1) * 0.006
	_laufwerk.rotation.z = sin(_zeit * 0.83 + 1.0) * 0.008


func _klingen(delta: float) -> void:
	var betrag := absf(tempo)
	if betrag > 0.05:
		if not _klang.playing:
			_klang.volume_db = -40.0
			_klang.play()
		_klang.volume_db = lerpf(_klang.volume_db, lerpf(-16.0, -6.0, clampf(betrag / TEMPO, 0.0, 1.0)), 1.0 - exp(-delta * 8.0))
		_klang.pitch_scale = lerpf(0.6, 1.1, clampf(betrag / TEMPO, 0.0, 1.0))
	elif _klang.playing:
		_klang.volume_db = move_toward(_klang.volume_db, -45.0, delta * 90.0)
		if _klang.volume_db <= -44.0:
			_klang.stop()


## Beschriftung der Hebel: einsteigen, wenn die Gondel da ist, sonst rufen.
func _texte() -> void:
	for k in punkte:
		var station: int = k.get_meta(&"station")
		var wohin: int = k.get_meta(&"ziel")
		if stand == station and not faehrt():
			k.text = "Seilbahn: " + ("zur Förderinsel" if wohin == INSEL else ("zum Nordbalkon" if wohin == NORD else "zum Südbalkon"))
		else:
			k.text = "Gondel rufen"


## Die Gondel sieht man nur, wenn der Krater wach ist; ihre Lampe leuchtet nur dort.
func _bereich_pruefen() -> void:
	var wach := bunker.raumschlaf == null or _bereich < 0 or bunker.raumschlaf.ist_wach(_bereich)
	if wach != _sichtbar:
		_sichtbar = wach
		visible = wach
	_lampe.light_cull_mask = (Geisterschicht.lampen_ebenen(_bereich) if _bereich >= 0 else 0xFFFFF) | Beleuchtung.ALLGEMEIN


## Stellt die Gondel an eine Station (Tests, Fotos). Wer drin sitzt, steigt vorher aus.
func versetzen(station: int) -> void:
	_aussteigen()
	for p in plaetze:
		p.freigeben()
	stand = station
	ziel = -1
	tempo = 0.0
	_frist = 0.0
	_aus = 0.0
	weg = halte[station]
	_stellen()
	_texte()
	reset_physics_interpolation()
