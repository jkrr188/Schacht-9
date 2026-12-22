class_name Schott
extends Node3D
## Panzerschott zwischen zwei Bereichen. Kostet Punkte, fährt beim Kauf rumpelnd nach oben
## und gibt den Weg für Spieler und Zombies frei.

signal geoeffnet(schott: Schott)

const DICKE := 0.3
const DAUER := 2.4

var von := 0
var nach := 0
var kosten := 0
var offen := false
var not_zu := false                 ## Notschott: die Platte ist gerade wieder unten (Wetterwache)
var kaufpunkt: Kaufpunkt
var breite := 3.0
var hoehe := 3.2

var _platte: Node3D
var _koerper: StaticBody3D
var _lampe: StandardMaterial3D
var _schilder: Array[Label3D] = []
var _klang: AudioStreamPlayer3D
var _wahl_ruf: Callable            ## Weggabelung im Run: wird einmal gerufen, wenn man dieses Schott wählt


func bauen(lage: Dictionary, daten: Dictionary, konto: Konto, ebenen: int) -> void:
	von = daten.von
	nach = daten.nach
	kosten = daten.kosten
	breite = lage.breite
	var luke: float = lage.hoehe
	hoehe = minf(luke, float(daten.get("hoehe", luke)))   # eine hohe Durchfahrt bekommt ein Tor normaler Höhe
	position = lage.mitte
	var n: Vector3 = lage.normale
	rotation.y = atan2(n.x, n.z)   # lokale z-Achse zeigt aus dem Raum, x läuft entlang der Wand
	_platte = Node3D.new()
	add_child(_platte)
	var stahl := Stoffe.metall(Color(0.33, 0.34, 0.33), 0.5, 0.85, false)
	var dunkel := Stoffe.metall(Color(0.16, 0.16, 0.16), 0.6, 0.8)
	var rippe := Stoffe.metall(Color(0.16, 0.16, 0.16), 0.6, 0.8, false)   # fährt mit der Platte
	_teil(_platte, Vector3(0, hoehe / 2.0, 0), Vector3(breite, hoehe, DICKE), stahl, ebenen)
	# Verstärkungen, Warnstreifen unten, senkrechte Naht
	for y in [0.9, 2.2]:
		_teil(_platte, Vector3(0, y, 0), Vector3(breite - 0.1, 0.16, DICKE + 0.06), rippe, ebenen)
	_teil(_platte, Vector3(0, 0.25, 0), Vector3(breite, 0.5, DICKE + 0.03), Stoffe.warnstreifen(), ebenen)
	_teil(_platte, Vector3(0, hoehe / 2.0, 0), Vector3(0.05, hoehe - 0.2, DICKE + 0.02), rippe, ebenen)
	# Rahmen auf beiden Seiten der Öffnung
	for seite in [-1.0, 1.0]:
		var rahmen_z: float = seite * (DICKE / 2.0 + 0.09)
		for x in [-1.0, 1.0]:
			_teil(self, Vector3(x * (breite / 2.0 + 0.12), hoehe / 2.0, rahmen_z), Vector3(0.24, hoehe, 0.14), dunkel, ebenen)
		_teil(self, Vector3(0, hoehe + 0.12, rahmen_z), Vector3(breite + 0.48, 0.24, 0.14), dunkel, ebenen)
	if luke > hoehe + 0.05:
		_sturz(luke, ebenen, dunkel)
	# Lampe über dem Schott: rot = zu, grün = offen. Die Schablonenschrift nennt den Bereich hinter dem Schott.
	var vorne := BunkerPlan.bereich_von(lage.mitte + n * 1.5)
	var hinten := BunkerPlan.bereich_von(lage.mitte - n * 1.5)
	_lampe = Stoffe.leucht(Color(1.0, 0.12, 0.05), 4.0)
	for seite in [-1.0, 1.0]:
		_teil(self, Vector3(0, hoehe + 0.42, seite * 0.25), Vector3(0.36, 0.14, 0.1), _lampe, ebenen)
		var schild := Label3D.new()
		schild.text = tr("%s\n%d Punkte") % [tr(BunkerPlan.NAMEN[hinten if seite > 0 else vorne]).to_upper(), kosten]
		schild.font_size = 64
		schild.pixel_size = 0.0045
		schild.outline_size = 10
		schild.modulate = Color(0.95, 0.88, 0.62)
		schild.position = Vector3(0, 1.75, seite * (DICKE / 2.0 + 0.02))
		schild.rotation.y = 0.0 if seite > 0 else PI
		schild.layers = ebenen
		Schilder.gestalten(schild, "schablone", schild.modulate)   # auf das Schott gesprüht
		_platte.add_child(schild)
		_schilder.append(schild)
	_koerper = StaticBody3D.new()
	_koerper.collision_layer = 1
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(breite, hoehe, DICKE + 0.1)
	form.shape = box
	form.position.y = hoehe / 2.0
	_koerper.add_child(form)
	add_child(_koerper)
	kaufpunkt = Kaufpunkt.new()
	kaufpunkt.einrichten("Schott öffnen", kosten, konto, 2.6)
	kaufpunkt.position = Vector3(0, 1.4, 0)
	add_child(kaufpunkt)
	kaufpunkt.benutzt.connect(func(_s): oeffnen())
	_klang = AudioStreamPlayer3D.new()
	_klang.position.y = 2.0
	_klang.unit_size = 6.0
	_klang.bus = &"Raum"
	add_child(_klang)


