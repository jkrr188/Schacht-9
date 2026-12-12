class_name Markenbrett
extends Node3D
## Das Markenbrett in der Schachthalle: Wer einfährt, nimmt sich eine der sechs Schichtmarken vom Haken (hinsehen, E).
## Die Marke ist die Rolle für diese Schicht (Grubenmarken): Startausrüstung, eine Gabe und die Maschine ihres Fachs
## billiger. Die erste ist frei, tauschen kostet; die alte Marke hängt dann wieder am Haken. Auf der Schiefertafel über
## dem Brett steht in Kreide, was die Marke bringt, auf die man gerade schaut.
## Der Knoten steht mit der Rückseite an der Wand, Vorderseite nach +z (Modelle markenbrett und grubenmarke aus
## blender/bunker/maschinen.py).

signal genommen(kennung: String)

const HAKEN_AB := -0.875        ## x des ersten Hakens, die weiteren im Abstand
const HAKEN_ABSTAND := 0.35
const HAKEN := Vector3(0, 1.548, 0.062)
const TAFEL := Vector3(0, 2.42, 0.03)      ## Mitte der Schiefertafel
const KREIDE := Color(0.92, 0.92, 0.88)

var bunker: Bunker
var punkte := {}                ## Kennung → Kaufpunkt
var marken := {}                ## Kennung → Node3D (die Marke am Haken)

var _kopf: Label3D
var _zeilen: Label3D
var _gezeigt := "-"


func bauen(b: Bunker, ebene: int) -> Markenbrett:
	bunker = b
	add_child(Requisit.teil("markenbrett", {}, ebene))
	_schrift("SCHICHTMARKEN", Vector3(0, 1.76, 0.054), 0.0011, Color(0.98, 0.88, 0.62), ebene, false)
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 9
	for i in Grubenmarken.REIHENFOLGE.size():
		var kennung: String = Grubenmarken.REIHENFOLGE[i]
		var m: Dictionary = Grubenmarken.MARKEN[kennung]
		var x := HAKEN_AB + i * HAKEN_ABSTAND
		var marke := Node3D.new()
		marke.position = HAKEN + Vector3(x, 0, 0)
		marke.rotation.z = deg_to_rad(zufall.randf_range(-7.0, 7.0))
		add_child(marke)
		marke.add_child(Requisit.teil("grubenmarke", {"farbe-emaille": Stoffe.farbe(m.farbe, 0.3)}, ebene))
		var nummer := _schrift(str(m.nummer), Vector3(0, -0.062, 0.011), 0.00042, Color(0.12, 0.08, 0.03), ebene, true)
		nummer.reparent(marke, false)
		marken[kennung] = marke
		_schrift(Sprache.t(m.name).to_upper(), Vector3(x, 1.13, 0.05), 0.00038, Color(0.1, 0.1, 0.12), ebene, true)
		var p := Kaufpunkt.new()
		p.einrichten("Marke nehmen: %s" % m.name, 0, b.konto, 2.3)
		p.position = Vector3(x, 1.45, 0.14)
		p.pruefung = _pruefen.bind(kennung)
		p.benutzt.connect(func(_sp: Spieler) -> void: nehmen(kennung))
		add_child(p)
		punkte[kennung] = p
	# Schiefertafel über dem Brett: Rahmen, Tafel, Kreide
	var tafel := MeshInstance3D.new()
	var kasten := BoxMesh.new()
	kasten.size = Vector3(2.3, 0.72, 0.03)
	kasten.material = Stoffe.farbe(Color(0.06, 0.08, 0.075), 0.9)
	tafel.mesh = kasten
	tafel.position = TAFEL + Vector3(0, 0, -0.015)
	tafel.layers = ebene
	tafel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tafel)
	for y: float in [-0.385, 0.385]:
		var leiste := MeshInstance3D.new()
		var l := BoxMesh.new()
		l.size = Vector3(2.38, 0.05, 0.05)
		l.material = Stoffe.holz(Color(0.2, 0.13, 0.08), 0.7)
		leiste.mesh = l
		leiste.position = TAFEL + Vector3(0, y, 0)
		leiste.layers = ebene
		leiste.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(leiste)
	_kopf = _schrift("", TAFEL + Vector3(0, 0.22, 0.004), 0.0011, KREIDE, ebene, false)
	_zeilen = _schrift("", TAFEL + Vector3(0, -0.09, 0.004), 0.00058, KREIDE, ebene, false)
	_zeigen("")
	return self


