class_name Konto
extends RefCounted
## Punktekonto einer Partie: Punkte gibt es für Treffer und Kills (Kopfschüsse mehr),
## ausgegeben werden sie für Schotte, Munition und später Waffen und Upgrades.

signal geaendert(stand: int, aenderung: int)

const START := 500
## Im freien Modus (Godmode zum Ausprobieren) beginnt eine Wellen-Partie mit so vielen Punkten.
const START_FREI := 20000
const TREFFER := 10
const KILL := 60
const KILL_KOPF := 100
const KILL_GLIED := 50
const KILL_NAHKAMPF := 40      ## obendrauf für einen Kill im Nahkampf (V) …
const KILL_MEUCHELN := 100     ## … und für einen lautlosen von hinten

var stand := START
var verdient := 0   ## Summe aller Gutschriften (für die Statistik am Ende)
var ohne_punkte := false   ## Stellschraube: Treffer von Anlagen (Selbstschussanlage im Werk) bringen solange nichts
var faktor := 1.0          ## Stellschraube: Punkte je Treffer/Kill (Umbaukarten der Kolonie, modi/wellen/akte.gd)


## Startpunkte einer Wellen-Partie: im freien Modus reichlich zum Testen, im normalen Modus muss man haushalten.
static func startpunkte(frei: bool) -> int:
	return START_FREI if frei else START


## Punkte für einen Treffer; tödliche Treffer zählen als Kill statt als Treffer.
## nahkampf: 0 = Schuss, 1 = Schlag (Nahkampf.art_des_treffers), 2 = Meucheln.
static func wert(zone: StringName, toedlich: bool, nahkampf := 0) -> int:
	if not toedlich:
		return TREFFER
	var bonus: int = [0, KILL_NAHKAMPF, KILL_MEUCHELN][clampi(nahkampf, 0, 2)]
	match zone:
		&"kopf":
			return KILL_KOPF + bonus
		&"glied":
			return KILL_GLIED + bonus
	return KILL + bonus


func fuer_treffer(zone: StringName, toedlich: bool, nahkampf := 0) -> int:
	if ohne_punkte:
		return 0
	var menge := roundi(wert(zone, toedlich, nahkampf) * faktor)
	gutschrift(menge)
	return menge


func gutschrift(menge: int) -> void:
	if menge <= 0:
		return
	stand += menge
	verdient += menge
	geaendert.emit(stand, menge)


## Gibt Punkte zurück (z. B. bei einer Störung der Rohrpost); zählt nicht als verdient.
func erstatten(menge: int) -> void:
	if menge <= 0:
		return
	stand += menge
	geaendert.emit(stand, menge)


func kann(kosten: int) -> bool:
	return kosten >= 0 and stand >= kosten


## Bucht ab, wenn genug da ist. Gibt false zurück und ändert nichts, wenn nicht.
func ausgeben(kosten: int) -> bool:
	if not kann(kosten):
		return false
	if kosten > 0:
		stand -= kosten
		geaendert.emit(stand, -kosten)
	return true
