class_name Anzugkammer
extends Ausbau
## Anzugkammer östlich der Werkstatt: der Raum, in dem die Schutzanzüge ausgegeben, geprüft und aufgerüstet werden.
## Man kommt durch einen Durchbruch in der Ostwand der Werkstatt und eine Dekon-Schleuse herein. An der Ostwand
## steht die Anzugstation auf einem markierten Feld unter einem Lichtring, flankiert von zwei Ladesäulen. An der
## Nordwand hängen die Anzüge in Glasspinden (einer fehlt), im Westen der Prüfstand, im Süden Sauerstoff und Helme.
## Die Kammer ist eine Sackgasse ohne Einstieg: gut zu halten, schlecht zu verlassen.
## Orte über _ort (Meter von der West- bzw. Nordwand, negativ von Ost bzw. Süd).

const ORANGE := Color(0.78, 0.42, 0.1)

var _rahmen: Material
var _anzug: Material
var _visier: Material
var _blau: Material


func alles() -> void:
	_blech = Stoffe.metall(Color(0.34, 0.36, 0.36), 0.5, 0.8)
	_dunkel = Stoffe.metall(Color(0.1, 0.1, 0.1), 0.6, 0.7)
	_rahmen = Stoffe.metall(Color(0.16, 0.18, 0.2), 0.45, 0.8)
	_anzug = Stoffe.farbe(ORANGE, 0.7)
	_visier = Stoffe.metall(Color(0.05, 0.07, 0.09), 0.15, 0.9)
	_blau = Stoffe.leucht(Color(0.45, 0.7, 1.0), 1.6)
	_bereich(BunkerPlan.WERKSTATT)
	_in("anzugkammer")
	_station()
	_spinde_mit_anzuegen()
	_schleuse_dekon()
	_pruefstand()
	_sauerstoff()
	_bank()
	_gefallener()
	_licht_und_schilder()


## Anzugstation an der Ostwand, davor das markierte Feld, darüber der Lichtring, links und rechts Ladesäulen.
func _station() -> void:
	var mitte_z := _r.size.y / 2.0
	bunker.anzugstation_aufstellen(_ort(-0.001, 0, mitte_z), Vector3(-1, 0, 0))
	# Feld am Boden: dunkle Platte mit Warnrand
	var feld := _ort(-2.0, 0.012, mitte_z)
	bau.block(feld, Vector3(3.2, 0.02, 4.6), Stoffe.metall(Color(0.13, 0.14, 0.15), 0.55, 0.6), false, 0.0, false)
	for z in [-2.3, 2.3]:
		bau.block(feld + Vector3(0, 0.006, z), Vector3(3.2, 0.022, 0.16), Stoffe.warnstreifen(), false, 0.0, false)
	bau.block(feld + Vector3(-1.6, 0.006, 0), Vector3(0.16, 0.022, 4.76), Stoffe.warnstreifen(), false, 0.0, false)
	# Ladesäulen: Stahlschrank bis fast zur Decke, Leuchtband, Schlauch zum Lichtring
	for s in [-1.0, 1.0]:
		var fuss := _ort(-0.32, 0, mitte_z + s * 2.25)
		bau.block(fuss + Vector3(0, 1.7, 0), Vector3(0.6, 3.4, 0.6), _rahmen, true)
		bau.block(fuss + Vector3(-0.305, 1.7, 0), Vector3(0.02, 2.6, 0.1), _blau, false, 0.0, false)
		bau.block(fuss + Vector3(-0.31, 0.5, 0), Vector3(0.03, 0.5, 0.4), Stoffe.warnstreifen(), false, 0.0, false)
		bau.block(fuss + Vector3(0, 3.45, 0), Vector3(0.7, 0.1, 0.7), _dunkel, false, 0.0, false)
		_rohr(fuss + Vector3(-0.1, 3.5, 0), _ort(-2.0, 4.0, mitte_z + s * 1.7), 0.05, Stoffe.farbe(Color(0.08, 0.08, 0.09), 0.9))
	# Lichtring unter der Decke
	var ring := _ort(-2.0, 4.0, mitte_z)
	for z in [-1.7, 1.7]:
		bau.block(ring + Vector3(0, 0, z), Vector3(3.6, 0.16, 0.16), _dunkel, false, 0.0, false)
	for x in [-1.7, 1.7]:
		bau.block(ring + Vector3(x, 0, 0), Vector3(0.16, 0.16, 3.6), _dunkel, false, 0.0, false)
	for x in [-1.7, 1.7]:
		for z in [-1.7, 1.7]:
			_rohr(ring + Vector3(x, 0, z), ring + Vector3(x, 0.6, z), 0.03, _dunkel)
			bau.block(ring + Vector3(x * 0.8, -0.1, z * 0.8), Vector3(0.3, 0.06, 0.3), Stoffe.leucht(Color(0.85, 0.92, 1.0), 2.2), false, 0.0, false)
	licht.haengelampe(ring + Vector3(0, 0.1, 0), false, false, 7.0, 60.0)