func _schrift(text: String, ort: Vector3, pixel: float, farbe: Color, ebene: int, schattiert: bool) -> Label3D:
	var s := Label3D.new()
	s.font = Schilder.schrift("druck")
	s.text = text
	s.font_size = 96
	s.pixel_size = pixel
	s.modulate = farbe
	s.outline_size = 0
	s.shaded = schattiert
	s.double_sided = false
	s.layers = ebene
	s.position = ort
	add_child(s)
	return s


func _schicht() -> Schichtwerk:
	return bunker.schicht if bunker != null else null


func _eigene() -> String:
	var s := _schicht()
	return s.marke if s != null else ""


func hindernis(kennung: String) -> String:
	return Grubenmarken.hindernis(kennung, _eigene(), [])


func _pruefen(_sp: Spieler, kennung: String) -> String:
	(punkte[kennung] as Kaufpunkt).kosten = Grubenmarken.preis(_eigene())
	return hindernis(kennung)


## Der Spieler nimmt die Marke vom Haken (bezahlt ist schon). false, wenn es nicht geht.
func nehmen(kennung: String) -> bool:
	var s := _schicht()
	if s == null or hindernis(kennung) != "":
		return false
	var alte := s.marke
	if not s.marke_nehmen(kennung):
		return false
	if marken.has(alte):
		(marken[alte] as Node3D).visible = true
	(marken[kennung] as Node3D).visible = false
	var m: Dictionary = Grubenmarken.MARKEN[kennung]
	var ort: Vector3 = (marken[kennung] as Node3D).global_position
	Effekte.klang_bei(bunker, Klang.maschine("marke"), ort, 2.0)
	Effekte.lichtblitz(bunker, ort + global_basis.z * 0.3, m.farbe, 2.5, 4.0, 0.5)
	if bunker.hud != null:
		bunker.hud.ansage(Sprache.t("Marke %d · %s") % [int(m.nummer), Sprache.t(m.name)], (m.farbe as Color).lightened(0.35))
	_gezeigt = "-"
	genommen.emit(kennung)
	return true


func _process(_delta: float) -> void:
	var blick := ""
	var sp := bunker.spieler if bunker != null else null
	if sp != null and is_instance_valid(sp) and sp.kaufpunkt != null:
		for kennung: String in punkte:
			if punkte[kennung] == sp.kaufpunkt:
				blick = kennung
	if blick == "":
		blick = _eigene()
	if blick != _gezeigt:
		_zeigen(blick)


## Schreibt die Kreide neu: was die Marke bringt (leer = die Anweisung für alle).
func _zeigen(kennung: String) -> void:
	_gezeigt = kennung
	if not Grubenmarken.gibt_es(kennung):
		_kopf.text = Sprache.t("OHNE MARKE KEINE SEILFAHRT")
		_kopf.modulate = KREIDE
		_zeilen.text = Sprache.t("Jeder nimmt eine Marke vom Haken.\nSie sagt, wer du in dieser Schicht bist.")
		return
	var m: Dictionary = Grubenmarken.MARKEN[kennung]
	var zweig: Dictionary = Zweige.ZWEIGE[m.fach]
	var eigene := kennung == _eigene()
	_kopf.text = (Sprache.t("Deine Marke: Nr. %d · %s") if eigene else Sprache.t("Nr. %d · %s")) % [int(m.nummer), Sprache.t(m.name).to_upper()]
	_kopf.modulate = (m.farbe as Color).lightened(0.45)
	var zeilen := Grubenmarken.zeilen(kennung)
	zeilen.append(Sprache.t("Fach %s: %s ein Viertel billiger") % [Sprache.t(zweig.name), Sprache.t(zweig.maschine)])
	_zeilen.text = "\n".join(zeilen)
