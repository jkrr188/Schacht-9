class_name Rohrpost
extends Node3D
## Teilt eine Kapsel zwischen den erreichbaren Stationen eines Bunkers. Nach drei bis fünf Zügen ist die Leitung
## gestört, sofern ein anderer offener Bereich eine Station hat: Statt einer Waffe kommt Dampf, die Punkte gibt es
## zurück, und die Kapsel zieht dorthin um.

const PREIS := 750
const SONDER_CHANCE := 0.18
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


func aufstellen(b: Bunker) -> void:
	bunker = b
	_zufall.randomize()
	bleibt = _zufall.randi_range(3, 5)
	# Bereich, Raum, Wand (n/s/w/o), Meter entlang der Wand (ab West bzw. Nord): Die Station steht 0,3 m vor der Wand.
	for eintrag: Array in [
		[BunkerPlan.EINGANG, "eingang", "w", 11.6],
		[BunkerPlan.LAGER, "lager", "n", 15.9],
		[BunkerPlan.LABOR, "labor", "w", 16.6],
		[BunkerPlan.GENERATOR, "generator", "n", 5.8],
		[BunkerPlan.WERKSTATT, "ruestkammer", "w", 12.0],
		[BunkerPlan.LEITSTAND, "leitstand", "o", 4.2],   # mittlere Etage
		[BunkerPlan.PUMPWERK, "pumpwerk", "n", 14.0],
	]:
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


func ordern() -> void:
	var station := stationen[aktiv]
	var wahl := ziehen(_zufall.randf(), _zufall.randi(), sonder_chance)
	zuege += 1
	var gestoert := zuege >= bleibt and not _ausweichen().is_empty()
	_lauf = create_tween()
	for i in 7:
		var vorschau := Arsenal.daten(ziehen(_zufall.randf(), _zufall.randi(), sonder_chance))
		_lauf.tween_callback(station.vorschau.bind(vorschau))
		_lauf.tween_interval(0.06 + i * 0.023)
	if gestoert:
		_lauf.tween_callback(_stoerung)
		_lauf.tween_interval(STOERUNG_DAUER)
		_lauf.tween_callback(_abschliessen)
		return
	_lauf.tween_callback(func():
		angebot = wahl
		_anzeigen()
		station.lieferung_zeigen(Arsenal.daten(wahl)))
	_lauf.tween_interval(10.0)
	_lauf.tween_callback(_abschliessen)


func nehmen(sp: Spieler) -> void:
	if angebot == "":
		return
	var daten := Arsenal.daten(angebot)
	_lauf.kill()
	sp.arsenal.geben(daten)
	Steuerung.melden(Sprache.t("Rohrpost · %s") % Sprache.t(daten.name))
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
			status = "BEREIT" if angebot == "" else Sprache.t(Arsenal.daten(angebot).name).to_upper()
		stationen[i].status_anzeigen(status, i == aktiv)
