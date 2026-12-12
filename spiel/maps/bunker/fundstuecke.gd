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
	[0, "aufsatz", "trommel", -27.8, 16.1, 180.0],        # Brecherhalle, Südwand
	[0, "aufsatz", "schalldaempfer", -58.0, 32.1, 0.0],   # Stimmlabor, Westwand neben den gestimmten Proben: Ruhe bitte
	[0, "aufsatz", "laser", -31.6, 60.0, -90.0],          # Lazarett, im Bogen des Gleises
	[0, "aufsatz", "praezisionslauf", 57.2, 51.3, 0.0],   # Turbinenhalle, Nordostecke
	[0, "aufsatz", "zielfernrohr", -68.2, 33.4, -90.0],   # Fundort am Ende des Alten Stollens
	[0, "modul", "kopflampe", 40.6, 24.8, 0.0],           # Kaue, vor der Lampenstube
	[0, "modul", "leisesohlen", 77.4, 26.2, 0.0],         # Kantine, hinter den Automaten
	[0, "kern", "", 14.6, 70.2, -90.0],                   # Kristallreaktor, Ostwand
	# mittlere Etage
	[1, "aufsatz", "rotpunkt", 9.6, -2.5, 0.0],           # Hängebank, Nordwand hinter den Spinden
	[1, "aufsatz", "holo", 17.3, -18.6, 90.0],            # Grubenwarte, Nordwestecke
	[1, "aufsatz", "schnellwechsel", -17.3, -4.6, -90.0], # Markscheiderei, Nordostecke
	[1, "aufsatz", "feinabzug", -15.6, 38.7, 180.0],      # Wetterwarte, Südostecke unter dem Lüfter
	[1, "kern", "", 38.7, 30.1, -90.0],                   # Fernmeldezentrale, Südostecke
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
