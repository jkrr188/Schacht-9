class_name Armschild
extends Node
## Armschild des Anzugs (ab Mark II, Zahlen in Marks): ein Fächer aus Platten am linken Unterarm mit Kristallfeld.
## Aktion „blocken“ halten klappt ihn auf: Schläge von vorn (120°) kommen nur zum Teil durch (70 %, ab Mark IV 90 %,
## bei Elite und Bossen höchstens 50 %), in der ersten Viertelsekunde ist der Block perfekt (nichts kommt durch, der
## Schlagende taumelt zurück). Geblockter Schaden zieht Energie ab; leer klappt er vier Sekunden zu. Beim Blocken
## läuft man langsamer und die Waffe streut mehr (Spieler.block_tempo, streu_faktor). Ab Mark IV ist die Schildkuppel
## seine Aufladung (Anzugtechnik._kuppel_tick fragt laedt_kuppel). Hängt unter der Anzugtechnik am Spieler; das Bild
## machen die Hände (Anzug.block) und der Anzugzeiger.

var sp: Spieler
var taste := false         ## hält die Block-Taste von außen (Tests, Fotos)
var offen := false
var seit := 0.0            ## so lange ist er schon offen (Spielzeit)
var perfekte := 0          ## so viele perfekte Blocks (Tests)
var _ruhe := 0.0


func einrichten(spieler: Spieler) -> Armschild:
	sp = spieler
	return self


func _physics_process(delta: float) -> void:
	var a := sp.anzug
	a.block_gesperrt = maxf(a.block_gesperrt - delta, 0.0)
	var will := not sp.tot and a.block_gesperrt <= 0.0 and (taste or (Steuerung.ist_gefangen() and Input.is_action_pressed("blocken")))
	if will and not offen:
		_oeffnen()
	elif not will and offen:
		_schliessen()
	if offen:
		seit += delta
	_ruhe += delta
	if _ruhe >= Marks.SCHILD_RUHE and a.block_gesperrt <= 0.0:
		a.block_energie = minf(a.block_energie + Marks.SCHILD_LADEN * delta, Marks.SCHILD_ENERGIE)
	a.block = move_toward(a.block, 1.0 if offen else 0.0, delta * 9.0)


func _oeffnen() -> void:
	offen = true
	seit = 0.0
	sp.block_tempo = Marks.SCHILD_TEMPO
	sp.streu_faktor = Marks.SCHILD_STREUUNG
	sp._spiele(Anzugklang.klang("schild_auf"), -9.0, randf_range(0.96, 1.04))


func _schliessen() -> void:
	offen = false
	sp.block_tempo = 1.0
	sp.streu_faktor = 1.0


## Der Block ist die Aufladung der Kuppel: offen, volle Energie (Mark IV).
func laedt_kuppel() -> bool:
	return offen and sp.anzug.mark >= 4 and sp.anzug.block_energie >= Marks.SCHILD_ENERGIE


## Perfekter Block? Dann taumelt der Schlagende zurück und nichts kommt durch (Elite und Bosse: nur ein normaler Block).
func perfekt(von: Vector3) -> bool:
	if not offen or seit > Marks.SCHILD_PERFEKT or not _vorn(von):
		return false
	var gegner := _schlagender(von)
	if gegner and _elite(gegner):
		return false
	perfekte += 1
	_ruhe = 0.0
	if gegner:
		gegner.stossen(gegner.global_position - sp.global_position, Marks.SCHILD_STOSS)
	sp.erschuettern(0.1)
	sp._spiele(Anzugklang.klang("schild_perfekt"), -5.0, randf_range(0.97, 1.03))
	if sp.is_inside_tree():
		var punkt := sp.global_position + Vector3(0, 1.3, 0) + _richtung(von) * 0.6
		Effekte.splitter(sp.get_parent(), punkt, _richtung(von), Marks.SCHILD_FARBE, 22, 5.0)
		Effekte.lichtblitz(sp.get_parent(), punkt, Marks.SCHILD_FARBE, 2.4, 5.0, 0.25)
	sp.anzug.geblockt.emit(true, von)
	return true


## Ein Schlag von menge trifft: Gibt zurück, was durchkommt. Geblocktes zieht Energie ab, leer klappt er zu.
func faengt(menge: float, von: Vector3) -> float:
	if not offen or not _vorn(von):
		return menge
	var a := sp.anzug
	var gegner := _schlagender(von)
	var weg := menge * Marks.schild_block(a.mark, gegner != null and _elite(gegner))
	weg = minf(weg, a.block_energie)
	a.block_energie -= weg
	_ruhe = 0.0
	sp._spiele(Anzugklang.klang("schild_treffer"), -7.0, randf_range(0.92, 1.08))
	if sp.is_inside_tree():
		Effekte.splitter(sp.get_parent(), sp.global_position + Vector3(0, 1.3, 0) + _richtung(von) * 0.6, _richtung(von), Marks.SCHILD_FARBE, 9, 3.0)
	a.geblockt.emit(false, von)
	if a.block_energie <= 0.0:
		_leer()
	return menge - weg


func _leer() -> void:
	var a := sp.anzug
	a.block_energie = 0.0
	a.block_gesperrt = Marks.SCHILD_LEER
	_schliessen()
	sp._spiele(Anzugklang.klang("schild_leer"), -5.0)
	a.block_leer.emit()


func _vorn(von: Vector3) -> bool:
	var blick := Basis(Vector3.UP, deg_to_rad(sp._blick.x)) * Vector3.FORWARD
	return Marks.schild_vorn(blick, von - sp.global_position)


func _richtung(von: Vector3) -> Vector3:
	var weg := von - sp.global_position
	weg.y = 0.0
	return weg.normalized() if weg.length() > 0.05 else Basis(Vector3.UP, deg_to_rad(sp._blick.x)) * Vector3.FORWARD


func _schlagender(von: Vector3) -> Zombie:
	var bester: Zombie = null
	var abstand := 1.5
	for z in sp.get_tree().get_nodes_in_group(Tarnung.GRUPPE_HOERER):
		var zombie := z as Zombie
		if zombie == null or zombie.ist_tot():
			continue
		var d := zombie.global_position.distance_to(von)
		if d < abstand:
			abstand = d
			bester = zombie
	return bester


func _elite(z: Zombie) -> bool:
	return z.boss or (z.panzer != null and is_instance_valid(z.panzer))


## Zurück auf Anfang (Tests): zu, volle Energie, Tempo und Streuung wie vorher.
func ablegen() -> void:
	_schliessen()
	taste = false
	sp.anzug.block = 0.0
	sp.anzug.block_energie = Marks.SCHILD_ENERGIE
	sp.anzug.block_gesperrt = 0.0
