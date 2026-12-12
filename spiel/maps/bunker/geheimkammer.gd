class_name Geheimkammer
extends Einrichtung
## Easteregg der unteren Etage: Hinter der Südwand des Stollens zwischen Lazarett und Kristallreaktor liegt die Kammer K.
## Ein Stück Fels ist die Tür, daneben hängt ein Zahlenpad (E, Code CODE). Die drei Ziffern stehen als Kritzelei in
## drei Stollen (ein Punkt je Stelle). In der Kammer hängt die Schlagwetter (Magazin-Schrotflinte, Einzelstück), eine
## Rampe führt auf den Ausguck: ein Podest hinter einer Brüstung hoch in der Westwand der Reaktorhalle. Von dort schießt
## man in die Halle hinunter; Zombies kommen nur durch den Stollen und die Rampe herauf. Eine Sperre nur für den Spieler hält ihn auf dem Podest.

const CODE := "187"
const PODEST := 2.4        ## Höhe des Ausgucks über dem Boden
const BRUESTUNG := 0.95    ## Brüstung über dem Podest
const STURZ := 5.2         ## Oberkante der Öffnung zur Reaktorhalle
const PODEST_TIEFE := 4.2
const RAMPE_BREITE := 2.0
const RAMPE_AB := 1.7      ## die Rampe beginnt so weit vor der Westwand


func alles() -> void:
	_blech = Stoffe.metall(Color(0.34, 0.36, 0.36), 0.5, 0.8)
	_dunkel = Stoffe.metall(Color(0.1, 0.1, 0.1), 0.6, 0.7)
	_bereich(BunkerPlan.REAKTOR)
	_tuer_und_pad()
	_stichgang()
	_bereich(BunkerPlan.REAKTOR)
	_kammer()
	_ausguck()
	_hinweise()


## Felsstück im Stollen als Tür, links daneben das Zahlenpad.
func _tuer_und_pad() -> void:
	var stollen := BunkerPlan.raum("stollen_sw")
	var gang: Dictionary = BunkerPlan.raum("gang_geheim")
	var g: Rect2 = gang.rechteck
	var linie: float = (stollen.rechteck as Rect2).end.y
	var stil := bunker._stil(stollen)
	var tuer := Geheimtuer.new()
	bunker.add_child(tuer)
	tuer.bauen_wand(bunker, Vector3(g.get_center().x, 0, linie), Vector3(0, 0, -1), g.size.x, gang.hoehe, bau.ebene, stil.wand, stil.sockel, stil.hoehe,
		BunkerPlan.WAND)
	bunker.geheimtueren.append(tuer)
	var schloss := Zahlenschloss.new()
	bunker.add_child(schloss)
	schloss.bauen(bunker, Vector3(g.end.x + 0.5, 0, linie), Vector3(0, 0, -1), CODE, bau.ebene)
	schloss.geknackt.connect(bunker.kammer_oeffnen.bind(tuer))
	bunker.zahlenschloss = schloss
	_schild("KAMMER K · NUR MESSTRUPP", Vector3(g.end.x + 0.5, 1.86, linie - 0.03), Vector3(0, 0, -1), 0.0022, Color(0.95, 0.85, 0.3, 0.8), "email")
	# Zettel unter dem Pad und Schleifspuren am Boden: Hinweise für Aufmerksame
	bau.block(Vector3(g.end.x + 0.5, 0.98, linie - 0.012), Vector3(0.2, 0.16, 0.01), Stoffe.farbe(Color(0.85, 0.8, 0.55), 0.9), false, 0.0, false)
	_schild("Code vergessen?\nZähl die Punkte in den Stollen.", Vector3(g.end.x + 0.5, 0.98, linie - 0.02), Vector3(0, 0, -1), 0.0009, Color(0.1, 0.1, 0.12, 0.95), "hand")
	for x in [g.position.x + 0.5, g.end.x - 0.5]:
		_fleck(Vector3(x, 0, linie - 0.5), Vector2(0.25, 0.9), 0.0, Color(0.03, 0.03, 0.03))


