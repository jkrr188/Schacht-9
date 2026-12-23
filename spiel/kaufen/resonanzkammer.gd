class_name Resonanzkammer
extends Node3D
## Die Resonanzkammer mit dem Stimmwerk: eine mannshohe Stimmgabel aus Stahl zwischen zwei Hydraulikhämmern, dahinter
## sechs Stimmpfeifen (eine je Resonanz), an den Pfosten Stimmpegel, oben ein Strahler. Davor das Stimmpult mit sechs
## schwebenden Kristallen (Stimmpult, Kaufpunkte: Resonanzwahl). Gestell, Zinken, Rammen, Pult und Kristalle sind
## Blender-Modelle (blender/bunker/stimmwerk.py). Wer einen Kristall wählt, gibt die Waffe ab, der Kristall entlädt sich:
##   1. Einzug: Druckluft zischt, die Waffe schwebt zwischen die Zinken und rastet ein, die Pfeife ihrer Resonanz glüht.
##   2. Anschlag: beide Hämmer schlagen die Gabel an, sie schwingt sichtbar und singt in ihrem eigenen Ton (STIMMTON),
##      eine Druckwelle läuft über den Sockel, Staub rieselt.
##   3. Einschwingen: der Pegel steigt, Bögen springen von den Zinken auf die Waffe, die Glut frisst sich ins Metall.
##   4. Kleine Show: ein letzter heller Ton, die Ziffer der Stufe leuchtet auf. Große Show (Mutationen auf III, VI, IX,
##      das Entfesseln auf V und Stufe X, siehe GROSS): zwei weitere, härtere Schläge, die Zinken glühen weiß, der
##      Strahler schießt bis zur Decke, der Pegel läuft über und die Kammer schwingt über: eine Druckwelle wirft Zombies
##      in der Nähe zurück.
##   5. Ausgabe: die Waffe schwebt zurück und kommt aufgeladen in die Hand (Waffe.stufe_setzen).
## Bezahlt wird am Pult mit Rohkristallen nach der Waffenleiter (magie/waffenleiter.gd, Kaufpunkte: Resonanzwahl);
## Relikte behalten ihre zwei Stufen für Punkte.
## Das Ganze ist laut (Tarnung.laerm). Im Bunker läuft sie nur mit Strom (strom_da). Lokales +Z zeigt zum Spieler.

signal fertig(waffe: Waffe)

const RUHE_FARBE := Color(0.55, 0.6, 0.75)
const GROSS := [3, 5, 6, 9, 10]                    ## Stufen der Waffenleiter mit der großen Show
const DAUER := [0.0, 4.0, 5.8]                     ## Dauer der Show je Stufe (Sekunden, bis die Waffe zurück ist)
const SCHLAEGE := [[], [0.9], [0.9, 2.15, 3.2]]    ## Zeitpunkte der Hammerschläge je Stufe
const WUCHT := [[], [1.0], [1.0, 1.25, 1.6]]
const FINALE := [0.0, 2.95, 4.25]
const AUSGABE := [0.0, 3.4, 5.15]
## Tonhöhe der Stimmgabel je Resonanz (Vielfaches des Grundtons A3): jede Resonanz hat ihren eigenen Ton.
const STIMMTON := {"singularitaet": 0.749, "ueberspannung": 1.122, "echo": 1.0, "kristallsaat": 1.335, "seelenfaden": 0.891,
	"zeitriss": 1.189}
const GABEL_X := 0.56            ## Mitte der Zinken
const WAFFE_Y := 1.85            ## hier schwebt die Waffe
const HAMMER_Y := 1.7
const PFOSTEN_X := 1.2
const RAMME_ZURUECK := 0.97      ## Ramme ausgeholt (Mitte des Kopfes, Betrag von x)
const RAMME_RUHE := 0.87
const RAMME_SCHLAG := 0.715      ## trifft die Außenseite der Zinke
const STOSS_WEITE := 7.0         ## Stufe II: so weit wirft das Überschwingen Zombies zurück
const STOSS := 11.0
const PEGEL_Z := 0.212           ## Pegelsäulen vor der Fassung an den Pfosten

