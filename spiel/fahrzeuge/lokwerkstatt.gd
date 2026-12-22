class_name Lokwerkstatt
extends Node3D
## Die Lokwerkstatt im Lokschuppen: Hier wird die Grubenbahn ausgebaut. Die vier Ausbauteile (Bahnwerte.AUSBAU) liegen
## unter der Kranbahn bereit, der Akkutrog von Lok 9 hängt noch am Haken. Wer die Bahn aufs Werkstattgleis unter den
## Kran fährt und ein Teil mit E bestellt, sieht dem Kran bei der Arbeit zu: Die Laufkatze holt das Teil, hebt es
## über die Bahn, setzt es auf, Schweißfunken, fertig. So lange hält die Werkstatt die Bahn fest.
## Die Kranbahn läuft quer zum Gleis (längs x). Jedes Teil hängt in den Koordinaten der Bahn an seinem Halter
## („sitz“ = Ort des Halters auf der Bahn), deshalb sitzt es beim Absetzen genau dort, wo es danach angebaut ist.

signal eingebaut(kennung: String)

const DECK := Grubenbahn.DECK
## sitz: Ort des Halters auf der Bahn (in ihren Koordinaten, über der Schiene), hoch: so weit darüber greift der Haken,
## ruhe: Platz unter der Kranbahn (m neben der Gleismitte, + = Osten), haengt: wartet am Haken statt auf der Palette.
const TEILE := {
	"akku": {"sitz": Vector3(0, DECK, 0.08), "hoch": 0.74, "ruhe": 1.85, "haengt": true},
	"pflug": {"sitz": Vector3(0, DECK, 0), "hoch": 0.8, "ruhe": -2.0, "haengt": false},
	"licht": {"sitz": Vector3(-0.58, DECK, 0.08), "hoch": 2.05, "ruhe": -3.3, "haengt": false},
	"geschuetz": {"sitz": Vector3(0, DECK, 1.0), "hoch": 1.62, "ruhe": 3.25, "haengt": false},
}
const PALETTE := 0.15           ## Höhe der Paletten, auf denen die Teile stehen
const HAENGT_Y := 1.05          ## so hoch über dem Boden hängt der Akkutrog am Haken
const FAHRT_Y := 2.75           ## Unterkante der Last bei der Fahrt über die Bahn
const RUHE_Y := 3.3             ## leerer Haken in Ruhe
const GESCHIRR := 0.9           ## Höhe des Lastgeschirrs (Haken bis Seil)
const KATZE_TEMPO := 3.0        ## m/s
const HUB_TEMPO := 2.2
const NAH := 2.6                ## so genau muss die Bahn unter dem Kran stehen (m), den Rest zieht die Werkstatt
const SCHWEISS := Color(0.65, 0.82, 1.0)

var bunker: Bunker
var gleis := 1                  ## Gleisnummer des Werkstattgleises im Bahnnetz
var halt := 0.0                 ## Ort auf dem Werkstattgleis genau unter der Kranbahn
var mitte := Vector3.ZERO       ## Punkt auf dem Gleis unter der Kranbahn (Boden)
var arbeitet := ""              ## Kennung des Teils, das der Kran gerade einbaut
var eile := 1.0                 ## Tempo der Kran-Show (Tests)
var punkte := {}                ## Kennung → Kaufpunkt
var nachlass := 0.0             ## Schicht (Elektriker): so viel billiger ist jeder Ausbau
var geschenkt: Array[String] = []   ## Teile, die eine Belohnung der Geschichte umsonst macht (verschenken)

var _ebene := 1
var _katze: Node3D
var _haken: Node3D
var _seile: Array[MeshInstance3D] = []
var _halter := {}               ## Kennung → Node3D (das Teil, solange es noch nicht eingebaut ist)
var _sperren := {}              ## Kennung → StaticBody3D (hält nur den Spieler aus dem Teil heraus)
var _last := ""                 ## Kennung des Teils am Haken
var _motor: AudioStreamPlayer3D
var _lauf: Tween
var _x := 0.0                   ## Stand der Laufkatze und des Hakens (Welt)
var _y := 0.0
var _katze_y := 0.0