## Kurzer Stichgang hinter der Wand: rotes Notlicht, Kabel, ein Warnschild.
func _stichgang() -> void:
	_in("gang_geheim")
	var l := _r.size.y
	licht.notlampe(_ort(0.07, 2.2, l / 2.0), Vector3(1, 0, 0), true)
	_kabelbahn(_ort(-0.35, 2.6, 0), _ort(-0.35, 2.6, -0.001))
	_schild("BETRETEN AUF EIGENE GEFAHR", _ort(-0.03, 1.9, l / 2.0), Vector3(-1, 0, 0), 0.003, Color(0.95, 0.4, 0.2, 0.8), "email")


## Kammer K (Eingang in der Nordwand): rechts die Waffe an der Westwand, an der Südwand die Rampe, links das Podest des Ausgucks.
func _kammer() -> void:
	_in("geheimkammer")
	var b := _r.size.x
	var t := _r.size.y
	var beton := Stoffe.beton(Color(0.3, 0.3, 0.29), 0.9, 0.3)
	var rost := Stoffe.metall(Color(0.26, 0.2, 0.15), 0.75, 0.5)
	# Podest an der Ostseite (massiv), davor die Stahlrampe entlang der Südwand
	var kante := b - PODEST_TIEFE
	bau.block(_ort(kante + PODEST_TIEFE / 2.0, PODEST / 2.0, t / 2.0), Vector3(PODEST_TIEFE, PODEST, t), beton)
	bau.block(_ort(kante + PODEST_TIEFE / 2.0, PODEST + 0.012, t / 2.0), Vector3(PODEST_TIEFE - 0.5, 0.02, t - 0.4), Stoffe.gitter(), false, 0.0, false)
	_rampe(_ort(RAMPE_AB, 0, -RAMPE_BREITE / 2.0), _ort(kante, PODEST, -RAMPE_BREITE / 2.0), RAMPE_BREITE, rost)
	# Geländer: an der offenen Seite der Rampe und an der Podestkante (bis zur Rampe)
	for i in 4:
		var f := (i + 0.5) / 4.0
		var fuss := _ort(RAMPE_AB + (kante - RAMPE_AB) * f, PODEST * f, -RAMPE_BREITE - 0.04)
		bau.block(fuss + Vector3(0, 0.5, 0), Vector3(0.05, 1.0, 0.05), _blech, false, 0.0, false)
	_rohr(_ort(RAMPE_AB, 1.0, -RAMPE_BREITE - 0.04), _ort(kante, PODEST + 1.0, -RAMPE_BREITE - 0.04), 0.03, _blech)
	_rohr(_ort(kante + 0.06, PODEST + 1.0, -RAMPE_BREITE - 0.2), _ort(kante + 0.06, PODEST + 1.0, 0.2), 0.03, _blech)
	for z in [RAMPE_BREITE + 0.2, t * 0.5, t - 0.2]:
		bau.block(_ort(kante + 0.06, PODEST + 0.5, -z), Vector3(0.05, 1.0, 0.05), _blech, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, _ort(kante + 0.06, PODEST + 0.5, -(RAMPE_BREITE + t) / 2.0)), Vector3(0.1, 1.0, t - RAMPE_BREITE - 0.3))
	# Schlagwetter an der Westwand im roten Licht
	bunker.wandkauf("schlagwetter", _ort(0, 0, -6.4), Vector3(1, 0, 0))
	_schild("SCHLAGWETTER", _ort(0.03, 2.75, -6.4), Vector3(1, 0, 0), 0.006, Color(1.0, 0.5, 0.15, 0.9))
	_schild("EINZELSTÜCK · NICHT FÜR DIE TRUPPE", _ort(0.03, 2.45, -6.4), Vector3(1, 0, 0), 0.0026, Color(0.9, 0.8, 0.6, 0.7), "druck")
	bau.block(_ort(0.03, 1.35, -6.4), Vector3(0.02, 1.9, 2.4), Stoffe.farbe(Color(0.16, 0.03, 0.02), 0.9), false, 0.0, false)
	var glut := OmniLight3D.new()
	glut.position = _ort(1.1, 2.3, -6.4)
	glut.light_color = Color(1.0, 0.4, 0.12)
	glut.light_energy = 1.1
	glut.omni_range = 4.5
	glut.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	Bau.ausblenden(glut)
	bau.wurzel.add_child(glut)
	# Lager des letzten Postens: Feldbett, Kisten, Munitionskiste an der Podestwand
	_munitionskiste(_ort(kante, 0, -7.2), Vector3(-1, 0, 0))
	var bett := _ort(1.35, 0, 0.9)
	bau.block(bett + Vector3(0, 0.3, 0), Vector3(1.9, 0.08, 0.8), Stoffe.farbe(Color(0.26, 0.3, 0.22), 0.95), false)
	for x in [-0.85, 0.85]:
		bau.block(bett + Vector3(x, 0.14, 0), Vector3(0.05, 0.28, 0.8), _blech, false, 0.0, false)
	bau.block(bett + Vector3(-0.65, 0.39, 0), Vector3(0.45, 0.1, 0.5), Stoffe.farbe(Color(0.5, 0.48, 0.4), 0.95), false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, bett + Vector3(0, 0.2, 0)), Vector3(1.9, 0.4, 0.8))
	# (der Fuß der Rampe bleibt frei: Kisten stehen an der Westwand)
	_req("kiste_holz", _ort(0.8, 0, -3.0), 12.0)
	_req("kiste_stahl", _ort(0.75, 0, -4.3), -20.0)
	bau.modell(PROPS + "blood_2.gltf", _ort(4.0, 0, -8.0), 70.0, 0.9, false)
	# Strichliste über dem Feldbett: Der Posten hat mitgezählt
	var striche := ""
	for i in 5:
		striche += "IIII  IIII  IIII  IIII  IIII  IIII\n"
	_schild(striche + "IIII  IIII  II", _ort(1.4, 2.0, 0.03), Vector3(0, 0, 1), 0.0022, Color(0.85, 0.82, 0.75, 0.75), "ritz")
	_schild("187. Dann kamen sie von hinten.", _ort(1.4, 1.2, 0.03), Vector3(0, 0, 1), 0.0022, Color(0.75, 0.12, 0.08, 0.9), "hand")
	# Licht: eine Hängelampe über dem Lager, auf dem Podest nur rotes Glimmen (wer oben steht, bleibt im Dunkeln)
	licht.haengelampe(_ort(3.6, 5.3, -6.6), true, false, 5.0, 50.0)
	licht.kaefiglampe(_ort(kante + 2.2, 5.0, t / 2.0), 0.7, 5.5, false, false, Beleuchtung.NOTROT)
	licht.notlampe(_ort(2.8, 2.6, -0.07), Vector3(0, 0, -1))
	_kabelbahn(_ort(0, 5.4, 4.0), _ort(-0.001, 5.4, 4.0))


