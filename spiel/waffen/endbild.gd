class_name Endbild
extends Node3D
## Die sichtbaren Ausbauteile einer Waffe auf ihrem Weg zum Endbild (Zahlen und Namen in Endbilder): Modelle aus Blender
## (blender/endbilder.py → assets/waffen/endbild/<kennung>_<ausbau>.glb) in den Maßen des Waffenmodells. Der Knoten
## hängt im Halter der Waffe und trägt dieselbe Lage wie ihr Modell, die Teile sitzen also ohne Umrechnen.
##
## Ein glb enthält mehrere Knoten; der Anfang ihres Namens sagt, was sie tun (Ursprung des Knotens = Drehpunkt):
##   fest      bewegt sich nicht
##   dreh      dreht sich um die Laufachse x, schneller mit jedem Schuss (Laufbündel, Trommel, Förderwalze)
##   lauf      wie dreh, aber langsam im Leerlauf (Zahnräder, Lüfter)
##   pump      fährt beim Durchladen mit dem Vorderschaft zurück
##   balg      wird bei jedem Schuss um sein Gelenk flachgedrückt und füllt sich wieder
##   stoss     schlägt bei jedem Schuss kurz zurück (Verschluss, Stempel)
##   zeiger    dreht sich um die Querachse z nach dem Takt der Waffe (Endbilder.schritte je Umlauf: Stempeluhr, Marke, Trommel)
##   zug       rastet längs x je Takt eine Stufe weiter (Registerzug)
##   ton0 …    leuchtet, wenn der Takt der Waffe diese Zahl hat (Register der Schrotorgel, Kammer des Richters)
## Die Flächen heißen nach ihrem Stoff (STOFFE); „kristall“ leuchtet in der Farbe der Resonanz, „glut“ glüht mit der
## Hitze des Laufs, „lampe“ leuchtet warm.

const ORDNER := "res://assets/waffen/endbild/"
const DICHTE := 9.0     ## Kacheln der Werkstoffe je Modelleinheit (wie die Aufsätze)