## Fünf Glasspinde an der Nordwand: vier Anzüge am Haken, der fünfte Spind steht offen und ist leer.
func _spinde_mit_anzuegen() -> void:
	var glas := Stoffe.glas(Color(0.7, 0.85, 0.9, 0.14))
	for i in 5:
		var fuss := _ort(1.75 + i * 1.15, 0, 0.36)
		bau.block(fuss + Vector3(0, 1.2, -0.3), Vector3(1.1, 2.4, 0.06), _rahmen, false)
		for x in [-0.53, 0.53]:
			bau.block(fuss + Vector3(x, 1.2, 0), Vector3(0.05, 2.4, 0.66), _rahmen, false)
		bau.block(fuss + Vector3(0, 2.43, 0), Vector3(1.12, 0.08, 0.7), _dunkel, false, 0.0, false)
		bau.block(fuss + Vector3(0, 0.06, 0), Vector3(1.1, 0.12, 0.66), _dunkel, false, 0.0, false)
		bau.block(fuss + Vector3(0, 2.32, 0.2), Vector3(0.9, 0.04, 0.04), _blau, false, 0.0, false)
		_fertig_schild("%02d" % (i + 1), fuss + Vector3(0, 2.43, 0.356), Vector3(0, 0, 1), 0.0022, Color(0.9, 0.85, 0.6))
		if i == 3:
			# leer, Tür steht offen, am Haken nur noch der Bügel
			bau.block(fuss + Vector3(0.53, 1.25, 0.6), Vector3(0.03, 2.2, 0.62), glas, false, 0.0, false)
			bau.block(fuss + Vector3(0, 2.05, -0.1), Vector3(0.4, 0.03, 0.03), _blech, false, 0.0, false)
			continue
		bau.block(fuss + Vector3(0, 1.25, 0.32), Vector3(1.0, 2.2, 0.03), glas, false, 0.0, false)
		_anzug_am_haken(fuss + Vector3(0, 0, -0.02), i == 1)
	bau.kollision(Transform3D(Basis.IDENTITY, _ort(1.75 + 2 * 1.15, 1.2, 0.36)), Vector3(5.75, 2.4, 0.7))


func _anzug_am_haken(fuss: Vector3, defekt: bool) -> void:
	bau.block(fuss + Vector3(0, 1.45, 0), Vector3(0.52, 0.7, 0.26), _anzug, false, 0.0, false)
	for x in [-0.14, 0.14]:
		bau.block(fuss + Vector3(x, 0.7, 0), Vector3(0.2, 0.8, 0.22), _anzug, false, 0.0, false)
		bau.block(fuss + Vector3(x, 0.22, 0.03), Vector3(0.22, 0.2, 0.3), _dunkel, false, 0.0, false)
	for x in [-0.36, 0.36]:
		bau.block(fuss + Vector3(x, 1.4, 0), Vector3(0.16, 0.74, 0.18), _anzug, false, 0.0, false)
	bau.block(fuss + Vector3(0, 1.98, 0), Vector3(0.34, 0.34, 0.32), Stoffe.farbe(Color(0.82, 0.8, 0.74), 0.6), false, 0.0, false)
	bau.block(fuss + Vector3(0, 2.0, 0.165), Vector3(0.26, 0.16, 0.01), _visier, false, 0.0, false)
	var lampe := Stoffe.leucht(Color(1.0, 0.15, 0.08), 2.5) if defekt else Stoffe.leucht(Color(0.3, 1.0, 0.45), 1.6)
	bau.block(fuss + Vector3(0.17, 1.62, 0.135), Vector3(0.05, 0.05, 0.01), lampe, false, 0.0, false)


