class_name Kolonie
extends Koloniebau
## Die Zechenkolonie unter Tage (doku/kolonie.md): eine Etage mit Bahnhof, Barbarastraße, Marktplatz mit Kapelle,
## Hintergasse, Kneipe, Lichtspielen und Verwaltung. Werkschutz, Waffenkammer, Depot und Lüfterhaus sind die Räume der
## Zeche an derselben Stelle, das Rüstwerk ist die Armory 09 (armory.gd). Was sich mit dem Akt wandelt, meldet sich am Wandel an. Aufgerufen von Bunker._ready statt Kristallgrube, Zeche und Chefetage.


func alles() -> void:
	var wandel := Wandel.new()
	wandel.name = "Wandel"
	wandel.licht_netz = licht
	bunker.add_child(wandel)
	bunker.anker["wandel"] = wandel
	var umbau := Umbau.new().anlegen(bunker)   # Bauplätze: alle Räume übereinander, geschaltet wird in der Partie
	Haengebank.new(bunker).alles()   # Bahnhof Schacht 9 (Förderkorb steht still, Lastenaufzug zur Tiefen Börse)
	Wagenhalle.new(bunker).alles()   # Depot
	Armory09.new(bunker).alles()     # Armory 09: Rüstwerk mit Stimmwerk, wandelt sich mit jedem Akt (Mk I–III)
	Wetterwarte.new(bunker).alles()  # Lüfterhaus
	Werkschutz.new(bunker).alles()
	Waffenkammer.new(bunker).alles()
	Barbarastrasse.new(bunker).alles()
	Marktplatz.new(bunker).alles()
	Kneipe.new(bunker).alles()
	umbau.bauen()   # Lohnbüro/Sprengmeisterei, Lichtspiele/Kristallgarten und die falschen Räume, dazu ihre Türen
	Schichtbau.new(bunker).alles()     # Schichttafel und Umschmelze in Bajos Börse
