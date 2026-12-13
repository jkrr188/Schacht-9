class_name Leitsystem
extends Einrichtung
## Orientierung auf allen drei Etagen: Jeder Bereich hat eine Farbe (FARBEN). In dieser Farbe läuft eine
## Leitlinie am Boden vom Förderschacht bis in den Bereich, hängt ein Wegweiser über jedem Schott und ist der Bereich
## im Lageplan an der Wand eingefärbt („Sie sind hier“). Nur Farbe und Schrift: keine Kollision, keine Lampe.
## Orte in echten Metern (wie leben.gd). Eine neue Linie ist eine Zeile in LINIEN, ein neuer Plan eine in PLAENE.

const FARBEN := {
	BunkerPlan.EMPFANG: Color("c8b493"),
	BunkerPlan.KONFERENZ: Color("c47743"),
	BunkerPlan.SALON: Color("a74943"),
	BunkerPlan.BIBLIOTHEK: Color("629584"),
	BunkerPlan.SPEISESAAL: Color("c39258"),
	BunkerPlan.DIREKTION: Color("e1b454"),
	BunkerPlan.GEMAECHER: Color("978176"),
	BunkerPlan.PRIVATLABOR: Color("6ab0c7"),
	BunkerPlan.EINGANG: Color(0.8, 0.8, 0.74),
	BunkerPlan.BRECHER: Color(0.92, 0.7, 0.1),
	BunkerPlan.KAUE: Color(0.2, 0.46, 0.92),
	BunkerPlan.WERKSTATT: Color(0.95, 0.42, 0.06),
	BunkerPlan.STIMMLABOR: Color(0.62, 0.4, 0.95),
	BunkerPlan.TURBINE: Color(0.9, 0.42, 0.14),
	BunkerPlan.REAKTOR: Color(0.2, 0.9, 0.85),
	BunkerPlan.LAZARETT: Color(0.3, 0.8, 0.45),
	BunkerPlan.KRATER: Color(0.45, 0.75, 1.0),
	BunkerPlan.STOLLEN: Color(0.64, 0.46, 0.24),
	BunkerPlan.HAENGEBANK: Color(0.8, 0.8, 0.74),
	BunkerPlan.LEITSTAND: Color(0.2, 0.46, 0.92),
	BunkerPlan.ARCHIV: Color(0.64, 0.46, 0.24),
	BunkerPlan.FUNK: Color(0.28, 0.76, 0.3),
	BunkerPlan.LUEFTUNG: Color(0.06, 0.72, 0.74),
	BunkerPlan.WAFFENKAMMER: Color(0.85, 0.15, 0.1),
	BunkerPlan.LOHNHALLE: Color(0.92, 0.62, 0.2),
	BunkerPlan.WAGENHALLE: Color(0.62, 0.36, 0.22),
	BunkerPlan.WERKSCHUTZ: Color(0.95, 0.82, 0.12),
	BunkerPlan.GRUBENWEHR: Color(0.95, 0.42, 0.08),
}
## Kurze Namen für Schilder (sonst BunkerPlan.NAMEN)
const KURZ := {BunkerPlan.BRECHER: "Brecher", BunkerPlan.TURBINE: "Turbinen", BunkerPlan.REAKTOR: "Reaktor", BunkerPlan.KRATER: "Krater",
	BunkerPlan.FUNK: "Fernmelde", BunkerPlan.EINGANG: "Schacht", BunkerPlan.HAENGEBANK: "Schacht"}

## Schotte ohne Tafel: Dort steht der Name schon groß an der Wand über dem Durchgang.
const OHNE_TAFEL := [[BunkerPlan.HAENGEBANK, BunkerPlan.LOHNHALLE]]

const GRUPPE_PLAENE := &"lageplaene"
const AUSLEGER := 0.34       ## so weit hängt ein Leuchtkasten vor der Wand (vor dem Rahmen des Schotts)
const BREITE := 0.11        ## Breite einer Leitlinie
const PLAN_BREITE := 2.3    ## Breite eines Lageplans an der Wand
const PLAN_PIXEL := 3.0     ## Bildpunkte je Meter im Lageplan

