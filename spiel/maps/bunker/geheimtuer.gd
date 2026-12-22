class_name Geheimtuer
extends Node3D
## Versteckte Tür: ein Bücherregal, das genauso aussieht wie die Regale daneben und einen Durchgang verschließt
## (bauen), oder ein Stück Wand (bauen_wand, Geheimkammer hinter dem Labor).
## Ein unscheinbarer Wandleuchter daneben ist der Griff (E): Das Regal versinkt im Boden und gibt den Raum dahinter
## frei. Solange sie zu ist, zählt sie im Navigationsnetz als Wand (Bunker.geheimtueren).

signal geoeffnet

const DAUER := 2.2

var mit_hebel := false
var fahrt: Tween
var offen := false
var groesse := Vector3(3.5, 2.6, 0.5)   ## Breite, Höhe, Tiefe (lokal: x entlang der Wand, z in den Raum)
var griff: Kaufpunkt
var bunker: Bunker

var _blatt: Node3D
var _form: CollisionShape3D


## mitte = Mitte des Durchgangs am Boden auf der Wandlinie, normale zeigt in den Raum mit dem Regal.
## griff_seite: der Leuchter hängt links (-1) oder rechts (+1) neben dem Regal (vom Raum aus gesehen).
func bauen(b: Bunker, mitte: Vector3, normale: Vector3, breite: float, hoehe: float, ebene: int, griff_seite := 1.0) -> void:
	_grund(b, mitte, normale, breite, hoehe)
	regal(_blatt, breite, hoehe, ebene, 5)
	# Wandleuchter als Griff: Messingarm mit Kerzenbirne, glimmt ein wenig heller als die anderen
	var x := griff_seite * (breite / 2.0 + 0.55)
	var messing := Stoffe.metall(Color(0.72, 0.55, 0.22), 0.3, 1.0)
	for teil: Array in [[Vector3(x, 1.75, 0.26), Vector3(0.12, 0.3, 0.06)], [Vector3(x, 1.72, 0.36), Vector3(0.04, 0.04, 0.2)],
			[Vector3(x, 1.8, 0.46), Vector3(0.06, 0.16, 0.06)]]:
		_teil(self, teil[0], teil[1], messing, ebene)
	_teil(self, Vector3(x, 1.93, 0.46), Vector3(0.05, 0.1, 0.05), Stoffe.leucht(Color(1.0, 0.7, 0.35), 3.0), ebene)
	griff = Kaufpunkt.new()
	griff.einrichten("Am Wandleuchter ziehen", 0, null, 2.0)
	griff.position = Vector3(x, 1.8, 0.5)
	griff.benutzt.connect(_gezogen)
	add_child(griff)


## Wandstück statt Regal: füllt den Durchgang bündig mit der Wand (Stoff und Sockel wie die Wand daneben) und hat
## keinen Griff. Geöffnet wird von außen (oeffnen), z. B. durch ein Zahlenschloss. tiefe = Wanddicke.
func bauen_wand(b: Bunker, mitte: Vector3, normale: Vector3, breite: float, hoehe: float, ebene: int, wand: Material, sockel: Material,
		sockel_hoehe: float, tiefe := 0.4, fenster := 0.0) -> void:
	_grund(b, mitte, normale, breite, hoehe)
	if fenster > 0.0:
		_bullauge(breite, hoehe, tiefe, fenster, wand, ebene)
	else:
		_teil(_blatt, Vector3(0, hoehe / 2.0, -tiefe / 2.0), Vector3(breite, hoehe, tiefe), wand, ebene)
	if sockel and sockel_hoehe > 0.0:
		_teil(_blatt, Vector3(0, minf(sockel_hoehe, hoehe) / 2.0, 0.02), Vector3(breite, minf(sockel_hoehe, hoehe), 0.04), sockel, ebene, false)


