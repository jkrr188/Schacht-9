class_name Lohnbuchhalter
extends Node
## Lohnbuchhalter (Zeche, mittlere Etage): ein hagerer Angestellter mit Ärmelschonern und der Geldkassette der
## Lohnhalle. Jeder Treffer, den er landet, ist ein Lohnabzug: Er zieht Punkte ab (Verwaltung.lohnabzug), steckt sie
## in die Kassette und läuft damit weg, blind und taub für ein paar Sekunden. Wer ihn erwischt, bekommt den Lohn mit
## Zuschlag zurück (Verwaltung.LOHN_ZURUECK); wer die Kassette (Schwachstelle „kasse“) zerschießt, bekommt sofort das
## Abgezogene zurück, und er kann nichts mehr abziehen.

const GOLD := Color(1.0, 0.82, 0.35)

var zombie: Zombie
var kasse := 0                     ## so viele Punkte trägt er gerade
var abgezogen := 0                 ## so oft hat er schon abgezogen
var flieht := false
var hat_kasse := true

var _flucht := 0.0
var _davor := {}
var _ziel: Spieler


func _ready() -> void:
	zombie = get_parent() as Zombie
	if zombie == null:
		return
	zombie.gestorben.connect(_gestorben)
	_aufbauen.call_deferred()


func _aufbauen() -> void:
	var k := kassette()
	if k:
		k.zerstoert.connect(_kasse_kaputt)
	_anschliessen()


func kassette() -> Schwachstelle:
	return zombie._figur.schwachstellen.get("kasse") if is_instance_valid(zombie._figur) else null


## Hört auf Treffer am Ziel: ein Treffer aus seiner Faust ist ein Lohnabzug.
func _anschliessen() -> void:
	if _ziel != null and is_instance_valid(_ziel) and _ziel.verletzt.is_connected(_ziel_verletzt):
		_ziel.verletzt.disconnect(_ziel_verletzt)
	_ziel = zombie.ziel
	if _ziel != null and is_instance_valid(_ziel):
		_ziel.verletzt.connect(_ziel_verletzt)


func _konto() -> Konto:
	var welt := zombie.get_parent()
	return welt.get("konto") as Konto if welt != null else null


func _ziel_verletzt(_menge: float, von: Vector3) -> void:
	if zombie.ist_tot() or not hat_kasse or von.distance_to(zombie.global_position) > 0.05:
		return
	abziehen()


## Lohnabzug: Punkte in die Kassette, dann weg damit. Gibt den Betrag zurück.
func abziehen() -> int:
	var konto := _konto()
	if konto == null:
		return 0
	var menge := Verwaltung.lohnabzug(konto.stand)
	if menge <= 0 or not konto.ausgeben(menge):
		return 0
	kasse += menge
	abgezogen += 1
	var welt := zombie.get_parent()
	var ort := zombie.global_position + Vector3(0, 1.2 * zombie.groesse, 0)
	Effekte.klang_bei(welt, Klang.grusel("kasse"), ort, 2.0, 1.1)
	Effekte.splitter(welt, ort, Vector3.UP, GOLD, 8, 2.5)
	var hud: Hud = welt.get("hud") as Hud if welt != null else null
	if hud:
		hud.ansage(tr("Lohnabzug: −%d") % menge, Color(1.0, 0.45, 0.3))
	fliehen()
	return menge


## Läuft weg (sieht und hört dabei nichts), nach FLUCHT_DAUER jagt er wieder.
func fliehen() -> void:
	if flieht:
		_flucht = Verwaltung.FLUCHT_DAUER
		return
	flieht = true
	_flucht = Verwaltung.FLUCHT_DAUER
	_davor = {"sicht": zombie.sicht_faktor, "hoeren": zombie.hoer_faktor, "tempo": zombie.tempo}
	zombie.sicht_faktor = 0.0
	zombie.hoer_faktor = 0.0
	zombie.tempo *= Verwaltung.FLUCHT_TEMPO
	_weg_vom_ziel()


func _weg_vom_ziel() -> void:
	var weg := Vector3.BACK
	if is_instance_valid(zombie.ziel):
		weg = zombie.global_position - zombie.ziel.global_position
		weg.y = 0.0
	if weg.length() < 0.1:
		weg = Vector3.BACK
	var hin := zombie.global_position + weg.normalized() * Verwaltung.FLUCHT_WEITE
	var karte := zombie.get_world_3d().navigation_map
	if karte.is_valid():
		hin = NavigationServer3D.map_get_closest_point(karte, hin)
	zombie.suchen_bei(hin, 0, true, Zombie.Grund.VERLOREN)


func _physics_process(delta: float) -> void:
	if zombie == null or zombie.ist_tot():
		return
	if zombie.ziel != _ziel:
		_anschliessen()
	if not flieht:
		return
	_flucht -= delta
	if zombie.zustand != Zombie.Zustand.SUCHEN and _flucht > 0.5:
		_weg_vom_ziel()
	if _flucht <= 0.0:
		_fang_an()


func _fang_an() -> void:
	flieht = false
	zombie.sicht_faktor = float(_davor.get("sicht", 1.0))
	zombie.hoer_faktor = float(_davor.get("hoeren", 1.0))
	if not zombie.kriecht:
		zombie.tempo = float(_davor.get("tempo", zombie.tempo))
	zombie.entdecken(false)


## Kassette zerschossen: das Geld fliegt heraus, der Spieler bekommt das Abgezogene zurück.
func _kasse_kaputt(stelle: Schwachstelle) -> void:
	hat_kasse = false
	var welt := zombie.get_parent()
	Effekte.splitter(welt, stelle.global_position, Vector3.UP, GOLD, 22, 4.0)
	Effekte.klang_bei(welt, Klang.grusel("kasse"), stelle.global_position, 3.0, 0.8)
	Montur.abwerfen(stelle.stueck, welt, Vector3.UP * 1.5)
	_auszahlen(kasse)


func _gestorben(_z: Zombie, _zone: StringName) -> void:
	if _ziel != null and is_instance_valid(_ziel) and _ziel.verletzt.is_connected(_ziel_verletzt):
		_ziel.verletzt.disconnect(_ziel_verletzt)
	if kasse > 0:
		var welt := zombie.get_parent()
		Effekte.splitter(welt, zombie.global_position + Vector3(0, 1.0, 0), Vector3.UP, GOLD, 26, 4.5)
		Effekte.klang_bei(welt, Klang.grusel("kasse"), zombie.global_position + Vector3(0, 1.0, 0), 4.0, 1.0)
		_auszahlen(Verwaltung.lohn_zurueck(kasse))


## Gibt den Lohn zurück: das Abgezogene als Erstattung, der Zuschlag als verdiente Punkte.
func _auszahlen(menge: int) -> void:
	var konto := _konto()
	if konto == null or menge <= 0:
		return
	var zurueck := mini(kasse, menge)
	konto.erstatten(zurueck)
	konto.gutschrift(menge - zurueck)
	kasse = 0
	var hud: Hud = zombie.get_parent().get("hud") as Hud
	if hud:
		hud.ansage(tr("Lohn zurück: +%d") % menge, GOLD)
