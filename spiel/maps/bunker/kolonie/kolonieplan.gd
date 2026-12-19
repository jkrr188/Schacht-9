class_name KoloniePlan
extends RefCounted
## Grundriss der Zechenkolonie unter Tage (doku/kolonie.md): eine Etage auf der Höhe der Zeche (y = ETAGE_HOEHE), Rohmaß
## wie BunkerPlan (× SKALA). Gilt, wenn BunkerPlan.plan_setzen(true) läuft (Szene maps/bunker/kolonie/kolonie.tscn).
## Die Bereiche sind die der Zeche, sie heißen hier anders (NAMEN). Räume, die sich berühren, sind offen verbunden:
## Häuser stehen darum 1 Rohmaß neben der Straße und haben kurze Türgänge (gang = true), die Straßen berühren sich.
##
##                [ Depot ]──[ Rüstwerk ]          [ Werkschutz ]──[ Waffenkammer ]
##        Gasse ─┐   │            │                       │
##   [Lohnbüro]  │ [ Barbara- ]───┘                       │
##   [ Kneipe  ]─┼─[ straße   ]──────[     Marktplatz     ]──[ Verwaltung ]
##   [Hinterhof]─┘ [ Bahnhof Schacht 9 ]──[ Lichtspiele ]
##   [Lüfterhaus]      (Lastenaufzug zur Tiefen Börse)

const Y := BunkerPlan.ETAGE_HOEHE