## Was ein Ausbau am Modell der Waffe ändert (Liste je Waffe: Ausbau 1, 2, 3).
##   weg: Rechtecke der Seitenansicht, deren Teile aus dem Modell verschwinden (wie Halterungen: Mitte des Teils zählt)
##   ersetzt: Plätze der Werkbank, deren Aufsatz man nicht mehr sieht (seine Werte bleiben)
##   magazin_weg: das Magazin des Modells verschwindet (Rechteck aus Halterungen) ·
##   muendung: neue Mündung (x, y) in Modelleinheiten · zug: Weg des Registerzugs je Takt · pump: Weg beim Durchladen
const BAU := {
	"pumpgun": [
		{"ersetzt": ["lauf", "magazin"]},
		{"ersetzt": ["lauf", "magazin"]},
		{"ersetzt": ["lauf", "magazin"], "zug": 0.11},
	],
	"maschinenpistole": [
		{"ersetzt": ["magazin"]},
		{"ersetzt": ["magazin"], "magazin_weg": true},
		{"ersetzt": ["magazin", "lauf"], "magazin_weg": true, "muendung": Vector2(3.02, 0.18)},
	],
	"sturmgewehr": [
		{"ersetzt": ["lauf"], "muendung": Vector2(3.34, 0.16)},
		{"ersetzt": ["lauf"], "muendung": Vector2(3.34, 0.16)},
		{"ersetzt": ["lauf", "magazin"], "muendung": Vector2(3.34, 0.16), "magazin_weg": true},
	],
	"dienstpistole": [
		{"ersetzt": ["lauf"], "muendung": Vector2(1.44, 0.23)},
		{"ersetzt": ["lauf"], "muendung": Vector2(1.44, 0.23)},
		{"ersetzt": ["lauf"], "muendung": Vector2(1.44, 0.23)},
	],
	"wachpistole": [
		{"ersetzt": ["lauf"], "muendung": Vector2(1.72, 0.22)},
		{"ersetzt": ["lauf", "unterlauf"], "muendung": Vector2(1.72, 0.22)},
		{"ersetzt": ["lauf", "unterlauf", "magazin"], "muendung": Vector2(1.72, 0.22)},
	],
	"schnellfeuerpistole": [
		{"ersetzt": ["magazin"]},
		{"ersetzt": ["magazin", "lauf"], "muendung": Vector2(1.95, 0.17)},
		{"ersetzt": ["magazin", "lauf"], "muendung": Vector2(1.95, 0.17), "weg": [Rect2(0.46, -0.85, 0.44, 0.72)]},
	],
	"doppelflinte": [
		{"ersetzt": ["lauf"], "muendung": Vector2(2.0, 0.19), "weg": [Rect2(0.55, 0.02, 2.1, 0.62)]},
		{"ersetzt": ["lauf", "seite"], "muendung": Vector2(2.1, 0.19), "weg": [Rect2(0.55, 0.02, 2.1, 0.62)]},
		{"ersetzt": ["lauf", "seite"], "muendung": Vector2(2.22, 0.19), "weg": [Rect2(0.55, 0.02, 2.1, 0.62)]},
	],
	"zerleger": [{"ersetzt": []}, {"ersetzt": []}, {"ersetzt": []}],
	"nietkanone": [{"ersetzt": []}, {"ersetzt": []}, {"ersetzt": []}],
	"wespe": [{"ersetzt": []}, {"ersetzt": []}, {"ersetzt": []}],
	"schlagwetter": [{"ersetzt": []}, {"ersetzt": []}, {"ersetzt": []}],
	"bohrkopf": [{"ersetzt": []}, {"ersetzt": []}, {"ersetzt": []}],
	"revolver": [
		{"ersetzt": ["lauf"], "muendung": Vector2(1.78, 0.2), "weg": [Rect2(0.8, 0.02, 1.0, 0.45)]},
		{"ersetzt": ["lauf", "seite"], "muendung": Vector2(1.78, 0.2), "weg": [Rect2(0.8, 0.02, 1.0, 0.45)]},
		{"ersetzt": ["lauf", "seite"], "muendung": Vector2(1.78, 0.2), "weg": [Rect2(0.8, 0.02, 1.0, 0.45)]},
	],
}

const STAHL := Color(0.2, 0.21, 0.225)
const STOFFE := {
	"stahl": ["stahl", Color(0.15, 0.15, 0.16), 0.55, 0.75],
	"zinn": ["stahl", Color(0.6, 0.61, 0.6), 0.3, 0.9],
	"dunkel": ["stahl", Color(0.1, 0.105, 0.115), 0.62, 0.6],
	"hell": ["stahl", Color(0.5, 0.51, 0.53), 0.38, 0.85],
	"messing": ["stahl", Color(0.62, 0.44, 0.17), 0.38, 0.9],
	"kupfer": ["stahl", Color(0.66, 0.34, 0.2), 0.42, 0.9],
	"holz": ["holz", Color(0.46, 0.27, 0.14), 0.72, 0.0],
	"leder": ["gummi", Color(0.3, 0.16, 0.09), 0.86, 0.0],
	"gummi": ["gummi", Color(0.07, 0.07, 0.075), 0.9, 0.0],
	"gelb": ["platte", Color(0.86, 0.6, 0.06), 0.55, 0.2],
	"schwarz": ["platte", Color(0.06, 0.06, 0.065), 0.5, 0.3],
	"email": ["platte", Color(0.82, 0.8, 0.72), 0.3, 0.1],
	"rot": ["platte", Color(0.55, 0.09, 0.06), 0.5, 0.2],
}

