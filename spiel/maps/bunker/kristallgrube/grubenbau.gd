class_name Grubenbau
extends Einrichtung
## Baukasten der Kristallgrube (unterste Etage): was die Stationen gemeinsam haben. Ausbau der Felsstollen (Bögen,
## Verzug, Felsnasen, Lampenkette), Kristalle mit eigenem Schein, viele gleiche Teile als ein MultiMesh (_viele,
## _staebe) und die Schreckmomente (Spuk). Jede Station ist eine eigene Klasse in diesem Ordner und erbt von hier.

const KRISTALL := Color(0.35, 0.85, 1.0)       ## Farbe der Resonanzkristalle, wie sie aus dem Fels kommen
const GLUT := Color(1.0, 0.72, 0.42)           ## Grubenlampen
const FELS := Bunker.FELS


## Viele gleiche Netze in einem Zug (ein Draw Call): lagen = Transform3D je Stück, in Weltkoordinaten. Der Knoten
## steht auf der Höhe des ersten Stücks (der Raumschlaf ordnet geteilte Render-Ebenen nach der Höhe zu).
func _viele(netz: Mesh, lagen: Array, schatten := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = netz
	mm.instance_count = lagen.size()
	var hoch := Vector3(0, (lagen[0] as Transform3D).origin.y if not lagen.is_empty() else 0.0, 0)
	for i in lagen.size():
		mm.set_instance_transform(i, (lagen[i] as Transform3D).translated(-hoch))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = hoch
	mi.layers = bau.ebene
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if schatten else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bau.wurzel.add_child(mi)
	return mi


## Viele Stücke eines Requisits (Modell aus Blender) als MultiMesh.
func _viele_req(name: String, lagen: Array, farben := {}, schatten := false) -> MultiMeshInstance3D:
	var netz := Requisit.netz_von(name)
	if netz == null or lagen.is_empty():
		return null
	if not farben.is_empty():
		netz = netz.duplicate()
		for i in netz.get_surface_count():
			var schluessel := Requisit._art_name(Requisit.stoffname(name, i))
			var wahl: Variant = farben.get(schluessel, farben.get(schluessel.get_slice("-", 0), null))
			if wahl is Material:
				netz.surface_set_material(i, wahl)
	return _viele(netz, lagen, schatten)


## Lage eines Requisits für _viele_req: Fußpunkt, Drehung um y in Grad, Maßstab.
static func _lage(ort: Vector3, drehung := 0.0, skala := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(drehung)).scaled_local(skala), ort)


## Runde Stäbe (Seile, Ketten, dünne Rohre) zwischen je zwei Punkten, alle in einem Zug. paare = [[a, b], …].
func _staebe(paare: Array, radius: float, stoff: Material, seiten := 5) -> MultiMeshInstance3D:
	var z := CylinderMesh.new()
	z.top_radius = 1.0
	z.bottom_radius = 1.0
	z.height = 1.0
	z.radial_segments = seiten
	z.rings = 0
	z.material = stoff
	var lagen := []
	for p: Array in paare:
		var a: Vector3 = p[0]
		var b: Vector3 = p[1]
		var d := b - a
		if d.length() < 0.001:
			continue
		var y := d.normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		var q := x.cross(y)
		lagen.append(Transform3D(Basis(x * radius, y * d.length(), q * radius), (a + b) / 2.0))
	return _viele(z, lagen)


## Durchhängendes Seil oder Kabel von a nach b (durchhang in Metern), als Paare für _staebe.
static func _seil(a: Vector3, b: Vector3, durchhang: float, teile := 8) -> Array:
	var paare := []
	var vor := a
	for i in range(1, teile + 1):
		var u := float(i) / teile
		var p := a.lerp(b, u) - Vector3(0, durchhang * 4.0 * u * (1.0 - u), 0)
		paare.append([vor, p])
		vor = p
	return paare