## Leitlinien: Etage, Bereich (Farbe und Name), Weg als x/z-Paare ab dem Schacht. Die Wege meiden Regale und Tische.
## „schrift“: Stellen, an denen der Name auf dem Boden steht: x, z und wohin die Oberkante der Buchstaben zeigt
## (N, S, W, O). Am Schacht zeigen alle nach Norden: Wer aus der Schleuse kommt, liest sie im Stehen.
const LINIEN := [
	# untere Etage: In der Grube führen Schilder und das Gleis, am Boden nur der kurze Weg vom Korb in die Rüstkammer
	{"etage": 0, "bereich": BunkerPlan.WERKSTATT, "weg": [0.0, 5.6, 0.0, -6.4], "schrift": [[0.45, 4.6, "O"]]},
	# mittlere Etage ab dem Schachttor der Hängebank (Süden): um das Schachtgerüst herum, ineinander geschachtelt
	{"etage": 1, "bereich": BunkerPlan.LEITSTAND, "weg": [0.0, 10.4, 0.0, 12.5, 10.9, 12.5, 10.9, 5.2, 19.0, 5.2], "schrift": [[5.4, 12.95, "N"]]},
	{"etage": 1, "bereich": BunkerPlan.FUNK, "weg": [0.3, 10.4, 0.3, 12.2, 10.6, 12.2, 10.6, 4.9, 27.6, 4.9, 27.6, 15.0], "schrift": [[5.4, 11.75, "N"]]},
	{"etage": 1, "bereich": BunkerPlan.ARCHIV, "weg": [-0.3, 10.4, -0.3, 12.0, -11.5, 12.0, -11.5, 7.7, -19.0, 7.7], "schrift": [[-6.0, 12.45, "N"]]},
	{"etage": 1, "bereich": BunkerPlan.LOHNHALLE, "weg": [-0.6, 10.4, -3.9, 10.4, -3.9, -12.0], "schrift": [[-3.45, 3.0, "O"]]},
]
const OBEN := {"N": Vector3(0, 0, -1), "S": Vector3(0, 0, 1), "W": Vector3(-1, 0, 0), "O": Vector3(1, 0, 0)}

## Lagepläne: Etage, Ort an der Wand (x, Höhe über dem Boden, z), Normale der Wand.
const PLAENE := [
	{"etage": 2, "ort": Vector3(-5.0,1.8,1.68), "normale": Vector3.BACK},
	{"etage": 0, "ort": Vector3(4.4, 1.75, 0.0), "normale": Vector3(0, 0, 1)},
	{"etage": 0, "ort": Vector3(-19.6, 1.75, 8.6), "normale": Vector3(-1, 0, 0)},
	{"etage": 0, "ort": Vector3(19.6, 1.75, -3.6), "normale": Vector3(1, 0, 0)},
	{"etage": 1, "ort": Vector3(0.0, 1.75, -2.8), "normale": Vector3(0, 0, 1)},
]

var _linienstoff := {}
var _tafelstoff := {}
var _karten := {}


func alles() -> void:
	_dunkel = Stoffe.metall(Color(0.1, 0.1, 0.1), 0.6, 0.7)
	for l: Dictionary in LINIEN:
		_leitlinie(l)
	for s: Dictionary in BunkerPlan.SCHOTTE:
		if FARBEN.has(s.von) and FARBEN.has(s.nach):
			_wegweiser(s.von, s.nach)
	if Steuerung.modus == Steuerung.WELLEN:
		_bodenschrift("KLUB 09   ↑",Vector3(0,12,14.95),Vector3.BACK,Color("53dfcb"),0.0033)
		_bodenschrift("BAJO   ↑",Vector3(0,15.2,22.58),Vector3.BACK,Color("53dfcb"),0.0019)
		_bodenschrift("CASINO",Vector3(-1.75,15.2,23.09),Vector3.FORWARD,Color("ffb553"),0.002)
		var namen := ["Schmieden","Stimmen","Mutationen","Druck","Stecker","Lampen"]
		var ids := ["eisen","klang","blut","glut","strom","schatten"]
		for i in ids.size():
			var m: Stationsmaschine = bunker.anker["maschine_"+ids[i]]
			var pult := m.konsole.global_transform
			var farbe: Color = Zweige.ZWEIGE[ids[i]].farbe
			_bodenschrift("◆   "+Sprache.t(namen[i]).to_upper(),pult.origin+pult.basis.z*1.52,-pult.basis.z,farbe,0.0021)
	for p: Dictionary in PLAENE:
		_lageplan(p.etage, p.ort, p.normale)


