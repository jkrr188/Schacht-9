class_name Schubduesen
extends Node
## Schubdüsen des Anzugs (Mark II, Zahlen in Marks): Doppeltipp auf eine Richtung oder die Taste „schub“ zündet einen
## Ausweichsprung in diese Richtung (kurz trifft kein Schlag). In der Luft geht es noch einmal, dann hebt der Schub
## etwas an; wer danach hart landet oder sich in der Luft duckt (Sturzflug), stampft: Zombies im Umkreis fliegen weg
## und nehmen Schaden. Jeder Schub kostet eine Ladung (Anzug.schub), die Ladungen füllen sich nacheinander.
## Der Spieler ruft tick() in seinem Physikbild (vor move_and_slide) und gelandet() beim Aufsetzen; solange der Schub
## läuft, bestimmt er das Tempo am Boden. Bild im HUD: Anzugzeiger, an den Ärmeln: Haende, Klang: Anzugklang.

const RICHTUNGEN := ["vor", "zurueck", "links", "rechts"]
const LOKAL := [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0)]

var sp: Spieler
var aktiv := false
var richtung := Vector3.ZERO      ## wohin der laufende Schub trägt (Welt, waagerecht)
var doppeltipp_an := true
var _zeit := 0.0
var _luft := false                ## seit dem letzten Bodenkontakt schon in der Luft geschoben
var _stampft := false             ## die nächste Landung stampft (Schub in der Luft oder Sturzflug)
var _sturz := false
var _tipp := Marks.Doppeltipp.new()


func einrichten(spieler: Spieler) -> Schubduesen:
	sp = spieler
	return self


## Ein Physikbild: lädt nach, liest die Tasten und gibt das Tempo am Boden zurück (horizontal, solange kein Schub läuft).
func tick(delta: float, eingabe: Vector2, steuert: bool, gier: float, horizontal: Vector3) -> Vector3:
	var a := sp.anzug
	a.schub = minf(a.schub + delta / Marks.SCHUB_NACHLADEN, float(a.schub_ladungen))
	if sp.is_on_floor() and not _stampft:
		_luft = false
	if steuert:
		var dreh := Basis(Vector3.UP, deg_to_rad(gier))
		if doppeltipp_an:
			for i in RICHTUNGEN.size():
				if Input.is_action_just_pressed(RICHTUNGEN[i]) and _tipp.tipp(i, sp.tarnung.uhr):
					zuenden(dreh * LOKAL[i])
		if Input.is_action_just_pressed("schub"):
			var wohin := Vector3(eingabe.x, 0, eingabe.y)
			zuenden(dreh * (wohin.normalized() if wohin.length() > 0.3 else LOKAL[0]))
		if Input.is_action_just_pressed("ducken"):
			sturzflug()
	if not aktiv:
		return horizontal
	_zeit += delta
	if _zeit >= Marks.SCHUB_DAUER:
		aktiv = false
	return richtung * Marks.schub_tempo(_zeit)


## Zündet einen Schub nach wohin (Welt). false ohne Ladung, tot, oder wenn in der Luft schon einer verbraucht ist.
func zuenden(wohin: Vector3) -> bool:
	var flach := Vector3(wohin.x, 0, wohin.z)
	if sp.tot or sp.platz != null or flach.length() < 0.01 or aktiv:
		return false
	var in_luft := not sp.is_on_floor()
	if sp.anzug.schub < 1.0 or (in_luft and _luft):
		sp._spiele(Klang.absage(), -16.0, 1.4)
		return false
	sp.anzug.schub -= 1.0
	aktiv = true
	_zeit = 0.0
	richtung = flach.normalized()
	sp.unverwundbar_bis = sp.tarnung.uhr + Marks.SCHUB_SCHUTZ
	if sp.rutschen.aktiv:
		sp.rutschen.beenden()
	if in_luft:
		_luft = true
		_stampft = true
		sp.velocity.y = maxf(sp.velocity.y, Marks.SCHUB_HUB)
	# Der Kopf kippt in den Schub, die Waffe schwingt nach
	var seite := (Basis(Vector3.UP, deg_to_rad(sp._blick.x)).inverse() * richtung)
	sp.kamera_stoss(Vector3(-seite.z * 1.2, 0.0, -seite.x * 3.2))
	sp.haltung.stoss(seite.x * 0.8)
	var welt := sp.get_parent()
	if welt and sp.is_inside_tree():
		var fuss := sp.global_position + Vector3(0, 0.25, 0)
		Effekte.klang_bei(welt, Anzugklang.klang("duese"), fuss, -3.0, randf_range(0.95, 1.08))
		Effekte.lichtblitz(welt, fuss - richtung * 0.5, Marks.FARBE, 2.2, 5.0, 0.3)
		Effekte.splitter(welt, fuss - richtung * 0.3, -richtung, Marks.FARBE, 10, 5.0)
		Tarnung.laerm(sp.get_tree(), sp.global_position, Marks.SCHUB_LAERM)
	sp.anzug.schub_feuer = 1.0
	sp.anzug.geschoben.emit(in_luft)
	return true