const RAEUME_ROH := [
	# Bahnhof um den alten Schacht 9: Ankunft, Prellbock, Lastenaufzug zur Tiefen Börse an der Südwand
	{"name": "haengebank", "bereich": BunkerPlan.HAENGEBANK, "etage": 1, "rechteck": Rect2(-10, -2, 20, 15), "hoehe": 10.0, "boden": "riffel"},
	# Bahnhofsportal: der Weg vom Bahnhof in die Barbarastraße
	{"name": "portal", "bereich": BunkerPlan.LOHNHALLE, "etage": 1, "rechteck": Rect2(-3, -3, 4, 1), "hoehe": 6.0, "boden": "ziegel", "gang": true, "linien": false},
	# Barbarastraße: Hauptstraße der Kolonie mit dem Gleis, Häuserfronten zu beiden Seiten
	{"name": "strasse", "bereich": BunkerPlan.LOHNHALLE, "etage": 1, "rechteck": Rect2(-6, -28, 12, 25), "hoehe": 11.0, "boden": "kopfstein"},
	{"name": "gang_lohn", "bereich": BunkerPlan.LOHNHALLE, "etage": 1, "rechteck": Rect2(-7, -24, 1, 3), "hoehe": 3.2, "boden": "ziegel", "gang": true, "linien": false},
	{"name": "lohnbuero", "bereich": BunkerPlan.LOHNHALLE, "etage": 1, "rechteck": Rect2(-18, -27, 11, 9), "hoehe": 4.6, "boden": "terrazzo"},
	# Marktplatz mit der Barbara-Kapelle in der Mitte, östlich davon die Zechenverwaltung
	{"name": "platz", "bereich": BunkerPlan.LEITSTAND, "etage": 1, "rechteck": Rect2(6, -14, 24, 12), "hoehe": 13.0, "boden": "kopfstein"},
	{"name": "gang_verwaltung", "bereich": BunkerPlan.LEITSTAND, "etage": 1, "rechteck": Rect2(30, -10, 1, 3), "hoehe": 3.4, "boden": "ziegel", "gang": true, "linien": false},
	{"name": "verwaltung", "bereich": BunkerPlan.LEITSTAND, "etage": 1, "rechteck": Rect2(31, -14, 11, 16), "hoehe": 6.0, "boden": "linoleum"},
	# Westviertel: Kneipe zwischen Straße und Hintergasse, Hinterhof mit Taubenschlag, dahinter das Lüfterhaus
	{"name": "gang_kneipe", "bereich": BunkerPlan.ARCHIV, "etage": 1, "rechteck": Rect2(-7, -13, 1, 3), "hoehe": 3.2, "boden": "dielen", "gang": true, "linien": false},
	{"name": "kneipe", "bereich": BunkerPlan.ARCHIV, "etage": 1, "rechteck": Rect2(-18, -17, 11, 11), "hoehe": 4.6, "boden": "dielen"},
	{"name": "gang_kneipe_hof", "bereich": BunkerPlan.ARCHIV, "etage": 1, "rechteck": Rect2(-19, -13, 1, 3), "hoehe": 3.2, "boden": "dielen", "gang": true, "linien": false},
	{"name": "gasse", "bereich": BunkerPlan.ARCHIV, "etage": 1, "rechteck": Rect2(-24, -28, 5, 25), "hoehe": 9.0, "boden": "kopfstein"},
	{"name": "hinterhof", "bereich": BunkerPlan.ARCHIV, "etage": 1, "rechteck": Rect2(-24, -3, 13, 15), "hoehe": 9.0, "boden": "kopfstein"},
	{"name": "gang_hof", "bereich": BunkerPlan.ARCHIV, "etage": 1, "rechteck": Rect2(-11, 4, 1, 3), "hoehe": 3.4, "boden": "ziegel", "gang": true, "linien": false},
	{"name": "gang_lueftung", "bereich": BunkerPlan.LUEFTUNG, "etage": 1, "rechteck": Rect2(-20, 12, 3, 2), "hoehe": 3.4, "boden": "riffel", "gang": true, "linien": false},
	{"name": "lueftung", "bereich": BunkerPlan.LUEFTUNG, "etage": 1, "rechteck": Rect2(-28, 14, 18, 14), "hoehe": 10.0, "boden": "riffel"},
	# Glückauf-Lichtspiele südlich vom Platz, mit Seiteneingang vom Bahnhof
	{"name": "gang_kino", "bereich": BunkerPlan.FUNK, "etage": 1, "rechteck": Rect2(18, -2, 3, 2), "hoehe": 3.6, "boden": "ziegel", "gang": true, "linien": false},
	{"name": "gang_kino_bahnhof", "bereich": BunkerPlan.FUNK, "etage": 1, "rechteck": Rect2(10, 4, 2, 3), "hoehe": 3.4, "boden": "teppich", "gang": true, "linien": false},
	{"name": "lichtspiele", "bereich": BunkerPlan.FUNK, "etage": 1, "rechteck": Rect2(12, 0, 16, 18), "hoehe": 6.0, "boden": "teppich"},
	# Depot (die alte Wagenhalle) und das Rüstwerk der Grubenwehr im Norden
	{"name": "wagenhalle", "bereich": BunkerPlan.WAGENHALLE, "etage": 1, "rechteck": Rect2(-32, -44, 30, 16), "hoehe": 9.0, "boden": "ziegel"},
	{"name": "gang_wehr_wagen", "bereich": BunkerPlan.GRUBENWEHR, "etage": 1, "rechteck": Rect2(-2, -42, 1, 3), "hoehe": 3.4, "boden": "riffel", "gang": true, "linien": false},
	{"name": "grubenwehr", "bereich": BunkerPlan.GRUBENWEHR, "etage": 1, "rechteck": Rect2(-1, -44, 12, 14), "hoehe": 5.0, "boden": "riffel"},
	{"name": "gang_grubenwehr", "bereich": BunkerPlan.GRUBENWEHR, "etage": 1, "rechteck": Rect2(2, -30, 3, 2), "hoehe": 3.4, "boden": "riffel", "gang": true, "linien": false},
	# Werkschutz und Waffenkammer im Nordosten (wie in der Zeche)
	{"name": "werkschutz", "bereich": BunkerPlan.WERKSCHUTZ, "etage": 1, "rechteck": Rect2(12, -34, 18, 18), "hoehe": 4.6, "boden": "werk"},
	{"name": "gang_werkschutz_sued", "bereich": BunkerPlan.WERKSCHUTZ, "etage": 1, "rechteck": Rect2(24, -16, 3, 2), "hoehe": 3.6, "boden": "werk", "gang": true, "linien": false},
	{"name": "gang_waffenkammer", "bereich": BunkerPlan.WAFFENKAMMER, "etage": 1, "rechteck": Rect2(30, -30, 2, 3), "hoehe": 3.6, "boden": "werk", "gang": true, "linien": false},
	{"name": "waffenkammer", "bereich": BunkerPlan.WAFFENKAMMER, "etage": 1, "rechteck": Rect2(32, -34, 12, 12), "hoehe": 4.4, "boden": "werk"},
	# Tiefe Börse mit Bajos Spielsaal (Lastenaufzug im Bahnhof)
	{"name": "markt", "bereich": BunkerPlan.HAENGEBANK, "etage": 1, "rechteck": Rect2(-9, 18.6, 18, 14), "boden_y": 3.2, "hoehe": 7.6, "boden": "ziegel", "linien": false, "kammer": "markt"},
	{"name": "tresorgang", "bereich": BunkerPlan.HAENGEBANK, "etage": 1, "rechteck": Rect2(-10.5, 29.5, 1.5, 2.2), "boden_y": 3.2, "hoehe": 3.0, "boden": "stahl", "linien": false, "kammer": "markt", "gang": true},
	{"name": "spielsaal", "bereich": BunkerPlan.HAENGEBANK, "etage": 1, "rechteck": Rect2(-22.5, 28.5, 12, 9), "boden_y": 3.2, "hoehe": 4.6, "boden": "kachel", "linien": false, "kammer": "markt"},
]