var etagensiege: Callable
var wahlen: Array[Resonanzwahl] = []
var pult: Stimmpult
var spieler_holen: Callable     ## gibt den Spieler zurück (für den Blick aufs Pult); ungesetzt = Spieler des Auftrags
var beschaeftigt := false
var strom_da: Callable          ## gibt true zurück, wenn Strom da ist; ungesetzt = immer
var stufe_laeuft := 0           ## Stufe des laufenden Auftrags (0 = keiner)
var schlaege := 0               ## Hammerschläge des laufenden Auftrags (Tests)
var _ebene := 1
var _licht: OmniLight3D
var _summen: AudioStreamPlayer3D
var _ablauf: Tween
var _auftrag := {}              ## {waffe: WeakRef, spieler: WeakRef, art, stufe, farbe}
var _zinken: Array[Node3D] = []
var _rammen: Array[Node3D] = []
var _ader: StandardMaterial3D   ## Leuchtbahn innen an den Zinken
var _rinne: StandardMaterial3D  ## Leuchtrinne, Resonanzkreis im Sockel und Bänder der Polkugeln
var _halter: Node3D             ## Ort der schwebenden Waffe
var _teller: Node3D             ## dreht die Waffe
var _schwebe: Node3D
var _glut: ShaderMaterial
var _wuchs := Vector2.ZERO         ## Befall der schwebenden Waffe: vorher und auf der neuen Stufe
var _wellen: Array[MeshInstance3D] = []
var _wellen_stoff: StandardMaterial3D
var _pegel: ShaderMaterial
var _pfeifen := {}              ## art → StandardMaterial3D der leuchtenden Kappe
var _strahler_stoff: StandardMaterial3D
var _strahl: MeshInstance3D
var _strahl_oben: MeshInstance3D
var _strahl_stoff: ShaderMaterial
var _ziffer: Label3D
var _staub: CPUParticles3D
var _zeit := 0.0
var _schwingen := 0.0           ## Ausschlag der Zinken (klingt ab)
var _glut_kraft := 0.0
var _pegel_stand := 0.0
var _pegel_ziel := 0.0
var _weiss := 0.0               ## Stufe II: Zinken glühen weiß
var _boegen := false
var _bogen_takt := 0.0


func _ready() -> void:
	set_process(false)   # läuft nur während der Show


func aufstellen(bau: Bau, ort: Vector3, blick: Vector3, konto: Konto, ebene := 1, maske := 0xFFFFF) -> void:
	_ebene = ebene
	var dreh := atan2(blick.x, blick.z)
	position = ort
	rotation.y = dreh
	var b := Basis(Vector3.UP, dreh)
	var grad := rad_to_deg(dreh)
	# Leuchtende Stoffe des Gestells: Rinne und Resonanzkreis im Sockel, Bänder der Polkugeln, Kristall des Strahlers
	_rinne = StandardMaterial3D.new()
	_rinne.albedo_color = Color(0.05, 0.05, 0.06)
	_rinne.emission_enabled = true
	_rinne.emission = RUHE_FARBE
	_rinne.emission_energy_multiplier = 0.6
	_strahler_stoff = StandardMaterial3D.new()
	_strahler_stoff.albedo_color = Color(0.1, 0.1, 0.12)
	_strahler_stoff.emission_enabled = true
	_strahler_stoff.emission = RUHE_FARBE
	_strahler_stoff.emission_energy_multiplier = 0.8
	# Gestell aus Blender (blender/bunker/stimmwerk.py): Sockel, Pfosten, Hydraulikzylinder, Querhaupt, Windlade, Pfeifen
	Requisit.stellen(bau, "stimmwerk_gestell", ort, grad, {"leucht-rinne": _rinne, "leucht-strahler": _strahler_stoff}, false)
	bau.kollision(Transform3D(b, ort + Vector3(0, 0.165, 0)), Vector3(2.45, 0.33, 2.45))
	bau.kollision(Transform3D(b, ort + b * Vector3(0, 1.9, -0.25)), Vector3(PFOSTEN_X * 2.0 + 0.3, 3.4, 1.4))
	for s in [-1.0, 1.0]:
		bau.kollision(Transform3D(b, ort + b * Vector3(s * 1.58, HAMMER_Y, 0)), Vector3(0.56, 0.36, 0.36))
	_pfeifen_bauen()
	_gabel_bauen()
	_hammer_bauen()
	_pegel_bauen()
	_strahler_bauen()
	_halter = Node3D.new()
	_halter.position = Vector3(0, WAFFE_Y, 0)
	add_child(_halter)
	_teller = Node3D.new()
	_halter.add_child(_teller)
	_wellen_stoff = Wirkung._leucht(RUHE_FARBE, 0.0)
	for i in 3:
		var ring := _torus(0.3 + i * 0.03, 0.008, _wellen_stoff)
		ring.position = Vector3((i - 1) * 0.3, 0, 0)
		ring.rotation.z = PI / 2.0   # Ring quer zum Lauf
		ring.visible = false
		_halter.add_child(ring)
		_wellen.append(ring)
	_ziffer = Label3D.new()
	_ziffer.font_size = 160
	_ziffer.pixel_size = 0.0019
	_ziffer.outline_size = 0
	_ziffer.position = Vector3(0, 2.78, 0.12)
	_ziffer.double_sided = false
	_ziffer.visible = false
	_ziffer.layers = ebene
	add_child(_ziffer)
	_staub = CPUParticles3D.new()
	_staub.emitting = false
	_staub.one_shot = true
	_staub.explosiveness = 0.85
	_staub.amount = 26
	_staub.lifetime = 1.4
	var flocke := BoxMesh.new()
	flocke.size = Vector3.ONE * 0.022
	flocke.material = Stoffe.farbe(Color(0.42, 0.4, 0.37), 1.0)
	_staub.mesh = flocke
	_staub.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_staub.emission_box_extents = Vector3(1.3, 0.03, 0.2)
	_staub.position = Vector3(0, 3.44, 0)
	_staub.gravity = Vector3(0, -5.0, 0)
	_staub.initial_velocity_max = 0.3
	_staub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_staub.layers = ebene
	add_child(_staub)
	_licht = OmniLight3D.new()
	_licht.position = Vector3(0, WAFFE_Y, 0.3)
	_licht.light_color = RUHE_FARBE
	_licht.light_energy = 0.6
	_licht.omni_range = 4.5
	_licht.light_volumetric_fog_energy = 2.0
	_licht.light_cull_mask = maske
	_licht.shadow_enabled = false
	Bau.ausblenden(_licht, 30.0)
	add_child(_licht)
	pult = Stimmpult.new()
	pult.name = "Stimmpult"
	add_child(pult)
	pult.bauen(bau, ort, grad, self, konto, ebene)
	var schild := Label3D.new()
	schild.font = Schilder.schrift("druck")
	schild.text = "RESONANZKAMMER"
	schild.font_size = 72
	schild.pixel_size = 0.0027
	schild.modulate = Color(0.86, 0.7, 0.42, 0.95)
	schild.outline_size = 0
	schild.position = Vector3(0, 3.635, 0.247)
	schild.layers = ebene
	schild.double_sided = false
	add_child(schild)
	# Wegweiser: Das Stimmwerk stimmt nur bis Stufe III, weiter geht es im Rüstwerk der Zeche.
	var weiter: Label3D = schild.duplicate()
	weiter.text = "STUFE I BIS III · AB IV: RÜSTWERK, GRUBENWEHR"
	weiter.font_size = 40
	weiter.pixel_size = 0.0016
	weiter.modulate = Color(0.55, 0.9, 0.95, 0.9)
	weiter.position = Vector3(0, 3.39, 0.247)
	add_child(weiter)
	_summen = AudioStreamPlayer3D.new()
	_summen.position = Vector3(0, 1.5, 0)
	_summen.stream = Klang.schleife("res://assets/klang/forceField_000.ogg")
	_summen.volume_db = -16.0
	_summen.unit_size = 3.0
	_summen.max_distance = 20.0
	_summen.bus = &"Raum"
	add_child(_summen)
	for n in find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).layers = ebene