## Der Bereich dahinter heißt jetzt anders (Raumtausch der Kolonie): Schrift auf der Platte neu.
func umbenennen() -> void:
	var vorne := BunkerPlan.bereich_von(global_position + global_basis.z * 1.5)
	var hinten := BunkerPlan.bereich_von(global_position - global_basis.z * 1.5)
	for i in _schilder.size():
		var b := hinten if i % 2 else vorne
		if b >= 0:
			_schilder[i].text = "%s\n%s" % [tr(BunkerPlan.NAMEN[b]).to_upper(), _schilder[i].text.get_slice("\n", 1)]


## Über einem Tor, das niedriger ist als die Öffnung, schließt ein gemauerter Sturz mit Stahlträger bis zur Decke:
## kein Spalt zum Drüberfliegen (Schubdüsen), und die hochgefahrene Platte verschwindet dahinter.
func _sturz(luke: float, ebenen: int, dunkel: Material) -> void:
	var unten := hoehe + 0.24
	var mass := Vector3(breite + 0.6, luke - unten, DICKE + 0.36)
	_teil(self, Vector3(0, unten + mass.y / 2.0, 0), mass, Stoffe.ziegel(Color(0.36, 0.15, 0.1), false, 1.0), ebenen)
	for seite in [-1.0, 1.0]:
		_teil(self, Vector3(0, unten + 0.2, seite * (mass.z / 2.0 + 0.04)), Vector3(breite + 0.7, 0.4, 0.08), dunkel, ebenen)
	var sturz := StaticBody3D.new()
	sturz.collision_layer = 1
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = mass
	form.shape = box
	form.position.y = unten + mass.y / 2.0
	sturz.add_child(form)
	add_child(sturz)


## Run-Modus: Das Schott lässt sich nicht kaufen, es öffnet sich erst, wenn der Run es sagt (oeffnen()).
## grund steht im Kaufhinweis, auf den Schildern steht „gesperrt“.
func sperren(grund: String) -> void:
	_wahl_loesen()
	_lampe.emission = Color(1.0, 0.12, 0.05)
	_lampe.albedo_color = Color(1.0, 0.12, 0.05)
	kaufpunkt.text = "Schott"
	kaufpunkt.kosten = 0
	kaufpunkt.pruefung = func(_sp: Spieler) -> String: return grund
	for s in _schilder:
		s.text = tr("%s\nGESPERRT") % s.text.get_slice("\n", 0)