## Schräge Stahlplatte von a (unten) nach b (oben), beide in der Mitte der Breite. Fest: Spieler und Zombies laufen
## hinauf, das Navigationsnetz nimmt sie mit.
func _rampe(a: Vector3, b: Vector3, breite: float, stoff: Material) -> void:
	var d := b - a
	var laenge := d.length()
	var winkel := atan2(d.y, Vector2(d.x, d.z).length())
	var dreh := atan2(-d.z, d.x)
	var basis := Basis(Vector3.UP, dreh) * Basis(Vector3(0, 0, 1), winkel)
	var dicke := 0.3
	var xform := Transform3D(basis, (a + b) / 2.0 - basis.y * dicke / 2.0)
	var netz := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(laenge, dicke, breite)
	box.material = stoff
	netz.mesh = box
	netz.transform = xform
	netz.layers = bau.ebene
	bau.wurzel.add_child(netz)
	bau.kollision(xform, box.size)
	# Trittleisten quer, damit die Schräge als Rampe zu lesen ist
	for i in int(laenge / 0.6):
		var leiste := MeshInstance3D.new()
		var l := BoxMesh.new()
		l.size = Vector3(0.06, 0.03, breite - 0.1)
		l.material = _dunkel
		leiste.mesh = l
		leiste.transform = Transform3D(basis, a + d * ((i + 0.5) * 0.6 / laenge) + basis.y * 0.015)
		leiste.layers = bau.ebene
		leiste.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bau.wurzel.add_child(leiste)


