class_name Markkauf
extends Kaufpunkt
## Kaufpunkt an der Mark-Leiter des Anzuggerüsts: hebt den Anzug auf die nächste Stufe (Mark II bis V, Zahlen in
## Marks). Bezahlt wird mit Punkten (Konto), Rohkristallen aus dem Schichtwerk und für Mark V einem Bosskern; ohne
## Konto (freier Modus, Tests) ist alles frei. Man muss im Gerüst stehen: Die Werkzeugarme bauen den Ausbausatz an,
## erst nach der Show sitzt die Stufe (Anzugstation._mark_fertig).

var geruest: Anzuggeruest
var stufe := 2          ## die Stufe, die der Spieler als Nächstes bekäme
var kristalle := 0
var bosskerne := 0


func fuer(g: Anzuggeruest, punkte: Konto) -> Markkauf:
	geruest = g
	konto = punkte
	reichweite = 2.6
	return self


func vorbereiten(sp: Spieler) -> void:
	var mark := sp.anzug.mark if sp else 1
	stufe = mini(mark + 1, Marks.MAX)
	var k := Marks.kosten(stufe)
	kosten = int(k.punkte) if konto else 0
	kristalle = int(k.kristalle) if konto else 0
	bosskerne = int(k.bosskerne) if konto else 0
	if mark >= Marks.MAX:
		text = tr("Mark V · Der Anzug ist voll ausgebaut")
		kosten = 0
		return
	text = "%s · %s" % [Marks.titel(stufe), tr(BESCHREIBUNG[stufe])]
	if kristalle > 0:
		text += tr(" · %d Rohkristalle") % kristalle
	if bosskerne > 0:
		text += tr(" · 1 Bosskern")


const BESCHREIBUNG := ["", "", "Ausweichsprung, in der Luft noch einmal, Landen stampft",
	"Drohne fliegt mit, markiert und schießt", "Kuppel für alle, Zombies prallen ab", "Zeitlupe, blaues Feuer, Munition ohne Ende"]


func hindernis(sp: Spieler) -> String:
	vorbereiten(sp)
	if not aktiv or sp == null:
		return "-"
	var grund := Marks.hindernis(sp.anzug.mark)
	if grund != "":
		return grund
	if geruest and geruest.laeuft:
		return "Das Gerüst arbeitet"
	if geruest and not geruest.im_geruest(sp):
		return "Stell dich ins Gerüst"
	if konto and not konto.kann(kosten):
		return "Zu wenig Punkte"
	return kasse_fehlt()


## Was an Rohkristallen oder Bosskernen fehlt ("" = reicht).
func kasse_fehlt() -> String:
	var b := _bunker()
	if b == null:
		return ""
	if kristalle > 0 and b.schicht and b.schicht.kristalle < kristalle:
		return "Zu wenig Rohkristalle"
	if bosskerne > 0 and _kerne(b) < bosskerne:
		return "Bosskern fehlt"
	return ""


func benutzen(sp: Spieler) -> bool:
	if hindernis(sp) != "":
		return false
	if konto and not konto.ausgeben(kosten):
		return false
	var b := _bunker()
	if b:
		if kristalle > 0 and b.schicht:
			b.schicht.kristall_ausgeben(kristalle)
		if bosskerne > 0:
			b.nebenraeume.reliquien.kerne -= bosskerne
	benutzt.emit(sp)
	return true


func _bunker() -> Bunker:
	return get_tree().current_scene as Bunker if konto and is_inside_tree() else null


func _kerne(b: Bunker) -> int:
	return b.nebenraeume.reliquien.kerne if b.nebenraeume and b.nebenraeume.reliquien else 0
