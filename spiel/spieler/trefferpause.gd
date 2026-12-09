class_name Trefferpause
extends RefCounted
## Hitstop: Bei einem Kill steht die Welt für einen Wimpernschlag fast still, damit der Treffer „sitzt“.
## Läuft über Engine.time_scale und gibt danach genau den Wert zurück, der vorher galt (auch eine Zeitlupe
## anderer Stellen). Hat in der Zwischenzeit jemand anderes die Zeit verstellt, bleibt dessen Wert stehen.
## Die Blicksteuerung läuft weiter (Maus wirkt direkt auf den Blick), es gibt also keine Eingabeverzögerung.

const DAUER_KILL := 0.045        ## Sekunden echte Zeit
const DAUER_KOPF_KILL := 0.07    ## tödlicher Kopfschuss: etwas länger
const TEMPO := 0.08              ## Zeitfaktor während der Pause
const ABSTAND_MS := 220          ## mindestens so viel echte Zeit zwischen zwei Pausen (Dauerfeuer stottert sonst)

static var an := true            ## Schalter für Tests und spätere Einstellungen
static var _gesetzt := -1.0      ## time_scale, den die laufende Pause gesetzt hat (-1 = keine)
static var _vorher := 1.0
static var _letzte_ms := -100000


static func ausloesen(baum: SceneTree, dauer := DAUER_KILL) -> bool:
	if not an or baum == null or baum.paused or laeuft():
		return false
	var jetzt := Time.get_ticks_msec()
	if jetzt - _letzte_ms < ABSTAND_MS:
		return false
	_letzte_ms = jetzt
	_vorher = Engine.time_scale
	_gesetzt = _vorher * TEMPO
	Engine.time_scale = _gesetzt
	# läuft auch in der Pause und in echter Zeit, damit die Welt sicher wieder anläuft
	baum.create_timer(dauer, true, false, true).timeout.connect(ende)
	return true


static func ende() -> void:
	if not laeuft():
		return
	if is_equal_approx(Engine.time_scale, _gesetzt):
		Engine.time_scale = _vorher
	_gesetzt = -1.0


static func laeuft() -> bool:
	return _gesetzt >= 0.0
