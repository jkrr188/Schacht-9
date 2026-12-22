class_name Spuk
extends Node3D
## Schreckmomente der unteren Etagen, sparsam gesetzt: ein Schatten läuft hinter Milchglas vorbei, ein Körper fällt aus
## dem Lüftungsschacht, das Licht fällt für einen Moment aus, Probe 7 folgt dem Spieler mit dem Kopf und schlägt gegen
## die Scheibe. Dazu Dinge, die sich rühren, wenn man näher kommt: der Leichensack, der zuckt; die Zellentür, gegen die
## von innen jemand schlägt (und der verstummt, wenn man davor steht); die Kiste, in der es rappelt.
## Nur Stimmung, kein Schaden. Geprüft wird ein paar Mal je Sekunde der Abstand zum Spieler.

const TAKT := 0.2
const GRUPPE := &"spuk"

var art := "schatten"
var bunker: Node3D
var ausgeloest := 0
var weite := 6.0            ## ab diesem Abstand geht es los
var nah := 0.0              ## näher als das bleibt es still (tuer)
var ebene := 1
var hoehe := 3.0            ## fall: Fallhöhe; lichtaus: Raumhöhe
var pausen := 1.0           ## Pausen bis zum nächsten Mal (Geisterschicht: kürzer, es spukt öfter)

var _seit := 0.0
var _zeit := 0.0
var _naechstes := 0.0
var _teil: Node3D
var _klang_hoehe := 1.2
var _zufall := RandomNumberGenerator.new()


## art: schatten (Leuchtscheibe an der Wand, Rücken an z = 0, Breite = masz), fall (Körper hängt in masz Höhe über dem
## Ort), lichtaus (kein Körper), blick (Figur im Tank, steht auf y = 0), sack (liegt, Kopfende nach -z), tuer (Rücken an
## z = 0, zeigt nach +z), kiste (steht auf y = 0).
func bauen(b: Node3D, ebene_: int, art_: String, masz := 4.0) -> Spuk:
	bunker = b
	art = art_
	ebene = ebene_
	hoehe = masz
	_zufall.seed = hash(art_) + 77
	_teil = Node3D.new()
	add_child(_teil)
	add_to_group(GRUPPE)
	var schwarz := StandardMaterial3D.new()
	schwarz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	schwarz.albedo_color = Color(0.02, 0.03, 0.03)
	match art:
		"schatten":
			weite = 7.0
			var rahmen := Stoffe.metall(Color(0.14, 0.15, 0.15), 0.6, 0.6)
			Geheimtuer._teil(self, Vector3(0, 1.75, 0.03), Vector3(masz + 0.2, 1.9, 0.06), rahmen, ebene, false)
			Geheimtuer._teil(self, Vector3(0, 1.75, 0.065), Vector3(masz, 1.7, 0.01), Stoffe.leucht(Color(0.62, 0.78, 0.72), 0.55), ebene, false)
			for x in [-masz / 4.0, 0.0, masz / 4.0]:
				Geheimtuer._teil(self, Vector3(x, 1.75, 0.075), Vector3(0.05, 1.7, 0.02), rahmen, ebene, false)
			_figur(_teil, schwarz, 0.012)
			_teil.position = Vector3(-masz / 2.0 + 0.3, 0.86, 0.072)
			_teil.scale = Vector3(1.0, 0.98, 1.0)
			_teil.visible = false
		"fall":
			weite = 3.4
			_figur(_teil, Stoffe.farbe(Color(0.36, 0.4, 0.33), 0.85), 0.26)
			Geheimtuer._teil(_teil, Vector3(0, 1.15, 0.0), Vector3(0.52, 0.5, 0.3), Stoffe.farbe(Color(0.7, 0.36, 0.08), 0.8), ebene, false)   # Rest vom Schutzanzug
			_teil.position.y = masz
			_teil.rotation.x = PI
			_teil.visible = false
			# Schachtklappe unter der Decke, hängt schief
			Geheimtuer._teil(self, Vector3(0, masz - 0.03, 0), Vector3(1.0, 0.05, 1.0), Stoffe.dunkel(), ebene, false)
			Geheimtuer._teil(self, Vector3(0.48, masz - 0.3, 0), Vector3(0.04, 0.55, 0.96), Stoffe.gitter(), ebene, false)
		"lichtaus":
			weite = 4.0
		"blick":
			weite = 3.6
			_figur(_teil, Stoffe.farbe(Color(0.3, 0.4, 0.3), 0.8), 0.26)
		"sack":
			weite = 3.2
			_klang_hoehe = 0.8
			var plane := Stoffe.farbe(Color(0.09, 0.1, 0.11), 0.45)
			Geheimtuer._teil(_teil, Vector3(0, 0.14, 0), Vector3(0.62, 0.26, 1.9), plane, ebene)
			Geheimtuer._teil(_teil, Vector3(0, 0.2, -0.75), Vector3(0.4, 0.22, 0.34), plane, ebene, false)       # Kopf
			Geheimtuer._teil(_teil, Vector3(0, 0.21, 0.82), Vector3(0.34, 0.2, 0.2), plane, ebene, false)        # Füße
			Geheimtuer._teil(_teil, Vector3(0, 0.275, 0), Vector3(0.02, 0.006, 1.8), Stoffe.metall(Color(0.6, 0.6, 0.6), 0.4), ebene, false)   # Reißverschluss
			Geheimtuer._teil(_teil, Vector3(0.2, 0.275, 0.5), Vector3(0.14, 0.004, 0.09), Stoffe.farbe(Color(0.85, 0.82, 0.7), 0.9), ebene, false)   # Anhänger
		"tuer":
			# von weitem schlägt es, aus der Nähe ist es still
			weite = 9.0
			nah = 2.6
			_klang_hoehe = 0.8
			var stahl := Stoffe.metall(Color(0.24, 0.27, 0.26), 0.55, 0.7)
			Geheimtuer._teil(self, Vector3(0, 1.1, 0.02), Vector3(1.3, 2.3, 0.04), Stoffe.metall(Color(0.16, 0.17, 0.17), 0.6, 0.6), ebene, false)   # Zarge
			Geheimtuer._teil(_teil, Vector3(0, 1.05, 0.06), Vector3(1.1, 2.1, 0.06), stahl, ebene, false)
			Geheimtuer._teil(_teil, Vector3(0, 1.6, 0.092), Vector3(0.3, 0.2, 0.006), Stoffe.dunkel(), ebene, false)                                # Sichtfenster
			for y in [0.5, 1.05, 1.9]:
				Geheimtuer._teil(_teil, Vector3(0, y, 0.095), Vector3(1.14, 0.06, 0.02), stahl, ebene, false)                                      # Riegel
			Geheimtuer._teil(_teil, Vector3(0.42, 1.05, 0.11), Vector3(0.1, 0.16, 0.05), Stoffe.metall(Color(0.5, 0.45, 0.2), 0.4), ebene, false)   # Schloss
		"kiste":
			weite = 2.6
			_klang_hoehe = 0.8
			var holz := Stoffe.holz(Color(0.3, 0.22, 0.13), 0.8)
			Geheimtuer._teil(_teil, Vector3(0, 0.3, 0), Vector3(0.9, 0.6, 0.6), holz, ebene)
			Geheimtuer._teil(_teil, Vector3(0, 0.615, 0), Vector3(0.94, 0.03, 0.64), holz, ebene, false)
			for x in [-0.3, 0.3]:
				Geheimtuer._teil(_teil, Vector3(x, 0.3, 0.305), Vector3(0.06, 0.6, 0.012), Stoffe.metall(Color(0.2, 0.2, 0.2), 0.6), ebene, false)
	return self


