class_name Hiebklang
extends RefCounted
## Klänge des Nahkampfs (waffen/nahkampf.gd): Zischen des Schlags, Einschlag in Fleisch (Klinge oder stumpf),
## Abprallen an Stahl und Beton, und der Ton der Stimmgabel. Die Geräusche kommen aus den Kenney-Paketen
## (assets/klang/, CC0), der Gabelton wird hier gerechnet und zwischengespeichert.

const RATE := Klang.RATE

static var _gabel: AudioStreamWAV


## Zischen beim Durchziehen; schwere Waffen tiefer.
static func zischen() -> AudioStream:
	return Klang.hieb()


## Schlag sitzt: Klingen klatschen, stumpfe Waffen krachen.
static func fleisch(stumpf: bool) -> AudioStream:
	if stumpf:
		return Klang.datei(["impactPunch_heavy_000.ogg", "impactPunch_heavy_001.ogg"][randi() % 2])
	return Klang.datei("impactPunch_medium_000.ogg")


## Abprallen an der Wand: Blech oder Stahl.
static func wand() -> AudioStream:
	return Klang.datei(["impactMetal_heavy_000.ogg", "impactMetal_heavy_001.ogg", "impactPlate_heavy_000.ogg"][randi() % 3])


## Die Stimmgabel singt: reiner Ton mit leiser Schwebung und einem hellen Oberton, der schneller verklingt.
static func gabel() -> AudioStreamWAV:
	if _gabel == null:
		_gabel = Klang._zu_wav(gabel_proben())
	return _gabel


## Proben des Gabeltons (reine Rechnung, für Tests ohne Klang).
static func gabel_proben() -> PackedFloat32Array:
	var dauer := 1.6
	var n := int(RATE * dauer)
	var p := PackedFloat32Array()
	p.resize(n)
	for i in n:
		var t := float(i) / RATE
		var anschlag := exp(-t * 60.0) * sin(TAU * 1800.0 * t) * 0.25
		var grund := (sin(TAU * 392.0 * t) + sin(TAU * 394.5 * t)) * 0.5 * exp(-t * 2.2)
		var ober := sin(TAU * 392.0 * 2.76 * t) * 0.35 * exp(-t * 7.0)
		p[i] = (anschlag + grund * 0.55 + ober * 0.3) * smoothstep(0.0, 0.004, t)
	return p
