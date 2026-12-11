class_name Gamepad
extends RefCounted
## Umsehen mit dem rechten Stick: Kurve, Tempo und eine leichte Zielhilfe (der Blick wird langsamer, solange das
## Fadenkreuz über einem Gegner liegt; er zieht nie von selbst). Der Spieler ruft blick() und zielhilfe() je Bild auf
## (Spieler._pad_blick), die Einstellungen dazu stehen in Steuerung (pad_stufe, blick_umkehren, zielhilfe).

const DREH := 220.0          ## Grad je Sekunde waagerecht bei vollem Ausschlag und Stufe 1
const DREH_HOCH := 0.62      ## senkrecht im Verhältnis zu waagerecht
const KURVE := 2.2           ## kleiner Ausschlag dreht fein, großer schnell
const WENDE := 1.55          ## so viel schneller dreht man nach WENDE_NACH Sekunden am Anschlag (umdrehen)
const WENDE_NACH := 0.28
const WENDE_AUF := 0.25      ## so lange braucht die Wende, bis sie ganz da ist
const HILFE := 0.55          ## Tempo über der Mitte eines Gegners (am Rand wieder 1)
const HILFE_WEITE := 40.0    ## Meter
const HILFE_RAND := 0.45     ## halbe Breite eines Gegners in Metern


## Grad je Sekunde (x nach rechts, y nach oben) für einen Stick-Ausschlag (y nach unten positiv wie Input.get_vector).
## voll = so lange liegt der Stick schon waagerecht am Anschlag.
static func blick(stick: Vector2, voll := 0.0, umkehren := false) -> Vector2:
	var staerke := minf(stick.length(), 1.0)
	if staerke <= 0.0:
		return Vector2.ZERO
	var richtung := stick / stick.length()
	var tempo := pow(staerke, KURVE)
	var wende := 1.0 + (WENDE - 1.0) * clampf((voll - WENDE_NACH) / WENDE_AUF, 0.0, 1.0)
	var hoch := -richtung.y * (-1.0 if umkehren else 1.0)
	return Vector2(richtung.x * DREH * wende, hoch * DREH * DREH_HOCH) * tempo


## Faktor fürs Tempo: unter 1, solange das Fadenkreuz einen lebenden Gegner überdeckt (Gruppe Resonanz.GRUPPE_ZIELE).
static func zielhilfe(auge: Vector3, blickrichtung: Vector3, ziele: Array) -> float:
	var faktor := 1.0
	var flach := Vector2(blickrichtung.x, blickrichtung.z).length()
	for z: Variant in ziele:
		var n := z as Node3D
		if n == null or not n.is_inside_tree() or not n.is_visible_in_tree():
			continue
		if n.has_method("ist_tot") and n.call("ist_tot"):
			continue
		var fuss := n.global_position
		var weg := Vector2(fuss.x - auge.x, fuss.z - auge.z).length()
		if weg < 0.4 or weg > HILFE_WEITE:
			continue
		# Punkt des Körpers (senkrechte Linie von den Knien bis zum Kopf), der dem Blick am nächsten liegt
		var hoehe := auge.y + (blickrichtung.y / maxf(flach, 0.05)) * weg
		var punkt := Vector3(fuss.x, clampf(hoehe, fuss.y + 0.3, fuss.y + 1.8), fuss.z)
		var winkel := blickrichtung.angle_to(punkt - auge)
		var breite := atan(HILFE_RAND / weg) + deg_to_rad(0.8)
		if winkel < breite:
			faktor = minf(faktor, lerpf(HILFE, 1.0, winkel / breite))
	return faktor


## Stellung einer Achse am stärksten angeschlossenen Gamepad (0 … 1 für die Abzüge), unabhängig von der Belegung.
static func achse(welche: JoyAxis) -> float:
	var wert := 0.0
	for geraet in Input.get_connected_joypads():
		var a := Input.get_joy_axis(geraet, welche)
		if absf(a) > absf(wert):
			wert = a
	return wert
