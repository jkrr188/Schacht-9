class_name Stationsmaschine
extends Node3D
## Eine Stationsmaschine der Kristallgrube: Jede Station hat eine, jede steht für einen Zweig (Zweige). Sie kann zweierlei:
##   Meisterstück: Am Pult wirft man sie für Punkte und Rohkristalle an (E). Sie läuft ihre Show, dann springen die
##     äußeren Klappen der Ausgabe auf: links und rechts je eines der zwei Meisterstücke des Zweigs (was schon gefertigt
##     ist, bleibt zu). Eines nimmt man (hinsehen, E), es gilt die ganze Schicht (Schichtwerk). Das zweite kostet mehr,
##     die Marke des Fachs macht die Punkte billiger.
##   Fertigen: Wer Rohkristalle in den Trichter neben dem Pult wirft (E), bekommt nach der Show unter der mittleren
##     Klappe ein Ding zum Mitnehmen (Zweige.DINGE), das man dort sieht und nimmt.
##   Eisen: Fallhammer · Klang: Klangbad · Blut: Blutwäsche · Glut: Zündkammer · Strom: Umformer · Schatten: Lampenstube
## Der Knoten steht mit der Rückseite an der Wand, Vorderseite nach +z; das Pult mit der Ausgabe steht schräg daneben
## (rechts oder links), damit man von dort die ganze Maschine sieht. Modelle: blender/bunker/maschinen.py (dort
## dieselben Maße für die Ausgabe). Was sich bewegt, ist ein eigenes Teil und hängt hier an eigenen Knoten.
## Die Station stellt die Maschine über Grubenbau._maschine auf (Kollision aus kloetze()).

signal ausgabe_offen(angebot: Array)
signal genommen(ausbau: String)

## Maße der Ausgabe wie in maschinen.py (Trichter: maschine_trichter, steht an der Außenseite des Pults)
const NEIGUNG := 35.0
const PULT_HOEHE := 1.12
const FACH_TIEFE := 0.36
const FACH_ABSTAND := 0.62
const KLAPPE_ZU := 35.0
const KLAPPE_AUF := -100.0
const RUHE := 0.9                ## Glimmen in Ruhe
const WACH := 2.6                ## solange die Ausgabe offen ist
const WEITE := 2.3               ## Reichweite der Bedienpunkte
const MODELL := {"eisen": "fallhammer", "klang": "klangbad", "blut": "blutwaesche", "glut": "zuendkammer", "strom": "umformer",
	"schatten": "lampenkarussell"}
## Wo das Pult steht: so weit neben der Mitte der Maschine (rechts oder links) und so weit vor der Rückwand
const PULT := {"eisen": Vector2(2.4, 0.8), "klang": Vector2(2.2, 0.95), "blut": Vector2(2.45, 0.75), "glut": Vector2(2.25, 0.85),
	"strom": Vector2(2.35, 0.85), "schatten": Vector2(2.3, 0.65)}
const PULT_WINKEL := 18.0        ## Grad, um die sich das Pult der Maschine zudreht
const TRICHTER_X := 1.16         ## der Trichter hängt so weit neben der Mitte des Pults (auf der Seite weg von der Maschine) …
const TRICHTER_HOEHE := 1.42     ## … mit dem Rand so hoch
const DING := "ding"             ## steht im Angebot des mittleren Fachs, solange dort ein Ding liegt
## Kollisionskästen der Maschine: [Mitte der Standfläche, Größe] im Raum der Maschine (das Pult kommt dazu)
const KLOETZE := {
	"eisen": [[Vector3(0, 0, 0.68), Vector3(2.45, 4.75, 1.3)]],
	"klang": [[Vector3(0, 0, 0.75), Vector3(1.9, 1.15, 1.9)], [Vector3(0, 0, 0.14), Vector3(2.0, 3.0, 0.3)]],
	"blut": [[Vector3(0.05, 0, 0.6), Vector3(2.4, 2.7, 1.2)]],
	"glut": [[Vector3(0, 0, 0.7), Vector3(2.1, 2.2, 1.4)]],
	"strom": [[Vector3(0, 0, 0.72), Vector3(2.3, 2.0, 1.5)], [Vector3(0, 0, 0.05), Vector3(2.3, 3.35, 0.14)]],
	"schatten": [[Vector3(0, 0, 0.28), Vector3(2.2, 2.2, 0.56)], [Vector3(0, 0, 0.8), Vector3(0.4, 2.4, 0.4)]],
}
const BAER_OBEN := 2.5
const BAER_UNTEN := 1.25
const KRISTALL_OBEN := 2.05
const KRISTALL_UNTEN := 1.22
const SAFT_LEER := 0.16