## Kristalldruse (kristall_1 bis _3, kristall_wand) mit eigenem Schein. licht > 0: dazu ein Glimmen in dieser Stärke
## (ohne Schatten; leuchtet auch ohne Strom: Die Kristalle sind das Licht der Grube).
func _kristall(name: String, ort: Vector3, drehung := 0.0, masz := 1.0, farbe := KRISTALL, licht_staerke := 0.0, weite := 6.0) -> MeshInstance3D:
	var mi := _req(name, ort, drehung, {"leucht-kristall": Stoffe.kristall(farbe)}, false, Vector3.ONE * masz)
	if licht_staerke > 0.0:
		var schein := _schein(ort + Vector3(0, 0.6 * masz, 0), farbe, licht_staerke, weite)
		# die leuchtenden Kristalle können singen (grusel/grubenereignis.gd)
		if not bunker.anker.has("kristalle"):
			bunker.anker["kristalle"] = []
		(bunker.anker["kristalle"] as Array).append({"ort": ort + Vector3(0, 0.6 * masz, 0), "schein": schein, "energie": licht_staerke})
	return mi


## Druse an der Felswand, aus der man Rohkristalle bricht (schicht/druse.gd): wie _kristall mit „kristall_wand“, aber
## beschießbar. drehung: Vorderseite (+z) zeigt aus der Wand. Ein Laufweg davor bleibt frei (sie hat keine Kollision für Füße).
func _druse(ort: Vector3, drehung: float, masz := 1.0, licht_staerke := 1.0, weite := 6.0) -> Druse:
	var mi := _kristall("kristall_wand", ort, drehung, masz, KRISTALL, licht_staerke, weite)
	var schein: OmniLight3D = null
	var liste: Array = bunker.anker.get("kristalle", [])
	if licht_staerke > 0.0 and not liste.is_empty():
		schein = liste[-1].schein
	var vorn := Basis(Vector3.UP, deg_to_rad(drehung)) * Vector3.BACK
	return Druse.new().aufstellen(bunker, mi, schein, ort, vorn, masz)