## ort_gleis = Punkt auf dem Werkstattgleis unter der Kranbahn, katze_y = Höhe der Laufkatze, halt_s = derselbe Ort als
## Weg auf dem Werkstattgleis (Bahnnetz).
func einrichten(b: Bunker, ort_gleis: Vector3, katze_y: float, abzweig_gleis: int, halt_s: float, ebene: int) -> void:
	bunker = b
	mitte = ort_gleis
	gleis = abzweig_gleis
	halt = halt_s
	_ebene = ebene
	_katze_y = katze_y
	_katze = Node3D.new()
	add_child(_katze)
	_katze.add_child(Requisit.teil("laufkatze", {}, ebene))
	var seil := CylinderMesh.new()
	seil.top_radius = 0.012
	seil.bottom_radius = 0.012
	seil.height = 1.0
	seil.radial_segments = 5
	seil.rings = 1
	seil.material = Stoffe.metall(Color(0.1, 0.1, 0.1), 0.5, 0.8, false)
	for dx: float in [-0.09, 0.09]:
		var mi := MeshInstance3D.new()
		mi.mesh = seil
		mi.layers = ebene
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.x = dx
		_katze.add_child(mi)
		_seile.append(mi)
	_haken = Node3D.new()
	_katze.add_child(_haken)
	_haken.add_child(Requisit.teil("krantraverse", {}, ebene))
	_motor = AudioStreamPlayer3D.new()
	_motor.stream = Klang.bahn("kran")
	_motor.volume_db = -9.0
	_motor.max_distance = 40.0
	_motor.unit_size = 6.0
	if AudioServer.get_bus_index(&"Raum") >= 0:
		_motor.bus = &"Raum"
	_katze.add_child(_motor)
	for kennung: String in Bahnwerte.REIHENFOLGE:
		_teil_aufstellen(kennung)
	_last = "akku"
	_stand(mitte.x + float(TEILE.akku.ruhe), HAENGT_Y + float(TEILE.akku.hoch))


## Ort, an dem ein Teil unter der Kranbahn wartet (Boden). Die Station stellt dort Palette und Schild auf.
func ruheplatz(kennung: String) -> Vector3:
	return mitte + Vector3(float(TEILE[kennung].ruhe), 0, 0)


func _teil_aufstellen(kennung: String) -> void:
	var t: Dictionary = TEILE[kennung]
	var sitz: Vector3 = t.sitz
	var halter := Node3D.new()
	add_child(halter)
	halter.global_position = ruheplatz(kennung) + Vector3(0, HAENGT_Y if t.haengt else PALETTE, 0)
	match kennung:
		"akku":
			_modell(halter, "bahn_akkutrog", -sitz)
		"pflug":
			# beide Räumer Rücken an Rücken, wie sie später an der Bahn sitzen
			_modell(halter, "bahn_pflug", Vector3(0, 0, -1.64))
			_modell(halter, "bahn_pflug", Vector3(0, 0, 1.64)).rotation.y = PI
		"licht":
			var dunkel := Stoffe.leucht(Grubenbahn.HELL, 0.2)
			_modell(halter, "bahn_scheinwerfer", -sitz, {"leucht-vorn": dunkel, "leucht-hinten": dunkel})
		"geschuetz":
			_modell(halter, "bahn_drehkranz", -sitz)
			var wiege := Node3D.new()
			wiege.position = Vector3(0, 1.02, 0) + Bordgeschuetz.ARM
			wiege.rotation.x = deg_to_rad(14.0)
			halter.add_child(wiege)
			wiege.add_child(Requisit.teil("bahn_geschuetz", {}, _ebene))
	_halter[kennung] = halter
	# Sperre nur für den Spieler: Durch das Teil läuft man nicht (Zombies umgehen die Palette über das Wegenetz)
	var sperre := StaticBody3D.new()
	sperre.collision_layer = Spieler.EBENE_SPERRE
	sperre.collision_mask = 0
	var form := CollisionShape3D.new()
	var kasten := BoxShape3D.new()
	var hoehe := float(t.hoch) + (HAENGT_Y if t.haengt else PALETTE)
	kasten.size = Vector3(1.15, hoehe, 1.0 if kennung != "pflug" else 1.7)
	form.shape = kasten
	sperre.add_child(form)
	add_child(sperre)
	sperre.global_position = ruheplatz(kennung) + Vector3(0, hoehe / 2.0, 0)
	_sperren[kennung] = sperre
	var name_: String = Bahnwerte.AUSBAU[kennung].name
	var p := Kaufpunkt.new()
	p.einrichten(name_ + " einbauen", Bahnwerte.preis(kennung), bunker.konto, 2.9)
	add_child(p)
	p.global_position = ruheplatz(kennung) + Vector3(0, clampf(halter.global_position.y - mitte.y + float(t.hoch) * 0.5, 0.9, 1.5), 0)
	p.pruefung = _pruefen.bind(kennung)
	p.benutzt.connect(func(_sp: Spieler) -> void: bestellen(kennung))
	punkte[kennung] = p