var bunker: Bunker
var zweig := ""
var eile := 1.0                  ## Tempo der Show (Tests)
var laeuft := false              ## die Show läuft
var angebot: Array[String] = ["", "", ""]   ## was in den drei Fächern liegt: Meisterstücke links/rechts, DING in der Mitte
var shows := 0
var punkt: Kaufpunkt             ## anwerfen (Meisterstück)
var trichter: Kaufpunkt          ## Rohkristalle einwerfen (Ding)
var konsole: Node3D              ## das Pult mit der Ausgabe (steht neben der Maschine)
var faecher: Array[Kaufpunkt] = []
var ding: Node3D                 ## Modell des Dings im mittleren Fach

var _ebene := 1
var _farbe := Color.WHITE
var _glut: StandardMaterial3D    ## alles, was an der Maschine in der Zweigfarbe glimmt
var _licht: OmniLight3D
var _licht_ruhe := 2.4
var _klappen: Array[Node3D] = []
var _namen: Array[Label3D] = []
var _name_ort: Array[Vector3] = []
var _texte: Array[Label3D] = []
var _teile := {}                 ## bewegliche Teile nach Namen
var _birnen: Array[StandardMaterial3D] = []
var _drehteil: Node3D            ## dreht sich mit _drehzahl um _achse
var _achse := Vector3.UP
var _drehzahl := 0.0
var _lauf: Tween
var _zeit := 0.0
var _seite := 1.0
var _art := ""                   ## was die laufende Show fertigt: "meister" oder DING


## seite: +1 = das Pult steht rechts neben der Maschine (von vorn gesehen), −1 = links.
func bauen(b: Bunker, kennung: String, ebene: int, seite := 1.0) -> Stationsmaschine:
	bunker = b
	zweig = kennung
	_ebene = ebene
	_farbe = Zweige.ZWEIGE[kennung].farbe
	_seite = seite
	_glut = Stoffe.leucht(_farbe, RUHE)
	_teil(MODELL[kennung], Vector3.ZERO)
	var platz: Vector2 = PULT[kennung]
	konsole = Node3D.new()
	konsole.position = Vector3(seite * platz.x, 0, platz.y)
	konsole.rotation.y = deg_to_rad(-seite * PULT_WINKEL)
	add_child(konsole)
	konsole.add_child(Requisit.teil("maschine_ausgabe", {"leucht-zweig": _glut}, ebene))
	_licht = OmniLight3D.new()
	_licht.light_color = _farbe
	_licht.light_energy = _licht_ruhe
	_licht.omni_range = 8.0
	_licht.omni_attenuation = 1.0
	_licht.light_specular = 0.4
	_licht.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
	_licht.position = Vector3(seite * 1.3, 2.2, 2.7)
	Bau.ausblenden(_licht, 30.0)
	add_child(_licht)
	# Pultleuchte: warmes Licht knapp über der Platte, damit man die Fächer auch im dunklen Raum lesen kann
	var pultlicht := OmniLight3D.new()
	pultlicht.light_color = Color(1.0, 0.86, 0.66)
	pultlicht.light_energy = 1.1
	pultlicht.omni_range = 3.2
	pultlicht.omni_attenuation = 1.2
	pultlicht.light_specular = 0.2
	pultlicht.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
	pultlicht.position = Vector3(0, 1.75, 0.9)
	Bau.ausblenden(pultlicht, 18.0)
	konsole.add_child(pultlicht)
	_ausgabe_bauen()
	match kennung:
		"eisen":
			_teil("fallhammer_baer", Vector3(0, BAER_OBEN, 0.65), "baer")
		"klang":
			_drehteil = _teil("klangbad_kristall", Vector3(0, KRISTALL_OBEN, 0.75), "kristall", {"leucht-kristall": _glut})
			_drehzahl = 0.4
		"blut":
			for i in 3:
				_teil("blutwaesche_saft", Vector3(-0.86 + i * 0.6, 1.1, 0.5), "saft%d" % i).scale.y = SAFT_LEER
			_teil("blutwaesche_balg", Vector3(0.98, 0.62, 0.95), "balg")
		"glut":
			_drehteil = _teil("zuendkammer_rad", Vector3(0, 0.98, 1.37), "rad")
			_achse = Vector3.BACK
		"strom":
			_drehteil = _teil("umformer_laeufer", Vector3(0, 1.15, 0.7), "laeufer")
			_achse = Vector3.RIGHT
			_teil("umformer_hebel", Vector3(0.75, 2.15, 0.1), "hebel").rotation.x = deg_to_rad(70.0)
			for i in 5:
				var birne := Stoffe.leucht(_farbe, 0.05)
				_birnen.append(birne)
				_teil("umformer_birne", Vector3(-0.8 + i * 0.4, 3.0, 0.12), "birne%d" % i, {"leucht-zweig": birne})
		"schatten":
			_drehteil = _teil("lampenkarussell_rad", Vector3(0, 2.45, 0.8), "rad")
	punkt = Kaufpunkt.new()
	punkt.einrichten("%s anwerfen" % Zweige.ZWEIGE[kennung].maschine, Zweige.PREIS, b.konto, WEITE)
	punkt.position = Vector3(-seite * 0.3, PULT_HOEHE + 0.12, 0)
	punkt.pruefung = _pruefen
	punkt.benutzt.connect(func(_sp: Spieler) -> void: anwerfen())
	konsole.add_child(punkt)
	# Trichter für die Rohkristalle: hängt an der Außenseite des Pults
	var t := Requisit.teil("maschine_trichter", {"leucht-zweig": _glut}, ebene)
	if t:
		t.position = Vector3(seite * TRICHTER_X, 0, 0.02)
		konsole.add_child(t)
		var schild := Label3D.new()
		schild.text = "ROHKRISTALL"
		schild.font = Schilder.schrift("druck")
		schild.font_size = 40
		schild.pixel_size = 0.0007
		schild.modulate = Color(0.9, 0.86, 0.74)
		schild.outline_size = 0
		schild.layers = ebene
		schild.position = Vector3(seite * TRICHTER_X, 0.97, 0.118)
		konsole.add_child(schild)
	trichter = Kaufpunkt.new()
	trichter.einrichten("", 0, null, WEITE)
	trichter.position = Vector3(seite * TRICHTER_X, TRICHTER_HOEHE, 0.05)
	trichter.pruefung = _trichter_pruefen
	trichter.benutzt.connect(func(_sp: Spieler) -> void: fertigen())
	konsole.add_child(trichter)
	_texte_neu()
	return self