var kennung := ""
var ausbau := 0
var farbe := Color(1.0, 0.75, 0.4)       ## Farbe der Resonanz (Kristall)
var takt := 0                            ## Register, Trefferserie … (Waffe.takt)
var geladen := false                     ## Sonderschuss wartet (Schichtende: die Uhr glüht)
var drall := 0.0                         ## 0..1: wie schnell sich „dreh“-Teile drehen (Hornisse: aus dem Dauerfeuer)
var _waffe: Waffe
var _stoss := 0.0                        ## nach einem Schuss 1, klingt ab
var _hitze := 0.0                        ## 0..1, steigt mit jedem Schuss
var _zeit := 0.0
var _dreh: Array[Node3D] = []
var _lauf: Array[Node3D] = []
var _gegen: Array[Node3D] = []           ## dreht gegen die „dreh“-Teile (zweite Bohrkrone)
var _pump: Array[Dictionary] = []        ## {knoten, ort}
var _balg: Array[Node3D] = []
var _stossteile: Array[Dictionary] = []  ## {knoten, ort}
var _zeiger: Array[Node3D] = []
var _zug: Array[Dictionary] = []
var _toene: Array[Dictionary] = []       ## {nummer, stoff, kraft}
var _kristall: ShaderMaterial
var _glut: StandardMaterial3D
var _zeiger_winkel := 0.0
var _zug_weg := 0.0
var _winkel := 0.0
var schau: Endbildschau                  ## Licht, Dampf, Funken, Flimmern und eigener Schuss (waffen/endbildschau.gd)
var _teile: Array[MeshInstance3D] = []
var _aufbau := -1.0                      ## Sekunden seit Beginn der Aufstiegs-Show (-1 = keine)
var _schmiede: Array[Dictionary] = []    ## Aufstieg: frisch angesetzte Teile, die noch glühen {netz, stoff, sitzt}
var _zuendung := 0.0                     ## Kristall zündet am Ende der Show

const ABKUEHLEN := 2.4                   ## … und so lange glüht jedes nach
const SCHMIEDEGLUT := preload("res://waffen/schmiedeglut.gdshader")
const AUFBAU_DAUER := 1.35               ## so lange setzen sich die Teile bei einem Aufstieg zusammen

## Stoffe für alle Endbilder gemeinsam; Kristall, Glut und Töne je Waffe eigen (sie pulsieren mit ihr).
static var _stoffe: Dictionary = {}


static func pfad(waffe: String, stufe_ausbau: int) -> String:
	return ORDNER + "%s_%d.glb" % [waffe, stufe_ausbau]


static func gibt_es(waffe: String, stufe_ausbau: int) -> bool:
	return stufe_ausbau > 0 and Endbilder.hat(waffe) and ResourceLoader.exists(pfad(waffe, stufe_ausbau))


static func _bau(waffe: String, stufe_ausbau: int) -> Dictionary:
	if stufe_ausbau <= 0 or not BAU.has(waffe):
		return {}
	var liste: Array = BAU[waffe]
	return liste[mini(stufe_ausbau, liste.size()) - 1]


## Teile des Waffenmodells, die dieser Ausbau ersetzt (Rechtecke der Seitenansicht, siehe Halterungen.ohne_teile).
static func verdeckt(waffe: String, stufe_ausbau: int) -> Array[Rect2]:
	var aus: Array[Rect2] = []
	var bau := _bau(waffe, stufe_ausbau)
	for r: Rect2 in bau.get("weg", []):
		aus.append(r)
	if bau.get("magazin_weg", false) and Halterungen.hat(waffe) and ((Halterungen.WAFFEN[waffe] as Dictionary).magazin as Dictionary).has("teil"):
		aus.append((Halterungen.WAFFEN[waffe] as Dictionary).magazin.teil)
	return aus


## Sieht man den Aufsatz dieses Platzes der Werkbank noch? (Wo das Endbild sitzt, bleibt nur seine Wirkung.)
static func zeigt_aufsatz(waffe: String, stufe_ausbau: int, platz: String) -> bool:
	return platz not in _bau(waffe, stufe_ausbau).get("ersetzt", [])


## Neue Mündung in Modelleinheiten (x, y) oder Vector2.INF, wenn sie bleibt.
static func muendung(waffe: String, stufe_ausbau: int) -> Vector2:
	return _bau(waffe, stufe_ausbau).get("muendung", Vector2.INF)