## Dekon-Schleuse gleich hinter dem Durchbruch: Blechwand und Bogen mit Düsenleisten, man läuft hindurch.
func _schleuse_dekon() -> void:
	var gelb := Stoffe.farbe(Color(0.72, 0.56, 0.1), 0.6)
	var nord := _r.size.y - 2.95
	bau.block(_ort(0.85, 1.3, nord), Vector3(1.7, 2.6, 0.1), _blech, true)
	bau.block(_ort(0.85, 0.5, nord + 0.055), Vector3(1.7, 0.5, 0.01), Stoffe.warnstreifen(), false, 0.0, false)
	for z in [nord, _r.size.y - 0.14]:
		bau.block(_ort(1.6, 1.35, z), Vector3(0.22, 2.7, 0.22), gelb, z == nord)
	bau.block(_ort(1.6, 2.78, nord + 1.42), Vector3(0.26, 0.22, 3.1), gelb, false)
	for y in [0.9, 1.6, 2.3]:
		for z in [nord + 0.14, _r.size.y - 0.28]:
			bau.block(_ort(1.6, y, z), Vector3(0.1, 0.06, 0.1), _dunkel, false, 0.0, false)
	for i in 5:
		bau.block(_ort(1.6, 2.64, nord + 0.5 + i * 0.5), Vector3(0.08, 0.08, 0.08), _dunkel, false, 0.0, false)
	bau.block(_ort(1.6, 0.011, nord + 1.42), Vector3(1.2, 0.02, 2.6), Stoffe.metall(Color(0.2, 0.21, 0.2), 0.5, 0.7), false, 0.0, false)
	_schild("DEKONTAMINATION", _ort(1.46, 2.78, nord + 1.42), Vector3(-1, 0, 0), 0.0032, Color(0.06, 0.06, 0.06))


## Prüfstand an der Westwand: Tisch mit Handschuhkasten, darin ein Anzugarm, Messschirm und Werkzeugtafel.
func _pruefstand() -> void:
	var m := _ort(0.45, 0, 3.3)
	bau.block(m + Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 3.0), _rahmen, true)
	bau.block(m + Vector3(0, 0.92, 0), Vector3(0.96, 0.05, 3.06), _blech, false, 0.0, false)
	bau.block(m + Vector3(0, 1.3, -0.6), Vector3(0.7, 0.7, 1.2), Stoffe.glas(Color(0.7, 0.85, 0.9, 0.16)), false, 0.0, false)
	for z in [-1.2, 0.0]:
		bau.block(m + Vector3(0, 1.3, z), Vector3(0.74, 0.74, 0.04), _rahmen, false, 0.0, false)
	bau.block(m + Vector3(0, 1.06, -0.6), Vector3(0.18, 0.16, 0.8), _anzug, false, 0.0, false)
	bau.block(m + Vector3(0, 1.07, -0.12), Vector3(0.2, 0.2, 0.22), _dunkel, false, 0.0, false)
	bau.block(m + Vector3(-0.2, 1.4, 0.8), Vector3(0.08, 0.6, 0.9), _dunkel, false, 0.0, false)
	bau.block(m + Vector3(-0.155, 1.4, 0.8), Vector3(0.01, 0.5, 0.8), Stoffe.leucht(Color(0.25, 0.9, 0.5), 1.2), false, 0.0, false)
	_werkzeugtafel(_ort(0.02, 2.2, 3.3), Vector3(1, 0, 0))
	_schild("PRÜFSTAND", _ort(0.03, 3.1, 3.3), Vector3(1, 0, 0), 0.005)


## Sauerstoffflaschen im Gestell an der Südwand, darüber ein Brett mit Helmen.
func _sauerstoff() -> void:
	var m := _ort(4.6, 0, -0.32)
	var weiss := Stoffe.farbe(Color(0.8, 0.8, 0.76), 0.5)
	var kappe := Stoffe.farbe(Color(0.15, 0.3, 0.6), 0.5)
	for i in 7:
		var x := -1.35 + i * 0.45
		bau.zylinder(m + Vector3(x, 0.75, 0), 0.15, 1.3, weiss, Vector3.UP, false, 12)
		bau.zylinder(m + Vector3(x, 1.47, 0), 0.07, 0.14, kappe, Vector3.UP, false, 10)
	for y in [0.5, 1.15]:
		bau.block(m + Vector3(0, y, -0.2), Vector3(3.2, 0.06, 0.04), _rahmen, false, 0.0, false)
	for x in [-1.62, 1.62]:
		bau.block(m + Vector3(x, 0.8, 0), Vector3(0.06, 1.6, 0.56), _rahmen, false, 0.0, false)
	bau.block(m + Vector3(0, 0.05, 0), Vector3(3.3, 0.1, 0.6), _dunkel, false, 0.0, false)
	bau.block(m + Vector3(0, 2.0, 0.08), Vector3(3.3, 0.05, 0.42), _blech, false, 0.0, false)
	for i in 4:
		var h := m + Vector3(-1.2 + i * 0.8, 2.2, 0.08)
		bau.block(h, Vector3(0.34, 0.34, 0.32), Stoffe.farbe(Color(0.82, 0.8, 0.74), 0.6), false, (i - 1.5) * 9.0, false)
		bau.block(h + Vector3(0, 0.02, -0.165), Vector3(0.26, 0.16, 0.01), _visier, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, m + Vector3(0, 0.9, 0)), Vector3(3.3, 1.8, 0.6))
	_schild("O₂", m + Vector3(0, 2.9, 0.29), Vector3(0, 0, -1), 0.012, Color(0.6, 0.75, 0.95, 0.8))