## Kollisionskästen im Raum der Maschine: [Mitte der Standfläche, Größe, Drehung in Grad]; die Station baut sie über
## den Baukasten.
func kloetze() -> Array:
	var liste: Array = []
	for k: Array in KLOETZE[zweig]:
		liste.append([k[0], k[1], 0.0])
	# Pult und Trichter (der hängt an der Außenseite: Kasten etwas breiter, zur Seite verschoben)
	var mitte := konsole.position + konsole.basis * Vector3(_seite * 0.17, 0, 0)
	liste.append([mitte, Vector3(2.3, 1.2, 0.6), rad_to_deg(konsole.rotation.y)])
	return liste


func _teil(modell: String, ort: Vector3, als := "", farben := {}) -> MeshInstance3D:
	var f := {"leucht-zweig": _glut}
	f.merge(farben, true)
	var mi := Requisit.teil(modell, f, _ebene)
	if mi == null:
		return null
	mi.position = ort
	add_child(mi)
	if als != "":
		_teile[als] = mi
	return mi


## Ort eines Knotens der Konsole im Raum der Maschine (für Klänge).
func _an(knoten: Node3D) -> Vector3:
	return to_local(knoten.global_position)


## Die drei Fächer der Ausgabe: Klappe am Scharnier, darunter Name und Text des Ausbaus, davor der Bedienpunkt.
func _ausgabe_bauen() -> void:
	var t := deg_to_rad(NEIGUNG)
	var hoch := Vector3(0, sin(t), -cos(t))      # die Platte hinauf (zur Maschine)
	var normale := Vector3(0, cos(t), sin(t))
	for i in 3:
		var fach := Vector3((i - 1) * FACH_ABSTAND, PULT_HOEHE, 0)
		var klappe := Node3D.new()
		klappe.position = fach + hoch * (FACH_TIEFE / 2.0 + 0.015) + normale * 0.04
		klappe.rotation.x = deg_to_rad(KLAPPE_ZU)
		konsole.add_child(klappe)
		klappe.add_child(Requisit.teil("maschine_klappe", {}, _ebene))
		_klappen.append(klappe)
		var name_ := _schrift(fach + normale * 0.014 + hoch * 0.1, 64, 0.00075, _farbe.lightened(0.35))
		_namen.append(name_)
		_name_ort.append(name_.position)
		var text := _schrift(fach + normale * 0.014 - hoch * 0.05, 48, 0.00056, Color(0.92, 0.9, 0.84))
		_texte.append(text)
		var p := Kaufpunkt.new()
		p.einrichten("", 0, null, WEITE)
		p.aktiv = false
		p.position = fach + normale * 0.1
		p.benutzt.connect(func(_sp: Spieler) -> void: nehmen(i))
		konsole.add_child(p)
		faecher.append(p)
	# das Ding liegt im mittleren Fach unter seinem Namen, schräg wie die Platte
	ding = Requisit.teil(String(Zweige.DINGE[zweig].modell), {"leucht-zweig": _glut}, _ebene)
	if ding:
		ding.position = Vector3(0, PULT_HOEHE, 0) + normale * 0.012 - hoch * 0.075
		ding.rotation.x = deg_to_rad(NEIGUNG)
		ding.visible = false
		konsole.add_child(ding)


