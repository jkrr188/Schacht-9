class_name Kleinklang
extends RefCounted
## Kleine Geräusche der Map, zur Laufzeit gerechnet und zwischengespeichert (wie die Bedienklänge in Klang):
## Tasten des Zahlenpads, Glas, Blech, Geräte. Abgespielt wird über Effekte.klang_bei (Bus „Raum“).

const RATE := Klang.RATE

static var _cache := {}


static func _hole(name: StringName, macher: Callable) -> AudioStreamWAV:
	if not _cache.has(name):
		_cache[name] = macher.call()
	return _cache[name]


## Taste am Zahlenpad: kurzer heller Piep, je Ziffer etwas anders.
static func taste(ziffer := 0) -> AudioStreamWAV:
	return _hole(StringName("taste%d" % ziffer), func(): return _piep(0.07, 880.0 + ziffer * 46.0, 0.22))


## Falscher Code: zwei tiefe Schnarrer.
static func falsch() -> AudioStreamWAV:
	return _hole(&"falsch", func(): return _schnarren(0.42, 120.0))


## Richtiger Code: drei aufsteigende Töne.
static func richtig() -> AudioStreamWAV:
	return _hole(&"richtig", func(): return _folge([660.0, 880.0, 1320.0], 0.11, 0.25))


static func _piep(dauer: float, frequenz: float, staerke: float) -> AudioStreamWAV:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		var t := float(i) / RATE
		var huelle := smoothstep(0.0, 0.004, t) * smoothstep(dauer, dauer - 0.012, t)
		# leicht eckig, wie ein billiger Piezo
		p[i] = signf(sin(TAU * frequenz * t)) * 0.35 * huelle * staerke + sin(TAU * frequenz * t) * 0.65 * huelle * staerke
	return Klang._zu_wav(p)


static func _schnarren(dauer: float, frequenz: float) -> AudioStreamWAV:
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		var t := float(i) / RATE
		var an := 1.0 if (t < dauer * 0.42 or t > dauer * 0.55) else 0.0
		var saege := fposmod(t * frequenz, 1.0) * 2.0 - 1.0
		p[i] = saege * 0.28 * an * smoothstep(dauer, dauer - 0.02, t)
	return Klang._zu_wav(Klang._weich(p))


## Töne nacheinander (je „laenge“ Sekunden).
static func _folge(toene: Array, laenge: float, staerke: float) -> AudioStreamWAV:
	var je := int(RATE * laenge)
	var p := PackedFloat32Array()
	p.resize(je * toene.size() + int(RATE * 0.25))
	for k in toene.size():
		var f: float = toene[k]
		for i in je + int(RATE * 0.25):
			var t := float(i) / RATE
			var j := k * je + i
			if j >= p.size():
				break
			p[j] += (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * exp(-t * 9.0) * staerke * smoothstep(0.0, 0.003, t)
	return Klang._zu_wav(Klang._weich(p))
