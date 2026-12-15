class_name Blackjacktisch
extends Node3D
## Bajos Blackjack-Tisch im Spielsaal: Halbmond mit vier Einsatzringen, der Zombie-Geber hinten an der geraden Kante.
## Man tritt an einen Ring (Kaufpunkt), wählt am Pult den Einsatz (1–20 Rohkristalle) und drückt „Geben“; sind alle am
## Tisch bereit, teilt der Geber aus. Karte, Halten, Verdoppeln; danach zieht die Bank (bis 16 und auf weiche 17).
## Regeln und Zahlen ohne Szene in Blackjack (blackjack.gd). Koop: jeder Ring trägt einen Spieler, alle spielen gegen
## dieselbe Bank, das Pult zeigt nur der eigene Spieler. Die Partie läuft weiter: Ein Treffer lässt vom Tisch springen
## (der Einsatz einer laufenden Hand ist weg), die Tor-Uhr lässt die Runde fertig laufen.

signal runde_fertig

const FILZ_Y := 0.785              ## Oberkante Filz (blender/bunker/spielsaal.py, TISCH_Y − 0,015)
const RING := 0.98                 ## Radius der Einsatzringe
const STEHEN := 1.85               ## hier steht der Spieler
const BANK_Z := 0.03               ## Bankkarten zwischen Chiptablett (z −0,18) und Messingschild (z 0,2)
const SCHLITTEN := Vector3(-0.55, 0.86, -0.16)
const KARTE_GROESSE := 1.25
const PAUSE := 2.6                 ## Sekunden nach der Auszahlung, dann wieder setzen
const WARTEN := 12.0               ## so lange wartet der Tisch auf Mitspieler, wenn einer bereit ist
const CHIP_WERTE := [10, 5, 1]
const CHIP_FARBEN := {10: Color(1.0, 0.78, 0.3), 5: Color(0.95, 0.3, 0.3), 1: Color(0.55, 0.85, 1.0)}

var bunker: Bunker
var ebene := 1
var geber: Geber
var ringe: Array[Kaufpunkt] = []
var plaetze: Array[Platz] = []
var spots: Array[Dictionary] = []   ## je Ring: spieler, einsatz, hand, gesetzt, bereit, fertig, zeile
var bank: Array = []
var verdeckt := true                ## die zweite Karte der Bank liegt noch verdeckt
var phase := "warten"               ## warten | geben | spiel | bank | ende
var am_zug := -1
var uhr := 0.0
var letzte := false
var karten_fest: Array = []         ## Tests: diese Karten zuerst aus dem Schlitten
var pult: Blackjackpult

var _schuh: Array = []
var _schlange: Array = []           ## [Callable, Wartezeit]
var _warte := 0.0
var _bereit_seit := -1.0
var _karten: Array = [[], [], [], []]
var _bank_karten: Array[Node3D] = []
var _chips: Array[Node3D] = []
var _schilder: Array[Label3D] = []
var _bank_schild: Label3D
var _los := RandomNumberGenerator.new()


func bauen(b: Bunker, e: int, g: Geber) -> Blackjacktisch:
	bunker = b
	ebene = e
	geber = g
	name = "Blackjacktisch"
	_los.randomize()
	return self


func aufstellen(wellen: bool) -> void:
	for i in Blackjack.PLAETZE:
		var w := deg_to_rad(float(Saalplan.BJ_WINKEL[i]))
		var aussen := Vector3(sin(w), 0, cos(w))
		var p := Platz.new()
		p.titel = Sprache.t("Blackjack")
		p.ohne_kaufpunkte = true
		add_child(p)
		p.position = aussen * STEHEN
		p.rotation.y = atan2(aussen.x, aussen.z)
		plaetze.append(p)
		var k := Kaufpunkt.new().einrichten(Sprache.t("Blackjack · gegen die Bank"), 0, null, 2.2)
		k.pruefung = _frei.bind(i)
		k.benutzt.connect(_ring_benutzt.bind(i))
		k.aktiv = wellen
		add_child(k)
		k.position = aussen * RING + Vector3(0, 0.95, 0)
		ringe.append(k)
		spots.append({"spieler": null, "einsatz": 2, "hand": [], "gesetzt": 0, "bereit": false, "fertig": true, "zeile": ""})
		var c := Node3D.new()
		add_child(c)
		c.position = aussen * RING + Vector3(0, FILZ_Y, 0)
		_chips.append(c)
		var l := _schild()
		l.position = aussen * (RING - 0.32) + Vector3(0, FILZ_Y + 0.22, 0)
		_schilder.append(l)
	_bank_schild = _schild()
	_bank_schild.position = Vector3(0, FILZ_Y + 0.26, BANK_Z - 0.12)


