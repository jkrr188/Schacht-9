class_name Kristallgrube
extends Grubenbau
## Die unterste Etage: die Kristallgrube. Aus Schacht 9 wurden die Resonanzkristalle gefördert; jede Station erzählt
## einen Schritt davon (fördern, brechen, stimmen, zünden). Die Stationen liegen im Ring um den Kristallkrater und
## sind durch Felsstollen verbunden, durch die das Gleis der Grubenbahn läuft.
## Jede Station ist eine eigene Klasse in diesem Ordner (erbt Grubenbau) und baut ihre Hülle selbst.


func alles() -> void:
	bunker.anker["bahnnetz"] = Bahnnetz.kristallgrube()   # Gleisnetz der Grubenbahn: Ring und Werkstattgleis (fahrzeuge/)
	Gleis.new(bunker).alles()
	Krater.new(bunker).alles()
	Fuellort.new(bunker).alles()
	Lokschuppen.new(bunker).alles()
	Brecherhalle.new(bunker).alles()
	Rampe.new(bunker).alles()   # Zahnradrampe von der Brecherhalle hinauf in die Wagenhalle der Zeche, mit Weiche
	Stimmlabor.new(bunker).alles()
	Lazarett.new(bunker).alles()
	Reaktor.new(bunker).alles()
	Turbinenhalle.new(bunker).alles()
	Kaue.new(bunker).alles()
	Fundort.new(bunker).alles()
	_stollen_ausbauen()
	_geraeusche()
	Questbau.new(bunker).alles()   # Geheimquest „Die letzte Schicht“: Tonbänder, Stellräder, Klangstäbe, Haspel (quest/)


## Die Felsstollen: Bahnstollen mit Stahlbögen, der Alte Stollen mit Türstöcken aus Holz.
func _stollen_ausbauen() -> void:
	for name: String in ["stollen_west", "stollen_ost", "stollen_stimmlabor", "stollen_lazarett", "stollen_sw", "stollen_so",
			"stollen_kaue", "stollen_nord", "stollen_krater", "balkon", "balkon_ost", "balkon_sued"]:
		_stollen(name, true, 2, 0.7)
	for name: String in ["stollen_alt_1", "stollen_alt_2"]:
		_stollen(name, false, 3, 0.9)


## Was man in der Grube hört: Wasser tropft von der Firste, irgendwo arbeitet der Berg.
func _geraeusche() -> void:
	var tropfen := []
	for n: String in ["drip1", "drip2", "drip3", "drip4"]:
		tropfen.append(load(KLANG + n + ".ogg"))
	bunker.umgebungsgeraeusch(tropfen, [_oben("eingang", 0.25, 5, 0.3), _oben("eingang", 0.75, 5, 0.15), BunkerPlan.SCHACHT + Vector3(0, 12, 0),
		_oben("ruestkammer", 0.2, 4, 0.3), _oben("ruestkammer", 0.8, 4, 0.7), _oben("stollen_west", 0.5, 3, 0.5), _oben("stollen_ost", 0.5, 3, 0.5),
		_oben("stollen_stimmlabor", 0.5, 3, 0.5), _oben("stollen_lazarett", 0.5, 3, 0.5), _oben("stollen_sw", 0.4, 3, 0.5),
		_oben("stollen_so", 0.6, 3, 0.5), _oben("stollen_kaue", 0.5, 3, 0.5), _oben("stollen_nord", 0.5, 3, 0.5),
		_oben("reaktor", 0.2, 9, 0.3), _oben("reaktor", 0.8, 9, 0.8), _oben("krater", 0.3, 4, 0.3), _oben("krater", 0.7, 4, 0.7)],
		Vector2(2.0, 6.0), -10.0)
	var poltern := [load(KLANG + "impactMetal_heavy_000.wav"), load(KLANG + "impactMetal_heavy_001.wav"),
		load(KLANG + "impactPlate_heavy_000.wav"), load(KLANG + "platesHit1.wav")]
	bunker.umgebungsgeraeusch(poltern, [_oben("brecherhalle", 0.2, 6, 0.9), _oben("lokschuppen", 0.8, 5, 0.2), _oben("turbinenhalle", 0.8, 6, 0.1),
		_oben("reaktor", 0.5, 8, 0.1), _oben("kaue", 0.5, 7, 0.5), _oben("stollen_alt_2", 0.5, 2, 0.5), BunkerPlan.SCHACHT + Vector3(0, 16, 0),
		_oben("krater", 0.5, -8, 0.5)], Vector2(10.0, 26.0), -16.0)
