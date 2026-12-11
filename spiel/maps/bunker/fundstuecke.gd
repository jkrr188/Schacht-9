class_name Fundstuecke
extends Einrichtung
## Fundstücke in den beiden unteren Etagen: Aufsätze, Anzugmodule und Resonanzkerne, die jemand liegen gelassen hat.
## Jedes liegt auf einer offenen Feldkiste, kostet nichts und ist einmal je Partie zu haben (kaufen/fundstueck.gd).
## Sie liegen hinter den Schotten und in den Ecken, in die man sonst nicht schaut: Wer die Map abläuft, rüstet seine
## Waffe und seinen Anzug auf, ohne an Werkbank und Anzugstation zu sparen. Alle zusammen sind ein Satz der Sammlung.
## Orte in echten Metern; ein neues Fundstück ist eine Zeile in ORTE.

const LOHN := 1000

## Etage, Art, Kennung, x, z, Drehung der Kiste (Grad)
const ORTE := [
	# untere Etage
	[0, "aufsatz", "griff", 9.0, -20.3, 0.0],             # Rüstkammer, Nordwand
	[0, "aufsatz", "trommel", -31.0, 16.0, 8.0],          # Lager, Südwand
	[0, "aufsatz", "laser", -46.6, -33.4, 90.0],         # Labor, neben der Tankreihe
	[0, "aufsatz", "praezisionslauf", 29.6, -17.5, 4.0],  # Generatorraum, Südwand
	[0, "aufsatz", "schalldaempfer", -59.2, -26.0, 0.0],  # Isolierstation: Ruhe bitte
	[0, "aufsatz", "zielfernrohr", -21.3, 44.0, -10.0],   # Schlafsaal, bei der Wache
	[0, "modul", "restlicht", -57.2, 2.0, 5.0],           # Krankenstation, Südwand
	[0, "modul", "leisesohlen", 69.1, -41.0, 90.0],       # Pumpwerk, hinterste Ecke
	[0, "kern", "", 15.6, -66.2, 30.0],                   # Reaktorhalle, Nordostecke
	# mittlere Etage
	[1, "aufsatz", "rotpunkt", -7.5, 5.5, 90.0],          # Hängebank, Westwand
	[1, "aufsatz", "holo", 12.3, -3.6, 0.0],              # Leitstand, Südostecke
	[1, "aufsatz", "schnellwechsel", -15.0, 2.3, 0.0],    # Archiv, Nordwand
	[1, "aufsatz", "feinabzug", -6.5, -26.9, 0.0],        # Lüftungszentrale, Südostecke
	[1, "kern", "", 35.6, 11.5, 90.0],                    # Funkzentrale, Südostecke
]


func alles() -> void:
	bunker.sammlung.satz("fundstuecke", "Fundstücke", LOHN)
	for o: Array in ORTE:
		_fundstueck(o[0], o[1], o[2], Vector3(o[3], o[0] * BunkerPlan.ETAGE_HOEHE, o[4]), o[5])


func _fundstueck(etage: int, art: String, kennung: String, fuss: Vector3, drehung: float) -> Fundstueck:
	var bereich := BunkerPlan.bereich_von(fuss + Vector3(0, 0.5, 0))
	if bereich < 0:
		push_error("Fundstück %s liegt in keinem Raum (%s, Etage %d)" % [kennung, fuss, etage])
		return null
	bau.ebene = Bunker.ebene_von(bereich)
	# Feldkiste: oliv, Deckel aufgeklappt an der Rückseite, Beschläge
	var oliv := Stoffe.farbe(Color(0.2, 0.24, 0.15), 0.8)
	var beschlag := Stoffe.metall(Color(0.12, 0.12, 0.12), 0.6, 0.7)
	var quer := Basis(Vector3.UP, deg_to_rad(drehung))
	bau.block(fuss + Vector3(0, 0.17, 0), Vector3(0.62, 0.34, 0.42), oliv, true, drehung)
	bau.block(fuss + quer * Vector3(0, 0.5, -0.24), Vector3(0.62, 0.36, 0.04), oliv, false, drehung, false)
	for x in [-0.22, 0.22]:
		bau.block(fuss + quer * Vector3(x, 0.17, 0.215), Vector3(0.05, 0.3, 0.012), beschlag, false, drehung, false)
	var f := Fundstueck.new().fuer(art, kennung, bau.ebene)
	bunker.add_child(f)
	f.global_position = fuss + Vector3(0, 0.34, 0)
	f.rotation.y = deg_to_rad(drehung)
	bunker.sammlung.teil("fundstuecke")
	f.genommen.connect(bunker.sammlung.gefunden.bind("fundstuecke").unbind(1))
	return f
