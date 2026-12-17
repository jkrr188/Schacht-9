class_name Armory09
extends Grubenwehr
## Armory 09: das Rüstwerk der Zechenkolonie (doku/kolonie.md). Aus der weiß gekachelten Wache der Grubenwehr wird eine
## Waffenschmiede aus geschwärztem Stahl (Stil in Bunker._stil), die mit jedem Akt eine Mk höher steht (Wandel,
## bunker.anker.wandel):
##   Mk I  (Akt I):   Bernstein. Das Stimmwerk auf der Bühne in der Südostecke baut Stufe I–III, das Rüstwerk ist noch
##                     versiegelt (Akte.ruestwerk_bis).
##   Mk II (Akt II):  Schmiedeglut. Das Rüstwerk baut bis VII, Rundumleuchten über dem Schriftzug, rotes Licht.
##   Mk III (ab III): Kristall. Bis X; violette Kristalle brechen aus Wänden und Boden.
## Geblieben sind Rüstwerk, Schmelze, Mutationspult, Meisterstücke und Prüfstand der Grubenwehr (Anker wie dort). Die
## Die Mk-Leiter an der Westwand zeigt, wie weit die Armory ist, der Schriftzug ARMORY 09 hängt über den Meisterstücken, das
## Zeichen 09 an der Ostwand.

const MK := [Color(1.0, 0.64, 0.28), Color(1.0, 0.26, 0.08), Color(0.62, 0.36, 1.0)]   ## Farbe je Mk
const STIMMWERK := Vector3(12.5, 0, -45.4)     ## Mitte des Stimmwerks (x, z in Metern; Blick nach Westen)
const BUEHNE := 4.6                            ## Kantenlänge der Bühne unter dem Stimmwerk

var wandel: Wandel
var _rahmen: StandardMaterial3D


func alles() -> void:
	wandel = bunker.anker.get("wandel")
	_in("grubenwehr")
	_wand_meister = Meisterwand.new()
	_wand_meister.name = "Meisterwand"
	bau.wurzel.add_child(_wand_meister)
	bunker.anker["meisterwand"] = _wand_meister
	_werk()
	_schmelze()
	_mutationspult()
	_meisterstuecke()
	_pruefstand()
	_stimmbuehne()
	_mkleiter()
	_schriftzug()
	_zeichen()
	_licht()
	_rundumleuchten()
	_kristalle()


## Leuchtender Stoff, der mit der Mk die Farbe wechselt.
func _mk_stoff(staerke := 3.0) -> StandardMaterial3D:
	var s := Stoffe.leucht(MK[0], staerke)
	if wandel:
		wandel.stoff(s, MK, [staerke, staerke, staerke])
	return s


func _mk_licht(l: Light3D, energien: Array) -> void:
	if wandel:
		wandel.licht(l, MK, energien)


## Bühne in der Südostecke: dunkle Stahlplatte mit Warnkanten, zwei Masten mit Lichtband und Querhaupt, Strahler von
## oben, darauf das Stimmwerk (Resonanzkammer, Stufe I–III) mit dem Pult nach Westen.
func _stimmbuehne() -> void:
	var k := Vector3(STIMMWERK.x, _y, STIMMWERK.z)
	var platte := Stoffe.metall(Color(0.09, 0.095, 0.1), 0.5, 0.4)
	var h := BUEHNE / 2.0
	bau.block(k + Vector3(0, 0.012, 0), Vector3(BUEHNE, 0.02, BUEHNE), platte, false, 0.0, false)
	for s in [-1.0, 1.0]:
		bau.block(k + Vector3(s * h, 0.016, 0), Vector3(0.2, 0.03, BUEHNE + 0.2), Stoffe.warnstreifen(), false, 0.0, false)
		bau.block(k + Vector3(0, 0.016, s * h), Vector3(BUEHNE + 0.2, 0.03, 0.2), Stoffe.warnstreifen(), false, 0.0, false)
	var band := _mk_stoff(3.2)
	var oben := 4.3
	for s in [-1.0, 1.0]:
		var fuss := k + Vector3(h - 0.15, 0, s * (h - 0.15))
		bau.block(fuss + Vector3(0, oben / 2.0, 0), Vector3(0.22, oben, 0.22), _rahmen_stoff(), true)
		bau.block(fuss + Vector3(0, 0.2, 0), Vector3(0.44, 0.4, 0.44), Stoffe.farbe(Color(0.05, 0.05, 0.055), 0.8), false, 0.0, false)
		_leuchtband(fuss + Vector3(-0.12, 0.5, -s * 0.12), fuss + Vector3(-0.12, oben - 0.3, -s * 0.12), band, 0.04)
	bau.block(k + Vector3(h - 0.15, oben, 0), Vector3(0.24, 0.32, BUEHNE - 0.06), _rahmen_stoff(), false)
	_leuchtband(k + Vector3(h - 0.3, oben - 0.2, -h + 0.3), k + Vector3(h - 0.3, oben - 0.2, h - 0.3), band, 0.05)
	_schild("STIMMWERK", k + Vector3(h - 0.29, oben + 0.02, 0), Vector3(-1, 0, 0), 0.0022, Color(0.9, 0.88, 0.8, 0.9), "email")
	_strahler(k + Vector3(-1.6, 4.6, 0), k + Vector3(0, 1.2, 0), 7.0, 34.0, Color(0.85, 0.9, 1.0), true, true)
	var schein := _glimmen(k + Vector3(0.4, 3.8, 0), MK[0], 1.4, 7.0)
	_mk_licht(schein, [1.4, 1.6, 2.0])
	bunker.resonanzkammer_aufstellen(k, Vector3(-1, 0, 0))


