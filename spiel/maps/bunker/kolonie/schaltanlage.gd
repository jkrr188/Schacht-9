class_name Schaltanlage
extends Node3D
## Bedienung der Schaltwarte (Raumvorrat der Kolonie, Zahlen in Raumvorrat, bunker.anker.schaltanlage): vier Hebel an der
## Schaltwand. Die ersten drei legen je eine Stromfalle unter Strom (Punkte, danach kühlt sie ab), der vierte fährt
## Volllast: alle drei zugleich, auch wenn sie noch kühlen, einmal je Welle; dafür geht in der Kolonie das Licht in die
## Knie. Die Lampe über jedem Hebel (dieselbe wie auf dem Netzplan) ist grün = bereit, blau = Strom fließt, rot = kühlt.
## Dazu die Lichtbögen am Hörnerblitzableiter. Hängt im Raum, schläft mit ihm.

const HEBEL_X: Array[float] = [-1.8, -0.6, 0.6, 1.8]   ## wie HEBEL_X in blender/bunker/schaltwarte.py
const TEXTE: Array[String] = ["Strom auf die Barbarastraße", "Strom vor den Marktplatz", "Strom an die Tür",
	"Volllast: alle drei Fallen, dafür wird es dunkel"]
const OBEN := deg_to_rad(18.0)
const UNTEN := deg_to_rad(112.0)
const BEREIT := Color(0.25, 1.0, 0.4)
const FLIESST := Color(0.4, 0.85, 1.0)
const KUEHLT := Color(1.0, 0.2, 0.08)
const VOLL := 3
const HORN_LAUF := 1.15          ## s steigt ein Bogen am Hörnerblitzableiter hinauf

var bunker: Bunker
var fallen: Array[Stromfalle] = []
var hebel: Array[Node3D] = []
var schalter: Array[Kaufpunkt] = []
var lampen: Array[StandardMaterial3D] = []
var welle_voll := -1             ## in welcher Welle zuletzt Volllast lief
var netz_vorher := -1.0          ## Spannung vor der Volllast (−1 = läuft nicht)

var _hoerner: Array[Transform3D] = []
var _bogen: Lichtbogen
var _hornlicht: OmniLight3D
var _brummen: AudioStreamPlayer3D
var _phase := 0.0
var _zuck := 0.0


## wand = Lage der Schaltwand, hoerner = Hörnerblitzableiter (Lage samt Größe), vorrat = die drei Stromfallen.
func aufbauen(b: Bunker, wand: Transform3D, hoerner: Array[Transform3D], vorrat: Array[Stromfalle], ebene: int) -> Schaltanlage:
	bunker = b
	name = "Schaltanlage"
	fallen = vorrat
	_hoerner = hoerner
	for i in HEBEL_X.size():
		var h := Node3D.new()
		h.transform = wand * Transform3D(Basis(Vector3.RIGHT, OBEN), Vector3(HEBEL_X[i], 1.05, 0.38))
		add_child(h)
		var bild := Requisit.teil("schalthebel", {}, ebene)
		if bild:
			h.add_child(bild)
		hebel.append(h)
		var stoff := StandardMaterial3D.new()
		stoff.emission_enabled = true
		stoff.roughness = 0.3
		lampen.append(stoff)
		var birne := MeshInstance3D.new()
		var kugel := SphereMesh.new()
		kugel.radius = 0.05
		kugel.height = 0.1
		kugel.radial_segments = 16
		kugel.rings = 8
		birne.mesh = kugel
		birne.material_override = stoff
		birne.layers = ebene
		birne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		birne.position = wand * Vector3(HEBEL_X[i], 1.86, 0.33)
		add_child(birne)
		var k := Kaufpunkt.new()
		k.einrichten(TEXTE[i], Raumvorrat.SCHALT_VOLLLAST if i == VOLL else Raumvorrat.SCHALT_PREIS, b.konto, 1.9)
		k.position = wand * Vector3(HEBEL_X[i], 1.25, 0.7)
		k.pruefung = func(_sp: Spieler) -> String: return hindernis(i)
		k.benutzt.connect(func(_sp: Spieler) -> void: ziehen(i))
		add_child(k)
		schalter.append(k)
	_bogen = Lichtbogen.new()
	_bogen.layers = ebene
	add_child(_bogen)
	_hornlicht = OmniLight3D.new()
	_hornlicht.light_color = Color(0.55, 0.8, 1.0)
	_hornlicht.omni_range = 8.0
	_hornlicht.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
	add_child(_hornlicht)
	_brummen = AudioStreamPlayer3D.new()
	_brummen.stream = Klang.kolonie("brummen")
	_brummen.volume_db = -9.0
	_brummen.unit_size = 4.0
	_brummen.max_distance = 18.0
	_brummen.position = hoerner[0].origin + Vector3(0, 1.4, 0)
	if AudioServer.get_bus_index(&"Raum") >= 0:
		_brummen.bus = &"Raum"
	add_child(_brummen)
	for f in fallen:
		f.ausgegangen.connect(_nachsehen)
	return self