## Schein ohne Schatten, der immer leuchtet (Kristalle, Glut).
func _schein(ort: Vector3, farbe: Color, energie: float, weite: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = ort
	l.light_color = farbe
	l.light_energy = energie
	l.omni_range = weite
	l.omni_attenuation = 1.4
	l.light_specular = 0.4
	l.light_volumetric_fog_energy = 1.6
	l.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	Bau.ausblenden(l, 34.0)
	bau.wurzel.add_child(l)
	return l


## Baut einen Felsstollen aus: Bögen im Abstand von etwa 2,6 m (stahl: Gleitbögen der Bahnstollen, sonst Türstöcke aus
## Holz), Verzug unter der Firste, Felsnasen an den Wänden, eine Kette Grubenlampen am Kabel. Der Laufweg bleibt frei.
## dichte = Anteil der Wandfelder mit Felsnase. lampen: jede wievielte Lücke eine Lampe bekommt (0 = keine).
func _stollen(name: String, stahl := true, lampen := 2, dichte := 0.7) -> void:
	_in(name)
	var h: float = _raum.hoehe
	var laengs_z := _laengs_z()
	var lang := _r.size.y if laengs_z else _r.size.x
	var breit := _r.size.x if laengs_z else _r.size.y
	var mitte := _mitte()
	var entlang := Vector3(0, 0, 1) if laengs_z else Vector3(1, 0, 0)
	var quer := Vector3(1, 0, 0) if laengs_z else Vector3(0, 0, 1)
	var dreh := 0.0 if laengs_z else 90.0
	var felder := maxi(1, int(round(lang / 2.6)))
	var feld := lang / felder
	var bogen := "stahlbogen" if stahl else "tuerstock"
	var skala := Vector3((breit - 0.24) / 4.72, (h - 0.12) / 3.6, 1.0)
	var boegen := []
	var decken := []
	var nasen := {"felsnase_1": [], "felsnase_2": [], "felsnase_3": []}
	var paare := []
	var fels := {"fels": Stoffe.fels(FELS if _raum.bereich != BunkerPlan.STOLLEN else Bunker.FELS_ALT)}
	for i in felder + 1:
		var s := -lang / 2.0 + i * feld
		s = clampf(s, -lang / 2.0 + 0.12, lang / 2.0 - 0.12)
		boegen.append(_lage(mitte + entlang * s, dreh, skala))
		if i == felder:
			break
		var m := mitte + entlang * (s + feld / 2.0)
		decken.append(_lage(m + Vector3(0, h - 0.2, 0), dreh, Vector3((breit - 0.3) / 4.5, 1.0, feld / 2.4)))
		for seite: float in [-1.0, 1.0]:
			if _zufall.randf() > dichte:
				continue
			var art: String = ["felsnase_1", "felsnase_2", "felsnase_3"][_zufall.randi() % 3]
			var wand := m + quer * seite * (breit / 2.0 - 0.02)
			# Vorderseite des Modells zeigt nach +z: zur Stollenmitte drehen
			var gier := (180.0 if seite > 0.0 else 0.0) if not laengs_z else (-90.0 if seite > 0.0 else 90.0)
			var masz := Vector3(minf(1.0, (feld - 0.3) / {"felsnase_1": 2.6, "felsnase_2": 3.6, "felsnase_3": 1.5}[art]), minf(1.0, (h - 0.2) / 3.6), _zufall.randf_range(0.7, 1.15))
			(nasen[art] as Array).append(_lage(wand, gier, masz))
		if lampen > 0 and i % lampen == 0:
			var ort := m + Vector3(0, h - 0.55, 0) + quer * (breit * 0.22)
			licht.kaefiglampe(ort, 1.5, 7.5, _zufall.randf() < 0.18, true, GLUT)
		paare.append_array(_seil(mitte + entlang * s + Vector3(0, h - 0.42, 0) + quer * (breit * 0.22),
			mitte + entlang * (s + feld) + Vector3(0, h - 0.42, 0) + quer * (breit * 0.22), 0.12, 4))
	_viele_req(bogen, boegen, {}, true)
	_viele_req("verzug", decken)
	for art: String in nasen:
		_viele_req(art, nasen[art], fels)
	_staebe(paare, 0.014, Stoffe.farbe(Color(0.04, 0.04, 0.04), 0.7), 4)


## Läuft der Raum (Stollen) längs z? Nach seinen Durchgängen, sonst nach der längeren Seite.
func _laengs_z() -> bool:
	var i := BunkerPlan.RAEUME.find(_raum)
	var nord_sued := 0
	var west_ost := 0
	for seite in BunkerPlan.seiten(_r):
		var n := BunkerPlan.durchgaenge(i, seite).size()
		if seite.seite in ["n", "s"]:
			nord_sued += n
		else:
			west_ost += n
	if nord_sued != west_ost:
		return nord_sued > west_ost
	return _r.size.y > _r.size.x


## Sperre nur für den Spieler (Geländer am Abgrund): Quader, durch den Zombies und Schüsse gehen.
func _sperre(xform: Transform3D, groesse: Vector3) -> void:
	var sperre := StaticBody3D.new()
	sperre.collision_layer = Spieler.EBENE_SPERRE
	sperre.collision_mask = 0
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = groesse
	form.shape = box
	sperre.add_child(form)
	sperre.transform = xform
	bau.wurzel.add_child(sperre)


## Ort relativ zu einem gedrehten Modell: v im Raum des Modells (x rechts, y hoch, z nach vorn), drehung in Grad um y.
static func _bei(ort: Vector3, drehung: float, v: Vector3) -> Vector3:
	return ort + Basis(Vector3.UP, deg_to_rad(drehung)) * v


## Kollisionskasten auf dem Boden: fuss = Mitte der Unterseite.
func _klotz(fuss: Vector3, groesse: Vector3, drehung := 0.0) -> void:
	bau.kollision(Transform3D(Basis(Vector3.UP, deg_to_rad(drehung)), fuss + Vector3(0, groesse.y / 2.0, 0)), groesse)


## Bewegliches Teil aus Blender, das sich um achse dreht (Dreher). lage = Ort und Ausrichtung der Drehachse.
## am_strom: läuft erst an, wenn der Strom kommt; sonst dreht es sich von Anfang an.
func _dreher(name: String, lage: Transform3D, achse: Vector3, tempo: float, farben := {}, am_strom := true, anlauf := 4.0) -> Dreher:
	var d := Dreher.new()
	d.achse = achse
	d.tempo = tempo
	d.anlauf = anlauf
	d.laeuft = not am_strom
	d.transform = lage
	bau.wurzel.add_child(d)
	var teil := _req(name, lage.origin, 0.0, farben, false)
	if teil:
		teil.reparent(d, false)
		teil.transform = Transform3D.IDENTITY
	if am_strom:
		licht.strom_ist_an.connect(d.starten)
	return d


## Stationsmaschine eines Zweigs (schicht/stationsmaschine.gd): ort = Mitte der Rückseite am Boden, drehung in Grad
## (0 = Vorderseite nach +z), seite = auf welcher Seite das Pult steht (+1 rechts, −1 links, von vorn gesehen).
## Baut Kollision und das Schild am Pult mit, der Anker heißt „maschine_<zweig>“.
func _maschine(zweig: String, ort: Vector3, drehung: float, seite := 1.0) -> Stationsmaschine:
	var m := Stationsmaschine.new()
	m.position = ort
	m.rotation.y = deg_to_rad(drehung)
	bau.wurzel.add_child(m)
	m.bauen(bunker, zweig, bau.ebene, seite)
	for k: Array in m.kloetze():
		_klotz(_bei(ort, drehung, k[0]), k[1], drehung + float(k[2]))
	var z: Dictionary = Zweige.ZWEIGE[zweig]
	var pult := m.konsole.global_transform
	var vorn := pult.basis.z
	var farbe: Color = z.farbe
	_fertig_schild(Sprache.t(z.maschine).to_upper(), pult * Vector3(0, 0.74, 0.212), vorn, 0.0009, farbe.lightened(0.25)).shaded = false
	_fertig_schild(Sprache.t("%s · %s") % [Sprache.t(z.name), Sprache.t(z.thema)], pult * Vector3(0, 0.57, 0.212), vorn, 0.00038,
		Color(0.85, 0.83, 0.76)).shaded = false
	bunker.anker["maschine_" + zweig] = m
	return m


## Dauerklang einer Maschine (Schleife), der mit dem Strom einsetzt.
func _brummen(ort: Vector3, datei: String, pegel: float, weite: float, tonhoehe := 1.0) -> AudioStreamPlayer3D:
	var k := AudioStreamPlayer3D.new()
	k.position = ort
	k.stream = Klang.schleife(KLANG + datei)
	k.volume_db = pegel
	k.pitch_scale = tonhoehe
	k.unit_size = 5.0
	k.max_distance = weite
	k.bus = &"Raum"
	bunker.add_child(k)
	licht.strom_ist_an.connect(k.play)
	return k


## Sockel und Pfeiler aus der Wand einer Halle: flache Wandvorlage (Lisene) aus dem Stoff, alle abstand Meter.
func _lisenen(seite: String, stoff: Material, abstand: float, breite := 0.6, tiefe := 0.18, bis := -1.0) -> void:
	var lang := _r.size.x if seite in ["n", "s"] else _r.size.y
	var hoch: float = _raum.hoehe if bis < 0.0 else bis
	var n := maxi(1, int(round(lang / abstand)))
	var i_raum := BunkerPlan.RAEUME.find(_raum)
	var frei: Array = []
	for s in BunkerPlan.seiten(_r):
		if s.seite == seite:
			frei = BunkerPlan.durchgaenge(i_raum, s)
	for i in range(1, n):
		var t := i * lang / n
		var welt := t + (_r.position.x if seite in ["n", "s"] else _r.position.y)
		var im_weg := false
		for d: Dictionary in frei:
			if welt > float(d.von) - breite and welt < float(d.bis) + breite:
				im_weg = true
		if im_weg:
			continue
		var p := _wand(seite, t) + _normale(seite) * (tiefe / 2.0)
		var g := Vector3(breite, hoch, tiefe) if seite in ["n", "s"] else Vector3(tiefe, hoch, breite)
		bau.block(p + Vector3(0, hoch / 2.0, 0), g, stoff, false)


## Fachwerkbinder unter der Decke einer Halle, quer über die kürzere Seite, alle abstand Meter: Ober- und Untergurt,
## Pfosten und Streben aus Rundstahl (ein MultiMesh). tiefe = Höhe des Binders.
func _binder(abstand: float, tiefe: float, farbe := Color(0.17, 0.17, 0.17)) -> void:
	var h: float = _raum.hoehe
	var quer_x := _r.size.x <= _r.size.y           # Binder laufen längs x, folgen einander in z
	var spann := _r.size.x if quer_x else _r.size.y
	var lang := _r.size.y if quer_x else _r.size.x
	var n := maxi(1, int(round(lang / abstand)))
	var felder := maxi(2, int(round(spann / 2.1)))
	var paare := []
	var gurte := []
	for i in range(1, n):
		var t := i * lang / n
		var a := _ort(0.0, _y, t) if quer_x else _ort(t, _y, 0.0)
		a.y = _y
		var entlang := Vector3(spann, 0, 0) if quer_x else Vector3(0, 0, spann)
		var oben := a + Vector3(0, h - 0.12, 0)
		var unten := a + Vector3(0, h - tiefe, 0)
		gurte.append([oben, oben + entlang])
		gurte.append([unten, unten + entlang])
		for k in felder + 1:
			var u := float(k) / felder
			paare.append([unten + entlang * u, oben + entlang * u])
			if k < felder:
				var v := float(k + 1) / felder
				if k % 2 == 0:
					paare.append([unten + entlang * u, oben + entlang * v])
				else:
					paare.append([oben + entlang * u, unten + entlang * v])
	var stoff := Stoffe.metall(farbe, 0.6, 0.8)
	_staebe(gurte, 0.075, stoff, 6)
	_staebe(paare, 0.04, stoff, 5)


func _spuk(art: String, ort: Vector3, drehung: float, masz := 4.0) -> Spuk:
	var s := Spuk.new().bauen(bunker, bau.ebene, art, masz)
	bunker.add_child(s)
	s.global_position = ort
	s.rotation.y = deg_to_rad(drehung)
	return s


## Ort im Raum name: Anteil x und z (0 … 1) der Raumgröße, y über dem Boden der Etage (für Geräusche).
func _oben(name: String, x: float, y: float, z: float) -> Vector3:
	var r: Rect2 = BunkerPlan.raum(name).rechteck
	return Vector3(r.position.x + r.size.x * x, y, r.position.y + r.size.y * z)


## Felsnasen an den Wänden des aktuellen Raums (Kavernen wie der Fundort): bricht die glatte Wand auf. dichte = Anteil
## der Wandfelder mit Nase; Durchgänge bleiben frei.
func _felswaende(dichte := 0.8, farbe := FELS) -> void:
	var h: float = _raum.hoehe
	var nasen := {"felsnase_1": [], "felsnase_2": [], "felsnase_3": []}
	var breiten := {"felsnase_1": 2.6, "felsnase_2": 3.6, "felsnase_3": 1.5}
	var i_raum := BunkerPlan.RAEUME.find(_raum)
	for s in BunkerPlan.seiten(_r):
		var seite: String = s.seite
		var lang := _r.size.x if seite in ["n", "s"] else _r.size.y
		var start := _r.position.x if seite in ["n", "s"] else _r.position.y
		var frei := BunkerPlan.durchgaenge(i_raum, s)
		var t := 0.2
		while t < lang - 1.4:
			var art: String = ["felsnase_1", "felsnase_2", "felsnase_3"][_zufall.randi() % 3]
			var breit: float = minf(breiten[art], lang - t - 0.1)
			var im_weg := false
			for d: Dictionary in frei:
				if start + t + breit > float(d.von) - 0.2 and start + t < float(d.bis) + 0.2:
					im_weg = true
			if not im_weg and _zufall.randf() < dichte:
				var masz := Vector3(breit / float(breiten[art]), (h - 0.1) / 3.2 * _zufall.randf_range(0.8, 1.0), _zufall.randf_range(0.8, 1.5))
				(nasen[art] as Array).append(_lage(_wand(seite, t + breit / 2.0), _dreh(_normale(seite)), masz))
			t += breit * _zufall.randf_range(0.85, 1.1)
	var fels := {"fels": Stoffe.fels(farbe)}
	for art: String in nasen:
		_viele_req(art, nasen[art], fels)