static func name_von(bereich: int) -> String:
	return Sprache.t(KURZ.get(bereich, BunkerPlan.NAMEN[bereich])).to_upper()


# --- Leitlinien ----------------------------------------------------------------------------------

func _stoff_der_linie(bereich: int) -> Material:
	if not _linienstoff.has(bereich):
		var f: Color = FARBEN[bereich]
		_linienstoff[bereich] = Stoffe.farbe(Color(f.r * 0.8, f.g * 0.8, f.b * 0.8), 0.62)
	return _linienstoff[bereich]


func _stoff_der_tafel(bereich: int) -> Material:
	if not _tafelstoff.has(bereich):
		_tafelstoff[bereich] = Stoffe.leucht((FARBEN[bereich] as Color).darkened(0.1), 0.9)
	return _tafelstoff[bereich]


## Malt die Linie Stück für Stück: Jedes Stück liegt auf der Render-Ebene des Bereichs, durch den es läuft
## (sonst bliebe es dunkel oder leuchtete im Licht des Nachbarraums).
func _leitlinie(l: Dictionary) -> void:
	var y: float = int(l.etage) * BunkerPlan.ETAGE_HOEHE
	var weg: Array = l.weg
	var stoff := _stoff_der_linie(l.bereich)
	for i in range(0, weg.size() - 2, 2):
		var a := Vector3(weg[i], y, weg[i + 1])
		var b := Vector3(weg[i + 2], y, weg[i + 3])
		var laenge := a.distance_to(b)
		var richtung := (b - a) / laenge
		var dreh := rad_to_deg(atan2(richtung.x, richtung.z))
		# an den Ecken eine halbe Breite überlappen, damit der Knick geschlossen ist
		var von := -BREITE / 2.0 if i > 0 else 0.0
		var bis := laenge + (BREITE / 2.0 if i + 4 < weg.size() else 0.0)
		var start := von
		var bereich := _bereich_bei(a + richtung * 0.3)
		var s := von
		while s < bis:
			s = minf(s + 0.2, bis)
			var hier := _bereich_bei(a + richtung * s)
			if s >= bis or (hier >= 0 and hier != bereich):
				if bereich >= 0 and s - start > 0.01:
					bau.ebene = Bunker.ebene_von(bereich)
					bau.block(a + richtung * ((start + s) / 2.0) + Vector3(0, 0.011, 0), Vector3(BREITE, 0.008, s - start), stoff, false, dreh, false)
				start = s
				if hier >= 0:
					bereich = hier
	for ort: Array in l.get("schrift", []):
		_bodenschrift(name_von(l.bereich), Vector3(ort[0], y, ort[1]), OBEN[ort[2]], FARBEN[l.bereich])


func _bereich_bei(ort: Vector3) -> int:
	return BunkerPlan.bereich_von(ort + Vector3(0, 0.5, 0))


## Schablonenschrift flach auf dem Boden (abgenutzt, Schilder); oben: wohin die Oberkante der Buchstaben zeigt.
func _bodenschrift(text: String, ort: Vector3, oben: Vector3, farbe: Color, groesse := 0.0028) -> void:
	var bereich := _bereich_bei(ort)
	if bereich < 0:
		return
	var s := Label3D.new()
	s.text = text
	s.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # schon übersetzt (name_von)
	s.font_size = 96
	s.pixel_size = groesse
	s.modulate = Color(farbe.r, farbe.g, farbe.b, 0.8)
	s.outline_size = 0
	s.position = ort + Vector3(0, 0.02, 0)
	s.rotation = Vector3(-PI / 2.0, atan2(-oben.x, -oben.z), 0)
	s.layers = Bunker.ebene_von(bereich)
	s.shaded = true
	s.double_sided = false
	Schilder.gestalten(s, "schablone", s.modulate)
	bau.wurzel.add_child(s)


