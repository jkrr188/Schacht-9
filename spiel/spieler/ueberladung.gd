class_name Ueberladung
extends Node
## Überladung des Anzugs (Mark V, Zahlen in Marks): das Ultimate. Kills mit der Waffe in der Hand laden sie
## (UEBER_KILLS), die Taste „ueberladung“ zündet: UEBER_DAUER Sekunden (echte Zeit) läuft die Welt in Zeitlupe
## (Engine.time_scale, der Träger läuft dabei so schnell wie sonst: Spieler.tempo_faktor), um ihn brennt blaues Feuer
## (wer näher als UEBER_RADIUS kommt, nimmt im Takt Schaden) und seine Waffe verbraucht keine Munition.
## Im Koop gilt die Zeitlupe für alle. Bild: Anzugzeiger (blaue Flammen am Bildrand, Ring um die Mark-Raute),
## Hände (alle Leuchtteile voll), Klang: Anzugklang „ueberladung“ und „ueberladung_ende“.

var sp: Spieler
var aktiv := false
var gebrannt := 0                 ## so viele Brandtreffer hat das Feuer gesetzt (Tests)
var _rest := 0.0                  ## echte Sekunden
var _bis_brand := 0.0
var _bis_funke := 0.0
var _tempo_vorher := 1.0


func einrichten(spieler: Spieler) -> Ueberladung:
	sp = spieler
	return self


## Ein Kill des Trägers lädt (nicht, solange sie läuft).
func kill() -> void:
	if aktiv or sp.anzug.mark < 5:
		return
	sp.anzug.ueber_ladung = minf(sp.anzug.ueber_ladung + 1.0 / Marks.UEBER_KILLS, 1.0)


## Zündet. false, solange sie nicht voll geladen ist oder schon läuft.
func zuenden() -> bool:
	var a := sp.anzug
	if aktiv or sp.tot or a.mark < 5 or a.ueber_ladung < 1.0:
		return false
	aktiv = true
	_rest = Marks.UEBER_DAUER
	_bis_brand = 0.0
	a.ueber_ladung = 0.0
	a.ueber_rest = _rest
	_tempo_vorher = sp.tempo_faktor
	sp.tempo_faktor = _tempo_vorher / Marks.UEBER_ZEIT
	Engine.time_scale = Marks.UEBER_ZEIT
	sp.erschuettern(0.5)
	if sp.is_inside_tree():
		var welt := sp.get_parent()
		Effekte.klang_bei(welt, Anzugklang.klang("ueberladung"), sp.global_position + Vector3(0, 1.0, 0), 2.0)
		Effekte.lichtblitz(welt, sp.global_position + Vector3(0, 1.0, 0), Marks.UEBER_FARBE, 6.0, 12.0, 0.6)
		Stampfring.zeigen(welt, sp.global_position, Marks.UEBER_RADIUS)
		Tarnung.laerm(sp.get_tree(), sp.global_position, Marks.UEBER_LAERM)
	a.ueberladen.emit()
	return true


func beenden() -> void:
	if not aktiv:
		return
	aktiv = false
	_rest = 0.0
	sp.anzug.ueber_rest = 0.0
	sp.tempo_faktor = _tempo_vorher
	Engine.time_scale = 1.0
	if sp.is_inside_tree():
		Effekte.klang_bei(sp.get_parent(), Anzugklang.klang("ueberladung_ende"), sp.global_position + Vector3(0, 1.0, 0), -2.0)


func _exit_tree() -> void:
	beenden()


func _process(delta: float) -> void:
	if not aktiv:
		if Steuerung.ist_gefangen() and Input.is_action_just_pressed("ueberladung") and not zuenden():
			sp._spiele(Klang.absage(), -14.0, 1.3)
		return
	if sp.tot:
		beenden()
		return
	var echt := delta / maxf(Engine.time_scale, 0.05)
	_rest -= echt
	sp.anzug.ueber_rest = maxf(_rest, 0.0)
	# Munition ohne Ende: Das Magazin der Waffe in der Hand bleibt voll
	if sp.waffe and sp.waffe.magazin:
		sp.waffe.magazin.inhalt = sp.waffe.magazin.groesse
	var welt := sp.get_parent()
	var mitte := sp.global_position
	# blaues Feuer um den Träger
	_bis_funke -= echt
	if _bis_funke <= 0.0 and welt:
		_bis_funke = 0.07
		var w := randf() * TAU
		var r := randf_range(0.6, Marks.UEBER_RADIUS)
		Effekte.splitter(welt, mitte + Vector3(cos(w) * r, 0.1, sin(w) * r), Vector3.UP, Marks.UEBER_FARBE, 5, 2.6)
	_bis_brand -= echt
	if _bis_brand <= 0.0:
		_bis_brand = Marks.UEBER_TAKT
		if welt:
			Effekte.lichtblitz(welt, mitte + Vector3(0, 1.0, 0), Marks.UEBER_FARBE, 2.4, Marks.UEBER_RADIUS * 2.0, Marks.UEBER_TAKT * Marks.UEBER_ZEIT * 1.2)
		var menge := Marks.ueber_brand(_welle())
		for ziel in Wirkung.ziele(sp.get_tree()):
			var z := ziel as Node3D
			if z == null:
				continue
			var weg := z.global_position - mitte
			if Vector2(weg.x, weg.z).length() > Marks.UEBER_RADIUS or absf(weg.y) > 2.5:
				continue
			var brust := z.global_position + Vector3(0, 1.0, 0)
			ziel.treffer(menge, &"koerper", brust, Vector3(weg.x, 0, weg.z).normalized())
			gebrannt += 1
			if welt:
				Effekte.splitter(welt, brust, Vector3.UP, Marks.UEBER_FARBE, 8, 3.0)
				Effekte.schadenszahl(welt, brust, menge, false)
	if _rest <= 0.0:
		beenden()


func _welle() -> int:
	var szene := get_tree().current_scene if is_inside_tree() else null
	var regie: Variant = szene.get("regie") if szene else null
	return maxi(int(regie.get("welle")), 1) if regie is Object and regie.get("welle") != null else 1
