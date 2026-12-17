class_name Toruhr
extends Node3D
## Tor-Uhr über dem Rolltor der Tiefen Börse (Zahlen in Boerse). Sie läuft in Spielzeit, solange der Spieler in der
## Halle steht und die Regie läuft; jede Welle zieht sie neu auf. Läuft sie ab, wirft Bajo den Spieler durch die
## Schleuse zur Hängebank hinaus (Nebenraeume._fahrt, der Druckstoß dort räumt nur die Ersten weg) und das Tor
## bleibt bis zur nächsten Welle zu (gesperrt()). Am Spieltisch im Saal (Platz.tisch) steht sie (Boerse.tor_rest).

var bunker: Bunker
var rest := Boerse.TOR_ZEIT
var zu_bis := -1            ## Tor bleibt zu, bis diese Welle beginnt
var _zeiger: MeshInstance3D
var _anzeige: Label3D
var _warn: StandardMaterial3D
var _puls := 0.0
var _am_tisch := false      ## saß der Spieler beim letzten Schritt an einem Spieltisch?


func bauen(b: Bunker, ebene: int) -> Toruhr:
	bunker = b
	name = "Toruhr"
	_warn = Stoffe.leucht(Color(1.0, 0.2, 0.08), 0.25).duplicate()
	var uhr := Requisit.teil("boerse_toruhr", {"leucht-warnung": _warn}, ebene)
	add_child(uhr)
	_zeiger = Requisit.teil("boerse_toruhr_zeiger", {}, ebene)
	_zeiger.position = Vector3(0, 0, 0.25)
	add_child(_zeiger)
	_anzeige = Label3D.new()
	_anzeige.font_size = 96
	_anzeige.pixel_size = 0.0023
	_anzeige.position = Vector3(0, 0.98, 0.07)
	_anzeige.layers = ebene
	_anzeige.shaded = false
	_anzeige.double_sided = false
	Schilder.gestalten(_anzeige, "druck", Color(1.0, 0.62, 0.2))
	add_child(_anzeige)
	_zeigen()
	return self


## Die Regie gibt es erst nach dem Bau der Map (Nebenraeume.start).
func starten() -> void:
	bunker.regie.welle_beginnt.connect(_welle)


func gesperrt() -> bool:
	return bunker.regie != null and zu_bis > bunker.regie.welle


func _welle(_n: int) -> void:
	rest = Boerse.TOR_ZEIT
	_zeigen()


func _physics_process(delta: float) -> void:
	var sp := bunker.spieler
	if not is_instance_valid(sp) or sp.tot or not bunker.nebenraeume._im_markt(sp.global_position):
		return
	var r := bunker.regie
	if r == null:
		return
	var am_tisch := sp.platz != null and is_instance_valid(sp.platz) and sp.platz.tisch
	var aufgestanden := _am_tisch and not am_tisch
	_am_tisch = am_tisch
	if r.laeuft and not r.endkampf:
		var vorher := rest
		rest = Boerse.tor_rest(rest, delta, am_tisch, aufgestanden)
		if aufgestanden and rest > vorher:
			vorher = rest   # keine Warnung für Sekunden, die eben erst dazukamen
		var w := Boerse.warnung(vorher, rest)
		if w > 0:
			bunker.hud.ansage(Sprache.t("Das Tor hält noch %d Sekunden") % w, Color(1.0, 0.62, 0.2))
			Effekte.klang_bei(bunker, Kleinklang.knack(), global_position, -2.0, 0.5)
	_puls += delta
	_zeigen()
	if rest <= 0.0 and r.laeuft:
		_rauswurf(sp)


func _zeigen() -> void:
	_zeiger.rotation.z = Boerse.zeiger(rest)
	_anzeige.text = Boerse.uhrtext(rest)
	var eilig := rest <= float(Boerse.TOR_WARNUNGEN[0])
	_warn.emission_energy_multiplier = (1.2 + 1.6 * absf(sin(_puls * (6.0 if rest <= 10.0 else 3.0)))) if eilig else 0.25


func _rauswurf(sp: Spieler) -> void:
	var n := bunker.nebenraeume
	zu_bis = bunker.regie.welle + 1
	if bunker.klub:
		bunker.klub.zu()
	if n.boerse and n.boerse.saal and n.boerse.saal.poker:
		n.boerse.saal.poker.letzte_hand()   # die Hand am Pokertisch läuft fertig, dann zahlt Bajo aus
	if n.boerse and n.boerse.saal and n.boerse.saal.bj_tisch:
		n.boerse.saal.bj_tisch.letzte_hand()   # ebenso die Runde am Blackjack-Tisch
	if sp.platz != null:
		return
	n._fahrt(sp, n.rueckweg)
	bunker.hud.ansage(Sprache.t("Das Tor ist auf. Bajo wirft dich raus."), Color(1.0, 0.35, 0.2))
