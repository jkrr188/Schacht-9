class_name Zeche
extends Zechenbau
## Die mittlere Etage: die Zeche Schacht 9, alte Zechenverwaltung über der Kristallgrube, später zum Bunker ausgebaut
## (doku/zeche.md). Zehn Bereiche um die Hängebank, jeder mit eigener Klasse in diesem Ordner und eigenem Stil
## (Bunker._stil). Das Gleis der Zeche kommt von der Zahnradrampe in der Wagenhalle, wendet dort in der Kehrschleife
## und läuft durch die Lohnhalle bis neben den Förderkorb (gelegt mit der Rampe: Gleis.rampen_kurve). Aufgerufen von Bunker._ready nach der Kristallgrube.


func alles() -> void:
	Haengebank.new(bunker).alles()
	Lohnhalle.new(bunker).alles()
	Wagenhalle.new(bunker).alles()
	Grubenwehr.new(bunker).alles()
	Markscheiderei.new(bunker).alles()
	Grubenwarte.new(bunker).alles()
	Fernmelde.new(bunker).alles()
	Wetterwarte.new(bunker).alles()
	Werkschutz.new(bunker).alles()
	Waffenkammer.new(bunker).alles()
	Wetterkanal.new().aufbauen(bunker)   # Mechanik der Wetterwarte über mehrere Räume (werk/)
	_verwaltung()
	_gaenge()
	_geraeusche()


## Verwaltungs-Grusel (grusel/zechengrusel.gd): in jedem Raum ein Wandtelefon neben der Tür, in den größeren ein
## Trichterlautsprecher der Werksdurchsage hoch an der Wand. Die Stellen sind frei geprüft (keine Möbel davor).
## Raum · Telefon (Wand, Meter entlang) · Lautsprecher (Wand, Meter entlang, Höhe; leer = keiner)
const VERWALTUNG := [
	["haengebank", "o", 16.3, "s", 2.0, 5.5],
	["lohnhalle", "n", 12.0, "w", 2.0, 5.0],
	["wagenhalle", "s", 13.6, "n", 20.0, 5.5],
	["grubenwehr", "w", 8.2, "o", 4.5, 3.8],
	["archiv", "o", 16.0, "w", 2.0, 3.5],
	["leitstand", "w", 13.6, "s", 2.0, 4.6],
	["funkzentrale", "n", 13.6, "o", 2.0, 3.6],
	["lueftung", "n", 9.6, "w", 2.0, 6.0],
	["werkschutz", "w", 12.4, "n", 2.0, 3.7],
	["waffenkammer", "n", 3.0, "", 0.0, 0.0],
]


func _verwaltung() -> void:
	for v: Array in VERWALTUNG:
		_in(v[0])
		_telefon(_wand(v[1], v[2]), _normale(v[1]))
		if v[3] != "":
			_lautsprecher(_wand(v[3], v[4]), _normale(v[3]), v[5])


## Die Gänge zwischen den Bereichen: Neonröhre, Rohr und Kabelbahn (längs des Durchgangs).
func _gaenge() -> void:
	for g: Array in [["gang_umlauf", true], ["gang_wagen", true], ["gang_wehr_wagen", false], ["gang_grubenwehr", true],
			["gang_archiv", false], ["gang_archiv_nord", true], ["gang_archiv_ost", false], ["gang_lueftung", true],
			["gang_leitstand", false], ["gang_warte_nord", false], ["gang_funk", true], ["gang_werkschutz", false],
			["gang_werkschutz_sued", true], ["gang_waffenkammer", false]]:
		_gang(g[0], g[1])


## Was man auf der Zeche hört: Wasser tropft in den hohen Hallen, irgendwo schlägt Blech, in der Grubenwarte tickt es.
func _geraeusche() -> void:
	var y := BunkerPlan.ETAGE_HOEHE
	var tropfen := []
	for n: String in ["drip1", "drip2", "drip3", "drip4"]:
		tropfen.append(load(KLANG + n + ".ogg"))
	bunker.umgebungsgeraeusch(tropfen, [_oben("haengebank", 0.2, y + 6, 0.2), _oben("lohnhalle", 0.8, y + 6, 0.3),
		_oben("wagenhalle", 0.3, y + 6, 0.5), _oben("wagenhalle", 0.8, y + 6, 0.2), _oben("lueftung", 0.3, y + 7, 0.7),
		_oben("archiv", 0.5, y + 3, 0.6)], Vector2(3.0, 8.0), -12.0)
	var poltern := [load(KLANG + "impactMetal_heavy_000.ogg"), load(KLANG + "impactPlate_heavy_000.ogg"), load(KLANG + "platesHit1.ogg")]
	bunker.umgebungsgeraeusch(poltern, [_oben("wagenhalle", 0.15, y + 5, 0.8), _oben("haengebank", 0.9, y + 6, 0.1),
		_oben("lueftung", 0.9, y + 6, 0.9), _oben("werkschutz", 0.2, y + 3, 0.1)], Vector2(14.0, 30.0), -14.0)