## Bank in der Raummitte, darauf Stiefel und ein Helm.
func _bank() -> void:
	var m := _ort(4.2, 0, 4.4)
	bau.block(m + Vector3(0, 0.44, 0), Vector3(2.8, 0.06, 0.5), Stoffe.holz(Color(0.4, 0.3, 0.2)), false)
	for x in [-1.2, 1.2]:
		bau.block(m + Vector3(x, 0.21, 0), Vector3(0.06, 0.42, 0.46), _rahmen, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, m + Vector3(0, 0.24, 0)), Vector3(2.8, 0.48, 0.5))
	for i in 3:
		for s in [-0.12, 0.12]:
			bau.block(m + Vector3(-1.0 + i * 0.5 + s, 0.6, 0.02), Vector3(0.16, 0.26, 0.3), _dunkel, false, i * 7.0, false)
	bau.block(m + Vector3(0.95, 0.64, 0), Vector3(0.34, 0.34, 0.32), Stoffe.farbe(Color(0.82, 0.8, 0.74), 0.6), false, 25.0, false)


## Einer hat es nicht mehr in den Anzug geschafft: Anzug am Boden in der Südostecke, Helm daneben.
func _gefallener() -> void:
	var m := _ort(-1.6, 0, -1.3)
	bau.block(m + Vector3(0, 0.14, 0), Vector3(0.55, 0.26, 0.75), _anzug, false, 35.0, false)
	bau.block(m + Vector3(-0.5, 0.11, 0.55), Vector3(0.22, 0.2, 0.8), _anzug, false, 60.0, false)
	bau.block(m + Vector3(-0.1, 0.11, 0.75), Vector3(0.22, 0.2, 0.8), _anzug, false, 20.0, false)
	bau.block(m + Vector3(0.5, 0.1, -0.35), Vector3(0.18, 0.18, 0.7), _anzug, false, 80.0, false)
	bau.block(m + Vector3(0.9, 0.17, -0.9), Vector3(0.34, 0.34, 0.32), Stoffe.farbe(Color(0.82, 0.8, 0.74), 0.6), false, 130.0, false)
	bau.modell(PROPS + "blood_3.gltf", m + Vector3(0.2, 0.0, -0.1), 70.0, 1.1, false)


func _licht_und_schilder() -> void:
	licht.neonroehre(_ort(3.2, 4.3, 2.4))
	licht.neonroehre(_ort(3.2, 4.3, 6.6), false, false, true)
	licht.notlampe(_ort(5.0, 3.2, 0.07), Vector3(0, 0, 1))
	_schild("SCHUTZANZÜGE · AUSGABE", _ort(4.05, 3.0, 0.03), Vector3(0, 0, 1), 0.005)
	# Leuchtkasten über dem Durchbruch, von der Werkstatt aus zu lesen
	var gang: Rect2 = BunkerPlan.raum("gang_anzugkammer").rechteck
	var tafel := Vector3(gang.position.x - 0.06, 3.45, gang.get_center().y)
	bau.block(tafel, Vector3(0.08, 0.5, 2.6), _dunkel, false, 0.0, false)
	bau.block(tafel + Vector3(-0.045, 0, 0), Vector3(0.01, 0.42, 2.5), Stoffe.leucht(ORANGE, 0.9), false, 0.0, false)
	_fertig_schild("ANZUGKAMMER", tafel + Vector3(-0.055, 0, 0), Vector3(-1, 0, 0), 0.004, Color(0.05, 0.05, 0.05)).shaded = false
	licht.neonroehre(Vector3(gang.get_center().x, 2.85, gang.get_center().y), true)


func _fertig_schild(text: String, ort: Vector3, normale: Vector3, groesse: float, farbe: Color) -> Label3D:
	var s := Label3D.new()
	s.text = text
	s.font_size = 96
	s.pixel_size = groesse
	s.modulate = farbe
	s.outline_size = 0
	s.position = ort
	s.rotation.y = atan2(normale.x, normale.z)
	s.layers = bau.ebene
	s.double_sided = false
	bau.wurzel.add_child(s)
	return s
