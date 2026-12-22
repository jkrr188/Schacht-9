class_name Endbildschau
extends Node3D
## Das Spektakel eines Endbilds (waffen/endbild.gd): Leben im Leerlauf (Dampf aus Ventilen, Funken, Hitzeflimmern nach
## Dauerfeuer), ein eigenes Licht an der Waffe ab Ausbau 2 (Stufe VII), das Hände und Raum in der Farbe der Resonanz
## anstrahlt, ein eigener Schuss ab Ausbau 2 (Mündungsbild, Leuchtspur, Einschlag) und das Nachglühen nach einem
## Sonderschuss. Hängt als Kind am Endbild; alle Orte in STIL sind Modellmaße wie die Teile im glb.
## Zahlen und Regeln der Sonderschüsse stehen in Endbilder, ihre Wirkung in Sonderschuss: Hier ist nur Bild.

## Je Waffe:
##   licht: Ort der Lichtquelle (Kristall) · dampf: Ventile [Ort, Richtung] · funken: Ort, an dem heiße Teile sprühen ·
##   hitze: Ort über dem Lauf für das Flimmern · spur_alle: jede wievielte Kugel eine Leuchtspur zieht (0 = keine) ·
##   spur: Farbe der Spur ("" = Resonanz, gelb, warm, rot, mess, glut) · blitz: Mündungsbild (orgel, stern, bremse,
##   kompensator, laterne, naht, richter, schlund, lot, niet, wabe, brand, krone)
const STIL := {
	"pumpgun": {"licht": Vector3(2.16, 0.1, 0.0), "dampf": [[Vector3(-0.52, -0.22, -0.16), Vector3(-0.4, -0.2, -1.0)],
		[Vector3(2.2, 0.36, -0.2), Vector3(0.2, 1.0, -0.3)]], "funken": Vector3(3.05, 0.21, 0.0),
		"hitze": Vector3(2.9, 0.42, 0.0), "spur_alle": 0, "spur": "", "blitz": "orgel"},
	"maschinenpistole": {"licht": Vector3(0.74, -0.56, -0.42), "dampf": [[Vector3(1.5, 0.4, 0.0), Vector3(0.0, 1.0, -0.2)],
		[Vector3(0.74, -0.18, -0.42), Vector3(0.0, -0.3, -1.0)]], "funken": Vector3(2.3, 0.18, 0.0),
		"hitze": Vector3(2.1, 0.46, 0.0), "spur_alle": 1, "spur": "gelb", "blitz": "stern"},
	"sturmgewehr": {"licht": Vector3(1.5, 0.03, -0.27), "dampf": [[Vector3(3.08, 0.16, -0.17), Vector3(0.1, 0.2, -1.0)],
		[Vector3(3.18, 0.16, 0.17), Vector3(0.1, 0.2, 1.0)], [Vector3(0.3, 0.1, -0.3), Vector3(0.0, 0.3, -1.0)]],
		"funken": Vector3(3.3, 0.16, 0.0), "hitze": Vector3(2.6, 0.4, 0.0), "spur_alle": 3, "spur": "", "blitz": "bremse"},
	"dienstpistole": {"licht": Vector3(-0.17, -0.5, -0.3), "dampf": [[Vector3(1.2, 0.42, 0.0), Vector3(0.1, 1.0, 0.0)],
		[Vector3(1.0, 0.3, -0.16), Vector3(0.0, 0.3, -1.0)]], "funken": Vector3(1.44, 0.23, 0.0),
		"hitze": Vector3(1.1, 0.52, 0.0), "spur_alle": 3, "spur": "", "blitz": "kompensator"},
	"wachpistole": {"licht": Vector3(0.97, -0.27, 0.0), "dampf": [[Vector3(0.97, -0.06, 0.0), Vector3(0.0, 1.0, 0.0)],
		[Vector3(1.7, 0.32, 0.0), Vector3(0.2, 1.0, 0.0)]], "funken": Vector3(1.72, 0.22, 0.0),
		"hitze": Vector3(1.4, 0.44, 0.0), "spur_alle": 2, "spur": "warm", "blitz": "laterne"},
	"schnellfeuerpistole": {"licht": Vector3(1.6, 0.17, -0.25), "dampf": [[Vector3(1.6, 0.3, 0.0), Vector3(0.0, 1.0, 0.0)],
		[Vector3(1.55, 0.17, -0.14), Vector3(0.0, 0.2, -1.0)]], "funken": Vector3(1.95, 0.17, 0.0),
		"hitze": Vector3(1.65, 0.42, 0.0), "spur_alle": 2, "spur": "rot", "blitz": "naht"},
	"revolver": {"licht": Vector3(0.33, 0.155, -0.4), "dampf": [[Vector3(0.62, 0.3, -0.2), Vector3(0.0, 0.6, -1.0)],
		[Vector3(1.76, 0.37, 0.0), Vector3(0.2, 1.0, 0.0)]], "funken": Vector3(1.78, 0.2, 0.0),
		"hitze": Vector3(1.3, 0.5, 0.0), "spur_alle": 1, "spur": "", "blitz": "richter"},
	"doppelflinte": {"licht": Vector3(1.9, 0.19, -0.3), "dampf": [[Vector3(2.0, 0.34, 0.0), Vector3(0.2, 1.0, 0.0)],
		[Vector3(0.6, 0.3, -0.2), Vector3(0.0, 0.5, -1.0)]], "funken": Vector3(2.1, 0.19, 0.0),
		"hitze": Vector3(1.7, 0.48, 0.0), "spur_alle": 0, "spur": "", "blitz": "schlund"},
	"zerleger": {"licht": Vector3(2.3, 0.14, -0.35), "dampf": [[Vector3(0.6, 0.3, -0.45), Vector3(0.0, 1.0, -0.3)],
		[Vector3(2.3, 0.32, 0.0), Vector3(0.2, 1.0, 0.0)]], "funken": Vector3(2.43, 0.14, 0.0),
		"hitze": Vector3(1.8, 0.66, 0.0), "spur_alle": 1, "spur": "mess", "blitz": "lot"},
	"nietkanone": {"licht": Vector3(1.25, 0.12, -0.52), "dampf": [[Vector3(1.46, 0.52, -0.38), Vector3(0.0, 1.0, 0.0)],
		[Vector3(2.19, 0.44, 0.0), Vector3(0.2, 1.0, 0.0)]], "funken": Vector3(1.25, 0.1, -0.5),
		"hitze": Vector3(1.7, 0.8, 0.0), "spur_alle": 1, "spur": "glut", "blitz": "niet"},
	"wespe": {"licht": Vector3(1.45, -0.06, -0.32), "dampf": [[Vector3(0.1, 0.14, -0.3), Vector3(-0.3, 0.6, -1.0)],
		[Vector3(1.4, 0.24, 0.0), Vector3(0.0, 1.0, 0.0)]], "funken": Vector3(1.85, -0.06, 0.0),
		"hitze": Vector3(1.4, 0.36, 0.0), "spur_alle": 4, "spur": "", "blitz": "wabe"},
	"schlagwetter": {"licht": Vector3(2.62, -0.16, -0.2), "dampf": [[Vector3(0.86, -0.12, -0.4), Vector3(0.0, 0.4, -1.0)],
		[Vector3(2.2, 0.3, 0.0), Vector3(0.2, 1.0, 0.0)]], "funken": Vector3(2.6, 0.05, 0.0),
		"hitze": Vector3(2.2, 0.45, 0.0), "spur_alle": 0, "spur": "", "blitz": "brand"},
	"bohrkopf": {"licht": Vector3(1.3, 0.14, -0.55), "dampf": [[Vector3(1.17, 0.38, 0.0), Vector3(0.0, 1.0, 0.0)],
		[Vector3(1.9, 0.36, 0.0), Vector3(0.2, 1.0, 0.0)]], "funken": Vector3(2.4, 0.14, 0.0),
		"hitze": Vector3(1.8, 0.62, 0.0), "spur_alle": 0, "spur": "", "blitz": "krone"},
}
const GELB := Color(1.0, 0.78, 0.2)