func _process(delta: float) -> void:
	sp.anzug.schub_feuer = maxf(sp.anzug.schub_feuer - delta * 3.0, 0.0)


## Sturzflug: in der Luft ducken wirft den Spieler nach unten, die Landung stampft. false am Boden oder zu knapp darüber.
func sturzflug() -> bool:
	if sp.tot or sp.platz != null or sp.is_on_floor() or _sturz or sp._boden_zeit < 0.15:
		return false
	_sturz = true
	_stampft = true
	sp.velocity.y = minf(sp.velocity.y, -Marks.STURZ)
	if sp.is_inside_tree():
		Effekte.klang_bei(sp.get_parent(), Anzugklang.klang("duese"), sp.global_position, -6.0, 0.7)
	return true


## Der Spieler setzt auf (fall = Geschwindigkeit nach unten, negativ). Gibt die Wucht des Stampfers zurück (0 = keiner).
func gelandet(fall: float) -> float:
	var wucht := Marks.stampf_wucht(-fall) if _stampft else 0.0
	_stampft = false
	_sturz = false
	_luft = false
	if wucht > 0.0:
		stampfen(wucht)
	return wucht


## Stampfer am Ort des Spielers: Wer im Umkreis steht, nimmt Schaden und fliegt weg; Bild und Klang dazu.
func stampfen(wucht: float) -> int:
	var mitte := sp.global_position
	var radius := Marks.stampf_radius(wucht)
	var welt := sp.get_parent()
	var erwischt := 0
	for ziel in Wirkung.ziele(sp.get_tree()):
		var z := ziel as Node3D
		if z == null:
			continue
		var weg := z.global_position - mitte
		if absf(weg.y) > 2.2:
			continue
		var abstand := Vector2(weg.x, weg.z).length()
		var menge := Marks.stampf_schaden(wucht, abstand)
		if menge <= 0.0:
			continue
		var hin := Vector3(weg.x, 0, weg.z).normalized() if abstand > 0.05 else richtung
		var brust := z.global_position + Vector3(0, 1.0, 0)
		erwischt += 1
		var zombie := z as Zombie
		if zombie:
			zombie.wegblasen(hin, lerpf(Marks.STAMPF_STOSS.x, Marks.STAMPF_STOSS.y, wucht))
			zombie.stossen(hin, 2.0)
		ziel.treffer(menge, &"koerper", brust, hin)
		if welt:
			Effekte.schadenszahl(welt, brust, menge, false)
	sp.erschuettern(0.3 + 0.35 * wucht)
	sp.kamera_stoss(Vector3(-2.5 - 2.0 * wucht, 0, 0))
	if welt and sp.is_inside_tree():
		Effekte.klang_bei(welt, Anzugklang.klang("stampfer"), mitte, 1.0, randf_range(0.94, 1.04))
		Effekte.lichtblitz(welt, mitte + Vector3(0, 0.4, 0), Marks.FARBE, 2.5 + 2.5 * wucht, radius * 1.6, 0.45)
		Effekte.splitter(welt, mitte + Vector3(0, 0.1, 0), Vector3.UP, Color(0.5, 0.5, 0.48), 16 + int(14 * wucht), 4.0)
		Stampfring.zeigen(welt, mitte, radius)
		Schiessding.druck(sp.get_tree(), mitte + Vector3(0, 0.3, 0), radius * 0.7)
		Tarnung.laerm(sp.get_tree(), mitte, Marks.STAMPF_LAERM)
	sp.anzug.gestampft.emit(wucht)
	return erwischt