## Start: im Bahnhof vor dem Portal
const START_ROH := Vector3(0, Y + 0.05, 4.0)

## Ausgang der Börse zum Marktplatz (echte Meter): westlich der Heiligen vor der Kapelle, die Mitte des Platzes ist
## die Kapelle selbst.
const AUSGANG_PLATZ := Vector3(15.0, Y + 0.1, -11.2)

## Schotte: vom Bahnhof aus in drei Richtungen, Straße und Platz sind offen verbunden.
const SCHOTTE := [
	{"von": BunkerPlan.HAENGEBANK, "nach": BunkerPlan.LOHNHALLE, "kosten": 750},
	{"von": BunkerPlan.HAENGEBANK, "nach": BunkerPlan.LEITSTAND, "kosten": 750, "hoehe": 6.0},   # Durchfahrt 10 m hoch: Tor wie zur Straße
	{"von": BunkerPlan.HAENGEBANK, "nach": BunkerPlan.ARCHIV, "kosten": 1000},
	{"von": BunkerPlan.HAENGEBANK, "nach": BunkerPlan.FUNK, "kosten": 1250},
	{"von": BunkerPlan.LOHNHALLE, "nach": BunkerPlan.ARCHIV, "kosten": 1000},
	{"von": BunkerPlan.LEITSTAND, "nach": BunkerPlan.FUNK, "kosten": 1250},
	{"von": BunkerPlan.LOHNHALLE, "nach": BunkerPlan.WAGENHALLE, "kosten": 1500},
	{"von": BunkerPlan.ARCHIV, "nach": BunkerPlan.WAGENHALLE, "kosten": 1500},
	{"von": BunkerPlan.ARCHIV, "nach": BunkerPlan.LUEFTUNG, "kosten": 2000},
	{"von": BunkerPlan.LOHNHALLE, "nach": BunkerPlan.GRUBENWEHR, "kosten": 2000},
	{"von": BunkerPlan.WAGENHALLE, "nach": BunkerPlan.GRUBENWEHR, "kosten": 2000},
	{"von": BunkerPlan.LEITSTAND, "nach": BunkerPlan.WERKSCHUTZ, "kosten": 2500},
	{"von": BunkerPlan.WERKSCHUTZ, "nach": BunkerPlan.WAFFENKAMMER, "kosten": 5000},
]

