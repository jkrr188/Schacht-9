class_name Boerse
extends RefCounted
## Tiefe Börse: Zahlen und Regeln ohne Szene (Tests in tests/test_logik.gd, teste_boerse). Der Schwarzmarkt liegt im
## alten Wetterschacht über der Hängebank (maps/bunker/markt/boersenbau.gd).
##
## Tor-Uhr: Das Tor hält TOR_ZEIT Sekunden Spielzeit je Welle. Die Uhr läuft nur, solange jemand in der Halle steht;
## unten sammelt sich in der Zeit die Horde am Ankunftsort. Ist sie abgelaufen, wirft Bajo alle hinaus und das Tor
## bleibt bis zur nächsten Welle zu.

const TOR_ZEIT := 240.0
const TOR_WARNUNGEN := [60, 30, 10]    ## bei so vielen Sekunden Rest meldet sich die Uhr


## „3:07“ für die Anzeige unter der Uhr.
static func uhrtext(rest: float) -> String:
	var s := maxi(0, ceili(rest))
	return "%d:%02d" % [s / 60, s % 60]


## Winkel des Zeigers (Bogenmaß um z, von vorn gesehen im Uhrzeigersinn): voll = oben, leer = einmal herum.
static func zeiger(rest: float) -> float:
	return -TAU * (1.0 - clampf(rest / TOR_ZEIT, 0.0, 1.0))


## Welche Warnung fällt an, wenn die Uhr von vorher auf rest gelaufen ist? 0 = keine.
static func warnung(vorher: float, rest: float) -> int:
	for w: int in TOR_WARNUNGEN:
		if vorher > w and rest <= w:
			return w
	return 0
