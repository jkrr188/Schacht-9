class_name Pokertisch
extends Node3D
## Bajos Pokertisch im Spielsaal: vier Clubsessel, der Zombie-Geber dahinter und Stammgäste auf freien Plätzen. Den
## Tisch eröffnet man am Empfangspult (Tischwahl, Klub-Seite „tische“): freier Tisch mit eigenen Regeln oder einer von
## Bajos Haustischen (Poker.HAUSTISCHE). Wer sich setzt, kauft sich mit Rohkristallen ein, hält seine Karten in der Hand
## (an der Kamera) und spielt über das Pokerpult (pokerpult.gd). Wer aufsteht, nimmt seinen Stapel mit.
##
## Ablauf ohne Szene: Pokerrunde (Regeln, Töpfe, Rake) und Poker (Bewertung, KI). Dieser Knoten zeigt nur, was die Runde
## meldet (Ereignisse) – Karten fliegen vom Geber, Chips rutschen, Schilder über den Plätzen – und wartet dabei in
## Spielzeit. Koop: Jeder Platz trägt höchstens einen Spieler (spieler_an), das Pult zeigt nur der eigene Spieler.

signal hand_fertig
signal preis(spieler: Spieler, art: String)

const FILZ_Y := 0.849             ## Oberkante Filz (blender/bunker/spielsaal.py, saal_pokertisch)
const SCHLITTEN := Vector3(-0.4, 0.94, -0.45)
const TOPF := Vector3(0.0, FILZ_Y, -0.2)
const BRETT_Z := 0.02
const BRETT_GROESSE := 1.35      ## Gemeinschaftskarten etwas größer, damit man sie vom Sessel liest
const KOPF := 1.15                ## Augenhöhe im Sessel
const PAUSE_HAND := 2.4           ## Sekunden zwischen zwei Händen
const DENKEN := Vector2(0.7, 1.8) ## so lange überlegt ein Stammgast
const CHIP_WERTE := [100, 25, 5, 1]
const CHIP_FARBEN := {100: Color(1.0, 0.78, 0.3), 25: Color(0.35, 0.95, 0.55), 5: Color(0.95, 0.3, 0.3), 1: Color(0.55, 0.85, 1.0)}

var bunker: Bunker
var ebene := 1
var runde: Pokerrunde
var geber: Geber
var gaeste: Array = [null, null, null, null]        ## Geber (sitzend) je Platz oder null
var spieler_an: Array = [null, null, null, null]    ## Spieler je Platz oder null
var sitze: Array[Kaufpunkt] = []
var plaetze: Array[Platz] = []
var regeln := {}                  ## art (frei | Haustisch), buyin, blinds, bedenk, tempo, variante, geschick
var offen := false
var letzte := false               ## Tor-Uhr: nach dieser Hand alle auszahlen
var stapel_fest: Array = []       ## Tests: diese Karten zuerst
var ki_fest := ""                 ## Tests: jeder Stammgast macht diesen Zug (schieben/mitgehen/passen), "" = KI
var pult: Pokerpult
var preise := {}                  ## „haus:spieler-id“ → true (ein Preis je Partie und Spieler)
var uhr := 0.0                    ## Bedenkzeit des Menschen am Zug

var _schlange: Array = []
var _warte := 0.0
var _pause := 0.0
var _denken := 0.0
var _karten: Array = [[], [], [], []]      ## Kartenknoten auf dem Tisch je Platz
var _brett: Array[Node3D] = []
var _hand: Array[Node3D] = []              ## Karten an der Kamera des eigenen Spielers
var _stapel: Array[Node3D] = []            ## Chips je Platz
var _einsatz: Array[Node3D] = []           ## gesetzte Chips je Platz
var _topf: Node3D
var _schilder: Array[Label3D] = []
var _zeile: Array[String] = ["", "", "", ""]
var _knopf: MeshInstance3D
var _los := RandomNumberGenerator.new()
var _gast_nr := 0


func bauen(b: Bunker, e: int) -> Pokertisch:
	bunker = b
	ebene = e
	name = "Pokertisch"
	_los.randomize()
	return self