func _ready() -> void:
	_brummen.play()
	_lampen_stellen()


func _notification(was: int) -> void:
	if was == NOTIFICATION_DISABLED:
		_licht_zurueck()
		if _bogen:
			_bogen.leeren()
	elif was == NOTIFICATION_ENABLED and _brummen and not _brummen.playing and is_inside_tree():
		_brummen.play()


func _welle() -> int:
	return bunker.regie.welle if bunker and bunker.regie else 0


## Warum sich Hebel i gerade nicht ziehen lässt („“ = er lässt sich ziehen).
func hindernis(i: int) -> String:
	if i == VOLL:
		return "Volllast geht einmal je Welle" if welle_voll == _welle() else ""
	if fallen[i].an:
		return "Der Strom fließt schon"
	return "Die Spulen kühlen noch ab" if fallen[i].kuehlt() > 0.0 else ""


func ziehen(i: int) -> void:
	if i == VOLL:
		welle_voll = _welle()
		if netz_vorher < 0.0 and bunker.licht and bunker.licht.netz_faktor > 0.05:
			netz_vorher = bunker.licht.netz_faktor
			bunker.licht.spannung(netz_vorher * Raumvorrat.SCHALT_DUNKEL, hebel[VOLL].global_position)
		for f in fallen:
			f.einschalten(Raumvorrat.SCHALT_DAUER)
	else:
		fallen[i].einschalten(Raumvorrat.SCHALT_DAUER)
	Effekte.klang_bei(bunker, Klang.kolonie("hebel"), hebel[i].global_position, 0.0, 0.85 if i == VOLL else 1.0)
	Effekte.funken(bunker, hebel[i].global_position, hebel[i].global_basis.z.normalized(), 10)
	var t := hebel[i].create_tween()
	var gier := hebel[i].rotation.y
	t.tween_method(func(w: float) -> void: hebel[i].basis = Basis(Vector3.UP, gier) * Basis(Vector3.RIGHT, w), OBEN, UNTEN, 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(Raumvorrat.SCHALT_DAUER - 0.5)
	t.tween_method(func(w: float) -> void: hebel[i].basis = Basis(Vector3.UP, gier) * Basis(Vector3.RIGHT, w), UNTEN, OBEN, 0.7)
	_lampen_stellen()


## Eine Falle ist ausgegangen: War es die letzte der Volllast, kommt das Licht zurück.
func _nachsehen() -> void:
	if fallen.all(func(f: Stromfalle) -> bool: return not f.an):
		_licht_zurueck()


func _licht_zurueck() -> void:
	if netz_vorher < 0.0 or bunker == null or not is_instance_valid(bunker.licht) or not bunker.licht.is_inside_tree():
		return
	bunker.licht.spannung(netz_vorher)
	netz_vorher = -1.0


func _lampen_stellen() -> void:
	for i in lampen.size():
		var laeuft := fallen.any(func(f: Stromfalle) -> bool: return f.an) if i == VOLL and netz_vorher >= 0.0 else (i != VOLL and fallen[i].an)
		var farbe := FLIESST if laeuft else (BEREIT if hindernis(i) == "" else KUEHLT)
		lampen[i].albedo_color = farbe * 0.25
		lampen[i].emission = farbe
		lampen[i].emission_energy_multiplier = 5.0 if laeuft and fmod(_phase, 0.5) < 0.25 else 1.5


## Der Bogen entsteht unten zwischen den Hörnern, steigt hinauf, wird breiter und reißt oben ab.
func _process(delta: float) -> void:
	var tempo := 2.2 if netz_vorher >= 0.0 else (1.5 if fallen.any(func(f: Stromfalle) -> bool: return f.an) else 1.0)
	_phase = fmod(_phase + delta * tempo, HORN_LAUF * 60.0)
	_zuck -= delta
	if _zuck > 0.0:
		return
	_zuck = 0.045
	_lampen_stellen()
	var strecken := []
	for i in _hoerner.size() * 2:   # je Horn zwei Bögen hintereinander
		var u := fposmod(_phase / HORN_LAUF * 0.5 + i * 0.5, 1.0)
		if u > 0.9:
			continue
		var s := u / 0.9
		var hoch := lerpf(1.02, 2.34, s)
		var halb := 0.07 + 0.4 * pow(s, 1.7)
		var h := _hoerner[i / 2]
		strecken.append([h * Vector3(-halb, hoch, 0), h * Vector3(halb, hoch, 0), 0.05 + 0.14 * s, 0.03])
		if s > 0.4:   # der Bogen wölbt sich nach oben
			strecken.append([h * Vector3(-halb, hoch, 0), h * Vector3(0, hoch + 0.25 * s, 0), 0.08, 0.018])
		_hornlicht.global_position = h * Vector3(0, hoch, 0.5)
	_bogen.strecken = strecken
	_bogen.zucken()
	_hornlicht.light_energy = 0.0 if strecken.is_empty() else randf_range(1.2, 2.8) * minf(tempo, 1.6)