var endbild: Endbild
var _stil: Dictionary = {}
var _licht: OmniLight3D
var _ventile: Array[CPUParticles3D] = []
var _funken: CPUParticles3D
var _flimmern: MeshInstance3D
var _flimmer_stoff: ShaderMaterial
var _naechster_dampf := 1.5
var _schuesse := 0
var nachgluehen := 0.0                 ## 0..1 nach einem Sonderschuss, klingt ab
var _blitz := 0.0                      ## Licht des letzten Schusses
var _war_besichtigt := false

static var _flimmer_shader: Shader
static var _dampf_stoff: StandardMaterial3D
static var _funken_stoff: StandardMaterial3D


func einrichten(e: Endbild) -> void:
	endbild = e
	_stil = STIL.get(e.kennung, {})
	if _stil.is_empty():
		return
	if e.ausbau >= 2:
		_licht = OmniLight3D.new()
		_licht.light_color = e.farbe
		_licht.shadow_enabled = false
		_licht.omni_attenuation = 1.6
		_licht.light_specular = 0.6
		_anker(_stil.licht).add_child(_licht)
	for v: Array in _stil.get("dampf", []):
		var p := _dampfer(v[1])
		_anker(v[0]).add_child(p)
		_ventile.append(p)
	_funken = _funkenspruehen()
	_anker(_stil.funken).add_child(_funken)
	_flimmern = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.3, 0.16)
	_flimmern.mesh = quad
	_flimmer_stoff = ShaderMaterial.new()
	_flimmer_stoff.shader = _flimmer()
	_flimmern.material_override = _flimmer_stoff
	_flimmern.layers = Waffe.EBENE_WAFFE
	_flimmern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flimmern.visible = false
	_anker(_stil.hitze).add_child(_flimmern)