## Nach dem Einhängen (globale Lage steht): Geber, Gäste, Plätze, Schilder, Chips.
func aufstellen() -> void:
	geber = Geber.new().bauen(false, ebene, Saalbau.WESTEN[0], 7)
	geber.spieler_holen = _alle_spieler
	add_child(geber)
	geber.position = Saalplan.GEBER_POKER
	for i in Poker.SITZE:
		var s: Vector3 = Saalplan.SITZE[i]
		var p := Platz.new()
		p.titel = Sprache.t("Pokertisch")
		p.kopf = KOPF
		p.ohne_kaufpunkte = true
		add_child(p)
		p.position = s
		p.rotation.y = deg_to_rad(Saalplan.sitz_dreh(i))
		plaetze.append(p)
		var k := Kaufpunkt.new().einrichten(Sprache.t("Platz nehmen"), 0, null, 1.6)
		k.pruefung = _sitz_frei.bind(i)
		k.benutzt.connect(_sitz_benutzt.bind(i))
		k.aktiv = Steuerung.modus == Steuerung.WELLEN
		add_child(k)
		k.position = s + Vector3(0, 0.75, 0)
		sitze.append(k)
		var l := Label3D.new()
		l.font_size = 44
		l.pixel_size = 0.001
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = false
		l.layers = ebene
		l.shaded = false
		l.width = 600
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Schilder.gestalten(l, "druck", Color(0.95, 0.85, 0.62))
		add_child(l)
		l.position = _platz_ort(i) + Vector3(0, 0.26, 0) + Vector3(s.x, 0, s.z).normalized() * 0.1
		_schilder.append(l)
		var st := Node3D.new()
		add_child(st)
		st.position = _platz_ort(i) + _seitlich(i) * 0.17
		_stapel.append(st)
		var es := Node3D.new()
		add_child(es)
		es.position = _platz_ort(i).lerp(Vector3(0, FILZ_Y, 0), 0.42)
		_einsatz.append(es)
	_topf = Node3D.new()
	add_child(_topf)
	_topf.position = TOPF
	_knopf = Requisit.teil("saal_knopf", {}, ebene)
	add_child(_knopf)
	_knopf.position = _platz_ort(0) + _seitlich(0) * -0.15
	# zwei Stammgäste sitzen immer da (auch ohne Spiel)
	for i: int in [0, 3]:
		_gast_setzen(i)
	_schilder_neu()


func _alle_spieler() -> Array:
	var liste: Array = bunker.get_tree().get_nodes_in_group(Zielwahl.GRUPPE)
	if liste.is_empty() and is_instance_valid(bunker.spieler):
		liste = [bunker.spieler]
	return liste


## Wo die Karten eines Platzes auf dem Filz liegen (Tisch-Koordinaten).
func _platz_ort(i: int) -> Vector3:
	var s: Vector3 = Saalplan.SITZE[i]
	return Vector3(s.x * 0.55, FILZ_Y, minf(s.z * 0.55, 0.47))


func _seitlich(i: int) -> Vector3:
	var s: Vector3 = Saalplan.SITZE[i]
	return Vector3(s.z, 0, -s.x).normalized()


# --- Tisch eröffnen, setzen, aufstehen -------------------------------------------------------------------------------

## Regeln für den freien Tisch: buyin (Kristalle), blinds [klein, groß], bedenk (s), tempo, variante.
static func frei_regeln(buyin: int, blinds: Array, bedenk: float, tempo: String, variante: String) -> Dictionary:
	return {"art": "frei", "buyin": buyin, "blinds": blinds, "bedenk": bedenk, "tempo": tempo, "variante": variante,
		"geschick": Poker.FREI_GESCHICK}


static func haus_regeln(id: String) -> Dictionary:
	var h: Dictionary = Poker.HAUSTISCHE[id]
	return {"art": id, "buyin": int(h.buyin), "blinds": h.blinds, "bedenk": Poker.BEDENKZEIT[1], "tempo": "normal",
		"variante": "holdem", "geschick": float(h.geschick)}


func menschen() -> Array[int]:
	var l: Array[int] = []
	for i in Poker.SITZE:
		if is_instance_valid(spieler_an[i]):
			l.append(i)
	return l


## Darf der Tisch neu eröffnet werden (niemand sitzt, keine Hand läuft)?
func eroeffenbar() -> bool:
	return menschen().is_empty() and (runde == null or not runde.laeuft())


## Tisch mit diesen Regeln eröffnen: Stammgäste setzen sich mit dem Buy-in auf alle Plätze.
func eroeffnen(r: Dictionary) -> bool:
	if not eroeffenbar():
		return false
	regeln = r
	runde = Pokerrunde.new()
	runde.variante = String(r.variante)
	runde.klein = int(r.blinds[0])
	runde.gross = int(r.blinds[1])
	runde.stapel_fest = stapel_fest
	offen = true
	letzte = false
	_pause = PAUSE_HAND
	_schlange.clear()
	_alles_abraeumen()
	for i in Poker.SITZE:
		_gast_setzen(i)
		runde.setzen(i, gaeste[i].get_meta("name"), int(r.buyin) * Poker.CHIPS_JE_KRISTALL, false)
	_schilder_neu()
	_stapel_neu()
	return true


