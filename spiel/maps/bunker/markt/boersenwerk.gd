class_name Boersenwerk
extends Node
## Geschäfte der Tiefen Börse, die kein Menü brauchen (Zahlen in Boerse): Wechselstube, Bar, Übertaktung und das
## Kopfgeld für die nächste Welle. Hängt ohne Ort an der Map (schläft nicht mit der Halle), die Kaufpunkte und Modelle
## stellt Boersenbau auf. Gewürfelt wird mit `los` (Tests setzen den Wurf über `wurf_fest`).

signal uebertaktet(waffe: Waffe, geplatzt: bool)

var bunker: Bunker
var los := RandomNumberGenerator.new()
var wurf_fest := -1.0       ## ≥ 0: Tests und Fotos würfeln nicht
var gewechselt := 0         ## Kristalle aus der Wechselstube in dieser Partie (auch Rohrpost)
var glas := {}              ## der Drink, der gerade wirkt (Boerse.drink), leer = nüchtern
var glas_bis := -1          ## wirkt, bis die Welle nach dieser beginnt
var steckbrief := {}        ## angenommenes Kopfgeld (Boerse.KOPFGELD), leer = keins
var steckbrief_welle := -1  ## in dieser Welle zählt es
var erlegt := 0


func einrichten(b: Bunker) -> Boersenwerk:
	bunker = b
	name = "Boersenwerk"
	los.randomize()
	return self


## Die Regie gibt es erst nach dem Bau der Map (Nebenraeume.start).
func starten() -> void:
	bunker.regie.welle_beginnt.connect(_welle)
	bunker.regie.kill.connect(_kill)


func _wurf() -> float:
	return wurf_fest if wurf_fest >= 0.0 else los.randf()


func _kristalle() -> int:
	return int(bunker.schicht.kristalle) if bunker.schicht else 0


# --- Wechselstube ----------------------------------------------------------------------------------------------------

func wechselpreis() -> int:
	return Boerse.wechselpreis(gewechselt)


## Punkte gegen einen Rohkristall. false, wenn die Punkte nicht reichen.
func wechseln(_sp: Spieler = null) -> bool:
	var preis := wechselpreis()
	if bunker.schicht == null or not bunker.konto.ausgeben(preis):
		return false
	gewechselt += 1
	bunker.schicht.kristall_nehmen(1)
	bunker.hud.ansage(Sprache.t("Wechselstube · 1 Kristall für %d Punkte") % preis, Color(0.6, 0.95, 1.0))
	return true


# --- Bar -------------------------------------------------------------------------------------------------------------

## Warum es diesen Drink gerade nicht gibt ("" = geht).
func durst(id: String) -> String:
	if not Boerse.DRINKS.has(id):
		return "?"
	if not glas.is_empty():
		return Sprache.t("Du hast noch einen sitzen")
	if _kristalle() < int(Boerse.DRINKS[id].kristalle):
		return Sprache.t("Zu wenig Rohkristalle")
	return ""


## Einen Drink nehmen: wirkt sofort und bis zum Ende der nächsten Welle.
func trinken(sp: Spieler, id: String) -> bool:
	if durst(id) != "" or not bunker.schicht.kristall_ausgeben(int(Boerse.DRINKS[id].kristalle)):
		return false
	glas = Boerse.drink(id, _wurf())
	glas_bis = bunker.regie.welle + (0 if bunker.regie.laeuft and bunker.regie.welle > 0 else 1)
	_wirken(sp, false)
	bunker.hud.ansage("%s · %s" % [Sprache.t(String(glas.name)), Sprache.t(String(glas.zeile))], glas.get("farbe", Color.WHITE))
	Effekte.klang_bei(bunker, Kleinklang.glas(), sp.global_position, -10.0, 1.3)
	return true


func _wirken(sp: Spieler, zurueck: bool) -> void:
	if not is_instance_valid(sp):
		return
	for was: Array in [["tempo", "sprint_faktor"], ["schaden", "schaden_faktor"], ["nachladen", "nachlade_faktor"]]:
		if glas.has(was[0]):
			var f := float(glas[was[0]])
			sp.set(was[1], float(sp.get(was[1])) * (1.0 / f if zurueck else f))


func ausnuechtern() -> void:
	if glas.is_empty():
		return
	_wirken(bunker.spieler, true)
	glas = {}
	bunker.hud.ansage(Sprache.t("Der Drink lässt nach"), Color(0.7, 0.7, 0.65))