## Die Öffnung zur Reaktorhalle: unten Mauer bis zur Brüstung, oben Sturz, dazwischen freier Blick und freies Schussfeld.
func _ausguck() -> void:
	_in("geheimkammer")
	var t := _r.size.y
	var w := BunkerPlan.WAND
	var x := _r.end.x - w / 2.0
	var z := _r.get_center().y
	var beton := Stoffe.beton(Color(0.3, 0.3, 0.3), 0.9, 0.25)
	var oben := PODEST + BRUESTUNG
	bau.block(Vector3(x, oben / 2.0, z), Vector3(w, oben, t), beton)
	bau.block(Vector3(x, (STURZ + float(_raum.hoehe)) / 2.0, z), Vector3(w, float(_raum.hoehe) - STURZ, t), beton)
	bau.block(Vector3(x, oben + 0.03, z), Vector3(w + 0.16, 0.06, t), _blech, false, 0.0, false)
	for f in [1.0 / 3.0, 2.0 / 3.0]:
		bau.block(Vector3(x, (oben + STURZ) / 2.0, _r.position.y + t * f), Vector3(0.24, STURZ - oben, 0.24), _blech)
	# Sperre nur für den Spieler: Niemand springt in die Reaktorhalle hinunter (dort wäre er vielleicht eingeschlossen)
	var sperre := StaticBody3D.new()
	sperre.collision_layer = Spieler.EBENE_SPERRE
	sperre.collision_mask = 0
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.2, STURZ - oben, t)
	form.shape = box
	sperre.add_child(form)
	sperre.position = Vector3(x, (oben + STURZ) / 2.0, z)
	bau.wurzel.add_child(sperre)
	# von der Halle aus: verblasste Schrift unter dem Schlitz, Rostfahnen
	_schild("BEOBACHTUNGSSTAND K", Vector3(_r.end.x + 0.03, PODEST + 0.35, z), Vector3(1, 0, 0), 0.008, Color(0.8, 0.78, 0.7, 0.35))
	for f in [0.2, 0.55, 0.8]:
		bau.block(Vector3(_r.end.x + 0.012, oben - 0.7, _r.position.y + t * f), Vector3(0.01, 1.4, 0.22), Stoffe.farbe(Color(0.2, 0.11, 0.06), 0.95), false, 0.0, false)
	# auf dem Podest: Hocker, Munitionsdose, Thermoskanne, Fernglas auf der Brüstung
	var p := Vector3(_r.end.x - 1.3, PODEST, z + 1.4)
	bau.zylinder(p + Vector3(0, 0.25, 0), 0.2, 0.5, _dunkel, Vector3.UP, false, 10)
	bau.block(p + Vector3(0.3, 0.1, -0.9), Vector3(0.4, 0.2, 0.22), Stoffe.metall(Color(0.22, 0.28, 0.2), 0.6, 0.5), false)
	bau.zylinder(p + Vector3(0.5, 0.15, 0.5), 0.05, 0.3, Stoffe.metall(Color(0.5, 0.1, 0.08), 0.5, 0.6), Vector3.UP, false, 8)
	bau.block(Vector3(x, oben + 0.1, z - 0.6), Vector3(0.14, 0.08, 0.2), _dunkel, false, 0.0, false)


## Die drei Ziffern des Codes, in drei Gänge gekritzelt: so viele Punkte wie die Stelle im Code.
func _hinweise() -> void:
	var gaenge := ["stollen_stimmlabor", "stollen_kaue", "stollen_so"]
	for i in gaenge.size():
		var raum := BunkerPlan.raum(gaenge[i])
		_bereich(raum.bereich)
		_in(gaenge[i])
		var text := "%s %s" % ["·".repeat(i + 1), CODE[i]]
		var farbe := Color(0.8, 0.14, 0.1, 0.85)
		if _r.size.y > _r.size.x:
			_schild(text, _ort(0.03, 1.45, _r.size.y * 0.45), Vector3(1, 0, 0), 0.0042, farbe, "hand")
		else:
			_schild(text, _ort(_r.size.x * 0.45, 1.45, 0.03), Vector3(0, 0, 1), 0.0042, farbe, "hand")