func ist_haustisch() -> bool:
	return offen and Poker.HAUSTISCHE.has(String(regeln.get("art", "")))


func _sitz_frei(sp: Spieler, i: int) -> String:
	if not offen:
		return ""   # führt zur Tischwahl
	if is_instance_valid(spieler_an[i]) or sp.platz != null:
		return "Platz besetzt"
	if runde.laeuft():
		return "Die Hand läuft noch"
	if letzte or _tor_zu():
		return "Das Tor schließt gleich"
	if bunker.schicht.kristalle < int(regeln.buyin):
		return "Zu wenig Rohkristalle"
	return ""


func _sitz_benutzt(sp: Spieler, i: int) -> void:
	if not offen:
		if bunker.klub:
			bunker.klub.betreten(sp, "tische")
		return
	platz_nehmen(sp, i)


## Spieler setzt sich an Platz i und kauft sich ein. Ein Stammgast auf dem Platz steht dafür auf.
func platz_nehmen(sp: Spieler, i: int) -> bool:
	if _sitz_frei(sp, i) != "" or not offen:
		return false
	if not bunker.schicht.kristall_ausgeben(int(regeln.buyin)):
		return false
	if gaeste[i] != null:
		_gast_weg(i)
		runde.aufstehen(i)
	runde.setzen(i, Sprache.t("Du"), int(regeln.buyin) * Poker.CHIPS_JE_KRISTALL, true)
	spieler_an[i] = sp
	plaetze[i].besetzen(sp)
	var mitte := global_transform * Vector3(0, FILZ_Y, 0)
	var d := mitte - plaetze[i].global_position
	sp._blick = Vector2(rad_to_deg(atan2(-d.x, -d.z)), -24.0)
	if sp.waffe:
		sp.waffe.visible = false
	if sp.nahkampf:
		sp.nahkampf.visible = false
	if not sp.verletzt.is_connected(_getroffen):
		sp.verletzt.connect(_getroffen.bind(sp))
	if sp == bunker.spieler:
		_pult().zeigen(self, i)
	Effekte.klang_bei(bunker, Klang.saal("chip"), plaetze[i].global_position, -8.0)
	_schilder_neu()
	_stapel_neu()
	_pause = minf(_pause, 1.2)
	return true


## Spieler an Platz i steht auf und nimmt seinen Stapel mit (Kristalle, abgerundet). grund für die Ansage.
func aufstehen(i: int, grund := "") -> int:
	var sp: Spieler = spieler_an[i]
	if not is_instance_valid(sp):
		spieler_an[i] = null
		return 0
	var chips := runde.aufstehen(i)
	var k := Poker.auszahlung(chips)
	if k > 0:
		bunker.schicht.kristall_nehmen(k)
	spieler_an[i] = null
	var weg: Vector3 = global_transform * ((Saalplan.SITZE[i] as Vector3) * 1.45)
	weg.y = global_position.y
	plaetze[i].raeumen(weg)
	if sp.waffe:
		sp.waffe.visible = true
	if sp.nahkampf:
		sp.nahkampf.visible = true
	if sp.verletzt.is_connected(_getroffen):
		sp.verletzt.disconnect(_getroffen)
	if sp == bunker.spieler:
		_hand_weg()
		if pult:
			pult.verbergen()
	for n: Node3D in _karten[i]:
		n.queue_free()
	_karten[i] = []
	var text := grund if grund != "" else Sprache.t("Bajo zahlt aus")
	bunker.hud.ansage(text + "  ·  %d ◆" % k, Color(0.95, 0.8, 0.45))
	if menschen().is_empty():
		_schliessen()
	_schilder_neu()
	_stapel_neu()
	return k


## Kein Spieler mehr am Tisch: Stammgäste bleiben, zwei sitzen weiter da, der Tisch wartet auf die nächste Wahl.
func _schliessen() -> void:
	offen = false
	letzte = false
	_schlange.clear()
	_alles_abraeumen()
	for i in Poker.SITZE:
		if i in [0, 3]:
			if gaeste[i] == null:
				_gast_setzen(i)
		elif gaeste[i] != null:
			_gast_weg(i)
	runde = null