func _schild() -> Label3D:
	var l := Label3D.new()
	l.font_size = 40
	l.pixel_size = 0.001
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.layers = ebene
	l.shaded = false
	l.width = 500
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Schilder.gestalten(l, "druck", Color(0.95, 0.85, 0.62))
	add_child(l)
	return l


func _alle_spieler() -> Array:
	var liste: Array = bunker.get_tree().get_nodes_in_group(Zielwahl.GRUPPE)
	if liste.is_empty() and is_instance_valid(bunker.spieler):
		liste = [bunker.spieler]
	return liste


# --- an den Tisch, Einsatz, aufstehen -------------------------------------------------------------------------------

func spieler_an(i: int) -> Spieler:
	var sp: Variant = spots[i].spieler
	return sp as Spieler if is_instance_valid(sp) else null


func platz_von(sp: Spieler) -> int:
	for i in spots.size():
		if spieler_an(i) == sp:
			return i
	return -1


func _frei(sp: Spieler, i: int) -> String:
	if spieler_an(i) != null or sp.platz != null:
		return "Platz besetzt"
	if letzte or _tor_zu():
		return "Das Tor schließt gleich"
	if bunker.schicht.kristalle < Blackjack.EINSAETZE[0]:
		return "Zu wenig Rohkristalle"
	return ""


func _ring_benutzt(sp: Spieler, i: int) -> void:
	antreten(sp, i)


## Spieler tritt an Ring i. Gesetzt wird erst mit „Geben“.
func antreten(sp: Spieler, i: int) -> bool:
	if _frei(sp, i) != "":
		return false
	var s := spots[i]
	s.spieler = sp
	s.einsatz = mini(int(s.einsatz), bunker.schicht.kristalle)
	s.bereit = false
	s.fertig = true
	plaetze[i].besetzen(sp)
	var d := global_transform * Vector3(0, FILZ_Y, 0) - plaetze[i].global_position
	sp._blick = Vector2(rad_to_deg(atan2(-d.x, -d.z)), -38.0)
	if sp.waffe:
		sp.waffe.visible = false
	if sp.nahkampf:
		sp.nahkampf.visible = false
	if not sp.verletzt.is_connected(_getroffen):
		sp.verletzt.connect(_getroffen.bind(sp))
	if sp == bunker.spieler:
		_pult().zeigen(self, i)
	_schilder_neu()
	return true


## Einsatz am Ring i eine Stufe weiter (nur zwischen den Runden).
func einsatz_weiter(i: int) -> void:
	var s := spots[i]
	if phase == "warten" and not bool(s.bereit):
		s.einsatz = Blackjack.naechster_einsatz(int(s.einsatz), bunker.schicht.kristalle)


func einsatz_zurueck(i: int) -> void:
	var s := spots[i]
	if phase != "warten" or bool(s.bereit):
		return
	var vorher := Blackjack.EINSAETZE[0]
	for e: int in Blackjack.EINSAETZE:
		if e >= int(s.einsatz):
			break
		vorher = e
	s.einsatz = vorher


## „Geben“: Einsatz liegt im Ring, der Spieler ist bereit.
func bereit(i: int) -> bool:
	var s := spots[i]
	if phase != "warten" or bool(s.bereit) or spieler_an(i) == null:
		return false
	if not bunker.schicht.kristall_ausgeben(int(s.einsatz)):
		return false
	s.gesetzt = int(s.einsatz)
	s.bereit = true
	_chips_bauen(i)
	Effekte.klang_bei(bunker, Klang.saal("chip"), global_transform * (_chips[i].position), -8.0)
	if _bereit_seit < 0.0:
		_bereit_seit = 0.0
	_schilder_neu()
	return true