## Ein Knoten am Modellort ohne die Skalierung des Modells: Lichtweite und Partikel bleiben in Metern.
func _anker(ort: Vector3) -> Node3D:
	var a := Node3D.new()
	a.position = ort
	var skala := endbild.transform.basis.get_scale()
	a.scale = Vector3(1.0 / maxf(skala.x, 0.001), 1.0 / maxf(skala.y, 0.001), 1.0 / maxf(skala.z, 0.001))
	add_child(a)
	return a


## Leben im Leerlauf und Licht; hitze 0..1 aus dem Endbild.
func leben(delta: float, zeit: float, hitze: float, besichtigt: bool) -> void:
	if _stil.is_empty():
		return
	nachgluehen = maxf(nachgluehen - delta * 0.6, 0.0)
	_blitz = maxf(_blitz - delta * 9.0, 0.0)
	# Licht: ab Ausbau 2 glimmt es, auf X strahlt es deutlich; Herzschlag statt Sinus, nach dem Sonderschuss hell
	if _licht:
		var schlag := pow(0.5 + 0.5 * sin(zeit * 2.2), 6.0)
		var grund := 0.35 if endbild.ausbau == 2 else 0.8
		_licht.omni_range = 1.4 if endbild.ausbau == 2 else 2.6
		_licht.light_energy = grund + 0.35 * schlag + 2.4 * nachgluehen + 3.0 * _blitz + (0.8 if besichtigt else 0.0) \
			+ (0.6 if endbild.geladen else 0.0)
		_licht.light_color = endbild.farbe.lerp(Color.WHITE, 0.15 + 0.3 * _blitz)
	# Dampf: ab und zu ein Stoß aus einem Ventil, nach Dauerfeuer öfter, beim Besichtigen aus allen
	_naechster_dampf -= delta * (1.0 + 4.0 * hitze)
	if besichtigt and not _war_besichtigt:
		dampfstoss(1.0)
	_war_besichtigt = besichtigt
	if _naechster_dampf <= 0.0 and not _ventile.is_empty():
		_naechster_dampf = randf_range(2.5, 5.0)
		var v := _ventile[randi() % _ventile.size()]
		v.amount = 6 + int(10 * hitze)
		v.restart()
	# Heiße Teile sprühen Funken, das Flimmern über dem Lauf zeigt die Hitze
	if _funken:
		_funken.emitting = hitze > 0.55 or nachgluehen > 0.6
	if _flimmern:
		_flimmern.visible = hitze > 0.08
		_flimmer_stoff.set_shader_parameter("staerke", clampf(hitze * 1.3, 0.0, 1.0))