func _ready() -> void:
	_naechstes = 2.0


## Kastenfigur aus sieben Quadern, Füße auf y = 0. tief = Dicke (flach für den Schatten).
func _figur(eltern: Node3D, stoff: Material, tief: float) -> void:
	Geheimtuer._teil(eltern, Vector3(0, 1.15, 0), Vector3(0.5, 0.66, tief), stoff, ebene, false)
	Geheimtuer._teil(eltern, Vector3(0, 1.67, 0), Vector3(0.32, 0.32, tief * 1.1), stoff, ebene, false).name = "kopf"
	for s in [-1.0, 1.0]:
		Geheimtuer._teil(eltern, Vector3(s * 0.13, 0.41, 0), Vector3(0.2, 0.82, tief * 0.8), stoff, ebene, false)
		var arm := Geheimtuer._teil(eltern, Vector3(s * 0.34, 1.16, 0), Vector3(0.16, 0.64, tief * 0.7), stoff, ebene, false)
		arm.name = "arm%d" % int(s)


func _process(delta: float) -> void:
	_zeit += delta
	_seit += delta
	if _seit < TAKT:
		return
	_seit = 0.0
	if not is_instance_valid(bunker):
		return
	var sp: Spieler = bunker.get("spieler")
	if not is_instance_valid(sp) or sp.tot:
		return
	var weg := sp.global_position - global_position
	if absf(weg.y) > 4.0:
		return
	var d := Vector2(weg.x, weg.z).length()
	if art == "blick" and d < 16.0:
		# Probe 7 dreht sich langsam mit, nie schnell genug, um es sicher zu sehen
		var ziel := atan2(weg.x, weg.z) - global_rotation.y + _teil.rotation.y
		_teil.rotation.y = lerp_angle(_teil.rotation.y, ziel, 0.07)
	if _zeit < _naechstes or d > weite or d < nah:
		return
	if art == "fall" and ausgeloest > 0:
		return
	ausloesen()