func _getroffen(_wert: float, _von: Vector3, sp: Spieler) -> void:
	var i := spieler_an.find(sp)
	if i >= 0:
		aufstehen(i, Sprache.t("Getroffen · du springst auf"))


## Tor-Uhr: Nach dieser Hand stehen alle auf (die Hand läuft fertig).
func letzte_hand() -> void:
	if offen and not menschen().is_empty():
		if not letzte:
			bunker.hud.ansage(Sprache.t("Letzte Hand · dann wirft Bajo raus"), Color(1.0, 0.62, 0.2))
		letzte = true
		if runde == null or not runde.laeuft():
			_alle_auszahlen()


func _alle_auszahlen() -> void:
	for i: int in menschen():
		aufstehen(i, Sprache.t("Das Tor ist auf"))


func _tor_zu() -> bool:
	var n := bunker.nebenraeume
	return n != null and n.boerse != null and n.boerse.uhr != null and n.boerse.uhr.rest <= 0.0


# --- Stammgäste ------------------------------------------------------------------------------------------------------

func _gast_setzen(i: int) -> void:
	if gaeste[i] != null:
		return
	var g := Geber.new().bauen(true, ebene, Saalbau.WESTEN[(i + _gast_nr) % Saalbau.WESTEN.size()], 31 + i + _gast_nr * 5)
	g.spieler_holen = _alle_spieler
	g.set_meta("name", Sprache.t(Poker.GAESTE[(i + _gast_nr) % Poker.GAESTE.size()]))
	add_child(g)
	g.position = Saalplan.SITZE[i] + Vector3(0, 0.02, 0)
	g.rotation.y = deg_to_rad(Saalplan.sitz_dreh(i))
	gaeste[i] = g
	_gast_nr += 1


func _gast_weg(i: int) -> void:
	if gaeste[i] != null:
		gaeste[i].queue_free()
		gaeste[i] = null


# --- Ablauf in Spielzeit ---------------------------------------------------------------------------------------------

func _tempo() -> float:
	return float(Poker.TEMPO.get(String(regeln.get("tempo", "normal")), 1.0))


func _physics_process(delta: float) -> void:
	if not offen or runde == null:
		return
	if _warte > 0.0:
		_warte -= delta
		return
	if not _schlange.is_empty():
		_zeigen(_schlange.pop_front())
		return
	if runde.laeuft():
		var i := runde.am_zug
		if i < 0:
			return
		if is_instance_valid(spieler_an[i]):
			uhr += delta
			if uhr >= float(regeln.bedenk):
				uhr = 0.0
				if runde.phase == Pokerrunde.Phase.TAUSCH:
					zug_tauschen([])
				elif not runde.handeln(i, "schieben"):
					runde.handeln(i, "passen")
				_holen()
		else:
			_denken -= delta
			if _denken <= 0.0:
				_denken = _los.randf_range(DENKEN.x, DENKEN.y) * _tempo()
				_ki(i)
				_holen()
		return
	# zwischen zwei Händen
	if menschen().is_empty():
		return
	_pause -= delta
	if _pause > 0.0:
		return
	if letzte or _tor_zu():
		_alle_auszahlen()
		return
	if runde.kann_starten():
		runde.stapel_fest = stapel_fest
		stapel_fest = []
		runde.starten()
		uhr = 0.0
		_denken = DENKEN.y * _tempo()
		_holen()


func _ki(i: int) -> void:
	if ki_fest != "" and runde.phase == Pokerrunde.Phase.SETZEN:
		if not runde.handeln(i, ki_fest):
			if not runde.handeln(i, "mitgehen"):
				runde.handeln(i, "passen")
		return
	runde.ki_handeln(i, float(regeln.geschick))


## Zug des eigenen Spielers (vom Pult).
func zug(art: String, ziel := 0) -> bool:
	var i := _mein_platz()
	if i < 0 or runde == null or runde.am_zug != i or not _schlange.is_empty():
		return false
	if not runde.handeln(i, art, ziel):
		return false
	uhr = 0.0
	_holen()
	return true


func zug_tauschen(stellen: Array) -> bool:
	var i: int = runde.am_zug if runde else -1
	if i < 0 or not is_instance_valid(spieler_an[i]):
		return false
	if not runde.tauschen(i, stellen):
		return false
	uhr = 0.0
	_holen()
	return true


func _mein_platz() -> int:
	return spieler_an.find(bunker.spieler)