## Dampf aus allen Ventilen (Nachladen, Aufstieg, Besichtigen).
func dampfstoss(staerke: float) -> void:
	for v in _ventile:
		v.amount = 8 + int(14 * staerke)
		v.restart()


## Ein Schuss ab Ausbau 2: Mündungsbild, Leuchtspur und Einschlag im Stil der Waffe.
func schuss(von: Vector3, bis: Vector3, achse: Vector3) -> void:
	if _stil.is_empty() or endbild.ausbau < 2 or not is_inside_tree():
		return
	_schuesse += 1
	_blitz = 1.0
	var welt := get_tree().current_scene
	if welt == null:
		return
	var farbe := endbild.farbe
	var heiss := farbe.lerp(Color(1.0, 0.85, 0.55), 0.45)
	# Maße in Modelleinheiten (die Waffe in der Hand ist klein): u = Meter je Einheit
	var u := endbild.global_basis.get_scale().x * (1.0 if endbild.ausbau >= 3 else 0.7)
	var quer := achse.cross(Vector3.UP).normalized()
	match String(_stil.blitz):
		"orgel":   # drei Töne: Flammenzungen und dicke Ringe laufen gestaffelt aus den Pfeifen
			for i in 3:
				Schussspur.ring(welt, von + achse * u * (0.3 + 0.7 * i), achse, u * (0.14 + 0.08 * i), farbe, 0.8,
					2.4 + 0.7 * i, 0.2 + 0.06 * i, 0.45)
			_zunge(welt, von, achse, 1.8 * u, 0.16 * u, heiss, 0.09)
			for s in [-1.0, 1.0]:
				_zunge(welt, von + quer * s * 0.12 * u, (achse + quer * s * 0.35).normalized(), 1.0 * u, 0.09 * u, farbe, 0.08)
			Effekte.funken(welt, von + achse * 0.4 * u, achse, 16)
		"stern":   # kurzer gelber Stern aus vier Zacken, die Läufe spucken Funken
			var hoch := quer.cross(achse).normalized()
			var dreh := randf() * TAU
			for k in 4:
				var r := quer * cos(dreh + k * TAU / 4.0) + hoch * sin(dreh + k * TAU / 4.0)
				_zunge(welt, von + achse * 0.1 * u, (r + achse * 0.4).normalized(), 0.45 * u, 0.05 * u, GELB, 0.05)
			_zunge(welt, von, achse, 0.9 * u, 0.1 * u, GELB.lerp(Color.WHITE, 0.4), 0.05)
			Schussspur.ring(welt, von + achse * 0.2 * u, achse, 0.1 * u, farbe, 0.6, 2.6, 0.08, 0.55)
			if _schuesse % 2 == 0:
				Effekte.funken(welt, von, achse, 6)
		"bremse":   # die Bremse bläst seitlich: zwei breite Flammenzungen quer zum Lauf, vorn ein Kegel
			for s in [-1.0, 1.0]:
				_zunge(welt, von - achse * 0.25 * u, (quer * s + achse * 0.25).normalized(), 0.9 * u, 0.12 * u, heiss, 0.07)
			_zunge(welt, von, achse, 1.0 * u, 0.11 * u, heiss, 0.06)
			Schussspur.ring(welt, von + achse * 0.25 * u, achse, 0.12 * u, farbe, 0.7, 2.4, 0.1, 0.55)
		"kompensator":   # die schrägen Schlitze blasen nach oben, vorn ein schmaler Kegel
			var hoch := quer.cross(achse).normalized()
			for i in 3:
				_zunge(welt, von - achse * (0.12 + 0.14 * i) * u, (hoch + achse * 0.3).normalized(), (0.5 - 0.08 * i) * u,
					0.05 * u, heiss, 0.05)
			_zunge(welt, von, achse, 0.8 * u, 0.08 * u, heiss, 0.05)
			Schussspur.ring(welt, von + achse * 0.15 * u, achse, 0.08 * u, farbe, 0.6, 2.6, 0.08, 0.5)
		"laterne":   # breiter, warmer Fächer wie aus einer aufgerissenen Laterne
			var hoch := quer.cross(achse).normalized()
			for k in 6:
				var a := TAU * k / 6.0
				var r := quer * cos(a) + hoch * sin(a)
				_zunge(welt, von, (achse + r * 0.45).normalized(), 0.6 * u, 0.06 * u, Sonderschuss.LATERNE, 0.07)
			_zunge(welt, von, achse, 1.1 * u, 0.12 * u, Sonderschuss.LATERNE.lerp(Color.WHITE, 0.3), 0.06)
			Schussspur.ring(welt, von + achse * 0.3 * u, achse, 0.16 * u, Sonderschuss.LATERNE, 0.7, 2.2, 0.14, 0.5)
		"naht":   # Nadelstiche: lange, dünne Stiche aus beiden Läufen, dazwischen ein roter Faden
			var laeufe: Array[Vector3] = [von]
			if endbild.ausbau >= 3:
				laeufe.append(von + quer * 0.15 * u * (1.0 if _schuesse % 2 == 0 else -1.0))
			for l: Vector3 in laeufe:
				_zunge(welt, l, achse, 1.3 * u, 0.035 * u, heiss, 0.04)
			Schussspur.ring(welt, von + achse * 0.1 * u, achse, 0.06 * u, Sonderschuss.FADEN, 0.6, 3.0, 0.06, 0.5)
			if _schuesse % 4 == 0:
				Effekte.funken(welt, von, achse, 4)
		"richter":   # Urteil: der Spalt der Trommel spuckt seitlich, vorn ein schwerer Kegel und zwei Ringe
			var spalt := von - achse * 1.16 * u
			for s in [-1.0, 1.0]:
				_zunge(welt, spalt, (quer * s + achse * 0.1).normalized(), 0.45 * u, 0.06 * u, heiss, 0.06)
			_zunge(welt, von, achse, 1.5 * u, 0.17 * u, heiss, 0.08)
			for i in 2:
				Schussspur.ring(welt, von + achse * (0.25 + 0.5 * i) * u, achse, (0.14 + 0.06 * i) * u, farbe, 0.8, 2.2, 0.14,
					0.5)
			Effekte.funken(welt, von + achse * 0.2 * u, achse, 10)
		"schlund":   # zwei Kehlen: zwei dicke, kurze Flammen nebeneinander, dazwischen Glut
			for s in [-1.0, 1.0]:
				_zunge(welt, von + quer * s * 0.13 * u, (achse + quer * s * 0.12).normalized(), 1.4 * u, 0.15 * u, heiss, 0.09)
			Schussspur.ring(welt, von + achse * 0.35 * u, achse, 0.22 * u, farbe, 0.8, 2.6, 0.16, 0.5)
			Effekte.funken(welt, von + achse * 0.3 * u, achse, 14)
		"lot":   # vermessen: ein gerader, dünner Lichtstrich, ein eckiger Ring wie ein Fadenkreuz
			_zunge(welt, von, achse, 2.0 * u, 0.03 * u, Sonderschuss.MESSLICHT.lerp(Color.WHITE, 0.4), 0.06)
			var hoch := quer.cross(achse).normalized()
			for r: Vector3 in [quer, -quer, hoch, -hoch]:
				_zunge(welt, von + achse * 0.3 * u + r * 0.08 * u, r, 0.22 * u, 0.02 * u, Sonderschuss.MESSLICHT, 0.05)
			Schussspur.ring(welt, von + achse * 0.25 * u, achse, 0.1 * u, Sonderschuss.MESSLICHT, 0.6, 2.4, 0.12, 0.5)
		"niet":   # der Kopf stößt: kurzer, heißer Kegel, Funken wie vom Amboss
			_zunge(welt, von, achse, 0.9 * u, 0.16 * u, Sonderschuss.NIETGLUT.lerp(Color.WHITE, 0.3), 0.06)
			Schussspur.ring(welt, von + achse * 0.15 * u, achse, 0.16 * u, Sonderschuss.NIETGLUT, 0.7, 2.0, 0.1, 0.5)
			Effekte.funken(welt, von, achse, 8)
		"wabe":   # sechs kurze Stacheln im Kreis, wie eine Wabe, die aufspringt
			var hoch := quer.cross(achse).normalized()
			for k in 6:
				var a := TAU * k / 6.0 + float(_schuesse) * 0.5
				var r := quer * cos(a) + hoch * sin(a)
				_zunge(welt, von + achse * 0.1 * u, (r + achse * 0.6).normalized(), 0.3 * u, 0.035 * u, GELB, 0.04)
			_zunge(welt, von, achse, 0.6 * u, 0.07 * u, GELB.lerp(Color.WHITE, 0.4), 0.04)
		"brand":   # breite, wogende Flamme, innen die blaue Zündflamme
			for k in 3:
				var seit := quer * randf_range(-0.25, 0.25) + Vector3.UP * randf_range(-0.1, 0.2)
				_zunge(welt, von + achse * 0.2 * u * k, (achse + seit).normalized(), (1.6 - 0.3 * k) * u, (0.2 - 0.04 * k) * u,
					heiss, 0.12)
			_zunge(welt, von, achse, 0.7 * u, 0.06 * u, Color(0.35, 0.55, 1.0), 0.08)
			Effekte.funken(welt, von + achse * 0.5 * u, achse, 6)
		"krone":   # die Kronen schleudern einen Funkenkranz, ein schwerer Ring läuft voraus
			var hoch := quer.cross(achse).normalized()
			for k in 8:
				var a := TAU * k / 8.0
				var r := quer * cos(a) + hoch * sin(a)
				_zunge(welt, von - achse * 0.3 * u + r * 0.25 * u, (r + achse * 0.4).normalized(), 0.45 * u, 0.04 * u, heiss, 0.06)
			Schussspur.ring(welt, von + achse * 0.3 * u, achse, 0.2 * u, farbe, 0.7, 2.6, 0.16, 0.5)
			Effekte.funken(welt, von, achse, 12)
	var gross := 1.0 if endbild.ausbau >= 3 else 0.7
	Effekte.lichtblitz(welt, von + achse * 0.1, farbe.lerp(Color.WHITE, 0.25), 3.5 * gross, 4.5, 0.08)
	var alle := int(_stil.spur_alle)
	if alle > 0 and _schuesse % alle == 0 and von.distance_to(bis) > 1.0:
		var spurfarbe: Color = {"gelb": GELB, "warm": Sonderschuss.LATERNE, "rot": Sonderschuss.FADEN, "mess": Sonderschuss.MESSLICHT,
			"glut": Sonderschuss.NIETGLUT}.get(String(_stil.spur), farbe)
		Schussspur.spur(welt, [von + achse * 0.6, bis], 0.016 * gross, Wirkung._leucht(spurfarbe.lerp(Color.WHITE, 0.3), 0.9),
			0.07)
	# Einschlag in der Farbe der Waffe (Schrot nur einmal je Ladung)
	if von.distance_to(bis) < 58.0 and (_schuesse % 3 == 0 or alle != 1):
		Effekte.lichtblitz(welt, bis - achse * 0.3, farbe, 1.6 * gross, 2.5, 0.18)


