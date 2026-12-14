class_name Resonanzwahl
extends Kaufpunkt
## Ein Kristall am Pult der Resonanzkammer: E hebt die Waffe in der Hand eine Stufe der Waffenleiter höher
## (magie/waffenleiter.gd). Ohne Resonanz stimmt der Kristall sie auf seine Resonanz (Stufe I); der Kristall ihrer
## eigenen Resonanz gibt die nächste Stufe bis X, ein anderer stimmt sie nur um (Stufe und Mutationen bleiben).
## Bezahlt wird mit Rohkristallen aus dem Schichtwerk, Stufe X kostet dazu einen Bosskern. Auf Stufe III, VI und IX
## wählt man zuerst eine Mutation (Mutationswahl), bezahlt wird erst mit der Wahl.
## Relikte behalten ihre zwei Stufen für Punkte. Ohne Konto (Schießstand, Testraum) ist alles frei.

var art := ""
var kammer: Resonanzkammer
var stufe := 1        ## was gerade angeboten wird (0 = schon höchste Stufe)
var kristalle := 0    ## was es in Rohkristallen kostet
var bosskerne := 0
var platz := -1       ## Platz der Mutation, die zu dieser Stufe gehört (-1 = keine)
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
	platz = -1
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
	platz = a.platz
	umstimmen = a.umstimmen
	if stufe <= 0:
		text = name
		return
	if umstimmen:
		text = tr("Auf %s umstimmen") % name
	elif platz >= 0:
		text = tr("%s %s für %s · %s") % [name, Waffenleiter.roemisch(stufe), tr(w.daten.name), tr("Mutation wählen")]
	elif stufe == Waffenleiter.AB_ENTFESSELT:
		# das Entfesseln nennt den Effekt, den es freischaltet
		text = tr("%s %s für %s · %s") % [name, Waffenleiter.roemisch(stufe), tr(w.daten.name), Resonanz.zwei_name(art)]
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
	var grund := kammer.hindernis_fuer(sp.waffe, stufe)
	if grund != "":
		return grund
	if Mutationswahl.offen != null:
		return "-"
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
	if platz < 0:
		if bezahlen():
			kammer.aufladen(sp, art, stufe)
		return
	# Mutation: erst wählen, dann zahlen. Schließt man das Menü, ist nichts bezahlt.
	var menue := Mutationswahl.new().zeigen(platz, stufe, Resonanz.farbe_von(art))
	menue.gewaehlt.connect(_mutation_gewaehlt.bind(weakref(sp), stufe))
	get_tree().current_scene.add_child(menue)


func _mutation_gewaehlt(mutation: String, ref: WeakRef, ziel: int) -> void:
	var sp := ref.get_ref() as Spieler
	if sp == null or sp.tot or sp.waffe == null:
		return
	vorbereiten(sp)
	if stufe != ziel or kammer.hindernis_fuer(sp.waffe, stufe) != "" or not bezahlen():
		return
	kammer.aufladen(sp, art, stufe, mutation)