# --- Aufbau ----------------------------------------------------------------------------------------------------------

## Stimmgabel: zwei Zinken aus Blender (stimmwerk_zinke) auf dem Joch, innen je eine Leuchtbahn (_ader). Sie drehen
## sich beim Schwingen um ihren Fuß; die rechte ist dieselbe Zinke, um 180° gedreht.
func _gabel_bauen() -> void:
	_ader = StandardMaterial3D.new()
	_ader.albedo_color = Color(0.05, 0.05, 0.06)
	_ader.emission_enabled = true
	_ader.emission = RUHE_FARBE
	_ader.emission_energy_multiplier = 0.4
	for s in [-1.0, 1.0]:
		var zinke := Node3D.new()
		zinke.position = Vector3(s * GABEL_X, 1.08, 0)
		add_child(zinke)
		var netz := Requisit.teil("stimmwerk_zinke", {"leucht-ader": _ader}, _ebene)
		if netz:
			netz.rotation.y = 0.0 if s < 0.0 else PI
			zinke.add_child(netz)
		_zinken.append(zinke)


## Hydraulikhämmer: Ramme mit Kolbenstange (stimmwerk_ramme), fährt aus dem Pfosten gegen die Zinke; der Zylinder
## dazu sitzt außen am Pfosten (im Gestell).
func _hammer_bauen() -> void:
	for s in [-1.0, 1.0]:
		var ramme := Node3D.new()
		ramme.position = Vector3(s * RAMME_RUHE, HAMMER_Y, 0)
		add_child(ramme)
		var netz := Requisit.teil("stimmwerk_ramme", {}, _ebene)
		if netz:
			netz.rotation.y = 0.0 if s > 0.0 else PI
			ramme.add_child(netz)
		_rammen.append(ramme)


## Stimmpegel: an jedem Pfosten vorn eine Säule aus zehn Feldern in der Fassung des Gestells (ein Shader).
func _pegel_bauen() -> void:
	_pegel = ShaderMaterial.new()
	_pegel.shader = preload("res://kaufen/pegel.gdshader")
	_pegel.set_shader_parameter("farbe", RUHE_FARBE)
	for s in [-1.0, 1.0]:
		var tafel := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.16, 1.5)
		quad.material = _pegel
		tafel.mesh = quad
		tafel.position = Vector3(s * PFOSTEN_X, 2.55, PEGEL_Z)
		tafel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tafel)


## Strahlen vom Kristall des Strahlers (im Gestell) auf die Waffe und zur Decke, erst in der Show sichtbar.
func _strahler_bauen() -> void:
	_strahl_stoff = Effektwerk.strahlstoff({"farbe": RUHE_FARBE, "breite": 0.18, "kern": 0.13, "kraft": 0.0, "unruhe": 0.75, "lauf": 6.0})
	_strahl = _plasma(3.1, WAFFE_Y)
	_strahl_oben = _plasma(3.8, 6.0)