# --- Wegweiser über den Schotten -----------------------------------------------------------------

## Über dem Schott hängt auf der Raumseite eine Tafel in der Farbe des Bereichs dahinter, darunter klein, wohin es
## von dort weitergeht. Auf der Gangseite steht der Name des Raums auf dem Boden vor dem Schott.
func _wegweiser(von: int, nach: int) -> void:
	var lage := BunkerPlan.schott_lage(von, nach)
	if lage.is_empty():
		return
	var raum: Dictionary = BunkerPlan.RAEUME[lage.raum]
	var hier: int = raum.bereich
	var drueben: int = nach if hier == von else von
	var n: Vector3 = lage.normale
	var mitte: Vector3 = lage.mitte
	# Raumseite: Leuchtkasten über dem Durchgang, an zwei Auslegern vor dem Rahmen des Schotts. Oben der Name des
	# Bereichs dahinter in dessen Farbe, darunter klein, wohin es von dort weitergeht. Niedrige Räume (Kantine,
	# Leitstand) haben dafür keinen Platz, dort führen Linien und Bodenschrift.
	var platz: float = raum.hoehe - lage.hoehe
	if platz > 1.5 and not [von, nach] in OHNE_TAFEL:
		var hoch := true
		bau.ebene = Bunker.ebene_von(hier)
		var text := name_von(drueben)
		var weiter := _weiter_von(drueben, hier) if hoch else PackedStringArray()
		var zusatz := "→ " + " · ".join(weiter)
		var punkt := 0.0036 if hoch else 0.0026
		var feld := 0.44 if hoch else 0.3
		var leiste := 0.2 if not weiter.is_empty() else 0.0
		var breite := maxf(text.length() * punkt * 56.0 + 0.5, zusatz.length() * 0.0016 * 56.0 + 0.3 if leiste > 0.0 else 0.0)
		var mitte_y: float = lage.hoehe + 1.05
		var vorn := mitte - n * (BunkerPlan.WAND / 2.0 + AUSLEGER) + Vector3(0, mitte_y, 0)
		var dreh := rad_to_deg(atan2(-n.x, -n.z))
		var quer := Vector3(n.z, 0, -n.x)
		bau.block(vorn + n * 0.05 + Vector3(0, -leiste / 2.0, 0), Vector3(breite + 0.08, feld + leiste + 0.08, 0.1), _dunkel, false, dreh, false)
		bau.block(vorn, Vector3(breite, feld, 0.02), _stoff_der_tafel(drueben), false, dreh, false)
		for seite in [-1.0, 1.0]:
			bau.block(vorn + n * (AUSLEGER / 2.0 + 0.05) + quer * seite * (breite / 2.0 - 0.1), Vector3(0.05, 0.05, AUSLEGER), _dunkel, false, dreh, false)
		_fertig(text, vorn - n * 0.013, -n, punkt, Color(0.04, 0.04, 0.04)).shaded = false
		if leiste > 0.0:
			_fertig(zusatz, vorn - n * 0.003 + Vector3(0, -feld / 2.0 - leiste / 2.0, 0), -n, 0.0016, Color(0.9, 0.88, 0.8)).shaded = false
	# Gangseite: Name des Raums auf dem Boden vor dem Schott, rechts neben der Gangmitte (dort laufen die Linien)
	var rechts := Vector3(n.z, 0, -n.x)
	_bodenschrift(name_von(hier), mitte + n * 1.3 + rechts * 1.25, -n, FARBEN[hier])
	# Gehört der Gang zum Bereich drüben, endet er dort an einer offenen Tür: dessen Name für den Weg hinaus
	if (BunkerPlan.RAEUME[lage.gang] as Dictionary).bereich != hier:
		_bodenschrift(name_von(drueben), mitte + n * 3.0 - rechts * 1.25, n, FARBEN[drueben])


## Namen der Bereiche, in die es von bereich aus weitergeht (ohne den, aus dem man kommt).
func _weiter_von(bereich: int, ohne: int) -> PackedStringArray:
	var liste := PackedStringArray()
	for s: Dictionary in BunkerPlan.SCHOTTE:
		if s.von != bereich and s.nach != bereich:
			continue
		var ziel: int = s.nach if s.von == bereich else s.von
		if ziel != ohne and FARBEN.has(ziel) and BunkerPlan.etage_des_bereichs(ziel) == BunkerPlan.etage_des_bereichs(bereich):
			liste.append(name_von(ziel))
	return liste