func _schrift(ort: Vector3, groesse: int, pixel: float, farbe: Color) -> Label3D:
	var s := Label3D.new()
	s.font = Schilder.schrift("druck")
	s.font_size = groesse
	s.pixel_size = pixel
	s.modulate = farbe
	s.outline_size = 0
	s.shaded = false
	s.double_sided = false
	s.layers = _ebene
	s.position = ort
	s.rotation.x = deg_to_rad(NEIGUNG - 90.0)
	s.visible = false
	konsole.add_child(s)
	return s


## Bricht einen Text an Wortgrenzen um, damit er ins Fach passt (höchstens breite Zeichen je Zeile).
static func _umbrechen(text: String, breite: int) -> String:
	var zeilen: PackedStringArray = []
	var zeile := ""
	for wort in text.split(" "):
		if zeile != "" and zeile.length() + 1 + wort.length() > breite:
			zeilen.append(zeile)
			zeile = wort
		else:
			zeile = wort if zeile == "" else zeile + " " + wort
	if zeile != "":
		zeilen.append(zeile)
	return "\n".join(zeilen)


func _schicht() -> Schichtwerk:
	return bunker.schicht if bunker != null else null


func _gekauft() -> Array:
	var s := _schicht()
	return s.ausbauten if s != null else []


## Was das Anwerfen gerade kostet (mit dem Nachlass der Marke).
func preis() -> int:
	var s := _schicht()
	return Zweige.preis(zweig, _gekauft(), Grubenmarken.nachlass(s.marke if s != null else "", zweig))


## Rohkristalle für das nächste Meisterstück.
func kristalle() -> int:
	return Zweige.kristalle(zweig, _gekauft())


func _kristalle_da() -> int:
	var s := _schicht()
	return s.kristalle if s != null else 0


func preis_neu(_kennung := "") -> void:
	punkt.kosten = preis()
	_texte_neu()


## Liegt etwas in der Ausgabe, das noch keiner genommen hat?
func wartet() -> bool:
	return angebot.any(func(k: String) -> bool: return k != "")


func hindernis() -> String:
	return Zweige.hindernis(zweig, _gekauft(), laeuft, wartet(), _kristalle_da())


func ding_hindernis() -> String:
	var grund := Zweige.ding_hindernis(zweig, laeuft, wartet(), _kristalle_da())
	if grund == "" and _schicht() != null:
		grund = _schicht().ding_unnoetig(zweig)
	return grund


## Texte der beiden Bedienpunkte mit dem, was sie an Rohkristallen kosten.
func _texte_neu() -> void:
	var z: Dictionary = Zweige.ZWEIGE[zweig]
	var d: Dictionary = Zweige.DINGE[zweig]
	if Zweige.offen(zweig, _gekauft()).is_empty():
		punkt.text = Sprache.t("%s anwerfen" % z.maschine)
	else:
		punkt.text = Sprache.t("Meisterstück fertigen") + Sprache.t(" · %d Rohkristalle") % kristalle()
	trichter.text = Sprache.t("Rohkristalle einwerfen: %s") % Sprache.t(d.name) + Sprache.t(" · %d Rohkristalle") % int(d.kristalle)


func _pruefen(_sp: Spieler) -> String:
	punkt.kosten = preis()
	_texte_neu()
	return hindernis()


func _trichter_pruefen(_sp: Spieler) -> String:
	_texte_neu()
	return ding_hindernis()


func _process(delta: float) -> void:
	_zeit += delta
	if _drehteil != null and _drehzahl != 0.0:
		_drehteil.rotate_object_local(_achse, _drehzahl * delta)
	if not laeuft and wartet():
		# die offene Ausgabe atmet: Sie wartet
		_glut.emission_energy_multiplier = WACH * (0.8 + 0.2 * sin(_zeit * 3.0))


# --- Show --------------------------------------------------------------------------------------------

## Wirft die Maschine für ein Meisterstück an (die Punkte sind schon bezahlt, die Rohkristalle zieht sie hier ein).
## false, wenn es gerade nicht geht.
func anwerfen() -> bool:
	if hindernis() != "":
		return false
	var s := _schicht()
	if s == null or not s.kristall_ausgeben(kristalle()):
		return false
	_art = "meister"
	return _show()