## Ist der eigene Spieler am Zug (und ist alles gezeigt)?
func mein_zug() -> bool:
	var i := _mein_platz()
	return i >= 0 and runde != null and runde.laeuft() and runde.am_zug == i and _schlange.is_empty() and _warte <= 0.0


func _holen() -> void:
	_schlange.append_array(runde.abholen())


# --- Zeigen ----------------------------------------------------------------------------------------------------------

func _zeigen(e: Array) -> void:
	var t := _tempo()
	match String(e[0]):
		"hand":
			_alles_abraeumen()
			_zeile = ["", "", "", ""]
			var tw := _knopf.create_tween()
			tw.tween_property(_knopf, "position", _platz_ort(int(e[1])) + _seitlich(int(e[1])) * -0.15, 0.4 * t)
			_warte = 0.4 * t
		"blind":
			_zeile[int(e[1])] = Sprache.t("Blind %d") % int(e[2])
			_chips_setzen(int(e[1]))
			_warte = 0.25 * t
		"geben":
			_karte_geben(int(e[1]), int(e[2]))
			_warte = 0.16 * t
		"tisch":
			_karte_brett(int(e[1]))
			_warte = 0.4 * t
		"zug":
			var i := int(e[1])
			_zeile[i] = _zug_text(String(e[2]), int(e[3]))
			if String(e[2]) == "passen":
				_karten_einziehen(i)
			elif int(e[3]) > 0:
				_chips_setzen(i)
				Effekte.klang_bei(bunker, Klang.saal("chip"), global_transform * _platz_ort(i), -8.0, _los.randf_range(0.9, 1.1))
			_warte = 0.45 * t
		"tausch":
			_karten_tauschen(int(e[1]), e[2])
			_warte = 0.35 * t
		"einsammeln":
			_einsammeln()
			_warte = 0.35 * t
		"rake":
			geber.greifen(global_transform * TOPF, 1, 0.5 * t)
			_warte = 0.3 * t
		"zeigen":
			_aufdecken(int(e[1]))
			_warte = 0.45 * t
		"gewinn":
			var i := int(e[1])
			var w := int(e[3])
			_zeile[i] = Sprache.t("gewinnt %d") % int(e[2]) + (("  ·  " + Poker.kategorie_name(w)) if w > 0 else "")
			_topf_zu(i)
			Effekte.klang_bei(bunker, Klang.saal("gewinn" if is_instance_valid(spieler_an[i]) else "chip"), global_transform * _platz_ort(i), -6.0)
			_warte = 1.3 * t
		"ende":
			_hand_ende()
	_schilder_neu()
	if pult and pult.visible:
		pult.neu()


func _zug_text(art: String, chips: int) -> String:
	match art:
		"passen":
			return Sprache.t("passt")
		"schieben":
			return Sprache.t("schiebt")
		"mitgehen":
			return Sprache.t("geht mit %d") % chips
		"erhoehen":
			return Sprache.t("erhöht %d") % chips
		"alles":
			return Sprache.t("alles drin")
	return ""


## Hand vorbei: Pleite-Gäste stehen auf, Preise der Haustische, Spieler ohne Chips stehen auf.
func _hand_ende() -> void:
	_pause = PAUSE_HAND * _tempo()
	hand_fertig.emit()
	for i: int in menschen():
		if int(runde.sitze[i].chips) <= 0:
			aufstehen(i, Sprache.t("Pleite"))
	if not offen:
		return
	var pleite := 0
	for i in Poker.SITZE:
		if gaeste[i] != null and int(runde.sitze[i].chips) <= 0:
			pleite += 1
	var gaeste_drin := 0
	for i in Poker.SITZE:
		if gaeste[i] != null and int(runde.sitze[i].chips) > 0:
			gaeste_drin += 1
	if ist_haustisch() and gaeste_drin == 0:
		for i: int in menschen():
			_preis_vergeben(spieler_an[i])
	# Pleite-Gäste stehen auf; am freien Tisch (und nach dem Preis) setzt sich ein neuer hin
	for i in Poker.SITZE:
		if gaeste[i] != null and int(runde.sitze[i].chips) <= 0:
			runde.aufstehen(i)
			_gast_weg(i)
			for n: Node3D in _karten[i]:
				n.queue_free()
			_karten[i] = []
	var nachschub := not ist_haustisch() or gaeste_drin == 0
	if nachschub:
		for i in Poker.SITZE:
			if gaeste[i] == null and not is_instance_valid(spieler_an[i]):
				_gast_setzen(i)
				runde.setzen(i, gaeste[i].get_meta("name"), int(regeln.buyin) * Poker.CHIPS_JE_KRISTALL, false)
	if letzte:
		_alle_auszahlen()
	_stapel_neu()