## Flammenzunge: ein leuchtender Kegel aus zwei Rohren (dick innen, dünn außen), verblasst in dauer.
func _zunge(welt: Node, von: Vector3, richtung: Vector3, laenge: float, dicke: float, farbe: Color, dauer: float) -> void:
	Schussspur.spur(welt, [von, von + richtung * laenge * 0.55], dicke, Wirkung._leucht(farbe.lerp(Color.WHITE, 0.35), 1.0), dauer)
	Schussspur.spur(welt, [von + richtung * laenge * 0.3, von + richtung * laenge], dicke * 0.45, Wirkung._leucht(farbe, 0.85),
		dauer * 1.3)


## Sonderschuss auf X: Bild bebt, Licht blitzt, die Waffe glüht nach.
func wow(staerke: float) -> void:
	nachgluehen = 1.0
	_blitz = 1.0
	dampfstoss(staerke)
	if _funken:
		_funken.restart()
		_funken.emitting = true


## Ventil: kleine Würfel Dampf, steigen auf und vergehen.
func _dampfer(richtung: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.55
	p.amount = 10
	p.lifetime = 0.9
	p.local_coords = false
	if _dampf_stoff == null:
		_dampf_stoff = StandardMaterial3D.new()
		_dampf_stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_dampf_stoff.vertex_color_use_as_albedo = true
		_dampf_stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_dampf_stoff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var netz := QuadMesh.new()
	netz.size = Vector2(0.03, 0.03)
	netz.material = _dampf_stoff
	p.mesh = netz
	p.direction = richtung.normalized()
	p.spread = 18.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.6
	p.gravity = Vector3(0, 0.35, 0)
	p.damping_min = 0.6
	p.damping_max = 1.0
	var farben := Gradient.new()
	farben.set_color(0, Color(0.95, 0.95, 0.95, 0.55))
	farben.set_color(1, Color(0.8, 0.82, 0.85, 0.0))
	p.color_ramp = farben
	var kurve := Curve.new()
	kurve.max_value = 3.0
	kurve.add_point(Vector2(0, 0.8))
	kurve.add_point(Vector2(1, 3.0))
	p.scale_amount_curve = kurve
	p.layers = Waffe.EBENE_WAFFE
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Funken aus heißen Teilen: winzige glühende Würfel, fallen.
func _funkenspruehen() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 12
	p.lifetime = 0.45
	p.local_coords = false
	if _funken_stoff == null:
		_funken_stoff = StandardMaterial3D.new()
		_funken_stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_funken_stoff.albedo_color = Color(1.0, 0.72, 0.3)
	var netz := BoxMesh.new()
	netz.size = Vector3.ONE * 0.007
	netz.material = _funken_stoff
	p.mesh = netz
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, -6.0, 0)
	p.layers = Waffe.EBENE_WAFFE
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Hitzeflimmern: verzieht das Bild hinter einer Fläche, die immer zur Kamera zeigt.
static func _flimmer() -> Shader:
	if _flimmer_shader == null:
		_flimmer_shader = Shader.new()
		_flimmer_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D bild : hint_screen_texture, filter_linear_mipmap;
uniform float staerke = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float t = TIME;
	float rand = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x) * smoothstep(1.0, 0.55, UV.y) * smoothstep(0.0, 0.25, UV.y);
	float welle = sin(UV.y * 38.0 + t * 11.0 + sin(UV.x * 14.0 + t * 3.0) * 1.6) + 0.6 * sin(UV.y * 21.0 + t * 7.0 + UV.x * 9.0);
	vec2 versatz = vec2(welle * 0.0025, welle * 0.004) * staerke * rand;
	ALBEDO = texture(bild, SCREEN_UV + versatz).rgb;
	ALPHA = rand * staerke;
}
"""
	return _flimmer_shader