# --- Übertaktung -----------------------------------------------------------------------------------------------------

## Warum die Presse diese Waffe nicht nimmt ("" = geht).
func presse_hindernis(w: Waffe) -> String:
	if w == null or w.relikt != "":
		return Sprache.t("Die Presse nimmt nur gestimmte Waffen")
	if w.stufe < Waffenleiter.STUFEN:
		return Sprache.t("Erst ab Stufe X")
	if w.uebertakt >= Boerse.uebertakt_max():
		return Sprache.t("Mehr hält kein Stahl aus")
	if _kristalle() < Boerse.uebertakt_kristalle(w.uebertakt):
		return Sprache.t("Zu wenig Rohkristalle")
	return ""


## Die Waffe in der Hand eine Stufe über X treiben. true = gehalten, false = geplatzt oder nicht möglich.
func uebertakten(sp: Spieler) -> bool:
	var w := sp.waffe
	if presse_hindernis(w) != "" or not bunker.schicht.kristall_ausgeben(Boerse.uebertakt_kristalle(w.uebertakt)):
		return false
	var geplatzt := Boerse.platzt(w.uebertakt, _wurf())
	if geplatzt:
		w.stufe_setzen(w.resonanz, Boerse.UEBERTAKT_FALL)
		bunker.hud.ansage(Sprache.t("Geplatzt! Zurück auf Stufe %s") % Waffenleiter.roemisch(Boerse.UEBERTAKT_FALL), Color(1.0, 0.3, 0.2))
		Tarnung.laerm(get_tree(), sp.global_position, 30.0)
	else:
		w.uebertakt_setzen(w.uebertakt + 1)
		bunker.hud.ansage(Sprache.t("Übertaktet · Stufe %s") % Boerse.UEBERTAKT_ROEMISCH[w.uebertakt], Color(1.0, 0.8, 0.3))
	uebertaktet.emit(w, geplatzt)
	return not geplatzt


# --- Kopfgeld --------------------------------------------------------------------------------------------------------

## Der Steckbrief, der gerade aushängt (gilt für die nächste Welle).
func aushang() -> Dictionary:
	return Boerse.kopfgeld(bunker.regie.welle + 1 if bunker.regie else 1)


func kopfgeld_hindernis() -> String:
	if not steckbrief.is_empty():
		return Sprache.t("Kopfgeld läuft · %d / %d") % [erlegt, int(steckbrief.ziel)]
	if _kristalle() < Boerse.KOPFGELD_PFAND:
		return Sprache.t("Zu wenig Rohkristalle")
	return ""


func kopfgeld_annehmen(_sp: Spieler = null) -> bool:
	if kopfgeld_hindernis() != "" or not bunker.schicht.kristall_ausgeben(Boerse.KOPFGELD_PFAND):
		return false
	steckbrief = aushang()
	steckbrief_welle = bunker.regie.welle + 1
	erlegt = 0
	bunker.hud.ansage("%s · %s" % [Sprache.t("Kopfgeld"), Sprache.t(String(steckbrief.zeile)) % int(steckbrief.ziel)], Color(0.95, 0.85, 0.6))
	return true


func _zaehlt(z: Zombie, zone: StringName) -> bool:
	match String(steckbrief.id):
		"kopf":
			return zone == &"kopf"
		"spezial":
			return not z.spezial.is_empty()
		"nah":
			return is_instance_valid(Nahkampf.schlaegt)
	return false


func _kill(z: Zombie, zone: StringName) -> void:
	if steckbrief.is_empty() or bunker.regie.welle != steckbrief_welle or not _zaehlt(z, zone):
		return
	erlegt += 1
	if erlegt < int(steckbrief.ziel):
		return
	var lohn := Boerse.kopfgeld_lohn(steckbrief_welle) + Boerse.KOPFGELD_PFAND
	bunker.schicht.kristall_nehmen(lohn)
	bunker.hud.ansage(Sprache.t("Kopfgeld kassiert · +%d Kristalle") % lohn, Color(0.95, 0.85, 0.6))
	steckbrief = {}


func _welle(n: int) -> void:
	if not glas.is_empty() and n > glas_bis:
		ausnuechtern()
	if not steckbrief.is_empty() and n > steckbrief_welle:
		steckbrief = {}
		bunker.hud.ansage(Sprache.t("Kopfgeld verfallen · Pfand ist weg"), Color(0.8, 0.5, 0.4))
