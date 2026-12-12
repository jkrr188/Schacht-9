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
	_gaenge()
	_geraeusche()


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
