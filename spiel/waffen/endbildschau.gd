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
##   spur: Farbe der Spur ("" = Resonanz, gelb, warm, rot, glut) · blitz: Mündungsbild (Muendungsfeuer.stil_von: orgel,
##   stern, bremse, kompensator, laterne, naht, richter, schlund, lot, niet, wabe, brand, krone)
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
		"hitze": Vector3(1.8, 0.66, 0.0), "spur_alle": 0, "spur": "", "blitz": "lot"},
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
		_licht.light_cull_mask &= ~Waffe.EBENE_WAFFE   # strahlt den Raum an; die Waffe selbst läge zu dicht dran und brennte aus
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


## Ein Schuss ab Ausbau 2: Das Mündungsbild selbst brennt in Muendungsfeuer (Stil „blitz“), hier kommen dazu, was in der Welt bleibt:
## die Leuchtspur, verdampfende Resonanz vor dem Lauf und was der Stil sonst hinterlässt.
func schuss(von: Vector3, bis: Vector3, achse: Vector3) -> void:
	if _stil.is_empty() or endbild.ausbau < 2 or not is_inside_tree():
		return
	_schuesse += 1
	_blitz = 1.0
	var welt := get_tree().current_scene
	if welt == null:
		return
	var gross := endbild.ausbau >= 3
	var farbe := endbild.farbe
	var stil := String(_stil.blitz)
	if stil == "brand" and _schuesse % 2 == 1:   # die Walze aus brennendem Gas rollt weiter, wenn der Blitz schon aus ist
		Effektwerk.feuer(welt, von + achse * 0.35, {"menge": 3 if gross else 2, "dauer": 0.42, "tempo": Vector2(3.0, 5.5), "richtung": achse, "streu": 9.0,
			"bremse": 5.0, "gross": Vector2(0.16, 0.28), "kraft": 1.3, "von": 0.1, "bis": 0.8, "weich": 0.15})
	if stil == "lot":   # Messstrahl: steht einen Lidschlag lang bis zum Ziel
		Effektwerk.strahl(welt, [von, bis], {"farbe": Sonderschuss.MESSLICHT, "breite": 0.012 if gross else 0.008, "kern": 0.16, "kraft": 4.0, "hof": 0.35,
			"dauer": 0.16, "unruhe": 0.8, "korn": 2.0})
	# was von der Resonanz übrig bleibt, verdampft als feiner Schleier vor dem Lauf
	if gross and _schuesse % maxi(Schussspur.takt(endbild.feuerrate()) * 2, 1) == 1 or gross and endbild.feuerrate() < 5.0:
		Effektwerk.schleier(welt, von + achse * 0.12, {"menge": 3, "dauer": 0.55, "farbe": farbe, "kraft": 0.7, "deckung": 0.34, "tempo": Vector2(0.4, 1.6),
			"richtung": achse, "streu": 24.0, "bremse": 2.5, "gross": Vector2(0.07, 0.13), "schwer": -0.5, "weich": 0.1})
	var alle := int(_stil.spur_alle)
	if alle > 0 and _schuesse % alle == 0 and von.distance_to(bis) > 1.0 and stil != "lot":
		_leuchtspur(welt, von, bis, {"gelb": GELB, "warm": Sonderschuss.LATERNE, "rot": Sonderschuss.FADEN, "glut": Sonderschuss.NIETGLUT}.get(
			String(_stil.spur), farbe), gross)


## Leuchtspurgeschoss: ein kurzes glühendes Stück, das bis zum Treffer fliegt.
func _leuchtspur(welt: Node, von: Vector3, bis: Vector3, farbe: Color, gross: bool) -> void:
	var weit := von.distance_to(bis)
	var schwer := String(_stil.blitz) in ["niet", "richter"]
	Effektwerk.strahl(welt, [von.lerp(bis, minf(0.4 / weit, 0.3)), bis], {"farbe": farbe, "kernfarbe": farbe.lerp(Color(1.0, 0.9, 0.7), 0.6),
		"breite": (0.028 if schwer else 0.016) * (1.0 if gross else 0.75), "kern": 0.2, "kraft": 6.0, "hof": 0.5, "unruhe": 0.3,
		"stueck": clampf(1.6 / weit, 0.08, 0.6), "flug": clampf(weit / 220.0, 0.02, 0.12), "dauer": 0.02})


## Sonderschuss auf X: Bild bebt, Licht blitzt, die Waffe glüht nach.
func wow(staerke: float) -> void:
	nachgluehen = 1.0
	_blitz = 1.0
	dampfstoss(staerke)
	if _funken:
		_funken.restart()
		_funken.emitting = true


## Ventil: ein dünner Strahl Dampf, der sich aufbläht und vom Licht der Umgebung lebt.
func _dampfer(richtung: Vector3) -> CPUParticles3D:
	var w := Effektwerk.dunstwerte({"menge": 10, "dauer": 1.0, "stoss": 0.55, "richtung": richtung.normalized(), "streu": 12.0, "tempo": Vector2(0.35, 0.8),
		"schwer": -0.35, "bremse": 0.9, "gross": Vector2(0.03, 0.06), "farbe": Color(0.5, 0.52, 0.54), "deckung": 0.3, "weich": 0.03,
		"nah": Vector2(0.06, 0.2), "groesse": Effektwerk.kurve([Vector2(0, 0.15), Vector2(0.2, 0.45), Vector2(1, 1.0)])})
	var p := Effektwerk.quelle(w.netz, w)
	p.layers = Waffe.EBENE_WAFFE
	return p


## Funken aus heißen Teilen: glühende Striche, die fallen und auskühlen.
func _funkenspruehen() -> CPUParticles3D:
	var w := Effektwerk.funkenwerte({"menge": 12, "dauer": 0.45, "fort": 1.0, "richtung": Vector3.UP, "streu": 70.0, "tempo": Vector2(0.4, 1.3), "schwer": 6.0,
		"laenge": 0.02, "dicke": 0.002})
	var p := Effektwerk.quelle(w.netz, w)
	p.layers = Waffe.EBENE_WAFFE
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