func ausloesen() -> void:
	ausgeloest += 1
	var t := create_tween()
	match art:
		"schatten":
			_naechstes = _zeit + _zufall.randf_range(150.0, 300.0) * pausen
			var b := hoehe / 2.0 - 0.3
			_bild_reisst()
			_teil.position.x = -b
			_teil.visible = true
			_klang(Kleinklang.schreck(), -8.0, 0.7)
			t.tween_property(_teil, "position:x", b, 0.85)
			t.tween_callback(func(): _teil.visible = false)
		"fall":
			_naechstes = INF
			_bild_reisst()
			_teil.visible = true
			_klang(Kleinklang.blech(), -3.0, 0.7)
			t.tween_property(_teil, "position:y", 0.95, 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			t.tween_callback(_klang.bind(Kleinklang.schreck(), -2.0, 0.9))
			for w in [0.5, -0.36, 0.22, -0.12, 0.05, 0.0]:
				t.tween_property(_teil, "rotation:z", w, 0.42).set_trans(Tween.TRANS_SINE)
		"lichtaus":
			_naechstes = _zeit + _zufall.randf_range(200.0, 400.0) * pausen
			var licht: Beleuchtung = bunker.get("licht")
			if licht == null or not licht.strom or not licht.ist_an(ebene, global_position.y - 1.0, global_position.y + hoehe + 1.0):
				t.kill()   # ohne Strom oder im abgeschalteten Bereich passiert nichts (sonst schaltete er ihn ein): ein leerer Tween wäre ein Fehler
				return
			var y := global_position.y
			_bild_reisst()
			_klang(Kleinklang.knack(), 0.0, 0.6)
			licht.schalten(ebene, y - 1.0, y + hoehe + 1.0, false)
			t.tween_interval(1.7)
			t.tween_callback(_klang.bind(Kleinklang.schlag(), -4.0, 0.6))
			for i in 3:
				t.tween_callback(_licht.bind(true))
				t.tween_interval(0.07)
				t.tween_callback(_licht.bind(false))
				t.tween_interval(_zufall.randf_range(0.08, 0.3))
			t.tween_callback(_licht.bind(true))
		"blick":
			_naechstes = _zeit + _zufall.randf_range(90.0, 180.0) * pausen
			_bild_reisst()
			_klang(Kleinklang.schlag(), 0.0, 0.7)
			t.tween_property(_teil, "position:z", 0.55, 0.06)
			t.parallel().tween_property(_teil, "rotation:x", 0.2, 0.06)
			t.tween_interval(0.5)
			t.tween_property(_teil, "position:z", 0.0, 1.4).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(_teil, "rotation:x", 0.0, 1.4)
		"sack":
			_naechstes = _zeit + _zufall.randf_range(40.0, 90.0) * pausen
			for w in [0.1, -0.08, 0.05, 0.0]:
				t.tween_property(_teil, "rotation:z", w, 0.09)
			_klang(Kleinklang.schlag(), -9.0, 1.5)
		"tuer":
			_naechstes = _zeit + _zufall.randf_range(9.0, 22.0) * pausen
			for i in 3:
				t.tween_callback(_klang.bind(Kleinklang.schlag(), -1.0, _zufall.randf_range(0.8, 0.95)))
				t.tween_property(_teil, "position:z", 0.035, 0.04)
				t.tween_property(_teil, "position:z", 0.0, 0.1)
				t.tween_interval(_zufall.randf_range(0.25, 0.5))
		"kiste":
			_naechstes = _zeit + _zufall.randf_range(30.0, 70.0) * pausen
			for w in [0.06, -0.06, 0.04, -0.03, 0.0]:
				t.tween_property(_teil, "rotation:y", w, 0.06)
			_klang(Kleinklang.schlag(), -6.0, 1.9)


## Bei einem echten Schreck reißt kurz das Bild der Helmkamera.
func _bild_reisst() -> void:
	var hud: Hud = bunker.get("hud") if is_instance_valid(bunker) else null
	if hud != null:
		hud.linse.stoeren(0.3, 0.25)


func _licht(an: bool) -> void:
	var licht: Beleuchtung = bunker.get("licht") if is_instance_valid(bunker) else null
	if licht:
		licht.schalten(ebene, global_position.y - 1.0, global_position.y + hoehe + 1.0, an)


func _klang(strom: AudioStream, laut: float, tonhoehe: float) -> void:
	if is_inside_tree() and is_instance_valid(bunker):
		Effekte.klang_bei(bunker, strom, global_position + Vector3(0, _klang_hoehe, 0), laut, tonhoehe)