## Wandstück mit quadratischem Guckfenster (Kantenlänge fenster, Mitte auf Augenhöhe): vier Blöcke um das Loch,
## Panzerglas darin und ein Rahmen auf beiden Seiten. Die Kollision bleibt ein ganzer Block.
func _bullauge(breite: float, hoehe: float, tiefe: float, fenster: float, wand: Material, ebene: int) -> void:
	var y := minf(1.6, hoehe - fenster)
	var unten := y - fenster / 2.0
	var oben := hoehe - (y + fenster / 2.0)
	var seite := (breite - fenster) / 2.0
	var z := -tiefe / 2.0
	_teil(_blatt, Vector3(0, unten / 2.0, z), Vector3(breite, unten, tiefe), wand, ebene)
	_teil(_blatt, Vector3(0, hoehe - oben / 2.0, z), Vector3(breite, oben, tiefe), wand, ebene)
	for s: float in [-1.0, 1.0]:
		_teil(_blatt, Vector3(s * (fenster + seite) / 2.0, y, z), Vector3(seite, fenster, tiefe), wand, ebene)
	_teil(_blatt, Vector3(0, y, z), Vector3(fenster, fenster, 0.03), Stoffe.glas(Color(0.4, 0.62, 0.6, 0.22)), ebene, false)
	var messing := Stoffe.metall(Color(0.55, 0.42, 0.2), 0.35, 1.0)
	var rand := 0.07
	for flaeche: float in [0.02, -tiefe - 0.02]:
		for s: float in [-1.0, 1.0]:
			_teil(_blatt, Vector3(0, y + s * (fenster + rand) / 2.0, flaeche), Vector3(fenster + rand * 2.0, rand, 0.04), messing, ebene, false)
			_teil(_blatt, Vector3(s * (fenster + rand) / 2.0, y, flaeche), Vector3(rand, fenster, 0.04), messing, ebene, false)


func _grund(b: Bunker, mitte: Vector3, normale: Vector3, breite: float, hoehe: float) -> void:
	bunker = b
	groesse = Vector3(breite, hoehe, 0.5)
	position = mitte
	rotation.y = atan2(normale.x, normale.z)
	_blatt = Node3D.new()
	add_child(_blatt)
	var koerper := StaticBody3D.new()
	koerper.collision_layer = 1
	koerper.collision_mask = 0
	_form = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = groesse
	_form.shape = box
	_form.position = Vector3(0, hoehe / 2.0, 0)
	koerper.add_child(_form)
	add_child(koerper)


func _gezogen(_sp: Spieler) -> void:
	oeffnen()


func oeffnen() -> void:
	if offen:
		return
	offen = true
	if griff:
		griff.aktiv = false
	if not mit_hebel or not is_inside_tree():
		_form.set_deferred("disabled", true)
	if is_inside_tree():
		fahrt = create_tween()
		fahrt.tween_property(_blatt, "position:y", -(groesse.y + 0.1), DAUER).set_trans(Tween.TRANS_SINE)
		if mit_hebel:
			fahrt.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			fahrt.parallel().tween_property(_form, "position:y", -groesse.y/2 - 0.1, DAUER).set_trans(Tween.TRANS_SINE)
			fahrt.tween_callback(func(): _form.set_deferred("disabled",true))
		Effekte.klang_bei(bunker, Klang.schott(), global_position + Vector3(0, 1.3, 0), -8.0, 0.7)
		Tarnung.laerm(get_tree(), global_position, 12.0)
	else:
		_blatt.position.y = -(groesse.y + 0.1)
	bunker.navigation_backen()
	geoeffnet.emit()


func schliessen() -> void:
	if not offen or (fahrt and fahrt.is_running()):
		return
	offen = false
	_form.set_deferred("disabled", false)
	fahrt = create_tween()
	fahrt.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	fahrt.tween_property(_blatt, "position:y", 0.0, DAUER).set_trans(Tween.TRANS_SINE)
	fahrt.parallel().tween_property(_form, "position:y", groesse.y/2, DAUER).set_trans(Tween.TRANS_SINE)
	Effekte.klang_bei(bunker, Klang.schott(), global_position, -8, 0.8)
	bunker.navigation_backen()