## Wirft Rohkristalle in den Trichter: Die Maschine läuft und legt ein Ding in die mittlere Klappe.
func fertigen() -> bool:
	if ding_hindernis() != "":
		return false
	var s := _schicht()
	if s == null or not s.kristall_ausgeben(int(Zweige.DINGE[zweig].kristalle)):
		return false
	_art = DING
	_klang("trichter", 0.0, 1.0, _an(trichter))
	Wirkung._funken(bunker, trichter.global_position, Grubenbau.KRISTALL, 12)
	return _show()


func _show() -> bool:
	laeuft = true
	shows += 1
	punkt.aktiv = false
	trichter.aktiv = false
	if _lauf and _lauf.is_valid():
		_lauf.kill()
	_lauf = create_tween().set_parallel()
	_lauf.set_speed_scale(eile)
	var dauer := 3.0
	match zweig:
		"eisen":
			dauer = _show_fallhammer()
		"klang":
			dauer = _show_klangbad()
		"blut":
			dauer = _show_blutwaesche()
		"glut":
			dauer = _show_zuendkammer()
		"strom":
			dauer = _show_umformer()
		"schatten":
			dauer = _show_lampenstube()
	_fahrt(0.0, 0.6, _licht, "light_energy", 2.2)
	_um(dauer, _ausgabe_oeffnen)
	return true


## Hängt einen Aufruf zur Zeit t an die Show.
func _um(t: float, ruf: Callable) -> void:
	_lauf.tween_callback(ruf).set_delay(t)


## Hängt eine Fahrt an die Show: Eigenschaft von obj läuft ab t in dauer Sekunden auf ziel.
func _fahrt(t: float, dauer: float, obj: Object, eigenschaft: String, ziel: Variant, art := Tween.TRANS_SINE,
		ease_ := Tween.EASE_IN_OUT) -> void:
	_lauf.tween_property(obj, eigenschaft, ziel, dauer).set_delay(t).set_trans(art).set_ease(ease_)


func _klang(art: String, laut := 0.0, hoehe := 1.0, ort := Vector3(0, 1.5, 0.7)) -> void:
	if is_inside_tree():
		Effekte.klang_bei(bunker, Klang.maschine(art), to_global(ort), laut, hoehe)


## Die Glut springt auf staerke und fällt in dauer Sekunden auf rest zurück.
func _aufglimmen(staerke: float, rest: float, dauer: float) -> void:
	_glut.emission_energy_multiplier = staerke
	_licht.light_energy = staerke * 0.8
	var t := create_tween().set_parallel()
	t.set_speed_scale(eile)
	t.tween_property(_glut, "emission_energy_multiplier", rest, dauer).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(_licht, "light_energy", maxf(rest * 0.6, _licht_ruhe), dauer).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## Wer nah dran steht, spürt den Schlag.
func _beben(staerke: float, weite := 9.0) -> void:
	var sp := bunker.spieler
	if sp != null and is_instance_valid(sp) and sp.global_position.distance_to(global_position) < weite:
		sp.erschuettern(staerke)


## Fallhammer: Der Bär hebt an und fällt dreimal auf das glühende Werkstück, jeder Schlag härter.
func _show_fallhammer() -> float:
	var baer: Node3D = _teile.baer
	_um(0.0, _klang.bind("dampf", -6.0, 1.2, Vector3(0, 4.0, 0.65)))
	_fahrt(0.0, 0.35, baer, "position:y", BAER_OBEN + 0.25, Tween.TRANS_QUAD, Tween.EASE_OUT)
	var takt := 1.05
	for k in 3:
		var t0 := 0.45 + k * takt
		_fahrt(t0, 0.16, baer, "position:y", BAER_UNTEN, Tween.TRANS_QUAD, Tween.EASE_IN)
		_um(t0 + 0.16, _schlag.bind(k))
		_um(t0 + 0.32, _klang.bind("dampf", -12.0, 0.9 + k * 0.08, Vector3(0, 4.0, 0.65)))
		_fahrt(t0 + 0.32, 0.6, baer, "position:y", BAER_OBEN + (0.25 if k < 2 else 0.0), Tween.TRANS_SINE, Tween.EASE_OUT)
	return 0.45 + 3 * takt + 0.1


func _schlag(k: int) -> void:
	var amboss := to_global(Vector3(0, BAER_UNTEN, 0.65))
	_klang("hammer", 2.0 + k, 1.0 - k * 0.05, Vector3(0, BAER_UNTEN, 0.65))
	for seite: float in [-1.0, 1.0]:
		Effekte.funken(bunker, amboss, global_basis * Vector3(seite * 0.8, 0.6, 0.5).normalized(), 16 + k * 10)
	Effekte.funken(bunker, amboss, global_basis * Vector3(0, 0.5, 1.0).normalized(), 12 + k * 8)
	Effekte.lichtblitz(bunker, amboss + global_basis.z * 0.5, _farbe, 5.0 + k * 2.0, 9.0, 0.35)
	_aufglimmen(4.0 + k * 1.5, 1.2 + k * 0.5, 0.8)
	_beben(0.22 + k * 0.1)
	Tarnung.locken(get_tree(), global_position, 18.0)


