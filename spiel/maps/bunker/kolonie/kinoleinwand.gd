class_name Kinoleinwand
extends Node3D
## Leinwand der Glückauf-Lichtspiele: Ein alter Film läuft in Schleife (Vorspann mit Countdown 9 bis 1, dann der Titel
## von Schacht 09), mit Filmkorn, Kratzern und Flackern. Das Licht des Projektors flackert mit. Schläft mit dem Raum.

const SCHLEIFE := 15.0
const TITEL := ["SCHACHT 09", "ZECHENKOLONIE", "GLÜCK AUF"]
## Programm je Mk (Wandel): Akt II die Spätvorstellung, ab Akt III die letzte.
const TITEL_MK := [TITEL, ["SPÄTVORSTELLUNG", "DIE SCHICHT HÄLT", "GLÜCK AUF"], ["LETZTE VORSTELLUNG", "ES WÄCHST", "GLÜCK AB"]]

const BILD := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float zeit = 0.0;
uniform float vorspann = 1.0;
uniform float hell = 1.0;
float zufall(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float bild_nr = floor(zeit * 18.0);
	float korn = zufall(uv * vec2(320.0, 150.0) + bild_nr) * 0.2;
	float flackern = 0.84 + 0.16 * zufall(vec2(bild_nr, 3.0));
	vec2 p = (uv - 0.5) * vec2(2.22, 1.0);
	float r = length(p);
	float winkel = atan(p.x, -p.y) / 6.28318 + 0.5;
	float sweep = step(winkel, fract(zeit)) * step(r, 0.42);
	float ringe = smoothstep(0.014, 0.0, abs(r - 0.42)) + smoothstep(0.012, 0.0, abs(r - 0.31));
	float kreuz = (smoothstep(0.007, 0.0, abs(p.x)) + smoothstep(0.007, 0.0, abs(p.y))) * step(r, 0.5);
	float leader = 0.5 + 0.22 * sweep + 0.38 * (ringe + kreuz);
	float titel = 0.32 + 0.08 * sin(uv.y * 40.0 + zeit * 2.0) * 0.2;
	float grund = mix(titel, leader, vorspann);
	float kratzer = step(0.9965, zufall(vec2(floor(uv.x * 260.0), bild_nr))) * 0.6;
	float fussel = step(0.9992, zufall(floor(uv * vec2(90.0, 40.0)) + bild_nr * 7.0)) * -0.5;
	float rand_dunkel = smoothstep(1.25, 0.35, length((uv - 0.5) * vec2(1.5, 1.25)));
	float wert = (grund + kratzer + fussel - korn) * flackern * rand_dunkel * hell;
	ALBEDO = vec3(wert) * vec3(1.0, 0.93, 0.8);
}
"""

var stoff: ShaderMaterial
var schrift: Label3D
var licht: Light3D           ## Kegel des Projektors (flackert mit)
var schein: Light3D          ## Widerschein vor der Leinwand
var _zeit := 0.0
var _grund_licht := 0.0
var _grund_schein := 0.0
var titel: Array = TITEL
var _masz := 1.0           ## Schilder.gestalten setzt die Schriftgröße um: Maßstab für pixel_size


## Leinwand bauen: breite × hoehe Meter, Blick nach normale (Mitte = Position des Knotens), Render-Ebene ebene.
func bauen(breite: float, hoehe: float, ebene: int) -> Kinoleinwand:
	var netz := QuadMesh.new()
	netz.size = Vector2(breite, hoehe)
	stoff = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = BILD
	stoff.shader = shader
	var mi := MeshInstance3D.new()
	mi.mesh = netz
	mi.material_override = stoff
	mi.layers = ebene
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	schrift = Label3D.new()
	schrift.font_size = 96
	schrift.pixel_size = 0.016
	schrift.position = Vector3(0, 0, 0.02)
	schrift.layers = ebene
	schrift.shaded = false
	schrift.double_sided = false
	schrift.outline_size = 0
	Schilder.gestalten(schrift, "druck", Color(0.1, 0.09, 0.08, 0.92))
	_masz = schrift.pixel_size / 0.016
	add_child(schrift)
	return self


## Programm des Akts (Wandel.gewandelt).
func titel_fuer(akt: int) -> void:
	titel = TITEL_MK[Akte.mk(akt) - 1]


func _ready() -> void:
	if licht:
		_grund_licht = licht.light_energy
	if schein:
		_grund_schein = schein.light_energy


func _process(delta: float) -> void:
	_zeit = fposmod(_zeit + delta, SCHLEIFE)
	var vorspann := _zeit < 9.0
	stoff.set_shader_parameter("zeit", _zeit)
	stoff.set_shader_parameter("vorspann", 1.0 if vorspann else 0.0)
	if vorspann:
		schrift.text = str(9 - int(_zeit))
		schrift.pixel_size = 0.03 * _masz
		schrift.modulate = Color(0.08, 0.07, 0.06, 0.95)
	else:
		var i := clampi(int((_zeit - 9.0) / 2.0), 0, titel.size() - 1)
		schrift.text = titel[i]
		schrift.pixel_size = 0.011 * _masz
		schrift.modulate = Color(0.95, 0.9, 0.78, 0.9)
	var bild_nr := int(_zeit * 18.0)
	var f := 0.8 + 0.2 * fposmod(sin(float(bild_nr) * 12.9898) * 43758.5453, 1.0)
	if licht:
		licht.light_energy = _grund_licht * f
	if schein:
		schein.light_energy = _grund_schein * f
