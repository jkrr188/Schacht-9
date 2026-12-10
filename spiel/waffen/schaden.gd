class_name Schaden
extends RefCounted
## Schadensberechnung ohne Szenenbezug (wird headless getestet).

const FAKTOR_GLIED := 0.75
const FAKTOR_DURCHSCHLAG := 0.6     ## jeder durchschlagene Zombie nimmt der Kugel 40 % ihrer Wucht


static func berechne(daten: WaffenDaten, zone: StringName, distanz: float) -> float:
	var wert := daten.schaden * distanz_faktor(daten, distanz)
	match zone:
		&"kopf":
			wert *= daten.kopf_faktor
		&"glied":
			wert *= FAKTOR_GLIED
	return wert


## Schaden am n-ten Zombie hinter dem ersten (n = 0: der erste, voller Schaden).
static func nach_durchschlag(menge: float, n: int) -> float:
	return menge * pow(FAKTOR_DURCHSCHLAG, n)


static func distanz_faktor(daten: WaffenDaten, distanz: float) -> float:
	if distanz <= daten.reichweite_voll:
		return 1.0
	if distanz >= daten.reichweite_null:
		return daten.min_faktor
	var t := (distanz - daten.reichweite_voll) / (daten.reichweite_null - daten.reichweite_voll)
	return lerpf(1.0, daten.min_faktor, t)