func einrichten(w: Waffe, waffe: String, stufe_ausbau: int, resonanzfarbe: Color) -> void:
	_waffe = w
	kennung = waffe
	ausbau = stufe_ausbau
	farbe = resonanzfarbe
	var szene := load(pfad(waffe, stufe_ausbau)) as PackedScene
	var teile := szene.instantiate() as Node3D
	add_child(teile)
	_kristall = Effektwerk.glas(farbe)
	_glut = StandardMaterial3D.new()
	_glut.albedo_color = STAHL
	_glut.roughness = 0.5
	_glut.metallic = 0.7
	_glut.emission_enabled = true
	_glut.emission = Color(1.0, 0.36, 0.08)
	_glut.emission_energy_multiplier = 0.0
	for netz: MeshInstance3D in teile.find_children("*", "MeshInstance3D", true, false):
		netz.layers = Waffe.EBENE_WAFFE
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var art := _art(netz.name)
		var ton := art.trim_prefix("ton").to_int() if art.begins_with("ton") else -1
		for i in netz.mesh.get_surface_count():
			var alt := netz.mesh.surface_get_material(i)
			var name := alt.resource_name if alt else "stahl"
			var stoff := _stoff(name)
			if name == "kristall" and ton >= 0:
				stoff = _kristall.duplicate() as ShaderMaterial
				_toene.append({"nummer": ton, "stoff": stoff, "kraft": 0.1})
			netz.set_surface_override_material(i, stoff)
		match art:
			"dreh": _dreh.append(netz)
			"gegen": _gegen.append(netz)
			"lauf": _lauf.append(netz)
			"pump": _pump.append({"knoten": netz, "ort": netz.position})
			"balg": _balg.append(netz)
			"stoss": _stossteile.append({"knoten": netz, "ort": netz.position})
			"zeiger": _zeiger.append(netz)
			"zug": _zug.append({"knoten": netz, "ort": netz.position})
		_teile.append(netz)
	schau = Endbildschau.new()
	schau.name = "Schau"
	add_child(schau)
	schau.einrichten(self)
	_stellen(1.0)


## Aufstieg auf IV, VII oder X: Die Teile schlagen nacheinander weißglühend an der Waffe ein, Funken spritzen, dann kühlen sie über Gelb
## und Rot zu Stahl aus; am Ende zündet der Kristall mit einem Lichtstoß und die Ventile blasen ab.
func aufbauen() -> void:
	_aufbau = 0.0
	_zuendung = 0.0
	_schmiede.clear()
	for netz in _teile:
		var stoff := Effektwerk.eigener_stoff(SCHMIEDEGLUT, {"rauschen": Effektwerk.bild("rauschen"), "hitze": 1.0})
		_schmiede.append({"netz": netz, "stoff": stoff, "sitzt": -1.0})
		netz.material_overlay = stoff
	_zeige_aufbau()


## Hitze der frisch angesetzten Teile, und Funken in dem Moment, in dem eins einrastet.
func _schmieden(delta: float) -> void:
	if _schmiede.is_empty():
		return
	var abstand := (AUFBAU_DAUER - 0.5) / maxi(_teile.size(), 1)
	var heiss := false
	for i in _schmiede.size():
		var e := _schmiede[i]
		if e.sitzt < 0.0:
			heiss = true
			if _aufbau >= 0.0 and _aufbau < i * abstand + 0.2:
				continue
			e.sitzt = 0.0
			var netz: MeshInstance3D = e.netz
			var welt := get_tree().current_scene if is_inside_tree() else null
			Effektwerk.funken(welt, netz.global_transform * netz.get_aabb().get_center(), {"menge": 9, "tempo": Vector2(0.35, 1.5), "dauer": 0.5, "laenge": 0.03,
				"dicke": 0.002, "schwer": 3.5})
		e.sitzt += delta
		var hitze := 1.0 - float(e.sitzt) / ABKUEHLEN
		(e.stoff as ShaderMaterial).set_shader_parameter("hitze", maxf(hitze, 0.0))
		heiss = heiss or hitze > 0.0
	if not heiss:
		_kalt()


func _kalt() -> void:
	for e in _schmiede:
		(e.netz as MeshInstance3D).material_overlay = null
	_schmiede.clear()


## Sonderschuss auf X: Nachglühen, Dampf, Funken (das Beben macht Sonderschuss am Spieler).
func wow(staerke := 1.0) -> void:
	if schau:
		schau.wow(staerke)
	_stoss = 1.0


