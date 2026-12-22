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
	["grubenwehr", "s", 5.8, "o", 4.5, 3.8],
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
# Gang, Längsachse Z, Ziel nach Norden/Westen, Ziel nach Süden/Osten.
const WEGE := [
	["gang_umlauf",true,BunkerPlan.LOHNHALLE,BunkerPlan.HAENGEBANK],
	["gang_wagen",true,BunkerPlan.WAGENHALLE,BunkerPlan.LOHNHALLE],
	["gang_wehr_wagen",false,BunkerPlan.WAGENHALLE,BunkerPlan.GRUBENWEHR],
	["gang_grubenwehr",true,BunkerPlan.GRUBENWEHR,BunkerPlan.LOHNHALLE],
	["gang_archiv",false,BunkerPlan.ARCHIV,BunkerPlan.HAENGEBANK],
	["gang_archiv_nord",true,BunkerPlan.LOHNHALLE,BunkerPlan.ARCHIV],
	["gang_archiv_ost",false,BunkerPlan.ARCHIV,BunkerPlan.LOHNHALLE],
	["gang_lueftung",true,BunkerPlan.ARCHIV,BunkerPlan.LUEFTUNG],
	["gang_leitstand",false,BunkerPlan.HAENGEBANK,BunkerPlan.LEITSTAND],
	["gang_warte_nord",false,BunkerPlan.LOHNHALLE,BunkerPlan.LEITSTAND],
	["gang_funk",true,BunkerPlan.LEITSTAND,BunkerPlan.FUNK],
	["gang_werkschutz",false,BunkerPlan.LOHNHALLE,BunkerPlan.WERKSCHUTZ],
	["gang_werkschutz_sued",true,BunkerPlan.WERKSCHUTZ,BunkerPlan.LEITSTAND],
	["gang_waffenkammer",false,BunkerPlan.WERKSCHUTZ,BunkerPlan.WAFFENKAMMER],
]


func _gaenge() -> void:
	for g: Array in WEGE:
		_gang(g[0],g[1])
		var achse := Vector3.BACK if g[1] else Vector3.RIGHT
		var quer := Vector3.RIGHT if g[1] else Vector3.BACK
		var breite := _r.size.x if g[1] else _r.size.y
		for i in 2:
			var ziel: int = g[2+i]
			var farbe: Color = Leitsystem.FARBEN[ziel]
			var richtung := achse * (-1 if i == 0 else 1)
			var text := Leitsystem.name_von(ziel)
			if g[0] == "gang_archiv_nord" and i == 0:
				text += "  →"
			elif g[0] == "gang_archiv_ost" and i == 0:
				text += "  ←"
			# Beidseitige Emailletafel an der Kabelbrücke. Über dem Gleis höher hängen.
			var hoch := 3.92 if g[0] in ["gang_umlauf","gang_wagen"] else 2.53
			var tafel := _mitte(hoch) + achse*0.38
			var dreh := 0.0 if g[1] else 90.0
			var spannweite := minf(3.2,breite-0.18)
			if i == 0:
				bau.block(tafel,Vector3(spannweite,0.42,0.09),_dunkel,false,dreh,false)
			bau.block(tafel-Vector3.UP*0.17-richtung*0.05,Vector3(spannweite,0.04,0.014),Stoffe.leucht(farbe,1.35),false,dreh,false)
			var schrift := _fertig_schild(text,tafel-richtung*0.052+Vector3.UP*0.025,-richtung,minf(0.0026,spannweite/(68.0*text.length())),farbe.lightened(0.48))
			schrift.shaded = false
			schrift.visibility_range_end = 24.0
			schrift.add_to_group(&"zechenweg")
			if i == 1:
				continue
			for seite: float in [-1,1]:
				var mitte := tafel+quer*seite*(spannweite/2.0-0.09)
				var hoehe := float(_raum.hoehe)-hoch-0.2
				bau.block(mitte+Vector3.UP*(0.2+hoehe/2),Vector3(0.035,hoehe,0.035),_blech,false,0,false)


## Was man auf der Zeche hört: Wasser tropft in den hohen Hallen, irgendwo schlägt Blech, in der Grubenwarte tickt es.
func _geraeusche() -> void:
	var y := BunkerPlan.ETAGE_HOEHE
	var tropfen := []
	for n: String in ["drip1", "drip2", "drip3", "drip4"]:
		tropfen.append(load(KLANG + n + ".ogg"))
	bunker.umgebungsgeraeusch(tropfen, [_oben("haengebank", 0.2, y + 6, 0.2), _oben("lohnhalle", 0.8, y + 6, 0.3),
		_oben("wagenhalle", 0.3, y + 6, 0.5), _oben("wagenhalle", 0.8, y + 6, 0.2), _oben("lueftung", 0.3, y + 7, 0.7),
		_oben("archiv", 0.5, y + 3, 0.6)], Vector2(3.0, 8.0), -12.0)
	var poltern := [load(KLANG + "impactMetal_heavy_000.wav"), load(KLANG + "impactPlate_heavy_000.wav"), load(KLANG + "platesHit1.wav")]
	bunker.umgebungsgeraeusch(poltern, [_oben("wagenhalle", 0.15, y + 5, 0.8), _oben("haengebank", 0.9, y + 6, 0.1),
		_oben("lueftung", 0.9, y + 6, 0.9), _oben("werkschutz", 0.2, y + 3, 0.1)], Vector2(14.0, 30.0), -14.0)
