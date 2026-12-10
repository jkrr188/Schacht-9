class_name Granatkiste
extends Kaufpunkt
## Kiste mit Granaten: art "hand" füllt die Handgranaten auf (Preis je fehlende), art "kern" gibt einen Resonanzkern.
## Resonanzkerne gibt es nur mit Strom (strom_da wie an der Resonanzkammer).

var art := "hand"
var strom_da: Callable   ## gibt true zurück, wenn Strom da ist; ungesetzt = immer


func _init(art_ := "hand") -> void:
	art = art_
	text = "Resonanzkern" if art == "kern" else "Handgranaten auffüllen"
	pruefung = _pruefen
	benutzt.connect(_geben)


func vorbereiten(sp: Spieler) -> void:
	if sp:
		kosten = sp.granaten.preis(art)


func _pruefen(sp: Spieler) -> String:
	if sp == null:
		return "-"
	if art == "kern" and strom_da.is_valid() and not strom_da.call():
		return "Kein Strom"
	if sp.granaten.voll(art):
		return "Resonanzkerne sind voll" if art == "kern" else "Granaten sind voll"
	return ""


func _geben(sp: Spieler) -> void:
	sp.granaten.auffuellen(art)
	Effekte.klang_bei(self, Klang.kaufen(), global_position, -4.0)
