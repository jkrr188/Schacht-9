class_name Kolonie
extends Koloniebau
## Die Zechenkolonie unter Tage (doku/kolonie.md): eine Etage mit Bahnhof, Barbarastraße, Marktplatz mit Kapelle,
## Hintergasse, Kneipe, Lichtspielen und Verwaltung. Rüstwerk, Werkschutz, Waffenkammer, Depot und Lüfterhaus sind die
## Räume der Zeche an derselben Stelle. Aufgerufen von Bunker._ready statt Kristallgrube, Zeche und Chefetage.


func alles() -> void:
	Haengebank.new(bunker).alles()   # Bahnhof Schacht 9 (Förderkorb steht still, Lastenaufzug zur Tiefen Börse)
	Wagenhalle.new(bunker).alles()   # Depot
	Grubenwehr.new(bunker).alles()   # Rüstwerk
	Wetterwarte.new(bunker).alles()  # Lüfterhaus
	Werkschutz.new(bunker).alles()
	Waffenkammer.new(bunker).alles()
	Barbarastrasse.new(bunker).alles()
	Marktplatz.new(bunker).alles()
	Kneipe.new(bunker).alles()
	Lichtspiele.new(bunker).alles()
	Schichtbau.new(bunker).alles()     # Schichttafel und Umschmelze in Bajos Börse