## Einstiege der Zombies (wie BunkerPlan.EINSTIEGE_ROH: ort auf der Wandlinie, blick in den Raum)
const EINSTIEGE_ROH := [
	{"bereich": BunkerPlan.HAENGEBANK, "art": "schacht", "ort": Vector3(-10, Y, 10), "blick": Vector3(1, 0, 0)},
	{"bereich": BunkerPlan.HAENGEBANK, "art": "rohr", "ort": Vector3(6, Y, 13), "blick": Vector3(0, 0, -1)},
	{"bereich": BunkerPlan.LOHNHALLE, "art": "schacht", "ort": Vector3(-6, Y, -26.5), "blick": Vector3(1, 0, 0)},
	{"bereich": BunkerPlan.LOHNHALLE, "art": "schacht", "ort": Vector3(6, Y, -22), "blick": Vector3(-1, 0, 0)},
	{"bereich": BunkerPlan.LOHNHALLE, "art": "gitter", "ort": Vector3(-12, Y, -22.5)},
	{"bereich": BunkerPlan.LEITSTAND, "art": "schacht", "ort": Vector3(12, Y, -14), "blick": Vector3(0, 0, 1)},
	{"bereich": BunkerPlan.LEITSTAND, "art": "rohr", "ort": Vector3(30, Y, -4), "blick": Vector3(-1, 0, 0)},
	{"bereich": BunkerPlan.LEITSTAND, "art": "schacht", "ort": Vector3(42, Y, -4), "blick": Vector3(-1, 0, 0)},
	{"bereich": BunkerPlan.ARCHIV, "art": "schacht", "ort": Vector3(-24, Y, -16), "blick": Vector3(1, 0, 0)},
	{"bereich": BunkerPlan.ARCHIV, "art": "rohr", "ort": Vector3(-24, Y, 6), "blick": Vector3(1, 0, 0)},
	{"bereich": BunkerPlan.ARCHIV, "art": "gitter", "ort": Vector3(-12.5, Y, -8.5)},
	{"bereich": BunkerPlan.FUNK, "art": "schacht", "ort": Vector3(28, Y, 8), "blick": Vector3(-1, 0, 0)},
	{"bereich": BunkerPlan.FUNK, "art": "rohr", "ort": Vector3(28, Y, 15), "blick": Vector3(-1, 0, 0)},
	{"bereich": BunkerPlan.LUEFTUNG, "art": "schacht", "ort": Vector3(-28, Y, 20), "blick": Vector3(1, 0, 0)},
	{"bereich": BunkerPlan.LUEFTUNG, "art": "rohr", "ort": Vector3(-14, Y, 28), "blick": Vector3(0, 0, -1)},
	{"bereich": BunkerPlan.WAGENHALLE, "art": "schacht", "ort": Vector3(-14, Y, -44), "blick": Vector3(0, 0, 1)},
	{"bereich": BunkerPlan.WAGENHALLE, "art": "rohr", "ort": Vector3(-32, Y, -36), "blick": Vector3(1, 0, 0)},
	{"bereich": BunkerPlan.WAGENHALLE, "art": "gitter", "ort": Vector3(-12, Y, -36)},
	{"bereich": BunkerPlan.GRUBENWEHR, "art": "schacht", "ort": Vector3(11, Y, -38), "blick": Vector3(-1, 0, 0)},
	{"bereich": BunkerPlan.GRUBENWEHR, "art": "rohr", "ort": Vector3(5, Y, -44), "blick": Vector3(0, 0, 1)},
	{"bereich": BunkerPlan.WERKSCHUTZ, "art": "schacht", "ort": Vector3(20, Y, -34), "blick": Vector3(0, 0, 1)},
	{"bereich": BunkerPlan.WERKSCHUTZ, "art": "schacht", "ort": Vector3(30, Y, -20), "blick": Vector3(-1, 0, 0)},
	{"bereich": BunkerPlan.WAFFENKAMMER, "art": "schacht", "ort": Vector3(44, Y, -28), "blick": Vector3(-1, 0, 0)},
	{"bereich": BunkerPlan.WAFFENKAMMER, "art": "rohr", "ort": Vector3(38, Y, -22), "blick": Vector3(0, 0, -1)},
]

## Namen der Bereiche in der Kolonie (die übrigen Bereiche gibt es hier nicht)
const UMBENANNT := {BunkerPlan.HAENGEBANK: "Bahnhof", BunkerPlan.LOHNHALLE: "Barbarastraße", BunkerPlan.LEITSTAND: "Marktplatz",
	BunkerPlan.ARCHIV: "Hintergasse", BunkerPlan.FUNK: "Lichtspiele", BunkerPlan.LUEFTUNG: "Lüfterhaus", BunkerPlan.WAGENHALLE: "Depot",
	BunkerPlan.GRUBENWEHR: "Armory 09"}


static func namen() -> Array:
	var liste: Array = BunkerPlan.NAMEN_BUNKER.duplicate()
	for b: int in UMBENANNT:
		liste[b] = UMBENANNT[b]
	if Raumvorrat.raum("lichtspiele") != "lichtspiele":   # der Bereich heißt nach dem Raum, der heute auf dem Bauplatz steht
		liste[BunkerPlan.FUNK] = Raumvorrat.titel(Raumvorrat.raum("lichtspiele"))
	return liste


## Zugriff für BunkerPlan über Funktionen (Konstanten beider Klassen hängen sonst im Kreis voneinander ab).
static func raeume_roh() -> Array:
	return Raumvorrat.raeume(RAEUME_ROH)   # Bauplätze tragen den gewürfelten Raum (raumvorrat.gd)


static func schotte() -> Array:
	return SCHOTTE


static func einstiege_roh() -> Array:
	return EINSTIEGE_ROH


static func start_roh() -> Vector3:
	return START_ROH
