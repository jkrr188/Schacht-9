class_name Modulkauf
extends Kaufpunkt
## Eine Vitrine der Anzugstation. E baut das Modul in den Anzug des Spielers ein (Spieler.modul_einsetzen).
## Ohne Konto ist es umsonst. Steckt das Modul schon im Anzug und hat es einen Ausbau (Anzug.AUSBAU), wertet E es
## hier auf: Stufe 2 und 3 kosten Rohkristalle aus dem Schichtwerk statt Punkte.

var modul := ""
var station: Anzugstation
var preis := 0            ## Punkte für den Einbau
var kristalle := 0        ## Rohkristalle für die nächste Stufe (0 = es geht gerade um den Einbau)
var ausbau := false       ## der Spieler, der gerade schaut, hat das Modul schon: es geht um die nächste Stufe


func fuer_modul(id: String, punkte: Konto, s: Anzugstation) -> Modulkauf:
	modul = id
	station = s
	var daten: Array = Anzug.MODULE[id]
	preis = daten[1] if punkte else 0
	einrichten(daten[0], preis, punkte, 2.2)
	pruefung = _pruefen
	benutzt.connect(_gekauft)
	return self


## Der Text sagt, was das Modul tut und wie voll der Anzug ist, oder was die nächste Stufe bringt.
func vorbereiten(sp: Spieler) -> void:
	var daten: Array = Anzug.MODULE[modul]
	ausbau = sp != null and sp.anzug.hat(modul) and Anzug.AUSBAU.has(modul)
	kristalle = 0
	if not ausbau:
		kosten = preis
		text = tr("%s einbauen (%s) [%d/%d]") % [tr(daten[0]), tr(daten[2]), sp.anzug.belegt.size() if sp else 0, sp.anzug.plaetze if sp else Anzug.PLAETZE]
		return
	kosten = 0
	var jetzt := sp.anzug.stufe(modul)
	if jetzt >= Anzug.AUSBAU_MAX:
		text = tr("%s · voll ausgebaut") % tr(sp.anzug.ausbau_name(modul))
		return
	var ziel := jetzt + 1
	kristalle = int(Anzug.AUSBAU_KRISTALLE[ziel]) if konto else 0
	text = tr("Zu %s aufwerten (%s)") % [tr(sp.anzug.ausbau_name(modul, ziel)), tr(Anzug.AUSBAU_TEXT[modul][ziel - 1])]
	if kristalle > 0:
		text += tr(" · %d Rohkristalle") % kristalle


func _pruefen(sp: Spieler) -> String:
	if sp == null:
		return "-"
	if not ausbau:
		return sp.anzug.hindernis(modul)
	var grund := sp.anzug.ausbau_hindernis(modul)
	if grund != "":
		return grund
	var b := _bunker()
	if kristalle > 0 and b and b.schicht and b.schicht.kristalle < kristalle:
		return "Zu wenig Rohkristalle"
	return ""


func _gekauft(sp: Spieler) -> void:
	if ausbau:
		var b := _bunker()
		if kristalle > 0 and b and b.schicht:
			b.schicht.kristall_ausgeben(kristalle)
		if sp.anzug.aufwerten(modul):
			Steuerung.melden(tr("%s · Stufe %d") % [tr(sp.anzug.ausbau_name(modul)), sp.anzug.stufe(modul)])
		if station:
			station.aufgewertet(modul)
			station.verbinden(sp.anzug)
	else:
		if station:
			station.einbauen(modul)   # vor dem Einsetzen: der Greifer trägt das Modul erst zum Anzug
		sp.modul_einsetzen(modul)
		if station:
			station.verbinden(sp.anzug)
	if sp.technik and modul in ["panzerplatte", "injektor"]:
		sp.technik.schau_starten()   # was am Arm sitzt, betrachtet man kurz
	if is_inside_tree():
		Effekte.klang_bei(get_parent(), Klang.kaufen(), global_position, -4.0, 1.25 if ausbau else 1.0)
		Effekte.klang_bei(get_parent(), Klang.schlitten(), global_position, -8.0)


func _bunker() -> Bunker:
	return get_tree().current_scene as Bunker if konto and is_inside_tree() else null