func _preis_vergeben(sp: Spieler) -> void:
	var art := String(regeln.art)
	var schluessel := "%s:%d" % [art, sp.get_instance_id()]
	if preise.has(schluessel):
		bunker.hud.ansage(Sprache.t("Tisch leer gespielt · der Preis ist schon vergeben"), Color(0.95, 0.8, 0.45))
		return
	preise[schluessel] = true
	var h: Dictionary = Poker.HAUSTISCHE[art]
	preis.emit(sp, String(h.preis))
	match String(h.preis):
		"gabe":
			if sp == bunker.spieler:
				_pult().gabe_waehlen()
		"stufe":
			_stufe(sp)
		"sonder":
			_sonder(sp)


## Lohntüte: Gabe i (Handgriffe.GABEN) um Poker.GABE_FAKTOR stärker, bis zum Ende der Partie.
func gabe_geben(sp: Spieler, i: int) -> void:
	var f := Poker.GABE_FAKTOR
	match i:
		0: sp.schaden_faktor *= 1.0 + 0.08 * f
		1: sp.sprint_faktor *= 1.0 + 0.09 * f
		2: sp.sicht_faktor *= 1.0 - 0.12 * f
		3: sp.gesundheit.rate += 2.0 * f
		4: sp.kopfschuss_faktor *= 1.0 + 0.15 * f
		5:
			sp.gesundheit.maximum += roundf(15.0 * f)
			sp.gesundheit.wert = minf(sp.gesundheit.wert + roundf(15.0 * f), sp.gesundheit.maximum)
	bunker.hud.ansage(Sprache.t("Lohntüte · %s") % Sprache.t(Poker.LOHNTUETE[i]), Color(0.95, 0.8, 0.45))


## Steigerrunde: eine Stufe der Waffenleiter für die Waffe in der Hand, höchstens bis Poker.STUFE_BIS.
func _stufe(sp: Spieler) -> void:
	var w := sp.waffe
	if w == null or w.stufe >= Poker.STUFE_BIS:
		bunker.schicht.kristall_nehmen(int(Poker.HAUSTISCHE.steigerrunde.buyin))
		bunker.hud.ansage(Sprache.t("Steigerrunde · die Waffe ist schon oben: Kristalle statt Stufe"), Color(0.95, 0.8, 0.45))
		return
	var arten := Resonanz.ARTEN.keys()
	var neu := Chor.sender_resonanz(w.resonanz, w.stufe, String(arten[_los.randi() % arten.size()]))
	if not neu.is_empty():
		w.stufe_setzen(String(neu[0]), mini(int(neu[1]), Poker.STUFE_BIS))
	bunker.hud.ansage(Sprache.t("Steigerrunde · %s") % w.anzeige_name(), Resonanz.farbe_von(w.resonanz))


## Direktorentisch: Sonderwaffe von der Wand (Wespe, sonst Schlagwetter) und der Direktorenlack.
func _sonder(sp: Spieler) -> void:
	var name_: String = Poker.SONDER[0]
	for s: String in Poker.SONDER:
		name_ = s
		if s not in sp.arsenal.namen():
			break
	var w := sp.arsenal.geben(Arsenal.daten(name_), false)
	if w and spieler_an.has(sp):
		w.visible = false   # sitzt noch am Tisch
	Steuerung.herausforderungen.eintragen("saal_direktor", 1)
	bunker.hud.ansage(Sprache.t("Direktorentisch · %s und der Direktorenlack") % (w.anzeige_name() if w else name_), Color(1.0, 0.8, 0.3))


func _pult() -> Pokerpult:
	if pult == null:
		pult = Pokerpult.new()
		bunker.add_child(pult)
		pult.einrichten(bunker)
	return pult


# --- Karten und Chips ------------------------------------------------------------------------------------------------

## Eine Spielkarte (Modell saal_karte), die Bildseite (+y) aus dem Kartenbild.
func _karte(karte: int) -> Node3D:
	var n := Node3D.new()
	n.add_child(Requisit.teil("saal_karte", {}, ebene))
	var bild := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.0606, 0.0852)
	q.orientation = PlaneMesh.FACE_Y
	bild.mesh = q
	var m := Kartenbild.von(bunker).material(karte)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	bild.material_override = m
	bild.layers = ebene
	bild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bild.position.y = 0.00105
	n.add_child(bild)
	n.set_meta("karte", karte)
	return n


