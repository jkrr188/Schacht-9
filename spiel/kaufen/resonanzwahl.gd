class_name Resonanzwahl
extends Kaufpunkt
## Ein Kristall am Pult der Resonanzkammer: E hebt die Waffe in der Hand eine Stufe der Waffenleiter höher
## (magie/waffenleiter.gd). Ohne Resonanz stimmt der Kristall sie auf seine Resonanz (Stufe I); der Kristall ihrer
## eigenen Resonanz gibt die nächste Stufe bis X, ein anderer stimmt sie nur um (Stufe und Mutationen bleiben).
## Das Stimmwerk verkauft nur Stufe I bis III (Waffenleiter.STIMMWERK_BIS); IV bis X gibt es im Rüstwerk der Zeche
## (kaufen/ruestwerk.gd), die Mutationen dort am Mutationspult. Bezahlt wird mit Rohkristallen aus dem Schichtwerk.
## Relikte behalten ihre zwei Stufen für Punkte. Ohne Konto (Schießstand, Testraum) ist alles frei.

var art := ""
var kammer: Resonanzkammer
var stufe := 1        ## was gerade angeboten wird (0 = schon höchste Stufe)
var kristalle := 0    ## was es in Rohkristallen kostet
var bosskerne := 0
var im_ruestwerk := false   ## die nächste Stufe gibt es nur im Rüstwerk
var umstimmen := false


func fuer_resonanz(a: String, k: Resonanzkammer, punkte: Konto) -> Resonanzwahl:
	art = a
	kammer = k
	einrichten(Resonanz.name_von(a), 0, punkte, 2.0)
	pruefung = _pruefen
	benutzt.connect(_benutzt)
	return self


func vorbereiten(sp: Spieler) -> void:
	var w := sp.waffe if sp else null
	kosten = 0
	kristalle = 0
	bosskerne = 0
	im_ruestwerk = false
	umstimmen = false
	var name := Resonanz.name_von(art)
	if w == null:
		stufe = 1
		text = name
		return
	if Waffe.SIEGEL.has(w.relikt):
		stufe = 2 if w.resonanz_stufe == 1 else 0
		text = "%s · %s II" % [Sprache.t(w.relikt), Sprache.t(Waffe.SIEGEL[w.relikt])]
		kosten = Resonanz.preis(2) + 5000 if konto else 0
		return
	var a := Waffenleiter.angebot(w.resonanz, w.stufe, art)
	stufe = a.stufe
	umstimmen = a.umstimmen
	if stufe <= 0:
		text = name
		return
	if umstimmen:
		text = tr("Auf %s umstimmen") % name
	elif stufe > Waffenleiter.STIMMWERK_BIS:
		im_ruestwerk = true
		text = tr("%s %s · nur im Rüstwerk der Zeche") % [name, Waffenleiter.roemisch(stufe)]
		return
	elif a.platz >= 0:
		text = tr("%s %s für %s · %s") % [name, Waffenleiter.roemisch(stufe), tr(w.daten.name), tr("Mutation im Rüstwerk")]
	else:
		text = tr("%s %s für %s") % [name, Waffenleiter.roemisch(stufe), tr(w.daten.name)]
	if konto == null:
		return
	kristalle = a.kristalle
	bosskerne = 0 if umstimmen else Waffenleiter.bosskerne(stufe)
	text += tr(" · %d Rohkristalle") % kristalle
	if bosskerne > 0:
		text += tr(" · 1 Bosskern")


func _pruefen(sp: Spieler) -> String:
	if sp == null or sp.waffe == null:
		return "Keine Waffe in der Hand"
	if im_ruestwerk:
		return "Ab Stufe IV im Rüstwerk der Zeche"
	var grund := kammer.hindernis_fuer(sp.waffe, stufe)
	if grund != "":
		return grund
	return _kasse_fehlt()


## Was an Rohkristallen oder Bosskernen fehlt ("" = reicht).
func _kasse_fehlt() -> String:
	var b := _bunker()
	if b == null:
		return ""
	if kristalle > 0 and b.schicht and b.schicht.kristalle < kristalle:
		return "Zu wenig Rohkristalle"
	if bosskerne > 0 and _kerne(b) < bosskerne:
		return "Bosskern fehlt"
	return ""


## Zieht Rohkristalle und Bosskern ein. false, wenn es nicht reicht (dann ist nichts bezahlt).
func bezahlen() -> bool:
	if _kasse_fehlt() != "":
		return false
	var b := _bunker()
	if b == null:
		return true
	if kristalle > 0 and b.schicht and not b.schicht.kristall_ausgeben(kristalle):
		return false
	if bosskerne > 0:
		b.nebenraeume.reliquien.kerne -= bosskerne
	return true


func _bunker() -> Bunker:
	return get_tree().current_scene as Bunker if konto and is_inside_tree() else null


func _kerne(b: Bunker) -> int:
	return b.nebenraeume.reliquien.kerne if b.nebenraeume and b.nebenraeume.reliquien else 0


func _benutzt(sp: Spieler) -> void:
	var w := sp.waffe
	if Waffe.SIEGEL.has(w.relikt):
		kammer.aufladen(sp, w.resonanz, stufe)
		return
	if bezahlen():
		kammer.aufladen(sp, art, stufe)
