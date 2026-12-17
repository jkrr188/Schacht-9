class_name Rohrpost
extends Node3D
## Teilt eine Kapsel zwischen den erreichbaren Stationen eines Bunkers. Nach drei bis fünf Zügen ist die Leitung
## gestört, sofern ein anderer offener Bereich eine Station hat: Statt einer Waffe kommt Dampf, die Punkte gibt es
## zurück, und die Kapsel zieht dorthin um. Mit NAHKAMPF_CHANCE kommt statt einer Schusswaffe eine Nahkampfwaffe (V),
## ganz selten die Stimmgabel.

const PREIS := 750
const SONDER_CHANCE := 0.18
const NAHKAMPF_CHANCE := 0.2   ## so oft liefert die Kapsel eine Nahkampfwaffe …
const GABEL_CHANCE := 0.04     ## … und so oft davon (unter dem Wurf) die Stimmgabel
const STOERUNG_DAUER := 2.6    ## so lange zischt und blinkt die gestörte Station, bevor die Kapsel umzieht

var bunker: Bunker
var stationen: Array[RohrpostStation] = []
var aktiv := 0
var zuege := 0
var bleibt := 4
var angebot := ""
var sonder_chance := SONDER_CHANCE   ## Skilltree (Glückskapsel) erhöht sie
var _lauf: Tween
var _zufall := RandomNumberGenerator.new()


## Stationen in der Zechenkolonie: Bereich, Raum, Wand, Meter entlang der Wand (wie oben).
const KOLONIE := [
	[BunkerPlan.LOHNHALLE, "strasse", "n", 8.4],
	[BunkerPlan.LEITSTAND, "platz", "s", 31.5],
	[BunkerPlan.ARCHIV, "kneipe", "w", 2.0],
	[BunkerPlan.FUNK, "lichtspiele", "o", 14.0],
]


func aufstellen(b: Bunker) -> void:
	bunker = b
	_zufall.randomize()
	bleibt = _zufall.randi_range(3, 5)
	# Bereich, Raum, Wand (n/s/w/o), Meter entlang der Wand (ab West bzw. Nord): Die Station steht 0,3 m vor der Wand.
	var liste: Array = [
		[BunkerPlan.EINGANG, "eingang", "w", 11.6],
		[BunkerPlan.BRECHER, "brecherhalle", "n", 15.9],
		[BunkerPlan.STIMMLABOR, "stimmlabor", "s", 12.6],
		[BunkerPlan.TURBINE, "turbinenhalle", "o", 15.4],
		[BunkerPlan.WERKSTATT, "ruestkammer", "w", 12.0],
		[BunkerPlan.LEITSTAND, "leitstand", "o", 4.2],   # mittlere Etage
		[BunkerPlan.KAUE, "kaue", "n", 20.6],
	]
	if BunkerPlan.kolonie:   # Zechenkolonie (kolonie/kolonieplan.gd)
		liste = KOLONIE
	for eintrag: Array in liste:
		var raum := BunkerPlan.raum(eintrag[1])
		var r: Rect2 = raum.rechteck
		var t: float = eintrag[3]
		var blick: Vector3 = {"n": Vector3.BACK, "s": Vector3.FORWARD, "w": Vector3.RIGHT, "o": Vector3.LEFT}[eintrag[2]]
		var ort: Vector3 = {"n": Vector3(r.position.x + t, 0, r.position.y), "s": Vector3(r.position.x + t, 0, r.end.y),
			"w": Vector3(r.position.x, 0, r.position.y + t), "o": Vector3(r.end.x, 0, r.position.y + t)}[eintrag[2]]
		var station := RohrpostStation.new()
		station.position = ort + blick * 0.3 + Vector3(0, float(raum.y), 0)
		add_child(station)
		station.aufstellen(self, eintrag[0], blick)
		stationen.append(station)
	_anzeigen()


static func ziehen(chance: float, index: int, schwelle := SONDER_CHANCE) -> String:
	var pool := Arsenal.ROHRPOST if chance < schwelle else Arsenal.ALLE
	return pool[posmod(index, pool.size())]


