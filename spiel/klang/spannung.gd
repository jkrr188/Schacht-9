class_name Spannung
extends RefCounted
## Wie gespannt die Lage ist (0 = Ruhe, 1 = es brennt) und wie laut daraus jede Schicht der Spielmusik klingt
## (Musikstueck.SCHICHTEN). Rechnet nur; die Lage liest Musik aus der Map. Die Spannung steigt schnell (eine Horde
## taucht auf), hält ihren Höchststand eine Weile und fällt dann langsam, damit die Musik nicht nach jedem Kill
## zusammenbricht. Stirbt der Spieler, fällt sie sofort.
##
## Lage (alle Werte dürfen fehlen):
##   kampf    eine Welle läuft bzw. es sind Zombies unterwegs      welle   Nummer der Welle
##   jagen    Zombies, die den Spieler jagen (in der Nähe)          nah     davon ganz nah dran
##   spezial  Spezialgegner am Leben                                leben   Gesundheit des Spielers 0 … 1
##   boss     Reaktorwesen oder Bosswelle                           tot     Spieler ist tot
##   harmlos  Zombies können nichts tun (Zombie-Grube): höchstens mittlere Spannung

const STEIGEN := 1.2      ## Zeitkonstante beim Anstieg (s)
const FALLEN := 6.0       ## beim Abklingen (s)
const HALTEN := 5.0       ## so lange bleibt ein Höchststand, bevor er fällt (s)
const TOT_FALLEN := 1.0   ## nach dem Tod (s)
const BOSS_EIN := 1.5
const BOSS_AUS := 4.0
## Schicht → Spannung, ab der sie einblendet (x) und voll da ist (y); grund läuft immer, boss folgt nur dem Boss.
const SCHWELLEN := {"puls": Vector2(0.1, 0.3), "antrieb": Vector2(0.35, 0.55), "spannung": Vector2(0.62, 0.82)}
## Grundpegel je Schicht (dB), damit das Gemisch stimmt.
const PEGEL := {"grund": 0.0, "puls": -2.0, "antrieb": -4.0, "spannung": -3.0, "boss": -1.0}
const STILL := -80.0

var wert := 0.0     ## geglättete Spannung
var boss := 0.0     ## geglätteter Anteil der Boss-Schicht
var _halten := 0.0


## Zielwert der Spannung für eine Lage.
static func ziel(lage: Dictionary) -> float:
	if lage.get("tot", false):
		return 0.0
	var s := 0.0
	if lage.get("kampf", false):
		s = 0.15 + minf(float(lage.get("welle", 1)), 20.0) * 0.0075
	s += minf(float(lage.get("jagen", 0)) * 0.07, 0.35)
	s += minf(float(lage.get("nah", 0)) * 0.1, 0.3)
	s += minf(float(lage.get("spezial", 0)) * 0.1, 0.2)
	s += clampf((0.6 - float(lage.get("leben", 1.0))) / 0.4, 0.0, 1.0) * 0.45   # 60 % Leben: nichts, 20 %: voll
	if lage.get("boss", false):
		s = maxf(s, 0.8)
	s = clampf(s, 0.0, 1.0)
	if lage.get("harmlos", false):
		s = minf(s, 0.6)
	return s


## Einen Schritt weiter glätten (delta in Sekunden).
func schritt(lage: Dictionary, delta: float) -> void:
	var soll := ziel(lage)
	if lage.get("tot", false):
		wert += (soll - wert) * (1.0 - exp(-delta / TOT_FALLEN))
		_halten = 0.0
	elif soll >= wert:
		wert += (soll - wert) * (1.0 - exp(-delta / STEIGEN))
		_halten = HALTEN
	else:
		_halten -= delta
		if _halten <= 0.0:
			wert += (soll - wert) * (1.0 - exp(-delta / FALLEN))
	var boss_soll := 1.0 if lage.get("boss", false) and not lage.get("tot", false) else 0.0
	boss += (boss_soll - boss) * (1.0 - exp(-delta / (BOSS_EIN if boss_soll > boss else BOSS_AUS)))


## Anteil (0 … 1) jeder Schicht bei Spannung s und Boss-Anteil b.
static func anteile(s: float, b: float) -> Dictionary:
	var a := {"grund": 1.0, "boss": clampf(b, 0.0, 1.0)}
	for schicht: String in SCHWELLEN:
		var v: Vector2 = SCHWELLEN[schicht]
		a[schicht] = smoothstep(v.x, v.y, s)
	return a


## Lautstärke (dB) jeder Schicht, mit Grundpegel; ganz leise Schichten schweigen (STILL).
static func lautstaerken(s: float, b: float) -> Dictionary:
	var a := anteile(s, b)
	var db := {}
	for schicht: String in Musikstueck.SCHICHTEN:
		var v: float = a[schicht]
		db[schicht] = STILL if v < 0.001 else linear_to_db(v) + float(PEGEL[schicht])
	return db