func _karte_geben(i: int, karte: int) -> void:
	var mein: bool = is_instance_valid(spieler_an[i]) and spieler_an[i] == bunker.spieler
	var anzahl := (_karten[i] as Array).size()
	var n := _karte(karte)
	add_child(n)
	n.position = SCHLITTEN
	n.rotation = Vector3(0, 0, PI)   # verdeckt
	var nr := anzahl
	var ziel := _platz_ort(i) + _seitlich(i) * (float(nr) - 0.5 * float(_karten_je_hand() - 1)) * 0.05 + Vector3(0, 0.002 + 0.0012 * nr, 0)
	var gier: float = atan2(-Saalplan.SITZE[i].x, -Saalplan.SITZE[i].z) + _los.randf_range(-0.12, 0.12)
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "position", ziel, 0.28 * _tempo()).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "rotation", Vector3(0, gier, PI), 0.28 * _tempo())
	geber.greifen(global_transform * ziel, 0 if Saalplan.SITZE[i].x < 0 else 1, 0.3 * _tempo())
	Effekte.klang_bei(bunker, Klang.saal("karte"), global_transform * ziel, -12.0, _los.randf_range(0.9, 1.15))
	(_karten[i] as Array).append(n)
	if mein:
		n.visible = false   # liegt in der Hand
		_hand_neu()


func _karten_je_hand() -> int:
	return 2 if runde == null or runde.holdem() else 5


func _karte_brett(karte: int) -> void:
	var n := _karte(karte)
	add_child(n)
	n.position = SCHLITTEN
	n.rotation = Vector3(0, 0, PI)
	n.scale = Vector3.ONE * BRETT_GROESSE
	var ziel := Vector3(-0.22 + 0.11 * _brett.size(), FILZ_Y + 0.002, BRETT_Z)
	var tw := n.create_tween()
	tw.tween_property(n, "position", ziel + Vector3(0, 0.03, 0), 0.25 * _tempo()).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(n, "rotation", Vector3(0, PI, 0), 0.18 * _tempo())
	tw.tween_property(n, "position", ziel, 0.08 * _tempo())
	geber.greifen(global_transform * ziel, 0, 0.35 * _tempo())
	Effekte.klang_bei(bunker, Klang.saal("karte"), global_transform * ziel, -10.0)
	_brett.append(n)


func _karten_einziehen(i: int) -> void:
	for n: Node3D in _karten[i]:
		var tw := n.create_tween()
		n.visible = true
		tw.tween_property(n, "position", SCHLITTEN + Vector3(0.1, -0.08, 0.1), 0.3 * _tempo())
		tw.tween_callback(n.queue_free)
	_karten[i] = []
	if is_instance_valid(spieler_an[i]) and spieler_an[i] == bunker.spieler:
		_hand_weg()


func _karten_tauschen(i: int, stellen: Array) -> void:
	var alt: Array = _karten[i]
	var neu: Array = []
	for j in alt.size():
		var n: Node3D = alt[j]
		if j in stellen:
			n.visible = true
			var tw := n.create_tween()
			tw.tween_property(n, "position", SCHLITTEN + Vector3(0.1, -0.08, 0.1), 0.3 * _tempo())
			tw.tween_callback(n.queue_free)
		else:
			neu.append(n)
	_karten[i] = neu
	if is_instance_valid(spieler_an[i]) and spieler_an[i] == bunker.spieler:
		_hand_neu()


func _aufdecken(i: int) -> void:
	var karten: Array = runde.sitze[i].karten
	for n: Node3D in _karten[i]:
		n.queue_free()
	_karten[i] = []
	for j in karten.size():
		var n := _karte(int(karten[j]))
		add_child(n)
		var ziel := _platz_ort(i) + _seitlich(i) * (float(j) - 0.5 * float(karten.size() - 1)) * 0.068 + Vector3(0, 0.003, 0)
		n.position = ziel
		n.rotation = Vector3(0, atan2(-Saalplan.SITZE[i].x, -Saalplan.SITZE[i].z) + PI, 0)
		(_karten[i] as Array).append(n)
	if is_instance_valid(spieler_an[i]) and spieler_an[i] == bunker.spieler:
		_hand_weg()


func _alles_abraeumen() -> void:
	for i in Poker.SITZE:
		for n: Node3D in _karten[i]:
			n.queue_free()
		_karten[i] = []
	for n in _brett:
		n.queue_free()
	_brett.clear()
	_hand_weg()
	for es in _einsatz:
		_chips_bauen(es, 0)
	if _topf:
		_chips_bauen(_topf, 0)