## Nahkampfwaffe für die Kapsel bei einem Wurf von 0..1, sonst "" (dann kommt eine Schusswaffe).
static func nahkampf_ziehen(wurf: float, index: int) -> String:
	if wurf >= NAHKAMPF_CHANCE:
		return ""
	if wurf < GABEL_CHANCE:
		return "stimmgabel"
	return Nahkampf.ROHRPOST[posmod(index, Nahkampf.ROHRPOST.size())]


## Anzeigename einer Lieferung (Schuss- oder Nahkampfwaffe).
static func name_von(kennung: String) -> String:
	return Nahkampf.laden(kennung).name if kennung in Nahkampf.ALLE else Arsenal.daten(kennung).name


## Würfelt eine Lieferung: meist eine Schusswaffe, manchmal eine Nahkampfwaffe.
func _wuerfeln() -> String:
	var hieb := nahkampf_ziehen(_zufall.randf(), _zufall.randi())
	return hieb if hieb != "" else ziehen(_zufall.randf(), _zufall.randi(), sonder_chance)


func ordern() -> void:
	var station := stationen[aktiv]
	var wahl := _wuerfeln()
	zuege += 1
	var gestoert := zuege >= bleibt and not _ausweichen().is_empty()
	_lauf = create_tween()
	for i in 7:
		_lauf.tween_callback(station.vorschau.bind(_wuerfeln()))
		_lauf.tween_interval(0.06 + i * 0.023)
	if gestoert:
		_lauf.tween_callback(_stoerung)
		_lauf.tween_interval(STOERUNG_DAUER)
		_lauf.tween_callback(_abschliessen)
		return
	_lauf.tween_callback(func():
		angebot = wahl
		_anzeigen()
		station.lieferung_zeigen(wahl))
	_lauf.tween_interval(10.0)
	_lauf.tween_callback(_abschliessen)


func nehmen(sp: Spieler) -> void:
	if angebot == "":
		return
	_lauf.kill()
	var hinweis := ""   # Stufen der Waffenleiter bleiben für die abgegebene Waffenart gemerkt (Arsenal.gemerkt)
	if angebot in Nahkampf.ALLE:
		sp.nahkampf.geben(angebot, false)
	else:
		hinweis = sp.arsenal.tausch_hinweis(Arsenal.daten(angebot))
		sp.arsenal.geben(Arsenal.daten(angebot))
	Steuerung.melden(Sprache.t("Rohrpost · %s") % Sprache.t(name_von(angebot)) + ("" if hinweis == "" else " · " + hinweis))
	_abschliessen()


## Leitung gestört: die Punkte kommen zurück, die Station zischt und blinkt rot.
func _stoerung() -> void:
	bunker.konto.erstatten(PREIS)
	stationen[aktiv].stoerung_zeigen()
	Steuerung.melden(Sprache.t("Rohrpost gestört · %d Punkte zurück") % PREIS)


## Stationen in anderen offenen Bereichen, in die die Kapsel umziehen kann.
func _ausweichen() -> Array[int]:
	var moeglich: Array[int] = []
	for i in stationen.size():
		if i != aktiv and bunker.offen.get(stationen[i].bereich, false):
			moeglich.append(i)
	return moeglich


func _abschliessen() -> void:
	angebot = ""
	_lauf = null
	if zuege >= bleibt:
		var moeglich := _ausweichen()
		if moeglich.is_empty():
			zuege = 0   # kein anderer Bereich offen: weiter hier, später neu würfeln
		else:
			var alte := stationen[aktiv]
			Effekte.klang_bei(self, Klang.einstieg("rohr"), alte.global_position, -9.0)
			aktiv = moeglich[_zufall.randi_range(0, moeglich.size() - 1)]
			zuege = 0
			bleibt = _zufall.randi_range(3, 5)
			Steuerung.melden(Sprache.t("Rohrpost verlegt: %s") % Sprache.t(BunkerPlan.NAMEN[stationen[aktiv].bereich]))
	_anzeigen()


func _anzeigen() -> void:
	for i in stationen.size():
		var status := "AUSSER BETRIEB"
		if i == aktiv:
			status = "BEREIT" if angebot == "" else Sprache.t(name_von(angebot)).to_upper()
		stationen[i].status_anzeigen(status, i == aktiv)