## Spieler an Ring i tritt weg. Vor dem Austeilen kommt der Einsatz zurück, in einer laufenden Hand ist er weg.
func aufstehen(i: int, grund := "") -> void:
	var sp := spieler_an(i)
	var s := spots[i]
	if sp == null:
		s.spieler = null
		return
	var zurueck := 0
	if phase == "warten" and bool(s.bereit):
		zurueck = int(s.gesetzt)
		bunker.schicht.kristall_nehmen(zurueck)
	s.bereit = false
	s.gesetzt = 0
	s.fertig = true
	s.spieler = null
	plaetze[i].raeumen(global_transform * (plaetze[i].position * 1.2))
	if sp.waffe:
		sp.waffe.visible = true
	if sp.nahkampf:
		sp.nahkampf.visible = true
	if sp.verletzt.is_connected(_getroffen):
		sp.verletzt.disconnect(_getroffen)
	if sp == bunker.spieler and pult:
		pult.verbergen()
	if grund != "":
		bunker.hud.ansage(grund, Color(0.95, 0.8, 0.45))
	_chips_bauen(i)
	if am_zug == i:
		_naechster()
	_schilder_neu()


func _getroffen(_wert: float, _von: Vector3, sp: Spieler) -> void:
	var i := platz_von(sp)
	if i >= 0:
		aufstehen(i, Sprache.t("Getroffen · du springst auf"))


## Tor-Uhr: Die laufende Runde wird fertig gespielt, dann treten alle weg.
func letzte_hand() -> void:
	if _menschen().is_empty():
		return
	if not letzte:
		bunker.hud.ansage(Sprache.t("Letzte Hand · dann wirft Bajo raus"), Color(1.0, 0.62, 0.2))
	letzte = true
	if phase == "warten":
		_alle_weg()


func _alle_weg() -> void:
	for i: int in _menschen():
		aufstehen(i, Sprache.t("Das Tor ist auf"))
	letzte = false


func _menschen() -> Array[int]:
	var l: Array[int] = []
	for i in spots.size():
		if spieler_an(i) != null:
			l.append(i)
	return l


func _tor_zu() -> bool:
	var n := bunker.nebenraeume
	return n != null and n.boerse != null and n.boerse.uhr != null and n.boerse.uhr.rest <= 0.0


# --- Ablauf in Spielzeit ---------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _warte > 0.0:
		_warte -= delta
		return
	if not _schlange.is_empty():
		var schritt: Array = _schlange.pop_front()
		(schritt[0] as Callable).call()
		_warte = float(schritt[1])
		return
	match phase:
		"warten":
			if _bereit_seit < 0.0:
				return
			_bereit_seit += delta
			var alle := true
			for i: int in _menschen():
				alle = alle and bool(spots[i].bereit)
			if alle or _bereit_seit >= WARTEN:
				_austeilen()
		"spiel":
			if am_zug >= 0 and spieler_an(am_zug) != null:
				uhr += delta
				if uhr >= Blackjack.BEDENKZEIT:
					zug(am_zug, "halten")
		"ende":
			_ende()


func _ziehen() -> int:
	if not karten_fest.is_empty():
		return int(karten_fest.pop_front())
	if _schuh.size() < Blackjack.DECKS * 52 * Blackjack.MISCHEN_AB:
		_schuh = Blackjack.schuh(_los)
	return int(_schuh.pop_back())


func _im_spiel() -> Array[int]:
	var l: Array[int] = []
	for i in spots.size():
		if bool(spots[i].bereit) and spieler_an(i) != null:
			l.append(i)
	return l


func _austeilen() -> void:
	_bereit_seit = -1.0
	var drin := _im_spiel()
	if drin.is_empty():
		return
	phase = "geben"
	bank = []
	verdeckt = true
	_alles_abraeumen()
	for i: int in drin:
		spots[i].hand = []
		spots[i].fertig = false
		spots[i].zeile = ""
	for runde in 2:
		for i: int in drin:
			_schlange.append([_karte_an.bind(i), 0.32])
		_schlange.append([_karte_bank.bind(runde == 1), 0.4])
	_schlange.append([_nach_geben, 0.2])


func _karte_an(i: int) -> void:
	var s := spots[i]
	if spieler_an(i) == null:
		return
	var k := _ziehen()
	(s.hand as Array).append(k)
	var w := deg_to_rad(float(Saalplan.BJ_WINKEL[i]))
	var innen := Vector3(sin(w), 0, cos(w))
	var quer := Vector3(cos(w), 0, -sin(w))
	var nr := (s.hand as Array).size() - 1
	var ziel := innen * (RING - 0.24) + quer * (0.055 * nr - 0.03) - innen * 0.025 * nr + Vector3(0, FILZ_Y + 0.002 + 0.0012 * nr, 0)
	var n := _fliegen(k, ziel, w + PI, true)
	(_karten[i] as Array).append(n)
	_schilder_neu()