func _modell(halter: Node3D, name_: String, versatz: Vector3, farben := {}) -> MeshInstance3D:
	var mi := Requisit.teil(name_, farben, _ebene)
	mi.position = versatz
	halter.add_child(mi)
	return mi


## Warum das Teil gerade nicht eingebaut werden kann ("" = es geht).
func hindernis(kennung: String) -> String:
	var bahn: Grubenbahn = bunker.bahn
	if bahn == null or not is_instance_valid(bahn) or not _halter.has(kennung):
		return "-"
	if arbeitet != "":
		return "Der Kran arbeitet"
	if bahn.gleis != gleis or absf(bahn.s - halt) > NAH or not bahn.steht():
		return "Die Bahn muss unter dem Kran stehen"
	return ""


func _pruefen(_sp: Spieler, kennung: String) -> String:
	return hindernis(kennung)


## Startet den Einbau (die Punkte sind schon bezahlt). false, wenn es gerade nicht geht.
func bestellen(kennung: String) -> bool:
	if hindernis(kennung) != "":
		return false
	var t: Dictionary = TEILE[kennung]
	var sitz: Vector3 = t.sitz
	var hoch: float = t.hoch
	var bahn: Grubenbahn = bunker.bahn
	arbeitet = kennung
	bahn.festhalten(true)
	bahn.rangieren(halt + sitz.z, eile)
	var halter: Node3D = _halter[kennung]
	var x_teil := halter.global_position.x
	var x_bahn := mitte.x + sitz.x
	var y_teil := halter.global_position.y + hoch
	var y_fahrt := mitte.y + FAHRT_Y + hoch
	var y_sitz := mitte.y + Grubenbahn.SCHIENE + sitz.y + hoch
	_klang("glocke", -8.0, 1.2)
	if _lauf and _lauf.is_valid():
		_lauf.kill()
	_lauf = create_tween()
	_lauf.set_speed_scale(eile)
	_lauf.tween_interval(0.5)
	if _last == kennung:
		_sperre_weg(kennung)
	else:
		if _last != "":
			# der Haken ist noch belegt (der Akkutrog): erst auf seiner Palette absetzen
			_heben(mitte.y + PALETTE + float(TEILE[_last].hoch))
			_lauf.tween_callback(_absetzen)
			_lauf.tween_interval(0.3)
		_heben(maxf(_y, y_fahrt))
		_fahren(x_teil)
		_heben(y_teil)
		_lauf.tween_callback(_anschlagen.bind(kennung))
		_lauf.tween_interval(0.35)
	_heben(y_fahrt)
	_fahren(x_bahn)
	_heben(y_sitz)
	_lauf.tween_callback(_einbauen.bind(kennung))
	_lauf.tween_interval(0.3)
	_lauf.tween_callback(_schweissen.bind(kennung))
	_lauf.tween_interval(0.35)
	_lauf.tween_callback(_schweissen.bind(kennung))
	_lauf.tween_interval(0.5)
	_heben(mitte.y + RUHE_Y)
	_fahren(mitte.x + float(TEILE.akku.ruhe))
	_lauf.tween_callback(_fertig)
	return true