func feuerrate() -> float:
	return _waffe.werte.feuerrate if is_instance_valid(_waffe) else 1.0


## Ein Schuss ab Ausbau 2 in Bild: Mündung, Spur, Einschlag (Welt), dazu Licht an der Waffe.
func schuss_bild(von: Vector3, bis: Vector3, achse: Vector3) -> void:
	if schau:
		schau.schuss(von, bis, achse)


func _zeige_aufbau() -> void:
	if _aufbau < 0.0:
		return
	var anzahl := maxi(_teile.size(), 1)
	var abstand := (AUFBAU_DAUER - 0.5) / anzahl
	for i in _teile.size():
		var k := _teile[i]
		var p := clampf((_aufbau - i * abstand) / 0.5, 0.0, 1.0)
		# über das Ziel hinaus und zurück (Überschwinger), vorher unsichtbar klein
		var f := 0.0 if p <= 0.0 else 1.0 + 2.70158 * pow(p - 1.0, 3) + 1.70158 * pow(p - 1.0, 2)
		f = maxf(f, 0.001)
		var y := k.scale.y if _art(k.name) == "balg" else 1.0
		k.scale = Vector3(f, y * f, f)


## Anfang des Knotennamens bis zum ersten Unterstrich (Godot hängt bei doppelten Namen Ziffern an).
static func _art(knotenname: String) -> String:
	return knotenname.get_slice("_", 0).to_lower()


func _stoff(name: String) -> Material:
	match name:
		"kristall":
			return _kristall
		"glut":
			return _glut
	if not _stoffe.has(name):
		match name:
			"lampe":
				var s := StandardMaterial3D.new()
				s.albedo_color = Color(1.0, 0.78, 0.45)
				s.emission_enabled = true
				s.emission = Color(1.0, 0.66, 0.3)
				s.emission_energy_multiplier = 2.2
				_stoffe[name] = s
			"flamme":   # Zündflamme: kaltes Blau
				var s := StandardMaterial3D.new()
				s.albedo_color = Color(0.45, 0.65, 1.0)
				s.emission_enabled = true
				s.emission = Color(0.3, 0.55, 1.0)
				s.emission_energy_multiplier = 3.0
				_stoffe[name] = s
			"glas":
				var s := StandardMaterial3D.new()
				s.albedo_color = Color(0.75, 0.85, 0.9, 0.28)
				s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				s.roughness = 0.08
				s.metallic_specular = 0.9
				s.cull_mode = BaseMaterial3D.CULL_DISABLED
				_stoffe[name] = s
			_:
				var w: Array = STOFFE.get(name, STOFFE.stahl)
				_stoffe[name] = Werkstoffe.stoff(w[0], w[1], DICHTE, w[2], w[3])
	return _stoffe[name]


## Die Waffe hat geschossen: Teile schlagen zurück, der Lauf wird heißer.
func schuss() -> void:
	_stoss = 1.0
	_hitze = minf(_hitze + (0.34 if _waffe and _waffe.werte.ist_schrot() else 0.07), 1.0)


func takt_setzen(neu: int) -> void:
	takt = neu