func _rahmen_stoff() -> StandardMaterial3D:
	if _rahmen == null:
		_rahmen = Stoffe.metall(Color(0.14, 0.145, 0.15), 0.45, 0.35)
	return _rahmen


## Mk-Leiter an der Westwand: drei Röhren, je Mk eine mehr glüht; darüber ARMORY 09, darunter die Zahlen.
func _mkleiter() -> void:
	var wand := _wand("w", 15.1)
	var roehren: Array[StandardMaterial3D] = []
	for i in 3:
		var s := Stoffe.leucht(MK[i], 2.5)
		roehren.append(s)
		if wandel:
			# Röhre i glüht ab Mk i+1, davor nur ein Rest
			var an := [2.6, 2.6, 2.6]
			for mk in 3:
				if mk < i:
					an[mk] = 0.06
			wandel.stoff(s, [MK[i], MK[i], MK[i]], an)
	var kopf := _mk_stoff(2.6)
	_req("armory_mkleiter", wand, 90.0, {"leucht-mk1": roehren[0], "leucht-mk2": roehren[1], "leucht-mk3": roehren[2],
		"leucht-armory": kopf}, true, Vector3.ONE, AABB(Vector3(-1.2, 0, 0), Vector3(2.4, 3.4, 0.5)))
	var n := Vector3(1, 0, 0)
	for i in 3:
		var platte := wand + Vector3(0.5, 0.28, [0.72, 0.0, -0.72][i])
		_schild("MK " + Akte.roemisch(i + 1), platte, n, 0.0016, Color(0.9, 0.9, 0.86, 0.9), "schablone")
	var titel := _schild("ARMORY 09", wand + Vector3(0.33, 3.13, 0), n, 0.0026, MK[0], "druck")
	titel.shaded = false
	if wandel:
		wandel.text(titel, ["ARMORY 09 · MK I", "ARMORY 09 · MK II", "ARMORY 09 · MK III"], MK)
	var schein := _glimmen(wand + Vector3(1.2, 2.0, 0), MK[0], 1.0, 5.0)
	_mk_licht(schein, [1.0, 1.3, 1.6])


## Schriftzug ARMORY 09 über den Meisterstücken an der Nordwand, darunter, was die Armory gerade baut.
func _schriftzug() -> void:
	var wand := _wand("n", 8.4, 3.45)
	var leiste := _mk_stoff(2.8)
	_req("armory_schild", wand, 0.0, {"leucht-armory": leiste}, false)
	var n := Vector3(0, 0, 1)
	var schrift := _schild("ARMORY 09", wand + Vector3(0, 0.55, 0.13), n, 0.0072, MK[0], "druck")
	schrift.shaded = false
	schrift.outline_size = 16
	schrift.outline_modulate = Color(MK[0], 0.5)
	var unter := _schild("", wand + Vector3(0, -0.32, 0.05), n, 0.0019, MK[0], "druck")
	unter.shaded = false
	if wandel:
		wandel.text(schrift, ["ARMORY 09", "ARMORY 09", "ARMORY 09"], [MK[0].lightened(0.35), MK[1].lightened(0.35), MK[2].lightened(0.35)])
		wandel.text(unter, ["MK I · STIMMWERK STUFE I–III · RÜSTWERK VERSIEGELT", "MK II · RÜSTWERK BIS STUFE VII",
			"MK III · RÜSTWERK BIS STUFE X"], MK)
	var schein := _glimmen(wand + Vector3(0, 0.4, 1.4), MK[0], 1.2, 7.0)
	_mk_licht(schein, [1.2, 1.5, 1.8])