## Die eigenen Karten in der Hand (an der Kamera, leicht aufgefächert).
func _hand_neu() -> void:
	_hand_weg()
	var sp := bunker.spieler
	var i := _mein_platz()
	if i < 0 or not is_instance_valid(sp):
		return
	var karten: Array = runde.sitze[i].karten
	var markiert: Array = pult.tausch if pult else []
	for j in karten.size():
		var n := _karte(int(karten[j]))
		sp.kamera.add_child(n)
		var mitte := float(j) - 0.5 * float(karten.size() - 1)
		# über dem Pult, leicht rechts: wie in der Hand gehalten, aufgefächert
		n.position = Vector3(0.085 + mitte * 0.036, -0.068 + (0.02 if j in markiert else 0.0) - absf(mitte) * 0.004, -0.3 + j * 0.001)
		n.rotation = Vector3(PI / 2.0 - 0.22, 0, -mitte * 0.14)
		n.scale = Vector3.ONE * 0.8
		_hand_hell(n)
		_hand.append(n)


## An der Kamera fällt kein Tischlicht auf die Karten: Bildseite und Rand ohne Schattierung, etwas gedämpft.
func _hand_hell(n: Node3D) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var alt := m.material_override as StandardMaterial3D
		if alt:
			var hell := alt.duplicate() as StandardMaterial3D
			hell.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			hell.albedo_color = Color(0.78, 0.76, 0.72)
			m.material_override = hell
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _hand_weg() -> void:
	for n in _hand:
		if is_instance_valid(n):
			n.queue_free()
	_hand.clear()


## Chips als Türmchen aus Kristallchips (100, 25, 5, 1) unter einem Knoten.
func _chips_bauen(halter: Node3D, chips: int) -> void:
	for k in halter.get_children():
		halter.remove_child(k)
		k.queue_free()
	var rest := chips
	var turm := 0
	for wert: int in CHIP_WERTE:
		var n := mini(rest / wert, 12)
		rest -= n * wert
		if n <= 0:
			continue
		for c in n:
			var chip := Requisit.teil("saal_chip", {"kristall-chip": CHIP_FARBEN[wert] as Color}, ebene)
			halter.add_child(chip)
			chip.position = Vector3((turm % 3) * 0.045 - 0.045, c * 0.0072, (turm / 3) * 0.045)
			chip.rotation.y = c * 0.6 + turm
		turm += 1


func _stapel_neu() -> void:
	for i in Poker.SITZE:
		var c := 0
		if runde and (runde.sitze[i].dabei as bool):
			c = int(runde.sitze[i].chips)
		_chips_bauen(_stapel[i], c)


func _chips_setzen(i: int) -> void:
	_chips_bauen(_einsatz[i], int(runde.sitze[i].einsatz) if runde.laeuft() else 0)
	_chips_bauen(_stapel[i], int(runde.sitze[i].chips))


func _einsammeln() -> void:
	for i in Poker.SITZE:
		_chips_bauen(_einsatz[i], 0)
	_chips_bauen(_topf, runde.topf())
	geber.greifen(global_transform * TOPF, 1, 0.4 * _tempo())
	Effekte.klang_bei(bunker, Klang.saal("chip"), global_transform * TOPF, -6.0)


func _topf_zu(i: int) -> void:
	for es in _einsatz:
		_chips_bauen(es, 0)
	_chips_bauen(_topf, 0)
	_chips_bauen(_stapel[i], int(runde.sitze[i].chips))


func _schilder_neu() -> void:
	for i in Poker.SITZE:
		var l := _schilder[i]
		var drin: bool = runde != null and (runde.sitze[i].dabei as bool)
		if not drin or (is_instance_valid(spieler_an[i]) and spieler_an[i] == bunker.spieler):
			l.text = ""   # das eigene Schild stünde vor den Augen: das Pult zeigt alles
			continue
		var name_ := String(runde.sitze[i].name)
		var zeile := "%s  ·  %d" % [name_, int(runde.sitze[i].chips)]
		if _zeile[i] != "":
			zeile += "\n" + _zeile[i]
		if runde.laeuft() and runde.am_zug == i and _schlange.is_empty():
			zeile = "▶ " + zeile
		l.text = zeile
		l.modulate = Color(0.75, 1.0, 0.8) if is_instance_valid(spieler_an[i]) else Color(0.95, 0.85, 0.62)