func _karte_bank(verdeckt_: bool) -> void:
	var k := _ziehen()
	bank.append(k)
	var ziel := Vector3(-0.12 + 0.09 * (bank.size() - 1), FILZ_Y + 0.002, BANK_Z)
	_bank_karten.append(_fliegen(k, ziel, PI, not verdeckt_))
	_schilder_neu()


func _fliegen(k: int, ziel: Vector3, gier: float, offen: bool) -> Node3D:
	var n := Node3D.new()
	n.add_child(Requisit.teil("saal_karte", {}, ebene))
	var bild := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.0606, 0.0852)
	q.orientation = PlaneMesh.FACE_Y
	bild.mesh = q
	var m := Kartenbild.von(bunker).material(k)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	bild.material_override = m
	bild.layers = ebene
	bild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bild.position.y = 0.00105
	n.add_child(bild)
	add_child(n)
	n.scale = Vector3.ONE * KARTE_GROESSE
	n.position = SCHLITTEN
	n.rotation = Vector3(0, gier, PI)
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "position", ziel, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "rotation", Vector3(0, gier, 0.0 if offen else PI), 0.26)
	if geber:
		geber.greifen(global_transform * ziel, 0 if ziel.x < 0.0 else 1, 0.3)
	Effekte.klang_bei(bunker, Klang.saal("karte"), global_transform * ziel, -12.0, _los.randf_range(0.9, 1.15))
	return n


## Nach dem Austeilen: Blackjack der Bank sofort, sonst der erste Spieler.
func _nach_geben() -> void:
	if Blackjack.ist_blackjack(bank):
		_schlange.append([_aufdecken, 0.6])
		_schlange.append([func() -> void: phase = "ende", 0.0])
		return
	phase = "spiel"
	am_zug = -1
	_naechster()


func _naechster() -> void:
	uhr = 0.0
	for i: int in _im_spiel():
		if i > am_zug and not bool(spots[i].fertig):
			var h: Array = spots[i].hand
			if Blackjack.ist_blackjack(h):
				spots[i].fertig = true
				spots[i].zeile = Sprache.t("Blackjack!")
				continue
			am_zug = i
			_schilder_neu()
			return
	am_zug = -1
	if phase == "spiel":
		phase = "bank"
		_schlange.append([_aufdecken, 0.6])
		_schlange.append([_bank_zieht, 0.55])
	_schilder_neu()


## Zug des Spielers an Ring i: ziehen, halten oder doppeln.
func zug(i: int, art: String) -> bool:
	if phase != "spiel" or am_zug != i or not _schlange.is_empty() or _warte > 0.0:
		return false
	var s := spots[i]
	var hand: Array = s.hand
	match art:
		"ziehen":
			_karte_an(i)
			if Blackjack.wert(hand) >= 21:
				_fertig(i)
		"halten":
			_fertig(i)
		"doppeln":
			if hand.size() != 2 or not bunker.schicht.kristall_ausgeben(int(s.gesetzt)):
				return false
			s.gesetzt = int(s.gesetzt) * 2
			_chips_bauen(i)
			_karte_an(i)
			_fertig(i)
		_:
			return false
	uhr = 0.0
	_warte = 0.35
	_schilder_neu()
	return true


func kann_doppeln(i: int) -> bool:
	return phase == "spiel" and am_zug == i and (spots[i].hand as Array).size() == 2 and bunker.schicht.kristalle >= int(spots[i].gesetzt)


func _fertig(i: int) -> void:
	var s := spots[i]
	s.fertig = true
	if Blackjack.ueber(s.hand):
		s.zeile = Sprache.t("Über 21")
		_karten_einziehen(i)
		s.gesetzt = 0
		_chips_bauen(i)
	_naechster()


func _aufdecken() -> void:
	verdeckt = false
	if _bank_karten.size() > 1:
		var n := _bank_karten[1]
		var tw := n.create_tween()
		tw.tween_property(n, "position", n.position + Vector3(0, 0.04, 0), 0.12)
		tw.tween_property(n, "rotation", Vector3(0, n.rotation.y, 0), 0.18)
		tw.tween_property(n, "position", n.position, 0.1)
	_schilder_neu()