## Das Zeichen von Schacht 09 an der Ostwand: Neonring in der Farbe der Mk, Schlägel und Eisen in Glut.
func _zeichen() -> void:
	var ort := _wand("o", 3.4, 1.0)
	_req("zeichen09", ort, -90.0, {"leucht-neon": _mk_stoff(3.2), "leucht-glut": Stoffe.leucht(Color(1.0, 0.45, 0.12), 2.6)}, false)
	var schein := _glimmen(ort + Vector3(-1.1, 1.3, 0), MK[0], 1.0, 5.5)
	_mk_licht(schein, [1.0, 1.3, 1.6])


## Grundlicht: vier Neonröhren unter der Decke, deren Farbe mit der Mk mitgeht, dazu Notlampen und ein warmes Fülllicht
## über dem Sockel des Rüstwerks.
func _licht() -> void:
	var h: float = _raum.hoehe
	var weiss := [Color(1.0, 0.9, 0.78), Color(1.0, 0.78, 0.66), Color(0.86, 0.82, 1.0)]
	for p: Vector2 in [Vector2(1.6, -57.6), Vector2(12.4, -57.6), Vector2(2.2, -46.0), Vector2(7.0, -47.0)]:
		var l := licht.neonroehre(Vector3(p.x, _y + h - 0.3, p.y), true, false, false, true, weiss[0], 1.6, 9.0)
		if wandel:
			wandel.licht(l, weiss, [1.6, 1.35, 1.5])
	licht.notlampe(_wand("s", 4.4, 2.8) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	licht.notlampe(_wand("o", 6.0, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	var boden := _glimmen(Vector3(MITTE.x, _y + 0.6, MITTE.y), MK[0], 0.6, 6.0)
	_mk_licht(boden, [0.6, 1.1, 1.3])
	_rohr(_ort(0, h - 0.4, 0.4), _ort(-0.001, h - 0.4, 0.4), 0.08)
	_kabelbahn(_ort(0.5, h - 0.35, 0), _ort(0.5, h - 0.35, -0.001))


## Mk II: zwei Rundumleuchten an den Enden des Schriftzugs (die Schmiede läuft).
func _rundumleuchten() -> void:
	for dx in [-2.95, 2.95]:
		var vorher := bau.wurzel.get_child_count()
		licht.rundumlicht(_wand("n", 8.4 + dx, 4.75) + Vector3(0, 0, 0.3), 5.0)
		if wandel == null:
			continue
		for i in range(vorher, bau.wurzel.get_child_count()):
			var k := bau.wurzel.get_child(i)
			if k is Node3D:
				wandel.sichtbar(k as Node3D, 2, 2)


## Mk III: violette Kristalle brechen aus den Ecken und an der Schmelze aus dem Boden, mit eigenem Schein.
func _kristalle() -> void:
	var orte := [[Vector3(-0.9, 0, -61.0), 35.0, 1.3], [Vector3(14.8, 0, -61.0), -35.0, 1.15], [Vector3(-0.9, 0, -43.5), 145.0, 1.0],
		[Vector3(0.2, 0, -55.0), 90.0, 0.8], [Vector3(14.9, 0, -49.6), -90.0, 0.9]]
	var stoff := Stoffe.kristall(MK[2])
	for o: Array in orte:
		var p: Vector3 = o[0]
		var ort := Vector3(p.x, _y, p.z)
		var mi := _req("kristall_wand", ort, o[1], {"leucht-kristall": stoff}, false, Vector3.ONE * float(o[2]))
		if mi and wandel:
			wandel.sichtbar(mi, 3)
		var schein := _glimmen(ort + Vector3(0, 0.8, 0), MK[2], 0.0, 5.0)
		if wandel:
			wandel.licht(schein, [MK[2], MK[2], MK[2]], [0.0, 0.0, 1.4])
