class_name Resonanzwahl
extends Kaufpunkt
## Ein Kristall am Pult der Resonanzkammer: E lädt die Waffe in der Hand mit dieser Resonanz auf.
## Hat die Waffe sie schon, gibt es Stufe II; eine andere Resonanz beginnt wieder bei Stufe I.

var art := ""
var kammer: Resonanzkammer
var stufe := 1    ## was gerade angeboten wird (0 = schon höchste Stufe)


func fuer_resonanz(a: String, k: Resonanzkammer, punkte: Konto) -> Resonanzwahl:
	art = a
	kammer = k
	einrichten(Resonanz.name_von(a), Resonanz.preis(1) if punkte else 0, punkte, 2.0)
	pruefung = _pruefen
	benutzt.connect(func(sp: Spieler): kammer.aufladen(sp, sp.waffe.resonanz if sp.waffe.relikt != "" else art, stufe))
	return self


func vorbereiten(sp: Spieler) -> void:
	var w := sp.waffe if sp else null
	stufe = Resonanz.naechste_stufe(w.resonanz, w.resonanz_stufe, art) if w else 1
	if w and Waffe.SIEGEL.has(w.relikt):
		stufe = 2 if w.resonanz_stufe == 1 else 0
		text = "%s · %s II" % [Sprache.t(w.relikt), Sprache.t(Waffe.SIEGEL[w.relikt])]
		kosten = Resonanz.preis(2) + 5000 if konto else 0
		return
	var name := Resonanz.name_von(art)
	if stufe >= Resonanz.STUFEN and w:
		# Stufe II nennt den Effekt, den sie freischaltet
		text = tr("%s %s für %s · %s") % [name, Resonanz.ROEMISCH[stufe], tr(w.daten.name), Resonanz.zwei_name(art)]
	elif stufe > 0:
		text = tr("%s %s für %s") % [name, Resonanz.ROEMISCH[stufe], tr(w.daten.name)] if w else name
	else:
		text = name
	kosten = Resonanz.preis(maxi(stufe, 1)) if konto else 0


func _pruefen(sp: Spieler) -> String:
	if sp == null or sp.waffe == null:
		return "Keine Waffe in der Hand"
	return kammer.hindernis_fuer(sp.waffe, stufe)