## Schild mit fertig übersetztem Text (Label3D soll ihn nicht noch einmal übersetzen).
func _fertig(text: String, ort: Vector3, normale: Vector3, groesse: float, farbe: Color) -> Label3D:
	var s := Label3D.new()
	s.text = text
	s.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	s.font_size = 96
	s.pixel_size = groesse
	s.modulate = farbe
	s.outline_size = 0
	s.position = ort
	s.rotation.y = atan2(normale.x, normale.z)
	s.layers = bau.ebene
	s.shaded = true
	s.double_sided = false
	Schilder.gestalten(s, "druck", farbe)
	bau.wurzel.add_child(s)
	return s


# --- Lagepläne -----------------------------------------------------------------------------------

## Räume einer Etage, die auf dem Plan stehen (die Geheimkammer natürlich nicht).
static func raeume_im_plan(etage: int) -> Array:
	return BunkerPlan.RAEUME.filter(func(r: Dictionary) -> bool: return r.etage == etage and not String(r.name).contains("geheim") and not r.name in ["pokerraum","gang_poker"] and (not r.has("kammer") or r.name=="markt"))


static func grenze_der_etage(etage: int) -> Rect2:
	var raeume := raeume_im_plan(etage)
	var g: Rect2 = raeume[0].rechteck
	for r: Dictionary in raeume:
		g = g.merge(r.rechteck)
	return g.grow(4.0)


## Bild des Grundrisses: Norden oben, jeder Raum in der Farbe seines Bereichs, Gänge dunkler, der Schacht weiß.
static func karte_malen(etage: int) -> Image:
	var g := grenze_der_etage(etage)
	var bild := Image.create(int(g.size.x * PLAN_PIXEL), int(g.size.y * PLAN_PIXEL), false, Image.FORMAT_RGBA8)
	bild.fill(Color(0.05, 0.07, 0.065))
	for r: Dictionary in raeume_im_plan(etage):
		var f: Color = FARBEN.get(r.bereich, Color(0.4, 0.4, 0.4))
		var feld := Rect2i(Vector2i(((r.rechteck as Rect2).position - g.position) * PLAN_PIXEL), Vector2i((r.rechteck as Rect2).size * PLAN_PIXEL))
		bild.fill_rect(feld.grow(1), f.darkened(0.15))
		bild.fill_rect(feld, f.darkened(0.62 if r.get("gang", false) else 0.38))
	var schacht := (Vector2(BunkerPlan.SCHACHT.x, BunkerPlan.SCHACHT.z) - g.position) * PLAN_PIXEL
	bild.fill_rect(Rect2i(Vector2i(schacht) - Vector2i(5, 5), Vector2i(11, 11)), Color(0.95, 0.95, 0.9))
	bild.fill_rect(Rect2i(Vector2i(schacht) - Vector2i(3, 3), Vector2i(7, 7)), Color(0.08, 0.08, 0.08))
	return bild


func _karte(etage: int) -> Material:
	if not _karten.has(etage):
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(karte_malen(etage))
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.roughness = 0.6
		m.emission_enabled = true   # ein Hauch Eigenlicht: auch bei Notlicht lesbar
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.45
		_karten[etage] = m
	return _karten[etage]