## Hängt an die Abfolge: Laufkatze fährt nach x.
func _fahren(x: float) -> void:
	if is_equal_approx(x, _x):
		return
	_lauf.tween_callback(_motor_an.bind(1.0))
	_lauf.tween_method(_katze_setzen, _x, x, absf(x - _x) / KATZE_TEMPO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lauf.tween_callback(_motor_aus)
	_x = x


## Hängt an die Abfolge: Haken fährt auf die Höhe y.
func _heben(y: float) -> void:
	if is_equal_approx(y, _y):
		return
	_lauf.tween_callback(_motor_an.bind(1.35 if y > _y else 0.8))
	_lauf.tween_method(_haken_setzen, _y, y, absf(y - _y) / HUB_TEMPO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lauf.tween_callback(_motor_aus)
	_y = y


func _stand(x: float, y: float) -> void:
	_x = x
	_y = y
	_katze_setzen(x)
	_haken_setzen(y)
	reset_physics_interpolation()


func _katze_setzen(x: float) -> void:
	_katze.global_position = Vector3(x, _katze_y, mitte.z)
	_last_mitnehmen()


func _haken_setzen(y: float) -> void:
	var tief := _katze_y - y
	_haken.position.y = -tief
	var lang := maxf(tief - GESCHIRR - 0.1, 0.05)
	for s in _seile:
		s.scale.y = lang
		s.position.y = -0.1 - lang / 2.0
	_last_mitnehmen()


func _last_mitnehmen() -> void:
	if _last != "" and _halter.has(_last):
		var t: Dictionary = TEILE[_last]
		(_halter[_last] as Node3D).global_position = _haken.global_position - Vector3(0, float(t.hoch), 0)


func _motor_an(hoehe: float) -> void:
	_motor.pitch_scale = hoehe
	if not _motor.playing:
		_motor.play()


func _motor_aus() -> void:
	_motor.stop()
	_klang("hebel", -10.0, 0.8)


func _anschlagen(kennung: String) -> void:
	_last = kennung
	_klang("anschlag", -12.0, 1.3)
	_sperre_weg(kennung)


func _absetzen() -> void:
	_last = ""
	_klang("anschlag", -14.0, 1.1)


func _sperre_weg(kennung: String) -> void:
	if _sperren.has(kennung):
		(_sperren[kennung] as Node).queue_free()
		_sperren.erase(kennung)


## Die Bahn trägt das Teil jetzt selbst (Signal Grubenbahn.ausgebaut): Halter, Sperre und Kaufpunkt verschwinden.
func teil_weg(kennung: String) -> void:
	if _last == kennung:
		_last = ""
	_sperre_weg(kennung)
	if _halter.has(kennung):
		(_halter[kennung] as Node).queue_free()
		_halter.erase(kennung)
	if punkte.has(kennung):
		(punkte[kennung] as Kaufpunkt).aktiv = false


## Das Teil sitzt: Die Bahn baut es an, dazu Funken und der Schlag des Einbaus.
func _einbauen(kennung: String) -> void:
	var bahn: Grubenbahn = bunker.bahn
	if bahn != null and is_instance_valid(bahn):
		bahn.ausbauen(kennung)
	teil_weg(kennung)
	_klang("einbau", -3.0)
	Tarnung.locken(get_tree(), mitte, 16.0)
	_schweissen(kennung)
	eingebaut.emit(kennung)


## Schweißfunken an den Ecken des Teils, dazu das kalte Flackern des Lichtbogens.
func _schweissen(kennung: String) -> void:
	var sitz: Vector3 = TEILE[kennung].sitz
	var fuss := mitte + Vector3(sitz.x, Grubenbahn.SCHIENE + sitz.y + 0.05, 0)
	var weit := 2.0 if kennung == "pflug" else 0.45
	for seite: float in [-1.0, 1.0]:
		var p := fuss + Vector3(randf_range(-0.3, 0.3), 0, seite * weit)
		Effekte.funken(bunker, p, Vector3(randf_range(-0.4, 0.4), 1.0, seite * 0.6).normalized(), 26)
	Effekte.lichtblitz(bunker, fuss + Vector3(0, 0.5, 0), SCHWEISS, 5.0, 9.0, 0.3)


func _fertig() -> void:
	arbeitet = ""
	var bahn: Grubenbahn = bunker.bahn
	if bahn != null and is_instance_valid(bahn):
		bahn.festhalten(false)
	_klang("glocke", -10.0, 1.0)


func _klang(art: String, laut := 0.0, hoehe := 1.0) -> void:
	if is_inside_tree():
		Effekte.klang_bei(bunker, Klang.bahn(art), _haken.global_position, laut, hoehe)


## Nachlass für alle Ausbauten setzen (Schicht: die Marke des Elektrikers).
func nachlass_setzen(anteil: float) -> void:
	nachlass = anteil
	for kennung: String in punkte:
		(punkte[kennung] as Kaufpunkt).kosten = 0 if geschenkt.has(kennung) else Bahnwerte.preis(kennung, nachlass)


## Ein Teil gibt es ab jetzt umsonst (Belohnung eines Kapitels der Geschichte, quest/chorwerk.gd).
func verschenken(kennung: String) -> void:
	if not geschenkt.has(kennung):
		geschenkt.append(kennung)
	if punkte.has(kennung):
		(punkte[kennung] as Kaufpunkt).kosten = 0
