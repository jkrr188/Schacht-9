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
##   zeiger    dreht sich um die Querachse z nach dem Takt der Waffe (Stempeluhr: STEMPEL_TREFFER Schritte je Umlauf)
##   zug       rastet längs x je Takt eine Stufe weiter (Registerzug)
##   ton0 …    leuchtet, wenn der Takt der Waffe diese Zahl hat (Register der Schrotorgel)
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
var _pump: Array[Dictionary] = []        ## {knoten, ort}
var _balg: Array[Node3D] = []
var _stossteile: Array[Dictionary] = []  ## {knoten, ort}
var _zeiger: Array[Node3D] = []
var _zug: Array[Dictionary] = []
var _toene: Array[Dictionary] = []       ## {nummer, stoff}
var _kristall: StandardMaterial3D
var _glut: StandardMaterial3D
var _zeiger_winkel := 0.0
var _zug_weg := 0.0
var _winkel := 0.0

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
	if bau.get("magazin_weg", false) and Halterungen.hat(waffe):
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
	_kristall = StandardMaterial3D.new()
	_kristall.albedo_color = farbe.lerp(Color.WHITE, 0.25)
	_kristall.roughness = 0.12
	_kristall.metallic_specular = 0.9
	_kristall.emission_enabled = true
	_kristall.emission = farbe
	_kristall.emission_energy_multiplier = 1.4
	_kristall.rim_enabled = true
	_kristall.rim = 0.6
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
				stoff = _kristall.duplicate()
				_toene.append({"nummer": ton, "stoff": stoff})
			netz.set_surface_override_material(i, stoff)
		match art:
			"dreh": _dreh.append(netz)
			"lauf": _lauf.append(netz)
			"pump": _pump.append({"knoten": netz, "ort": netz.position})
			"balg": _balg.append(netz)
			"stoss": _stossteile.append({"knoten": netz, "ort": netz.position})
			"zeiger": _zeiger.append(netz)
			"zug": _zug.append({"knoten": netz, "ort": netz.position})
	_stellen(1.0)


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
	_stoss = maxf(_stoss - delta * 5.0, 0.0)
	_hitze = maxf(_hitze - delta * 0.22, 0.0)
	_stellen(1.0 - exp(-delta * 14.0))
	var tempo := maxf(drall, _stoss * 0.5) * 34.0
	_winkel = fposmod(_winkel + tempo * delta, TAU)
	for k in _dreh:
		k.rotation.x = _winkel
	for k in _lauf:
		k.rotation.x = fposmod(k.rotation.x + (1.2 + tempo) * delta, TAU)


## Alles, was am Zustand der Waffe hängt (naeher = wie weit die Teile ihrem Ziel in diesem Bild folgen).
func _stellen(naeher: float) -> void:
	var zurueck := _waffe._pump if _waffe else 0.0
	var bau := _bau(kennung, ausbau)
	for e in _pump:
		(e.knoten as Node3D).position.x = (e.ort as Vector3).x - float(bau.get("pump", 0.3)) * sin(zurueck * PI)
	for k in _balg:
		k.scale.y = 1.0 - 0.45 * ease(_stoss, 0.6)
	for e in _stossteile:
		(e.knoten as Node3D).position.x = (e.ort as Vector3).x - 0.07 * _stoss
	var schritte := Endbilder.REGISTER.size() if not _zug.is_empty() else Endbilder.STEMPEL_TREFFER
	var ziel_winkel := TAU * (1.0 if geladen else float(takt) / Endbilder.STEMPEL_TREFFER)
	_zeiger_winkel = lerp_angle(_zeiger_winkel, ziel_winkel, naeher)
	for k in _zeiger:
		k.rotation.z = _zeiger_winkel
	_zug_weg = lerpf(_zug_weg, float(bau.get("zug", 0.1)) * posmod(takt, schritte), naeher)
	for e in _zug:
		(e.knoten as Node3D).position.x = (e.ort as Vector3).x - _zug_weg - float(bau.get("pump", 0.3)) * sin(zurueck * PI)
	var puls := 0.5 + 0.5 * sin(_zeit * 2.4)
	if _kristall:
		_kristall.emission_energy_multiplier = (2.6 if geladen else 1.1) + 0.5 * puls + 2.2 * _stoss
	if _glut:
		_glut.emission_energy_multiplier = 2.6 * _hitze * _hitze
	for e in _toene:
		var an: bool = int(e.nummer) == posmod(takt, schritte)
		var s := e.stoff as StandardMaterial3D
		s.emission_energy_multiplier = lerpf(s.emission_energy_multiplier, (2.4 + 0.5 * puls + 2.5 * _stoss) if an else 0.12, naeher)