## Run-Modus, Weggabelung: Das Schott steht zur Wahl (Lampe gelb, text im Kaufhinweis). Wer es benutzt, öffnet es,
## danach läuft rueckruf einmal.
func waehlbar(text: String, rueckruf: Callable) -> void:
	_wahl_loesen()
	kaufpunkt.text = text
	kaufpunkt.kosten = 0
	kaufpunkt.pruefung = Callable()
	_lampe.emission = Color(1.0, 0.72, 0.1)
	_lampe.albedo_color = Color(1.0, 0.72, 0.1)
	for s in _schilder:
		s.text = tr("%s\nWEG WÄHLEN") % s.text.get_slice("\n", 0)
	_wahl_ruf = rueckruf
	kaufpunkt.benutzt.connect(_gewaehlt, CONNECT_ONE_SHOT)


func _gewaehlt(_sp: Spieler) -> void:
	var ruf := _wahl_ruf
	_wahl_ruf = Callable()
	if ruf.is_valid():
		ruf.call()


func _wahl_loesen() -> void:
	_wahl_ruf = Callable()
	if kaufpunkt.benutzt.is_connected(_gewaehlt):
		kaufpunkt.benutzt.disconnect(_gewaehlt)


func oeffnen() -> void:
	if offen:
		return
	offen = true
	kaufpunkt.aktiv = false
	_lampe.emission = Color(0.2, 1.0, 0.3)
	_lampe.albedo_color = Color(0.2, 1.0, 0.3)
	for s in _schilder:
		s.visible = false
	_klang.stream = Klang.schott()
	_klang.play()
	var t := create_tween()
	t.tween_property(_platte, "position:y", hoehe + 0.3, DAUER).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func(): Effekte.klang_bei(self, Klang.schott_ende(), global_position + Vector3(0, hoehe, 0), -3.0, 0.8))
	# am Knoten, nicht als Timer im Baum: wechselt die Map vorher, läuft nichts mehr ins Leere
	var frei := create_tween()
	frei.tween_interval(DAUER * 0.45)
	frei.tween_callback(_durchgang_frei)


## Notschott (Wetterwache): Die Platte des offenen Schotts fällt schnell herunter, bleibt dauer Sekunden unten (Zombies
## laufen dagegen, das Navigationsnetz bleibt, wie es ist) und fährt dann wieder hoch.
func notschliessen(dauer: float) -> void:
	if not offen or not_zu:
		return
	not_zu = true
	_koerper.collision_layer = 1
	_lampe.emission = Color(1.0, 0.12, 0.05)
	_lampe.albedo_color = Color(1.0, 0.12, 0.05)
	Effekte.klang_bei(self, Klang.schott_ende(), global_position + Vector3(0, hoehe, 0), -2.0, 1.25)
	var t := create_tween()
	t.tween_property(_platte, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): Effekte.klang_bei(self, Klang.schott_ende(), global_position + Vector3(0, 0.3, 0), 0.0, 0.7))
	t.tween_interval(dauer)
	t.tween_callback(_rumpeln)
	t.tween_property(_platte, "position:y", hoehe + 0.3, DAUER * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_notschott_auf)


func _rumpeln() -> void:
	_klang.stream = Klang.schott()
	_klang.play()


func _notschott_auf() -> void:
	not_zu = false
	_koerper.collision_layer = 0
	_lampe.emission = Color(0.2, 1.0, 0.3)
	_lampe.albedo_color = Color(0.2, 1.0, 0.3)


## Ist das Schott so weit oben, dass die Grubenbahn darunter durchpasst?
func durchfahrt_frei() -> bool:
	return offen and not not_zu and _platte.position.y > hoehe - 0.6


func _durchgang_frei() -> void:
	_koerper.collision_layer = 0
	geoeffnet.emit(self)


static func _teil(eltern: Node3D, ort: Vector3, groesse: Vector3, stoff: Material, ebenen: int) -> MeshInstance3D:
	var netz := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = groesse
	box.material = stoff
	netz.mesh = box
	netz.position = ort
	netz.layers = ebenen
	eltern.add_child(netz)
	return netz