## Tafel an der Wand: Grundriss der Etage, Namen der Bereiche, roter Punkt „Sie sind hier“.
func _lageplan(etage: int, ort: Vector3, normale: Vector3) -> void:
	var boden: float = etage * BunkerPlan.ETAGE_HOEHE
	var wand := Vector3(ort.x, boden + ort.y, ort.z)
	var bereich := _bereich_bei(Vector3(wand.x, boden, wand.z) + normale * 0.6)
	if bereich < 0:
		return
	var ebene := Bunker.ebene_von(bereich)
	var g := grenze_der_etage(etage)
	var m := PLAN_BREITE / g.size.x
	var hoch := g.size.y * m
	var halter := Node3D.new()
	halter.name = "Lageplan"
	halter.add_to_group(GRUPPE_PLAENE)
	halter.position = wand + normale * 0.19   # vor dem Sockelanstrich der Wand
	halter.rotation.y = atan2(normale.x, normale.z)
	bau.wurzel.add_child(halter)
	Geheimtuer._teil(halter, Vector3(0, 0.0, -0.04), Vector3(PLAN_BREITE + 0.14, hoch + 0.44, 0.1), _dunkel, ebene, false)
	var karte := MeshInstance3D.new()
	var flaeche := QuadMesh.new()
	flaeche.size = Vector2(PLAN_BREITE, hoch)
	flaeche.material = _karte(etage)
	karte.mesh = flaeche
	karte.position = Vector3(0, 0, 0.018)
	karte.layers = ebene
	karte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halter.add_child(karte)
	var titel := tr("LAGEPLAN · EBENE %d") % (-3 + etage) + "     [ " + Steuerung.taste("uebersicht") + " ]"
	_planschrift(halter, titel, Vector3(0, hoch / 2.0 + 0.11, 0.02), 0.0016, Color(0.9, 0.86, 0.7), ebene)
	# Namen: einmal je Bereich, im größten Raum
	var groesster := {}
	for r: Dictionary in raeume_im_plan(etage):
		if r.get("gang", false):
			continue
		if not groesster.has(r.bereich) or (r.rechteck as Rect2).get_area() > (groesster[r.bereich].rechteck as Rect2).get_area():
			groesster[r.bereich] = r
	for b: int in groesster:
		var mitte: Vector2 = (groesster[b].rechteck as Rect2).get_center()
		_planschrift(halter, name_von(b), _auf_dem_plan(mitte, g, m), 0.00066, Color(0.97, 0.97, 0.94), ebene)
	if bunker.nebenraeume.notnetz:
		var netz := bunker.nebenraeume.notnetz
		for i in range(etage*4,etage*4+4):
			var p := netz.punkte[i].position
			var ort_sos := _auf_dem_plan(Vector2(p.x,p.z),g,m)
			_planschrift(halter,"SOS",ort_sos+Vector3(0,0,0.003),0.00055,Color("ffcb69"),ebene)
	# Sie sind hier: roter Punkt im Plan, die Erklärung steht unten in der Leiste
	var rot := Stoffe.leucht(Color(1.0, 0.1, 0.06), 2.5)
	var hier := _auf_dem_plan(Vector2(wand.x, wand.z) + Vector2(normale.x, normale.z) * 1.5, g, m)
	Geheimtuer._teil(halter, hier + Vector3(0, 0, 0.004), Vector3(0.04, 0.04, 0.012), rot, ebene, false)
	Geheimtuer._teil(halter, Vector3(-0.34, -hoch / 2.0 - 0.11, 0.024), Vector3(0.04, 0.04, 0.012), rot, ebene, false)
	_planschrift(halter, tr("SIE SIND HIER"), Vector3(0.02, -hoch / 2.0 - 0.11, 0.02), 0.0011, Color(1.0, 0.4, 0.34), ebene)
	if etage == 0:
		# Bleistiftkritzelei dort, wo auf dem Plan nichts ist
		var k: Rect2 = BunkerPlan.raum("geheimkammer").rechteck
		_planschrift(halter, "K ?", _auf_dem_plan(k.get_center(), g, m), 0.0006, Color(0.75, 0.75, 0.78, 0.55), ebene)


func _auf_dem_plan(ort: Vector2, g: Rect2, m: float) -> Vector3:
	var mitte := g.get_center()
	return Vector3((ort.x - mitte.x) * m, -(ort.y - mitte.y) * m, 0.02)


func _planschrift(halter: Node3D, text: String, ort: Vector3, groesse: float, farbe: Color, ebene: int) -> void:
	var s := Label3D.new()
	s.text = text
	s.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	s.font_size = 96
	s.pixel_size = groesse
	s.modulate = farbe
	s.font = Schilder.schrift("druck")
	s.outline_size = 12
	s.outline_modulate = Color(0, 0, 0, 0.8)
	s.position = ort
	s.layers = ebene
	s.shaded = false
	s.double_sided = false
	halter.add_child(s)