func _process(delta: float) -> void:
	_zeit += delta
	if is_instance_valid(_waffe):
		takt = _waffe.takt
		geladen = _waffe.sonder_geladen
		if Sonderschuss.art(_waffe) == "schwarm":
			var ruhe := Engine.get_physics_frames() - _waffe._letzter_schuss > int(Endbilder.SCHWARM_PAUSE * Engine.physics_ticks_per_second)
			drall = move_toward(drall, 0.0 if ruhe else 0.35 + 0.65 * (Endbilder.schwarm_faktor(takt) - 1.0) / Endbilder.SCHWARM_TEMPO,
				delta * (1.2 if ruhe else 6.0))
	var besichtigt := is_instance_valid(_waffe) and _waffe.inspektion > 0.0
	_stoss = maxf(_stoss - delta * 5.0, 0.0)
	_hitze = maxf(_hitze - delta * 0.22, 0.0)
	_stellen(1.0 - exp(-delta * 14.0))
	if _aufbau >= 0.0:
		_aufbau += delta
		_zeige_aufbau()
		if _aufbau >= AUFBAU_DAUER - 0.15 and _zuendung <= 0.0:
			_zuendung = 1.0   # der Kristall zündet
			if schau:
				schau.wow(1.0)
		if _aufbau >= AUFBAU_DAUER:
			_aufbau = -1.0
			for k in _teile:
				k.scale = Vector3(1.0, k.scale.y if _art(k.name) == "balg" else 1.0, 1.0)
	_schmieden(delta)
	_zuendung = maxf(_zuendung - delta * 1.2, 0.0)
	if schau:
		schau.leben(delta, _zeit, _hitze, besichtigt)
	var leerlauf := 0.6 + (3.0 if besichtigt else 0.0)   # das Laufbündel dreht sich auch im Leerlauf, beim Besichtigen schnell
	var tempo := maxf(maxf(drall, _stoss * 0.5) * 34.0, leerlauf)
	_winkel = fposmod(_winkel + tempo * delta, TAU)
	for k in _dreh:
		k.rotation.x = _winkel
	for k in _gegen:
		k.rotation.x = -_winkel * 1.3
	for k in _lauf:
		k.rotation.x = fposmod(k.rotation.x + (1.2 + tempo) * delta, TAU)


## Alles, was am Zustand der Waffe hängt (naeher = wie weit die Teile ihrem Ziel in diesem Bild folgen).
func _stellen(naeher: float) -> void:
	var zurueck := _waffe._pump if _waffe else 0.0
	var bau := _bau(kennung, ausbau)
	for e in _pump:
		(e.knoten as Node3D).position.x = (e.ort as Vector3).x - float(bau.get("pump", 0.3)) * sin(zurueck * PI)
	var atem := 0.5 + 0.5 * sin(_zeit * 1.7)
	for k in _balg:
		k.scale.y = 1.0 - 0.45 * ease(_stoss, 0.6) - 0.1 * atem
	for e in _stossteile:
		(e.knoten as Node3D).position.x = (e.ort as Vector3).x - 0.07 * _stoss
	var schritte := maxi(Endbilder.schritte(String((Endbilder.WAFFEN.get(kennung, {}) as Dictionary).get("sonder", ""))), 1)
	var ziel_winkel := TAU * (1.0 if geladen else float(takt) / schritte)
	_zeiger_winkel = lerp_angle(_zeiger_winkel, ziel_winkel, naeher)
	var tick := 0.035 * exp(-fposmod(_zeit, 1.0) * 9.0)   # die Uhr tickt jede Sekunde
	for k in _zeiger:
		k.rotation.z = _zeiger_winkel + tick
	_zug_weg = lerpf(_zug_weg, float(bau.get("zug", 0.1)) * posmod(takt, schritte), naeher)
	for e in _zug:
		(e.knoten as Node3D).position.x = (e.ort as Vector3).x - _zug_weg - float(bau.get("pump", 0.3)) * sin(zurueck * PI)
	var puls := pow(0.5 + 0.5 * sin(_zeit * 2.2), 4.0)   # Herzschlag statt gleichmäßigem Wabern
	var glimmen := schau.nachgluehen if schau else 0.0
	if _kristall:
		var aus := 0.0 if _aufbau >= 0.0 and _zuendung <= 0.0 else 1.0   # in der Show dunkel, bis er zündet
		_kristall.set_shader_parameter("kraft", aus * ((1.7 if geladen else 0.8) + 0.5 * puls))
		_kristall.set_shader_parameter("stoss", 0.9 * _stoss + 2.4 * _zuendung + 1.4 * glimmen)
	if _glut:
		_glut.emission_energy_multiplier = 2.6 * _hitze * _hitze + 1.5 * glimmen
	for e in _toene:
		var an: bool = int(e.nummer) == posmod(takt, schritte)
		e.kraft = lerpf(e.kraft, (1.5 + 0.4 * puls + 1.6 * _stoss) if an else 0.1, naeher)
		(e.stoff as ShaderMaterial).set_shader_parameter("kraft", e.kraft)
