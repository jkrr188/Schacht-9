class_name Ruestkauf
extends Kaufpunkt
## Die Ablage des Rüstwerks: E legt die Waffe in der Hand in den Kreisel und hebt sie eine Stufe der Waffenleiter höher
## (IV bis X). Bezahlt wird mit Rohkristallen, Stufe X kostet dazu einen Bosskern. Die Waffe muss am Stimmwerk schon
## auf Stufe III gestimmt sein. Ohne Konto (Testraum) ist alles frei.

var werk: Ruestwerk
var stufe := 0        ## was gerade angeboten wird (0 = nichts)
var kristalle := 0
var bosskerne := 0


func fuer(r: Ruestwerk, punkte: Konto) -> Ruestkauf:
	werk = r
	einrichten("Rüstwerk", 0, punkte, 2.6)
	pruefung = _pruefen
	benutzt.connect(_benutzt)
	return self


func vorbereiten(sp: Spieler) -> void:
	var w := sp.waffe if sp else null
	stufe = 0
	kristalle = 0
	bosskerne = 0
	text = tr("Rüstwerk · Stufe IV bis X")
	if w == null or w.resonanz == "" or Waffe.SIEGEL.has(w.relikt) or w.stufe < Ruestwerk.AB_STUFE - 1 or w.stufe >= Waffenleiter.STUFEN:
		return
	stufe = w.stufe + 1
	text = tr("%s %s für %s") % [Resonanz.name_von(w.resonanz), Waffenleiter.roemisch(stufe), tr(w.daten.name)]
	if Resonanz.neu_auf(w.resonanz, stufe) != "":
		text += tr(" · neu: %s") % Resonanz.neu_auf(w.resonanz, stufe)   # V: zweiter Effekt, X: Krone
	if konto == null:
		return
	kristalle = Waffenleiter.kristalle(stufe)
	bosskerne = Waffenleiter.bosskerne(stufe)
	text += tr(" · %d Rohkristalle") % kristalle
	if bosskerne > 0:
		text += tr(" · 1 Bosskern")


func _pruefen(sp: Spieler) -> String:
	var grund := werk.hindernis_fuer(sp.waffe if sp else null)
	if grund != "":
		return grund
	return Ruestwerk.kasse(_bunker(), kristalle, bosskerne, true)


func _bunker() -> Bunker:
	return get_tree().current_scene as Bunker if konto and is_inside_tree() else null


func _benutzt(sp: Spieler) -> void:
	if Ruestwerk.kasse(_bunker(), kristalle, bosskerne) == "":
		werk.aufladen(sp, stufe)
