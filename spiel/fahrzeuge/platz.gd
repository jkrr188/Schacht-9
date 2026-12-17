class_name Platz
extends Node3D
## Ein Platz auf einem Fahrzeug (Grubenbahn, Gondel der Seilbahn): Wer ihn besetzt, steht fest darauf und fährt mit.
## Gehen, Springen und Ducken ruhen so lange (Spieler._mitfahren), umsehen, schießen, werfen und nachladen geht weiter.
## Der Blick dreht sich mit dem Fahrzeug durch die Kurven. Das Aufsteigen ist ein kurzer weicher Übergang.
## Koop: Jeder Platz trägt genau einen Spieler; das Fahrzeug führt die Liste seiner Plätze.

signal besetzt(spieler: Spieler)
signal geraeumt(spieler: Spieler)

const EINSTIEG := 0.22   ## s, so lange gleitet man vom Boden auf den Platz

var spieler: Spieler
var titel := ""          ## z. B. „Fahrerplatz“ (Anzeige)
var kopf := -1.0         ## Augenhöhe über dem Platz (< 0: wie im Stehen); im Wetterkanal kriecht man
var verbirgt := false    ## Zombies sehen nicht, wer hier ist (Wetterkanal, werk/wetterkanal.gd)
var ohne_kaufpunkte := false   ## wer hier sitzt, sucht keine Kaufpunkte (Pokertisch: Züge über das Pult)
var tisch := false       ## Platz an einem Spieltisch (markt/spielsaal/): Pult mit freier Maus, die Waffe ruht, die Tor-Uhr steht
var sichtfeld := 0.0     ## Grad, um die sich das Sichtfeld hier ändert (Spieltisch: enger, der Tisch rückt näher)

var _von := Vector3.ZERO
var _zeit := 0.0
var _gier := 0.0


func frei() -> bool:
	return spieler == null or not is_instance_valid(spieler)


## Setzt den Spieler auf den Platz. false, wenn der Platz besetzt ist oder der Spieler schon woanders mitfährt.
func besetzen(sp: Spieler) -> bool:
	if sp == null or sp.tot or not frei() or sp.platz != null:
		return false
	spieler = sp
	sp.platz = self
	_von = sp.global_position
	_zeit = 0.0
	_gier = global_rotation.y
	besetzt.emit(sp)
	return true


## Von einem anderen Platz desselben Fahrzeugs herüberwechseln.
func uebernehmen(von: Platz) -> bool:
	if von == null or von.frei() or not frei():
		return false
	var sp := von.spieler
	von.spieler = null
	von.geraeumt.emit(sp)
	sp.platz = null
	return besetzen(sp)


## Der Spieler steigt ab und steht danach bei ziel (Füße); schwung = Tempo, das er vom Fahrzeug mitnimmt.
func raeumen(ziel: Vector3, schwung := Vector3.ZERO) -> void:
	if frei():
		spieler = null
		return
	var sp := spieler
	spieler = null
	sp.platz = null
	sp.global_position = ziel
	sp.velocity = schwung
	geraeumt.emit(sp)


## Platz freigeben, ohne den Spieler zu versetzen (er ist gestorben oder das Fahrzeug verschwindet).
func freigeben() -> void:
	if frei():
		spieler = null
		return
	var sp := spieler
	spieler = null
	if sp.platz == self:
		sp.platz = null
	geraeumt.emit(sp)


## Ort der Füße in diesem Physikschritt (vom Spieler aufgerufen).
func fuss(delta: float) -> Vector3:
	_zeit += delta
	if _zeit >= EINSTIEG:
		return global_position
	var t := smoothstep(0.0, 1.0, _zeit / EINSTIEG)
	return _von.lerp(global_position, t) + Vector3(0, sin(t * PI) * 0.18, 0)


## So viel hat sich das Fahrzeug seit dem letzten Aufruf gedreht (Grad um die Hochachse): Der Blick dreht sich mit.
func gier_schritt() -> float:
	var jetzt := global_rotation.y
	var d := wrapf(jetzt - _gier, -PI, PI)
	_gier = jetzt
	return rad_to_deg(d)