## Bücherregal: dunkles Holz, Böden und einzelne Bände mit Goldprägung (fest gewürfelt über saat, ein MultiMesh). Steht mit dem Rücken
## auf der Wandlinie (lokal z = 0), die Bücher zeigen nach +z.
static func regal(eltern: Node3D, breite: float, hoehe: float, ebene: int, saat: int) -> void:
	var holz := Stoffe.holz(Color(0.16, 0.085, 0.045))
	var zufall := RandomNumberGenerator.new()
	zufall.seed = saat
	_teil(eltern, Vector3(0, hoehe / 2.0, 0.06), Vector3(breite, hoehe, 0.1), holz, ebene)
	for x in [-breite / 2.0 + 0.04, breite / 2.0 - 0.04]:
		_teil(eltern, Vector3(x, hoehe / 2.0, 0.2), Vector3(0.08, hoehe, 0.4), holz, ebene)
	var boeden := int(hoehe / 0.5)
	var farben := [Color(0.3, 0.07, 0.06), Color(0.08, 0.16, 0.12), Color(0.1, 0.11, 0.2), Color(0.33, 0.24, 0.1), Color(0.12, 0.1, 0.09),
		Color(0.36, 0.3, 0.2)]
	var baende := []   # [Lage, Farbe (linear)]
	for i in boeden + 1:
		var y := minf(i * 0.5 + 0.04, hoehe - 0.04)
		_teil(eltern, Vector3(0, y, 0.2), Vector3(breite - 0.1, 0.05, 0.38), holz, ebene)
		if i == boeden:
			break
		# Reihen aus einzelnen Bänden: Reihen einer Ausgabe gleich hoch und gleich gefärbt, dazwischen Lücken und
		# Bände, die umgesunken sind
		var x := -breite / 2.0 + 0.1
		var ende := breite / 2.0 - 0.1
		while x < ende - 0.05:
			if zufall.randf() < 0.16:
				x += zufall.randf_range(0.06, 0.22)
				continue
			var farbe: Color = farben[zufall.randi() % farben.size()]
			var h := zufall.randf_range(0.24, 0.37)
			var tief := zufall.randf_range(0.19, 0.26)
			var praegung := zufall.randf() < 0.6
			for k in zufall.randi_range(1, 9):
				var d := zufall.randf_range(0.022, 0.058)
				if x + d > ende or y + 0.06 + h > hoehe:
					x = maxf(x, ende) if x + d > ende else x + d
					break
				var hoch := h + zufall.randf_range(-0.012, 0.012)
				var lehnt := 0.0 if zufall.randf() > 0.05 else zufall.randf_range(0.08, 0.2)
				var lage := Basis(Vector3.BACK, -lehnt)
				var fuss := Vector3(x + d / 2.0 + lehnt * hoch * 0.5, y + 0.025, 0.12 + tief / 2.0 + zufall.randf_range(0.03, 0.06))
				var ton := farbe.lightened(zufall.randf_range(0.0, 0.1)).darkened(zufall.randf_range(0.0, 0.3)).srgb_to_linear()
				baende.append([Transform3D(lage.scaled_local(Vector3(d - 0.002, hoch, tief)), fuss + lage.y * hoch / 2.0), ton])
				if praegung:
					for hoehe_band: float in [0.16, 0.78, 0.86]:
						baende.append([Transform3D(lage.scaled_local(Vector3(d - 0.001, 0.006, 0.004)), fuss + lage * Vector3(0, hoch * hoehe_band, tief / 2.0)),
							Color(0.42, 0.3, 0.1)])
				x += d + lehnt * hoch
	_baende(eltern, baende, ebene)


static func _baende(eltern: Node3D, baende: Array, ebene: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.mesh.surface_set_material(0, Stoffe.abgenutzt("leder", Color.WHITE, 0.72, 0.0, 0.0, false))
	mm.instance_count = baende.size()
	for i in baende.size():
		mm.set_instance_transform(i, baende[i][0])
		mm.set_instance_color(i, baende[i][1])
	var netz := MultiMeshInstance3D.new()
	netz.multimesh = mm
	netz.layers = ebene
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(netz)


static func _teil(eltern: Node3D, ort: Vector3, masse: Vector3, stoff: Material, ebene: int, schatten := true) -> MeshInstance3D:
	var netz := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = masse
	box.material = stoff
	netz.mesh = box
	netz.position = ort
	netz.layers = ebene
	if not schatten:
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(netz)
	return netz