func _bank_zieht() -> void:
	var noetig := false
	for i: int in _im_spiel():
		var h: Array = spots[i].hand
		noetig = noetig or (not Blackjack.ueber(h) and not Blackjack.ist_blackjack(h))
	if noetig and Blackjack.bank_zieht(bank):
		_karte_bank(false)
		_schlange.push_front([_bank_zieht, 0.55])
		return
	phase = "ende"


## Auszahlen, abräumen, wieder setzen.
func _ende() -> void:
	phase = "pause"
	for i: int in _im_spiel():
		var s := spots[i]
		var h: Array = s.hand
		var k := Blackjack.auszahlung(h, bank, int(s.gesetzt)) if int(s.gesetzt) > 0 else 0
		if k > 0:
			bunker.schicht.kristall_nehmen(k)
		if k > int(s.gesetzt):
			s.zeile = Sprache.t("gewinnt %d ◆") % (k - int(s.gesetzt))
		elif k > 0:
			s.zeile = Sprache.t("zurück")
		elif String(s.zeile) == "":
			s.zeile = Sprache.t("verloren")
		if k > int(s.gesetzt):
			geber.greifen(global_transform * _chips[i].position, 0 if _chips[i].position.x < 0.0 else 1, 0.4)
			if spieler_an(i) == bunker.spieler:
				Effekte.klang_bei(bunker, Klang.saal("gewinn"), global_transform * _chips[i].position, -6.0)
		s.gesetzt = k
		_chips_bauen(i)
	_schilder_neu()
	_schlange.append([_abraeumen, PAUSE])


func _abraeumen() -> void:
	_alles_abraeumen()
	for s: Dictionary in spots:
		s.bereit = false
		s.gesetzt = 0
		s.hand = []
		s.fertig = true
		s.zeile = ""
	bank = []
	am_zug = -1
	phase = "warten"
	for i in spots.size():
		_chips_bauen(i)
	runde_fertig.emit()
	if letzte or _tor_zu():
		_alle_weg()
	_schilder_neu()


# --- Bild ------------------------------------------------------------------------------------------------------------

func _karten_einziehen(i: int) -> void:
	for n: Node3D in _karten[i]:
		var tw := n.create_tween()
		tw.tween_interval(0.4)
		tw.tween_property(n, "position", SCHLITTEN + Vector3(0.1, -0.06, 0.1), 0.3)
		tw.tween_callback(n.queue_free)
	_karten[i] = []


func _alles_abraeumen() -> void:
	for i in _karten.size():
		for n: Node3D in _karten[i]:
			n.queue_free()
		_karten[i] = []
	for n in _bank_karten:
		n.queue_free()
	_bank_karten.clear()


func _chips_bauen(i: int) -> void:
	var halter := _chips[i]
	for k in halter.get_children():
		halter.remove_child(k)
		k.queue_free()
	var rest := int(spots[i].gesetzt)
	var turm := 0
	for wert: int in CHIP_WERTE:
		var n := rest / wert
		rest -= n * wert
		if n <= 0:
			continue
		for c in n:
			var chip := Requisit.teil("saal_chip", {"kristall-chip": CHIP_FARBEN[wert] as Color}, ebene)
			halter.add_child(chip)
			chip.position = Vector3(turm * 0.045 - 0.045, c * 0.0072, 0)
			chip.rotation.y = c * 0.6 + turm
		turm += 1


func _schilder_neu() -> void:
	for i in spots.size():
		var l := _schilder[i]
		var s := spots[i]
		if spieler_an(i) == null or spieler_an(i) == bunker.spieler:
			l.text = ""   # das eigene Ergebnis zeigt das Pult
			continue
		var h: Array = s.hand
		var zeile := "%d ◆" % int(s.gesetzt) if int(s.gesetzt) > 0 else ""
		if not h.is_empty():
			zeile = "%d  ·  %s" % [Blackjack.wert(h), zeile]
		if String(s.zeile) != "":
			zeile += "\n" + String(s.zeile)
		if am_zug == i:
			zeile = "▶ " + zeile
		l.text = zeile
	if bank.is_empty():
		_bank_schild.text = ""
	elif verdeckt:
		_bank_schild.text = Sprache.t("Bank · %d + ?") % Blackjack.wert([bank[0]])
	else:
		_bank_schild.text = Sprache.t("Bank · %d") % Blackjack.wert(bank)
	if pult and pult.visible:
		pult.neu()


func _pult() -> Blackjackpult:
	if pult == null:
		pult = Blackjackpult.new()
		bunker.add_child(pult)
		pult.einrichten(bunker)
	return pult