## Senkrechte Bahn aus Plasma von einer Höhe zur anderen (Effektwerk), noch unsichtbar.
func _plasma(von: float, bis: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Effektwerk.band([[Vector3(0, von, 0), Vector3(0, (von + bis) / 2.0, 0), Vector3(0, bis, 0)]])
	m.material_override = _strahl_stoff
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	add_child(m)
	return m


## Leuchtende Kappen auf den sechs Orgelpfeifen des Gestells, eine je Resonanz in der Reihenfolge des Pults
## (Höhen wie in blender/bunker/stimmwerk.py).
func _pfeifen_bauen() -> void:
	var arten := Resonanz.ARTEN.keys()
	var hoehen := [1.5, 1.95, 2.4, 2.4, 1.95, 1.5]
	for i in arten.size():
		var art: String = arten[i]
		var h: float = hoehen[i % hoehen.size()]
		var x := (i - (arten.size() - 1) / 2.0) * 0.32
		var kappe := StandardMaterial3D.new()
		kappe.albedo_color = Color(0.05, 0.05, 0.05)
		kappe.emission_enabled = true
		kappe.emission = Resonanz.farbe_von(art)
		kappe.emission_energy_multiplier = 0.5
		var ring := _torus(0.075, 0.016, kappe)
		ring.position = Vector3(x, 0.34 + h - 0.04, -0.8)
		add_child(ring)
		_pfeifen[art] = kappe


## Ruhe zwischen den Aufträgen (vom Pult jedes Bild gerufen): Leuchtrinne, Strahler und Licht atmen langsam in der
## Ruhefarbe; schaut der Spieler auf einen Kristall (hell > 0), färbt sich das Stimmwerk in dessen Farbe.
func ruhe_faerben(farbe: Color, hell: float, strom: bool, zeit: float) -> void:
	var f := RUHE_FARBE.lerp(farbe, hell)
	var atem := 0.5 + 0.5 * sin(zeit * 1.1)
	var an := 1.0 if strom else 0.08
	_rinne.emission = f
	_rinne.emission_energy_multiplier = (0.45 + 0.35 * atem + 2.2 * hell) * an
	_ader.emission = f
	_ader.emission_energy_multiplier = (0.4 + 1.2 * hell) * an
	_strahler_stoff.emission = f
	_strahler_stoff.emission_energy_multiplier = (0.8 + 0.3 * atem + 2.0 * hell) * an
	_licht.light_color = f
	_licht.light_energy = (0.6 + 1.4 * hell) * an
	_pegel.set_shader_parameter("farbe", f)


## Wo die Waffe gerade schwebt (Ziel der Entladungsblitze des Pults).
func schwebe_ort() -> Vector3:
	return _halter.global_position if _halter and _halter.is_inside_tree() else global_position + Vector3(0, WAFFE_Y, 0)


## Der Spieler, für den Blick aufs Pult (spieler_holen setzt der Bunker); sonst der aus dem laufenden Auftrag.
func spieler_von() -> Spieler:
	if spieler_holen.is_valid():
		return spieler_holen.call() as Spieler
	return (_auftrag.spieler as WeakRef).get_ref() as Spieler if _auftrag.has("spieler") else null


# --- Auftrag ---------------------------------------------------------------------------------------------------------

## Welche Show eine Stufe der Waffenleiter bekommt: 2 = die große mit drei Schlägen, Strahl und Überschwingen (Mutationen
## auf III, VI, IX, das Entfesseln auf V und Stufe X), sonst 1 = ein Schlag.
static func schau(stufe: int) -> int:
	return 2 if stufe in GROSS else 1


## Dauer der Show für eine Stufe der Waffenleiter.
static func dauer(stufe: int) -> float:
	return DAUER[schau(stufe)]


## Warum es gerade nicht geht ("" = geht).
func hindernis_fuer(w: Waffe, stufe: int) -> String:
	if w and not w.relikt.is_empty() and stufe == 2 and etagensiege.is_valid():
		var siege: int = etagensiege.call()
		if siege < 2:
			return tr("Relikt II · %d / 2 Etagenbosse besiegt") % siege
	if strom_da.is_valid() and not strom_da.call():
		return "Kein Strom"
	if beschaeftigt:
		return "Die Kammer arbeitet"
	if stufe <= 0:
		return "Schon höchste Stufe"
	if w.in_kammer:
		return "Liegt schon in der Kammer"
	return ""


## Die Show (siehe oben). Die Waffe ist so lange weg; am Ende kommt sie mit art und der Stufe ziel der Waffenleiter
## zurück (Relikte: I oder II), mutation = was auf III, VI oder IX gewählt wurde. Gleiche Stufe mit anderer Resonanz
## stimmt die Waffe nur um (kleine Show).
func aufladen(sp: Spieler, art: String, ziel: int, mutation := "") -> void:
	var w := sp.waffe
	if w == null or hindernis_fuer(w, ziel) != "" or not Resonanz.ARTEN.has(art):
		return
	var relikt := Waffe.SIEGEL.has(w.relikt)
	ziel = clampi(ziel, 1, Resonanz.STUFEN if relikt else Waffenleiter.STUFEN)
	var stufe := ziel if relikt else (1 if ziel == w.stufe else schau(ziel))   # ab hier: Nummer der Show
	var form := ziel if relikt else Waffenleiter.effekt(ziel)
	beschaeftigt = true
	stufe_laeuft = ziel
	schlaege = 0
	w.in_kammer = true
	w.nachladen_abbrechen()
	var farbe := Resonanz.farbe_von(art)
	_auftrag = {"waffe": weakref(w), "spieler": weakref(sp), "art": art, "stufe": stufe, "ziel": ziel, "mutation": mutation, "farbe": farbe}
	_schwebe_bauen(w, farbe, form)
	# Farben setzen
	_licht.light_color = farbe
	_wellen_stoff.albedo_color = Color(farbe.r * 1.6, farbe.g * 1.6, farbe.b * 1.6, 0.0)
	_strahl_stoff.set_shader_parameter("farbe", farbe)
	_strahl_stoff.set_shader_parameter("kernfarbe", farbe.lerp(Color.WHITE, 0.65))
	_strahler_stoff.emission = farbe
	_pegel.set_shader_parameter("farbe", farbe)
	_pegel.set_shader_parameter("ueber", 0.0)
	_ader.emission = farbe
	_rinne.emission = farbe
	_ziffer.visible = false
	_pegel_stand = 0.0
	_pegel_ziel = 0.0
	_weiss = 0.0
	_glut_kraft = 0.0
	_boegen = false
	_zeit = 0.0
	set_process(true)
	if pult:
		pult.entladen(art)
	if is_inside_tree():
		Effekte.klang_bei(get_parent(), Klang.kaufen(), global_position + global_basis * Vector3(0, 1.1, 1.75), -4.0)
		Effekte.klang_bei(get_parent(), Klang.kammer("einzug"), global_position + Vector3(0, 1.8, 0), -2.0)
	if _ablauf:
		_ablauf.kill()
	var t := create_tween().set_parallel(true)
	# Auch beim Verlassen des Raums muss die bezahlte Waffe zurückkommen. Spielpause bleibt wirksam.
	t.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_ablauf = t
	# 1. Einzug: die Waffe schwebt vom Pult zwischen die Zinken, die Rammen holen aus, die Pfeife glüht
	_halter.position = Vector3(0, 1.3, 1.5)
	_halter.scale = Vector3.ONE * 0.45
	_teller.rotation = Vector3(0, PI / 2.0, 0)
	t.tween_property(_halter, "position", Vector3(0, WAFFE_Y, 0), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_halter, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_teller, "rotation:y", 0.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_pfeifen[art], "emission_energy_multiplier", 4.0, 0.5)
	t.tween_property(_ader, "emission_energy_multiplier", 1.2, 0.6)
	t.tween_callback(_einrasten).set_delay(0.55)
	# 2./3. Anschläge und Einschwingen
	var zeiten: Array = SCHLAEGE[stufe]
	for i in zeiten.size():
		var z: float = zeiten[i]
		t.tween_callback(_ausholen).set_delay(z - 0.42)
		t.tween_callback(_anschlag.bind(float(WUCHT[stufe][i]), i)).set_delay(z)
	t.tween_property(self, "_glut_kraft", 1.0, FINALE[stufe] - 1.0).set_delay(1.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(_ader, "emission_energy_multiplier", 3.0 + 2.0 * stufe, FINALE[stufe] - 1.0).set_delay(1.0)
	t.tween_property(_licht, "light_energy", 2.0 + stufe, FINALE[stufe] - 0.6).set_delay(0.6)
	t.tween_property(_teller, "rotation:y", TAU, FINALE[stufe] - 1.1).set_delay(1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_einschwingen_klang).set_delay(1.05)
	if stufe >= 2:
		t.tween_property(self, "_weiss", 1.0, 1.2).set_delay(SCHLAEGE[stufe][1])
		t.tween_callback(_strahlen.bind(true)).set_delay(SCHLAEGE[stufe][2])
	# 4. Finale, 5. Ausgabe, Ende
	t.tween_callback(_finale).set_delay(FINALE[stufe])
	t.tween_callback(_ausgabe).set_delay(AUSGABE[stufe])
	t.tween_callback(_ende).set_delay(DAUER[stufe])
	t.tween_callback(_ruhe).set_delay(DAUER[stufe] + 1.6)


## Schwebende Kopie der Waffe, auf etwa 0,8 m Länge gebracht und um ihre Mitte gedreht; mit Glut (noch aus).
func _schwebe_bauen(w: Waffe, farbe: Color, stufe: int) -> void:
	if _schwebe:
		_schwebe.queue_free()
	_schwebe = Waffe.modell_bauen(w.daten,w.relikt,stufe)
	var box := Bau.umriss(_schwebe)
	var s := 1.0
	if box.size.x > 0.0 and box.size.y > 0.0:
		s = minf(0.82 / box.size.x, 0.42 / box.size.y)
	_schwebe.scale = Vector3.ONE * s
	_schwebe.position = -box.get_center() * s
	_teller.add_child(_schwebe)
	for n in _schwebe.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).layers = _ebene
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grad := Resonanz.grad_von_form(stufe) if Waffe.SIEGEL.has(w.relikt) else clampi(int(_auftrag.get("ziel", 1)), 1, Resonanz.GRADE)
	_glut = ResonanzOptik.glut_anlegen(_schwebe, String(_auftrag.get("art", w.resonanz)), grad, s * 0.6)
	_wuchs = Vector2(Befall.WUCHS_WAFFE[clampi(w.stufe, 0, Resonanz.GRADE)] if w.resonanz == String(_auftrag.get("art", "")) else 0.0,
		Befall.WUCHS_WAFFE[grad])


func _einrasten() -> void:
	if not is_inside_tree():
		return
	var farbe: Color = _auftrag.get("farbe", RUHE_FARBE)
	for r in _wellen:
		r.visible = true
		r.scale = Vector3.ONE * 0.2
		create_tween().tween_property(r, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(_wellen_stoff, "albedo_color:a", 0.55, 0.3)
	Wirkung._funken(get_parent(), _halter.global_position, farbe, 10)
	_pegel_ziel = 0.1


## Beide Rammen holen aus (vor jedem Schlag).
func _ausholen() -> void:
	for i in _rammen.size():
		var s := -1.0 if i == 0 else 1.0
		create_tween().tween_property(_rammen[i], "position:x", s * RAMME_ZURUECK, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Schlag der Hämmer: Rammen schnellen vor, die Gabel schwingt und singt, Druckwelle, Staub, Licht. wucht ≥ 1.
func _anschlag(wucht: float, nummer: int) -> void:
	for i in _rammen.size():
		var s := -1.0 if i == 0 else 1.0
		var t := create_tween()
		t.tween_property(_rammen[i], "position:x", s * RAMME_SCHLAG, 0.055).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		t.tween_interval(0.12)
		t.tween_property(_rammen[i], "position:x", s * RAMME_RUHE, 0.4).set_trans(Tween.TRANS_SINE)
	var t2 := create_tween()
	t2.tween_interval(0.055)
	t2.tween_callback(_aufprall.bind(wucht, nummer))


func _aufprall(wucht: float, nummer: int) -> void:
	schlaege += 1
	_schwingen = minf(_schwingen + wucht, 2.2)
	var stufe: int = _auftrag.get("stufe", 1)
	_pegel_ziel = clampf(float(nummer + 1) / float(SCHLAEGE[stufe].size()) * 0.75 + 0.15, 0.0, 1.0)
	if not is_inside_tree():
		return
	var welt := get_parent()
	var farbe: Color = _auftrag.get("farbe", RUHE_FARBE)
	var art: String = _auftrag.get("art", "echo")
	Effekte.klang_bei(welt, Klang.kammer("anschlag"), global_position + Vector3(0, 1.8, 0), -3.0 + wucht * 3.0,
		float(STIMMTON.get(art, 1.0)) * (1.0 + 0.06 * nummer))
	Schussspur.ring(welt, to_global(Vector3(0, 0.37, 0)), Vector3.UP, 0.5, farbe, 1.2, 2.2 + wucht * 0.6, 0.5, 0.93)
	for s in [-1.0, 1.0]:
		Wirkung._funken(welt, to_global(Vector3(s * (GABEL_X + 0.11), HAMMER_Y, 0.1)), Color(1.0, 0.78, 0.45), int(6 * wucht))
	_staub.restart()
	var licht := create_tween()
	licht.tween_property(_licht, "light_energy", 4.5 * wucht, 0.04)
	licht.tween_property(_licht, "light_energy", 2.0 + stufe, 0.5)
	_boegen = true
	Tarnung.laerm(get_tree(), global_position, 16.0 + 6.0 * wucht)
	_erschuettern(0.16 * wucht)


func _einschwingen_klang() -> void:
	if not is_inside_tree():
		return
	var art: String = _auftrag.get("art", "echo")
	Effekte.klang_bei(get_parent(), Klang.kammer("einschwingen"), global_position + Vector3(0, 1.8, 0), -6.0, float(STIMMTON.get(art, 1.0)))
	_summen.play()


## Stufe II: Strahl vom Kristall auf die Waffe und hoch zur Decke.
func _strahlen(an: bool) -> void:
	_strahl.visible = true
	_strahl_oben.visible = true
	var t := create_tween().set_parallel(true)
	t.tween_property(_strahl_stoff, "shader_parameter/kraft", 5.0 if an else 0.0, 0.12 if an else 0.35)
	t.tween_property(_strahl_stoff, "shader_parameter/leben", 1.0 if an else 0.0, 0.05 if an else 0.35)
	if not an:
		t.chain().tween_property(_strahl, "visible", false, 0.0)
		t.tween_property(_strahl_oben, "visible", false, 0.0)


## Höhepunkt: Stufe I ein heller Ton und die Ziffer, Stufe II das Überschwingen mit Druckwelle.
func _finale() -> void:
	var stufe: int = _auftrag.get("stufe", 1)
	var farbe: Color = _auftrag.get("farbe", RUHE_FARBE)
	var art: String = _auftrag.get("art", "echo")
	_glut_kraft = 1.0
	_pegel_ziel = 1.0
	_ziffer.text = Waffenleiter.roemisch(int(_auftrag.get("ziel", stufe)))
	_ziffer.modulate = farbe.lerp(Color.WHITE, 0.35 + 0.3 * float(stufe - 1))
	_ziffer.visible = true
	_ziffer.scale = Vector3.ONE * 0.2
	create_tween().tween_property(_ziffer, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var licht := create_tween()
	licht.tween_property(_licht, "light_energy", 5.0 if stufe == 1 else 10.0, 0.05)
	licht.tween_property(_licht, "light_energy", 2.0, 0.8)
	if not is_inside_tree():
		return
	var welt := get_parent()
	var mitte := _halter.global_position
	Effektwerk.welle(welt, mitte, global_basis.z, Vector2(0.2, 1.7 + 0.5 * stufe), {"farbe": farbe, "kraft": 1.7, "dauer": 0.5, "brechung": 0.02})
	Effektwerk.funken(welt, mitte, {"farbe": farbe, "menge": 20 + 12 * stufe, "tempo": Vector2(1.5, 5.0), "dauer": 0.8, "laenge": 0.1, "dicke": 0.008})
	Effektwerk.schleier(welt, mitte, {"farbe": farbe, "menge": 4 + 2 * stufe, "tempo": Vector2(0.2, 0.8), "dauer": 1.7, "gross": Vector2(0.3, 0.6), "deckung": 0.5})
	for s in [-1.0, 1.0]:   # beide Zinken entladen sich in die Waffe
		Effektwerk.blitz(welt, to_global(Vector3(s * (GABEL_X - 0.1), 2.7, 0)), mitte + global_basis.x * s * 0.2, {"farbe": farbe, "breite": 0.09, "dauer": 0.4})
	if stufe < 2:
		Effekte.klang_bei(welt, Klang.kammer("anschlag"), mitte, -5.0, float(STIMMTON.get(art, 1.0)) * 2.0)
		return
	# Überschwingen: Pegel läuft über, Druckwelle am Boden, Zombies fliegen
	_pegel.set_shader_parameter("ueber", 1.0)
	Effekte.klang_bei(welt, Klang.kammer("ueberschwingen"), mitte, 4.0, float(STIMMTON.get(art, 1.0)))
	var boden := global_position + Vector3(0, 0.06, 0)
	Effektwerk.welle(welt, boden, Vector3.UP, Vector2(0.4, STOSS_WEITE), {"farbe": farbe, "kraft": 1.8, "dauer": 0.7})
	Effektwerk.druckkugel(welt, mitte, Vector2(0.3, STOSS_WEITE * 0.7), {"farbe": farbe, "dauer": 0.45})
	Effektwerk.rauch(welt, boden + Vector3(0, 0.1, 0), {"menge": 14, "tempo": Vector2(2.0, 3.6), "flach": 0.95, "bremse": 1.8, "dauer": 2.0,
		"gross": Vector2(0.45, 0.85), "deckung": 0.4, "ring": Vector2(0.4, 1.0), "schwer": -0.1})
	Effektwerk.scherben(welt, mitte, {"farbe": farbe, "menge": 12, "tempo": Vector2(1.5, 4.5), "breit": 0.04, "dauer": 1.1, "glut": 2.0})
	_schwingen = 2.2
	ueberschwingen()
	Tarnung.laerm(get_tree(), global_position, 30.0)
	_erschuettern(0.45)


## Die Druckwelle des Überschwingens: wirft Zombies im Umkreis zurück (Boss bleibt stehen). Gibt zurück, wie viele.
func ueberschwingen() -> int:
	var anzahl := 0
	if not is_inside_tree():
		return 0
	for z in get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if not (z is Zombie) or (z as Zombie).ist_tot() or (z as Zombie).groesse >= Wirkung.SCHWER:
			continue
		var weg: Vector3 = (z as Zombie).global_position - global_position
		var flach := Vector3(weg.x, 0.0, weg.z)
		if absf(weg.y) > 2.5 or flach.length() > STOSS_WEITE:
			continue
		var raus := flach.normalized() if flach.length() > 0.05 else Vector3.BACK
		(z as Zombie)._stoss = raus * STOSS * lerpf(1.0, 0.5, flach.length() / STOSS_WEITE)
		Resonanztreffer.aufleuchten(z, _auftrag.get("farbe", RUHE_FARBE), 1.4)
		anzahl += 1
	return anzahl


## Die Waffe schwebt zurück zum Pult und verschwindet in die Hand.
func _ausgabe() -> void:
	_strahlen(false)
	_boegen = false
	var t := create_tween().set_parallel(true)
	t.tween_property(_halter, "position", Vector3(0, 1.35, 1.5), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(_halter, "scale", Vector3.ONE * 0.08, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(_wellen_stoff, "albedo_color:a", 0.0, 0.4)
	var art: String = _auftrag.get("art", "")
	if _pfeifen.has(art):
		t.tween_property(_pfeifen[art], "emission_energy_multiplier", 0.5, 1.6)
	t.tween_property(_ader, "emission_energy_multiplier", 0.4, 1.4)
	t.tween_property(self, "_pegel_ziel", 0.0, 1.2).set_delay(0.6)


func _ende() -> void:
	var w := (_auftrag.waffe as WeakRef).get_ref() as Waffe if _auftrag.has("waffe") else null
	var art: String = _auftrag.get("art", "")
	var stufe: int = _auftrag.get("stufe", 1)
	beschaeftigt = false
	stufe_laeuft = 0
	_summen.stop()
	if _schwebe:
		_schwebe.queue_free()
		_schwebe = null
		_glut = null
	for r in _wellen:
		r.visible = false
	_pegel.set_shader_parameter("ueber", 0.0)
	var t := create_tween()
	t.tween_interval(0.6)
	t.tween_property(_ziffer, "modulate:a", 0.0, 0.9)
	if is_instance_valid(w):
		w.stufe_setzen(art, int(_auftrag.get("ziel", stufe)), String(_auftrag.get("mutation", "")))
		w.in_kammer = false
		if is_inside_tree():
			Effekte.klang_bei(get_parent(), Klang.resonanz_klang("blitz"), global_position + Vector3(0, 1.5, 0), 0.0)
		fertig.emit(w)


## Nach der Show: alles in Ruhestellung, _process aus.
func _ruhe() -> void:
	if beschaeftigt:
		return
	_schwingen = 0.0
	_weiss = 0.0
	for z in _zinken:
		z.rotation = Vector3.ZERO
	_ziffer.visible = false
	_licht.light_color = RUHE_FARBE
	_licht.light_energy = 0.6
	_ader.emission = RUHE_FARBE
	_rinne.emission = RUHE_FARBE
	_strahler_stoff.emission = RUHE_FARBE
	_pegel.set_shader_parameter("farbe", RUHE_FARBE)
	_pegel.set_shader_parameter("stand", 0.0)
	set_process(false)


func _erschuettern(staerke: float) -> void:
	var sp := (_auftrag.spieler as WeakRef).get_ref() as Spieler if _auftrag.has("spieler") else null
	if is_instance_valid(sp) and sp.global_position.distance_to(global_position) < 10.0:
		sp.erschuettern(staerke)


func _process(delta: float) -> void:
	_zeit += delta
	# Zinken schwingen gegeneinander, schnell und abklingend
	_schwingen *= exp(-delta * 1.7)
	var ausschlag := _schwingen * 0.02 * sin(_zeit * TAU * 13.0)
	if _zinken.size() == 2:
		_zinken[0].rotation.z = ausschlag
		_zinken[1].rotation.z = -ausschlag
	# stehende Welle um die Waffe: Ringe pulsieren abwechselnd
	for i in _wellen.size():
		_wellen[i].scale = Vector3.ONE * (1.0 + (0.12 + 0.12 * _schwingen) * sin(_zeit * TAU * 2.2 + i * PI))
	if _glut:
		_glut.set_shader_parameter("wuchs", lerpf(_wuchs.x, _wuchs.y, _glut_kraft) + 0.05 * minf(_schwingen, 1.0))
		_glut.set_shader_parameter("stoss", clampf(_schwingen * 0.5, 0.0, 1.0))
	_pegel_stand = move_toward(_pegel_stand, _pegel_ziel, delta * 0.9)
	_pegel.set_shader_parameter("stand", _pegel_stand + randf_range(-0.04, 0.04) * minf(_schwingen, 1.0))
	var farbe: Color = _auftrag.get("farbe", RUHE_FARBE)
	if _weiss > 0.0:
		_ader.emission = farbe.lerp(Color.WHITE, _weiss * 0.8)
	_strahler_stoff.emission_energy_multiplier = 0.8 + _glut_kraft * 3.0 + _schwingen
	_rinne.emission_energy_multiplier = 0.8 + _glut_kraft * 2.5 + _schwingen * 1.8 + _weiss * 2.0
	if _weiss > 0.0:
		_rinne.emission = farbe.lerp(Color.WHITE, _weiss * 0.5)
	# Bögen von den Zinken auf die Waffe
	if _boegen and is_inside_tree():
		_bogen_takt -= delta
		if _bogen_takt <= 0.0:
			_bogen_takt = randf_range(0.12, 0.22) / (1.0 + _weiss)
			var s := -1.0 if randf() < 0.5 else 1.0
			var von := to_global(Vector3(s * (GABEL_X - 0.1), 1.3 + randf() * 1.6, 0))
			var nach := _halter.global_position + Vector3(randf_range(-0.3, 0.3), randf_range(-0.1, 0.1), randf_range(-0.05, 0.05))
			Wirkung.blitz(get_parent(), von, nach, farbe.lerp(Color.WHITE, 0.3 * _weiss), 0.07)


# --- Bausteine -------------------------------------------------------------------------------------------------------

func _torus(radius: float, dicke: float, stoff: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = radius - dicke
	t.outer_radius = radius + dicke
	t.rings = 24
	t.ring_segments = 6
	t.material = stoff
	m.mesh = t
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
