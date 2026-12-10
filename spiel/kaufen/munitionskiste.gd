class_name Munitionskiste
extends Kaufpunkt
## Munitionskiste im Bunker: füllt die Waffe in der Hand auf, gleich welche – auch Sonderwaffen aus der Rohrpost,
## für die es sonst keine Munition gibt. Teurer als die Munition an der Wand der Waffe (Aufschlag), dafür überall.

const AUFSCHLAG := 250        ## auf den halben Waffenpreis (so viel kostet Munition an der Wand)
const SONDER_PREIS := 1500    ## Sonderwaffen haben keinen Wandpreis


## Preis einer Füllung für diese Waffe.
static func preis_fuer(d: WaffenDaten) -> int:
	if d == null:
		return 0
	if d.art == "sonder" or d.preis <= 0:
		return SONDER_PREIS
	return d.preis / 2 + AUFSCHLAG


static func pruefen(sp: Spieler) -> String:
	if sp == null or sp.waffe == null:
		return "-"
	return "Munition ist voll" if sp.waffe.munition_voll() else ""


func _init() -> void:
	text = "Munitionskiste"
	pruefung = Munitionskiste.pruefen
	benutzt.connect(_auffuellen)


func vorbereiten(sp: Spieler) -> void:
	if sp and sp.waffe:
		kosten = preis_fuer(sp.waffe.daten)


func _auffuellen(sp: Spieler) -> void:
	sp.waffe.munition_auffuellen()
	Effekte.klang_bei(self, Klang.kaufen(), global_position, -4.0)