## Klangbad: Der Kristall senkt sich ins Bad, die Schale singt, Wellen laufen über den Boden; dann steigt er wieder auf.
func _show_klangbad() -> float:
	var kristall: Node3D = _teile.kristall
	_um(0.0, _klang.bind("raste", -6.0, 0.8, Vector3(0, 2.8, 0.75)))
	_fahrt(0.0, 0.9, kristall, "position:y", KRISTALL_UNTEN)
	_fahrt(0.0, 1.0, self, "_drehzahl", 7.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	_um(0.7, _klang.bind("tauchen", -4.0, 1.0, Vector3(0, 1.1, 0.75)))
	_um(0.9, _klang.bind("schale", 1.0, 1.0, Vector3(0, 1.1, 0.75)))
	_fahrt(0.9, 0.6, _glut, "emission_energy_multiplier", 4.5)
	for k in 3:
		_um(0.95 + k * 0.6, _welle.bind(1.8 + k * 0.9))
	_fahrt(2.5, 0.8, kristall, "position:y", KRISTALL_OBEN)
	_fahrt(2.5, 1.2, self, "_drehzahl", 1.2, Tween.TRANS_QUAD, Tween.EASE_OUT)
	return 3.3


func _welle(weite: float) -> void:
	Bossverhalten.ring(bunker, to_global(Vector3(0, 1.08, 0.75)), _farbe, weite, 0.7)
	Bossverhalten.ring(bunker, to_global(Vector3(0, 0.0, 0.75)), _farbe, weite * 1.6, 0.8)
	Effekte.lichtblitz(bunker, to_global(Vector3(0, 1.6, 0.75)), _farbe, 3.0, 7.0, 0.5)


## Blutwäsche: Der Blasebalg pumpt, ein Glaszylinder nach dem anderen füllt sich; beim vierten Hub steht der Saft.
func _show_blutwaesche() -> float:
	var balg: Node3D = _teile.balg
	var takt := 0.75
	for k in 4:
		var t0 := 0.1 + k * takt
		_um(t0, _klang.bind("pumpe", -2.0, 1.0 + k * 0.05, Vector3(0.98, 0.9, 0.95)))
		_fahrt(t0, 0.3, balg, "scale:y", 0.45, Tween.TRANS_QUAD, Tween.EASE_IN)
		_fahrt(t0 + 0.32, 0.4, balg, "scale:y", 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
		if k < 3:
			_fahrt(t0 + 0.2, 0.5, _teile["saft%d" % k], "scale:y", 1.0, Tween.TRANS_BACK, Tween.EASE_OUT)
			_fahrt(t0 + 0.2, 0.5, _glut, "emission_energy_multiplier", 1.2 + k * 0.8)
		else:
			_um(t0 + 0.3, _aufglimmen.bind(5.0, WACH, 0.8))
			_um(t0 + 0.3, _klang.bind("tauchen", -8.0, 1.3, Vector3(-0.26, 1.6, 0.5)))
	return 0.1 + 4 * takt + 0.15


## Zündkammer: Das Handrad läuft zu, drei Überschläge an der Funkenstrecke, dann zündet der Kessel.
func _show_zuendkammer() -> float:
	_fahrt(0.0, 0.25, self, "_drehzahl", -11.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	for k in 8:
		_um(0.05 + k * 0.14, _klang.bind("raste", -8.0, 1.0 + k * 0.03, Vector3(0, 0.98, 1.37)))
	_fahrt(1.0, 0.2, self, "_drehzahl", 0.0)
	_fahrt(1.1, 0.5, _glut, "emission_energy_multiplier", 1.8)
	for k in 3:
		_um(1.25 + k * 0.33, _ueberschlag.bind(k))
	_um(2.35, _zuenden)
	return 3.2


func _ueberschlag(k: int) -> void:
	var a := to_global(Vector3(-0.2, 2.86, 0.65))
	var b := to_global(Vector3(0.2, 2.86, 0.65))
	Wirkung.blitz(bunker, a, b, Color(0.8, 0.9, 1.0), 0.16)
	Effekte.lichtblitz(bunker, (a + b) / 2.0 + global_basis.z * 0.3, Color(0.75, 0.85, 1.0), 3.5 + k, 7.0, 0.18)
	_klang("funke", -3.0 + k, 1.0 + k * 0.1, Vector3(0, 2.86, 0.65))


func _zuenden() -> void:
	_klang("zuendung", 4.0, 1.0, Vector3(0, 1.3, 0.7))
	var abzug := to_global(Vector3(0, 3.5, 0.16))
	Effekte.funken(bunker, abzug, Vector3.UP, 40)
	Effekte.funken(bunker, to_global(Vector3(0, 1.58, 1.34)), global_basis.z, 14)
	Effekte.lichtblitz(bunker, to_global(Vector3(0, 1.6, 1.8)), _farbe, 9.0, 11.0, 0.6)
	_aufglimmen(8.0, WACH, 1.3)
	_beben(0.35)
	Tarnung.locken(get_tree(), global_position, 18.0)


## Umformer: Der Messerschalter fällt ein, der Läufer läuft hoch, die fünf Birnen an der Tafel zünden nacheinander.
func _show_umformer() -> float:
	var hebel: Node3D = _teile.hebel
	_fahrt(0.0, 0.25, hebel, "rotation:x", 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	_um(0.2, _einschalten)
	_um(0.3, _klang.bind("hochlauf", 0.0, 1.0, Vector3(0, 1.15, 0.7)))
	_fahrt(0.3, 2.3, self, "_drehzahl", 24.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	for i in 5:
		_um(0.9 + i * 0.45, _birne_an.bind(i))
	return 0.9 + 4 * 0.45 + 0.4


func _einschalten() -> void:
	var ort := to_global(Vector3(0.75, 2.2, 0.14))
	Wirkung.blitz(bunker, ort, ort + global_basis * Vector3(-0.25, 0.3, 0.1), Color(0.8, 0.9, 1.0), 0.14)
	Effekte.funken(bunker, ort, global_basis.z, 14)
	Effekte.lichtblitz(bunker, ort + global_basis.z * 0.3, Color(0.75, 0.85, 1.0), 4.0, 7.0, 0.2)
	_klang("funke", -1.0, 0.8, Vector3(0.75, 2.2, 0.14))


func _birne_an(i: int) -> void:
	_klang("birne", -3.0, 1.0 + i * 0.06, Vector3(-0.8 + i * 0.4, 3.0, 0.12))
	_birnen[i].emission_energy_multiplier = 9.0
	create_tween().tween_property(_birnen[i], "emission_energy_multiplier", 4.0, 0.5)
	_glut.emission_energy_multiplier = RUHE + (i + 1) * 0.42
	_licht.light_energy = 0.6 + (i + 1) * 0.3


## Lampenstube: Das Karussell rückt Haken um Haken weiter, bei jedem Zahn werden die Lampen heller.
func _show_lampenstube() -> float:
	var rad: Node3D = _teile.rad
	var takt := 0.3
	for k in 8:
		var t0 := 0.05 + k * takt
		_um(t0, _klang.bind("raste", -5.0, 0.8 + k * 0.04, Vector3(0, 2.3, 0.8)))
		_fahrt(t0, 0.22, rad, "rotation:y", -(k + 1) * TAU / 8.0, Tween.TRANS_BACK, Tween.EASE_OUT)
		_fahrt(t0, 0.22, _glut, "emission_energy_multiplier", RUHE + (k + 1) * 0.4)
	_um(0.05 + 8 * takt, _lampen_an)
	return 0.05 + 8 * takt + 0.3


func _lampen_an() -> void:
	_klang("birne", 0.0, 0.8, Vector3(0, 2.2, 0.8))
	Effekte.lichtblitz(bunker, to_global(Vector3(0, 2.0, 0.8)), _farbe, 5.0, 9.0, 0.6)
	_aufglimmen(6.0, WACH, 1.0)


# --- Ausgabe -----------------------------------------------------------------------------------------

## Die Show ist durch: Die Klappen der Fächer springen nacheinander auf (Meisterstücke außen, das Ding in der Mitte).
func _ausgabe_oeffnen() -> void:
	if _art == DING:
		angebot = ["", DING, ""]
	else:
		var a := Zweige.angebot(zweig, _gekauft())
		angebot = [a[0], "", a[1]]
	var n := 0
	for i in 3:
		var k := angebot[i]
		if k == "":
			continue
		var name_ := ""
		var text := ""
		if k == DING:
			var d: Dictionary = Zweige.DINGE[zweig]
			name_ = Sprache.t(d.name)
			text = Sprache.t(d.text)
			_texte[i].text = ""
			# der Name rückt etwas hinauf, darunter liegt das Ding
			_namen[i].position = _name_ort[i] + Vector3(0, sin(deg_to_rad(NEIGUNG)), -cos(deg_to_rad(NEIGUNG))) * 0.035
			if ding:
				ding.visible = true
		else:
			var a: Dictionary = Zweige.AUSBAUTEN[k]
			_namen[i].position = _name_ort[i]
			name_ = Sprache.t(a.name)
			text = Sprache.t(a.text)
			_texte[i].text = _umbrechen(text, 30)
		_namen[i].text = name_
		_namen[i].visible = true
		_texte[i].visible = true
		faecher[i].text = Sprache.t("Nehmen: %s (%s)") % [name_, text]
		var auf := create_tween()
		auf.set_speed_scale(eile)
		auf.tween_interval(n * 0.16)
		auf.tween_callback(_klang.bind("klappe", -2.0, 1.0 + i * 0.07, _an(_klappen[i])))
		auf.tween_property(_klappen[i], "rotation:x", deg_to_rad(KLAPPE_AUF), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		auf.tween_callback(func() -> void: faecher[i].aktiv = true)
		n += 1
	var ende := create_tween()
	ende.set_speed_scale(eile)
	ende.tween_interval(n * 0.16 + 0.3)
	ende.tween_callback(func() -> void:
		laeuft = false
		ausgabe_offen.emit(angebot))


## Der Spieler nimmt, was in Fach i liegt (Meisterstück oder Ding). false, wenn dort nichts liegt.
func nehmen(i: int) -> bool:
	if laeuft or i < 0 or i >= angebot.size() or angebot[i] == "":
		return false
	var kennung := angebot[i]
	var s := _schicht()
	var name_ := ""
	var text := ""
	if kennung == DING:
		if s == null or not s.ding_nehmen(zweig):
			return false
		name_ = Zweige.DINGE[zweig].name
		text = Zweige.DINGE[zweig].text
		if ding:
			ding.visible = false
	else:
		if s == null or not s.ausbau_nehmen(kennung):
			return false
		name_ = Zweige.AUSBAUTEN[kennung].name
		text = Zweige.AUSBAUTEN[kennung].text
	_klang("nehmen", 0.0, 1.0, _an(faecher[i]))
	Effekte.lichtblitz(bunker, faecher[i].global_position + Vector3(0, 0.3, 0), _farbe, 4.0, 6.0, 0.5)
	Bossverhalten.ring(bunker, konsole.global_position + konsole.global_basis.z * 0.9, _farbe, 2.2, 0.5)
	if bunker.hud != null:
		var vorsatz := "" if kennung == DING else Sprache.t("Meisterstück: ")
		bunker.hud.ansage(vorsatz + Sprache.t("%s · %s") % [Sprache.t(name_), Sprache.t(text)], _farbe.lightened(0.3))
	_schliessen(i)
	genommen.emit(kennung)
	return true


## Alle Klappen fallen zu (die des genommenen Fachs zuletzt), die Maschine läuft aus.
func _schliessen(genommen_i := -1) -> void:
	var war := angebot.duplicate()
	angebot = ["", "", ""]
	for i in 3:
		faecher[i].aktiv = false
		if war[i] == "":
			continue
		var zu := create_tween()
		zu.set_speed_scale(eile)
		zu.tween_interval(0.45 if i == genommen_i else 0.05 + i * 0.07)
		zu.tween_property(_klappen[i], "rotation:x", deg_to_rad(KLAPPE_ZU), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		zu.tween_callback(_klappe_zu.bind(i))
	_auslaufen()
	punkt.aktiv = true
	trichter.aktiv = true
	preis_neu()


func _klappe_zu(i: int) -> void:
	_klang("klappe", -8.0, 0.8, _an(_klappen[i]))
	_namen[i].visible = false
	_texte[i].visible = false


## Zurück in die Ruhe: Glut und Licht fallen ab, was sich drehte, läuft aus.
func _auslaufen() -> void:
	var t := create_tween().set_parallel()
	t.set_speed_scale(eile)
	t.tween_property(_glut, "emission_energy_multiplier", RUHE, 2.5)
	t.tween_property(_licht, "light_energy", _licht_ruhe, 2.5)
	match zweig:
		"klang":
			t.tween_property(self, "_drehzahl", 0.4, 2.5)
		"blut":
			for i in 3:
				t.tween_property(_teile["saft%d" % i], "scale:y", SAFT_LEER, 2.0 + i * 0.4).set_trans(Tween.TRANS_SINE)
		"strom":
			t.tween_property(self, "_drehzahl", 0.0, 3.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(_teile.hebel, "rotation:x", deg_to_rad(70.0), 0.3).set_delay(0.3)
			for i in 5:
				t.tween_property(_birnen[i], "emission_energy_multiplier", 0.05, 0.6).set_delay(0.3 + (4 - i) * 0.25)
