class_name Rutschen
extends RefCounted
## Rutschen: Aus dem Sprint ducken schiebt den Spieler mit Schwung flach über den Boden. Das Tempo fällt durch
## Reibung ab, lenken geht nur wenig. Endet, wenn der Schwung verbraucht ist, nach MAX_DAUER, beim Loslassen von
## Ducken oder mit einem Sprung (der Schwung bleibt dann erhalten). Danach kurze Pause, damit man nicht
## dauernd rutscht. Reine Rechnung ohne Szene; der Spieler setzt das Tempo in seine Bewegung ein.

const START_MIN := 8.8        ## m/s, mindestens so schnell geht es los
const SCHUB := 1.6            ## m/s zusätzlich zum Sprinttempo
const REIBUNG := 1.4          ## 1/s, exponentieller Tempoverlust
const ENDE_TEMPO := 3.6       ## darunter ist das Rutschen vorbei (man duckt dann weiter)
const MAX_DAUER := 1.1        ## Sekunden
const PAUSE := 0.45           ## Sekunden bis zum nächsten Rutschen
const LENKEN := 1.6           ## wie schnell die Richtung der Eingabe folgt (1/s)

var aktiv := false
var zeit := 0.0
var richtung := Vector3.FORWARD
var tempo := 0.0
var start_tempo := 0.0
var _pause := 0.0


func kann_starten() -> bool:
	return not aktiv and _pause <= 0.0


## Startet in Blickrichtung des Laufs; tempo_jetzt ist das Bodentempo beim Ducken.
func starten(lauf: Vector3, tempo_jetzt: float, faktor := 1.0) -> bool:
	if not kann_starten() or lauf.length() < 0.01:
		return false
	aktiv = true
	zeit = 0.0
	richtung = Vector3(lauf.x, 0.0, lauf.z).normalized()
	tempo = maxf(START_MIN * faktor, tempo_jetzt + SCHUB)
	start_tempo = tempo
	return true


## Ein Schritt: gibt die waagrechte Geschwindigkeit zurück (Vector3.ZERO, wenn das Rutschen gerade endet).
func tick(delta: float, lenken: Vector3) -> Vector3:
	_pause = maxf(_pause - delta, 0.0)
	if not aktiv:
		return Vector3.ZERO
	zeit += delta
	tempo *= exp(-REIBUNG * delta)
	if lenken.length() > 0.1:
		var l := Vector3(lenken.x, 0.0, lenken.z).normalized()
		if l.dot(richtung) > -0.2:   # nur lenken, nicht umdrehen
			richtung = richtung.slerp(l, 1.0 - exp(-LENKEN * delta)).normalized()
	if tempo < ENDE_TEMPO or zeit >= MAX_DAUER:
		beenden()
		return Vector3.ZERO
	return richtung * tempo


func beenden() -> void:
	if aktiv:
		aktiv = false
		_pause = PAUSE


## 1 am Anfang, fällt mit dem Schwung auf 0 (für Kamera, Sichtfeld und Waffe).
func anteil() -> float:
	if not aktiv or start_tempo <= ENDE_TEMPO:
		return 0.0
	return clampf((tempo - ENDE_TEMPO) / (start_tempo - ENDE_TEMPO), 0.0, 1.0) * 0.6 + 0.4
