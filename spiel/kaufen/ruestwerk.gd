class_name Ruestwerk
extends Node3D
## Das Rüstwerk in der Grubenwehr (Zeche): die Schmiede für Waffenstufe IV bis X der Waffenleiter (magie/waffenleiter.gd).
## Auf dem runden Sockel stehen sechs Werkzeugarme um den Kristallbrunnen, darüber hängt an der Krone der Kreisel aus drei
## Ringen, in dem die Waffe schwebt. Man legt die Waffe an der Ablage ab (Ruestkauf), dann läuft die Show (DAUER):
##   1. Einzug: die Waffe schwebt in den Kreisel, die Ringe laufen an, an der Schmelze wird abgestochen: flüssiger Kristall
##      läuft durch die Bodenrinne auf den Sockel zu (Shader FLUSS, gemessen in Metern Weg).
##   2. Arbeit: der Kreisel parkt (Ringe flach), die Arme fahren aus und arbeiten paarweise: schweißen und nieten, fräsen und
##      bohren, greifen und die Kristallnadel setzen. Sie schruppen dabei den alten Befall vom Stahl.
##   3. Schuss: die Arme klappen weg, der Kreisel rast, der Kristall erreicht den Brunnen und schießt in die Waffe: Der Befall bricht
##      wieder aus, weiter als vorher. Ab Stufe AB_DUNKEL bricht dabei kurz das Netz ein (Beleuchtung.spannung). Der Lärm lockt
##      Zombies an (Tarnung.laerm).
##   4. Ausgabe: die Waffe schwebt zurück zur Ablage, mit der neuen Stufe in der Hand.
## Der Ring nimmt eine Waffe nach der anderen (beschaeftigt). Schläft der Bereich mitten in der Show ein, kommt die bezahlte
## Waffe sofort fertig zurück. Modelle aus blender/bunker/ruestwerk.py (dieselben Maße), Klänge in klang/ruestklang.gd.

signal fertig(waffe: Waffe)

const SOCKEL_R := 1.95
const SOCKEL_H := 0.3
const ARM_R := 1.3
const SCHULTER := 0.8
const OBERARM := 0.95
const UNTERARM := 0.72
const KOPF := 0.3                 ## Länge eines Werkzeugkopfs bis zur Spitze
const WAFFE_Y := 1.62
const BRUNNEN_Y := 0.66           ## Spitze des Dorns im Kristallbrunnen
const SPINDEL_Y := 2.5
const ABLAGE := Vector3(0, 0, 2.6)   ## Ablage vor dem Sockel (lokal)
const KOEPFE := ["schweiss", "fraese", "greifer", "niet", "bohrer", "nadel"]   ## Arm 0 bis 5; gegenüberliegende arbeiten zusammen
const RUHE := Vector2(-0.3, 2.45)      ## Winkel eines Arms in Ruhe (Schulter, Ellbogen), gefaltet
const DAUER := 8.0
const ARBEIT := [1.9, 3.0, 4.1]        ## Beginn der drei Arbeitsgänge (je zwei Arme)
const ARBEIT_DAUER := 1.15
const SCHUSS := 6.7
const AUSGABE := 7.3
const AB_DUNKEL := 7                   ## ab dieser Stufe bricht beim Schuss das Netz ein
const DUNKEL_DAUER := 1.1
const LAERM := 34.0                    ## so weit hört man die Show
const RINNE_RAND := 1.9                ## bis hier zählt der Weg der Rinne am Boden, dahinter auf dem Sockel
const RINNE_R := 1.72
const RUHE_FARBE := Color(0.45, 0.9, 1.0)
const AB_STUFE := Waffenleiter.RUESTWERK_AB
const BLANK := 0.1                     ## so weit schruppen die Arme den Befall herunter (Befall: Uniform wuchs)

const FLUSS := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 mitte = vec3(0.0);
uniform vec2 richtung = vec2(-1.0, 0.0);
uniform float zulauf = 4.7;
uniform float kopf = -10.0;
uniform float ende = -20.0;
uniform float ruhe = 0.1;
uniform vec3 farbe : source_color = vec3(0.45, 0.9, 1.0);
varying vec3 welt;
void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = welt.xz - mitte.xz;
	float r = length(p);
	float s = zulauf - (r - 1.9);
	if (r < 1.9) {
		float w = acos(clamp(dot(p / max(r, 0.001), richtung), -1.0, 1.0));
		s = zulauf + 0.25 + w * 1.72 + max(0.0, 1.64 - r);
	}
	float da = smoothstep(kopf, kopf - 0.12, s) * smoothstep(ende - 0.3, ende, s);
	float front = exp(-max(kopf - s, 0.0) * 1.6);
	float welle = 0.8 + 0.2 * sin(s * 11.0 - TIME * 9.0);
	vec3 heiss = mix(farbe, vec3(1.0), 0.55 * front);
	ALBEDO = farbe * ruhe * (0.8 + 0.2 * sin(s * 3.0 + TIME * 1.3)) + heiss * da * welle * (1.5 + 2.6 * front);
}
"""

var kauf: Ruestkauf
var fluss: ShaderMaterial          ## flüssiger Kristall: auch für Bodenrinne und Schmelze (rinne_setzen)
var beschaeftigt := false
var bis_stufe := Waffenleiter.STUFEN ## Stellschraube: bis zu dieser Stufe baut das Rüstwerk (Akte der Kolonie)
var stufe_laeuft := 0
var schuesse := 0                  ## so oft hat der Brunnen geschossen (Tests)
var dunkel := 0                    ## so oft ist das Netz eingebrochen (Tests)
var strom_da: Callable             ## gibt true zurück, wenn Strom da ist; ungesetzt = immer
var gebaut := {}                   ## Kennung der Waffe → höchste Stufe, die hier gebaut wurde
var arme: Array[Dictionary] = []   ## {wurzel, ober, unter, kopf, art, ist: Vector2, soll: Vector2, arbeitet}
var _ebene := 1
var _ringe: Array[Node3D] = []
var _ring_tempo := Vector3.ZERO    ## Drehung der drei Ringe (rad/s)
var _parken := 0.0                 ## 1 = Ringe fahren in die Parklage
var _halter: Node3D
var _schwebe: Node3D
var _glut: ShaderMaterial
var _glut_kraft := 0.0
var _wuchs := 0.0                  ## Stand des Befalls auf der schwebenden Waffe
var _kern: StandardMaterial3D
var _kranz: StandardMaterial3D
var _ringlicht: StandardMaterial3D
var _spitze: StandardMaterial3D
var _anzeige: StandardMaterial3D
var _licht: OmniLight3D
var _arbeitslicht: OmniLight3D
var _schrift: Label3D
var _auftrag := {}
var _ablauf: Tween
var _zeit := 0.0
var _funken_takt := 0.0
var _weg := 0.0                    ## Länge der Rinne vom Abstich bis in den Brunnen


func _ready() -> void:
	set_process(false)


## Stellt das Rüstwerk auf: ort = Mitte des Sockels am Boden, grad = Drehung (0: Ablage nach +z, Zulauf der Schmelze
## von −x).
func aufstellen(bau: Bau, ort: Vector3, grad: float, konto: Konto, ebene := 1, maske := 0xFFFFF) -> void:
	_ebene = ebene
	position = ort
	rotation.y = deg_to_rad(grad)
	var b := Basis(Vector3.UP, rotation.y)
	fluss = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FLUSS
	fluss.shader = sh
	_kern = _leucht(RUHE_FARBE, 0.5)
	_kranz = _leucht(RUHE_FARBE, 0.5)
	_ringlicht = _leucht(RUHE_FARBE, 0.6)
	_spitze = _leucht(Color(0.8, 0.92, 1.0), 0.3)
	_anzeige = _leucht(Color(1.0, 0.55, 0.15), 0.5)
	rinne_setzen(ort + b * Vector3(-SOCKEL_R - 4.7, 0, 0))
	Requisit.stellen(bau, "ruestwerk_sockel", ort, grad, {"leucht-fluss": fluss, "leucht-kern": _kern}, false)
	Requisit.stellen(bau, "ruestwerk_krone", ort, grad, {"leucht-kranz": _kranz}, false)
	Requisit.stellen(bau, "ruestwerk_ablage", ort + b * ABLAGE, grad, {"leucht-anzeige": _anzeige}, false)
	# Kollision: der Sockel in acht Stücken (rund genug), die Ablage
	for i in 4:
		bau.kollision(Transform3D(b * Basis(Vector3.UP, i * PI / 4.0), ort + Vector3(0, SOCKEL_H / 2.0, 0)),
			Vector3(SOCKEL_R * 2.0, SOCKEL_H, SOCKEL_R * 0.83))
	bau.kollision(Transform3D(b, ort + b * (ABLAGE + Vector3(0, 0.5, 0))), Vector3(1.1, 1.0, 0.5))
	_kreisel_bauen()
	_arme_bauen()
	_halter = Node3D.new()
	_halter.position = Vector3(0, WAFFE_Y, 0)
	add_child(_halter)
	_licht = OmniLight3D.new()
	_licht.position = Vector3(0, 1.1, 0)
	_licht.light_color = RUHE_FARBE
	_licht.light_energy = 0.5
	_licht.omni_range = 5.0
	_licht.light_cull_mask = maske
	_licht.shadow_enabled = false
	Bau.ausblenden(_licht, 30.0)
	add_child(_licht)
	_arbeitslicht = OmniLight3D.new()
	_arbeitslicht.light_color = Color(0.75, 0.88, 1.0)
	_arbeitslicht.light_energy = 0.0
	_arbeitslicht.omni_range = 6.0
	_arbeitslicht.light_cull_mask = maske
	_arbeitslicht.shadow_enabled = false
	_arbeitslicht.position = Vector3(0, WAFFE_Y + 0.3, 0)
	add_child(_arbeitslicht)
	# Glimmschrift an der Ablage: nächste Stufe und Preis
	_schrift = Label3D.new()
	_schrift.font = Schilder.schrift("druck")
	_schrift.font_size = 40
	_schrift.pixel_size = 0.0011
	_schrift.outline_size = 0
	_schrift.modulate = Color(0.1, 0.04, 0.0)
	_schrift.position = ABLAGE + Vector3(-0.16, 0.826, 0.262)
	_schrift.rotation.x = deg_to_rad(-18.0)
	_schrift.double_sided = false
	_schrift.shaded = false
	_schrift.text = "IV – X"
	add_child(_schrift)
	kauf = Ruestkauf.new().fuer(self, konto)
	kauf.position = ABLAGE + Vector3(0, 1.0, 0)
	add_child(kauf)
	for n in find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).layers = ebene


## Wo der Abstich der Schmelze liegt (Welt): von dort läuft der Kristall gerade zum Sockel. Setzt die Maße des Shaders.
func rinne_setzen(quelle: Vector3) -> void:
	var zu := Vector2(quelle.x - position.x, quelle.z - position.z)
	var zulauf := maxf(zu.length() - RINNE_RAND, 0.0)
	_weg = zulauf + 0.25 + PI * RINNE_R + 1.2
	fluss.set_shader_parameter("mitte", position)
	fluss.set_shader_parameter("richtung", zu.normalized())
	fluss.set_shader_parameter("zulauf", zulauf)
	fluss.set_shader_parameter("farbe", RUHE_FARBE)
	_fluss(-10.0, -20.0)


func _fluss(kopf: float, ende: float) -> void:
	fluss.set_shader_parameter("kopf", kopf)
	fluss.set_shader_parameter("ende", ende)


static func _leucht(f: Color, energie: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.05, 0.06)
	m.emission_enabled = true
	m.emission = f
	m.emission_energy_multiplier = energie
	return m


## Kreisel: Ring a hängt an der Spindel und dreht um die Hochachse, b kippt in a um die Querachse, c dreht in b.
func _kreisel_bauen() -> void:
	var eltern: Node3D = self
	for i in 3:
		var ring := Node3D.new()
		ring.name = "Ring_%s" % "abc"[i]
		if i == 0:
			ring.position = Vector3(0, WAFFE_Y, 0)
		eltern.add_child(ring)
		var netz := Requisit.teil("ruestwerk_ring_" + "abc"[i], {"leucht-ring": _ringlicht}, _ebene)
		if netz:
			netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring.add_child(netz)
		_ringe.append(ring)
		eltern = ring
	_ringe[0].rotation.y = PI / 6.0
	_ringe[1].rotation.x = PI / 2.0


func _arme_bauen() -> void:
	for i in 6:
		var w := i * PI / 3.0
		var wurzel := Node3D.new()
		wurzel.name = "Arm_" + KOEPFE[i]
		wurzel.position = Vector3(ARM_R * cos(w), SCHULTER, -ARM_R * sin(w))
		wurzel.rotation.y = atan2(-wurzel.position.x, -wurzel.position.z)   # +z zeigt zur Mitte
		add_child(wurzel)
		var ober := Node3D.new()
		wurzel.add_child(ober)
		ober.add_child(Requisit.teil("ruestarm_oberarm", {}, _ebene))
		var unter := Node3D.new()
		unter.position = Vector3(0, OBERARM, 0)
		ober.add_child(unter)
		unter.add_child(Requisit.teil("ruestarm_unterarm", {}, _ebene))
		var kopf := Node3D.new()
		kopf.position = Vector3(0, UNTERARM, 0)
		unter.add_child(kopf)
		kopf.add_child(Requisit.teil("ruestkopf_" + KOEPFE[i], {"leucht-spitze": _spitze}, _ebene))
		var arm := {"wurzel": wurzel, "ober": ober, "unter": unter, "kopf": kopf, "art": KOEPFE[i], "ist": RUHE, "soll": RUHE, "arbeitet": false}
		arme.append(arm)
		_arm_stellen(arm)


func _arm_stellen(arm: Dictionary) -> void:
	var p: Vector2 = arm.ist
	(arm.ober as Node3D).rotation.x = p.x
	(arm.unter as Node3D).rotation.x = p.y


## Gelenkwinkel (Schulter, Ellbogen; 0 = senkrecht nach oben, positiv zur Mitte), damit die Werkzeugspitze d Meter vor
## der Schulter (zur Mitte hin) und h Meter über ihr steht. Der Ellbogen bleibt oben außen.
static func winkel(d: float, h: float) -> Vector2:
	var l2 := UNTERARM + KOPF
	var lang := clampf(sqrt(d * d + h * h), absf(OBERARM - l2) + 0.01, OBERARM + l2 - 0.01)
	var ellbogen := acos(clampf((lang * lang - OBERARM * OBERARM - l2 * l2) / (2.0 * OBERARM * l2), -1.0, 1.0))
	var schulter := atan2(d, h) - atan2(l2 * sin(ellbogen), OBERARM + l2 * cos(ellbogen))
	return Vector2(schulter, ellbogen)


## Wo die Werkzeugspitze eines Arms gerade steht (Welt).
func spitze(i: int) -> Vector3:
	return (arme[i].kopf as Node3D).global_transform * Vector3(0, KOPF, 0)


# --- Auftrag ---------------------------------------------------------------------------------------------------------

## Warum es gerade nicht geht ("" = geht).
func hindernis_fuer(w: Waffe) -> String:
	if not _strom():
		return "Kein Strom"
	if beschaeftigt:
		return "Das Rüstwerk arbeitet"
	if w == null:
		return "Keine Waffe in der Hand"
	if Waffe.SIEGEL.has(w.relikt):
		return "Relikte stimmt nur das Stimmwerk"
	if w.resonanz == "" or w.stufe < AB_STUFE - 1:
		return "Erst am Stimmwerk bis Stufe III stimmen"
	if w.stufe >= Waffenleiter.STUFEN:
		return "Schon höchste Stufe"
	if w.stufe >= bis_stufe:
		return "Mehr erst im nächsten Akt"
	if w.in_kammer:
		return "Liegt schon im Rüstwerk"
	return ""


func _strom() -> bool:
	if strom_da.is_valid():
		return strom_da.call()
	var b := get_tree().current_scene as Bunker if is_inside_tree() else null
	return b == null or b.licht == null or b.licht.strom


## Die Show. Die Waffe ist so lange weg; am Ende kommt sie mit der Stufe ziel der Waffenleiter zurück.
func aufladen(sp: Spieler, ziel: int) -> void:
	var w := sp.waffe if sp else null
	if hindernis_fuer(w) != "":
		return
	ziel = clampi(ziel, AB_STUFE, Waffenleiter.STUFEN)
	var farbe := Resonanz.farbe_von(w.resonanz)
	beschaeftigt = true
	stufe_laeuft = ziel
	w.in_kammer = true
	w.nachladen_abbrechen()
	_auftrag = {"waffe": weakref(w), "spieler": weakref(sp), "ziel": ziel, "farbe": farbe, "kennung": Arsenal.kennung(w.daten)}
	_schwebe_bauen(w, farbe)
	for stoff: StandardMaterial3D in [_kern, _kranz, _ringlicht]:
		stoff.emission = farbe
	fluss.set_shader_parameter("farbe", farbe)
	_licht.light_color = farbe
	_glut_kraft = 0.0
	_zeit = 0.0
	_parken = 0.0
	_ring_tempo = Vector3.ZERO
	set_process(true)
	_klang("kreisel", Vector3(0, WAFFE_Y, 0), 0.0)
	_klang("guss", Vector3(-SOCKEL_R - 2.5, 0.3, 0), -2.0)
	if is_inside_tree():
		Effekte.klang_bei(get_parent(), Klang.kaufen(), global_transform * ABLAGE + Vector3(0, 1.0, 0), -4.0)
		Tarnung.laerm(get_tree(), global_position, LAERM)
	if _ablauf:
		_ablauf.kill()
	var t := create_tween().set_parallel(true)
	t.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_ablauf = t
	# 1. Einzug: von der Ablage in den Kreisel, Ringe laufen an, Abstich
	_halter.position = ABLAGE + Vector3(0, 1.15, 0)
	_halter.scale = Vector3.ONE * 0.5
	_halter.rotation = Vector3.ZERO
	t.tween_property(_halter, "position", Vector3(0, WAFFE_Y, 0), 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_halter, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "_ring_tempo", Vector3(5.0, 3.4, -4.2), 0.9)
	t.tween_property(_ringlicht, "emission_energy_multiplier", 3.0, 0.8)
	t.tween_property(_kranz, "emission_energy_multiplier", 2.5, 1.0)
	t.tween_method(_guss, 0.0, 1.0, SCHUSS - 0.35).set_delay(0.35)
	# 2. Arbeit: Kreisel parkt, Arme fahren aus und arbeiten paarweise
	t.tween_property(self, "_ring_tempo", Vector3.ZERO, 0.4).set_delay(1.0)
	t.tween_property(self, "_parken", 1.0, 0.5).set_delay(1.2)
	t.tween_callback(_arme_bereit).set_delay(1.25)
	for gang in 3:
		t.tween_callback(_arbeiten.bind(gang, true)).set_delay(ARBEIT[gang])
		t.tween_callback(_arbeiten.bind(gang, false)).set_delay(ARBEIT[gang] + ARBEIT_DAUER)
	t.tween_property(_halter, "rotation:y", TAU, 3.6).set_delay(1.7).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "_glut_kraft", 1.0, 3.6).set_delay(1.9)
	t.tween_property(self, "_wuchs", BLANK, 3.2).set_delay(1.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(_licht, "light_energy", 3.0, 4.5).set_delay(1.0)
	# 3. Schuss: Arme weg, Kreisel rast, Kristall schießt aus dem Brunnen
	t.tween_callback(_arme_ruhe).set_delay(5.35)
	t.tween_property(self, "_parken", 0.0, 0.1).set_delay(5.7)
	t.tween_property(self, "_ring_tempo", Vector3(13.0, 9.0, -11.0), 0.9).set_delay(5.7)
	t.tween_property(_kern, "emission_energy_multiplier", 6.0, 0.7).set_delay(6.0)
	t.tween_callback(_schuss).set_delay(SCHUSS)
	# 4. Ausgabe
	t.tween_property(self, "_ring_tempo", Vector3(1.2, 0.0, 0.0), 0.9).set_delay(SCHUSS + 0.2)
	t.tween_callback(_ausgabe).set_delay(AUSGABE)
	t.tween_callback(_ende).set_delay(DAUER)
	t.tween_callback(_ruhe).set_delay(DAUER + 1.5)


## Schwebende Kopie der Waffe im Kreisel (wie in der Resonanzkammer), mit Glut.
func _schwebe_bauen(w: Waffe, farbe: Color) -> void:
	if _schwebe:
		_schwebe.queue_free()
	_schwebe = Waffe.modell_bauen(w.daten, w.relikt, Waffenleiter.effekt(maxi(w.stufe, 1)))
	var box := Bau.umriss(_schwebe)
	var s := 1.0
	if box.size.x > 0.0 and box.size.y > 0.0:
		s = minf(0.8 / box.size.x, 0.4 / box.size.y)
	_schwebe.scale = Vector3.ONE * s
	_schwebe.position = -box.get_center() * s
	_halter.add_child(_schwebe)
	for n in _schwebe.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).layers = _ebene
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glut = ResonanzOptik.glut_anlegen(_schwebe, w.resonanz, int(_auftrag.get("ziel", w.stufe)), s * 0.6)
	_wuchs = Befall.WUCHS_WAFFE[clampi(w.stufe, 1, Resonanz.GRADE)]


## Der Kristall läuft: anteil 0 = Abstich, 1 = im Brunnen angekommen.
func _guss(anteil: float) -> void:
	_fluss(anteil * (_weg + 0.3), -20.0)


func _arme_bereit() -> void:
	for i in arme.size():
		arme[i].soll = winkel(ARM_R - 0.72, WAFFE_Y + 0.55 - SCHULTER)
	_klang("arm", Vector3(0, 1.2, 0), -2.0)
	Effektwerk.rauch(get_parent(), global_position + Vector3(0, WAFFE_Y + 0.05, 0), {"fort": 3.4, "menge": 14, "dauer": 2.0, "tempo": Vector2(0.15, 0.4),
		"streu": 25.0, "gross": Vector2(0.14, 0.3), "farbe": Color(0.3, 0.32, 0.35), "deckung": 0.2, "radius": 0.2})


func _arme_ruhe() -> void:
	for arm in arme:
		arm.soll = RUHE
		arm.arbeitet = false
	_arbeitslicht.light_energy = 0.0
	_klang("arm", Vector3(0, 1.2, 0), -3.0, 0.85)


## Arbeitsgang gang (0 bis 2): Arm gang und sein Gegenüber fahren an die Waffe und arbeiten bzw. fahren zurück.
func _arbeiten(gang: int, an: bool) -> void:
	for i: int in [gang, gang + 3]:
		var arm := arme[i]
		arm.arbeitet = an
		arm.soll = winkel(ARM_R - (0.2 if i < 3 else 0.3), WAFFE_Y + 0.07 - SCHULTER) if an \
			else winkel(ARM_R - 0.72, WAFFE_Y + 0.55 - SCHULTER)
		if an:
			_klang(String(arm.art), Vector3(0, WAFFE_Y, 0), -1.0)
	if an and is_inside_tree():
		Tarnung.laerm(get_tree(), global_position, LAERM)


func _schuss() -> void:
	var farbe: Color = _auftrag.get("farbe", RUHE_FARBE)
	var ziel: int = _auftrag.get("ziel", AB_STUFE)
	var t := create_tween().set_parallel(true)
	t.tween_property(_kern, "emission_energy_multiplier", 0.5, 1.2).set_delay(0.2)
	t.tween_method(func(e: float): _fluss(_weg + 0.3, e), -1.0, _weg + 1.0, 1.6)
	schuesse += 1
	_glut_kraft = 1.9
	var neu: float = Befall.WUCHS_WAFFE[clampi(ziel, 1, Resonanz.GRADE)]
	var ausbruch := create_tween()   # bricht über das Ziel hinaus aus und setzt sich
	ausbruch.tween_property(self, "_wuchs", minf(neu + 0.16, 1.0), 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	ausbruch.tween_property(self, "_wuchs", neu, 0.5).set_trans(Tween.TRANS_SINE)
	_klang("schuss", Vector3(0, WAFFE_Y, 0), 3.0)
	if not is_inside_tree():
		return
	var welt := get_parent()
	var ort := global_position + Vector3(0, WAFFE_Y, 0)
	Effekte.lichtblitz(welt, ort, farbe.lerp(Color.WHITE, 0.5), 3.5 + 0.35 * ziel, 13.0, 0.7)
	_schuss_bild(welt, ort, farbe, ziel)
	Tarnung.laerm(get_tree(), global_position, LAERM * 1.3)
	var sp := (_auftrag.spieler as WeakRef).get_ref() as Spieler if _auftrag.has("spieler") else null
	if is_instance_valid(sp) and sp.global_position.distance_to(global_position) < 12.0:
		sp.erschuettern(0.5 + 0.06 * ziel)
	if ziel >= AB_DUNKEL:
		_netz_einbruch()


## Der Kristall schießt als Plasmasäule durch die Waffe, die Arme entladen sich in sie, dann drückt es alles nach außen.
func _schuss_bild(welt: Node, ort: Vector3, farbe: Color, ziel: int) -> void:
	var brunnen := global_position + Vector3(0, BRUNNEN_Y, 0)
	var wucht := 0.7 + 0.05 * ziel
	Effektwerk.strahl(welt, [brunnen, ort, global_position + Vector3(0, SPINDEL_Y, 0)], {"farbe": farbe, "breite": 0.2 * wucht, "kern": 0.13, "kraft": 5.0,
		"unruhe": 0.7, "lauf": 7.0, "halten": 0.3, "dauer": 0.55})
	for i in arme.size():
		Effektwerk.blitz(welt, spitze(i), ort + Vector3(randf_range(-0.25, 0.25), randf_range(-0.08, 0.08), 0).rotated(Vector3.UP, rotation.y),
			{"farbe": farbe, "breite": 0.08, "dauer": randf_range(0.3, 0.6)})
	Effektwerk.druckkugel(welt, ort, Vector2(0.2, 2.4 * wucht), {"farbe": farbe, "dauer": 0.35})
	Effektwerk.welle(welt, ort, Vector3.UP, Vector2(0.2, 3.4 * wucht), {"farbe": farbe, "kraft": 1.6, "dauer": 0.55, "brechung": 0.02})
	Effektwerk.scherben(welt, brunnen, {"farbe": farbe, "menge": int(9 + ziel), "tempo": Vector2(2.0, 5.5), "richtung": Vector3.UP, "streu": 34.0,
		"breit": 0.05, "dauer": 1.3, "glut": 2.0})
	Effektwerk.funken(welt, ort, {"farbe": farbe, "menge": 30 + 3 * ziel, "tempo": Vector2(2.5, 8.0), "dauer": 0.9, "laenge": 0.14})
	Effektwerk.funken(welt, brunnen, {"menge": 24, "tempo": Vector2(2.0, 6.0), "richtung": Vector3.UP, "streu": 40.0, "dauer": 0.8})
	Effektwerk.schleier(welt, ort, {"farbe": farbe, "menge": 7, "tempo": Vector2(0.3, 1.1), "dauer": 1.8, "gross": Vector2(0.35, 0.7), "deckung": 0.5})
	Effektwerk.rauch(welt, global_position + Vector3(0, SOCKEL_H + 0.1, 0), {"menge": 12, "tempo": Vector2(1.4, 2.4), "flach": 0.95, "bremse": 1.6, "dauer": 2.2,
		"gross": Vector2(0.4, 0.75), "deckung": 0.4, "ring": Vector2(0.6, 1.4), "schwer": -0.1})


## Was eine Werkzeugspitze auswirft: Lichtbogen mit Perlenregen, Späne in einem flachen Strahl, Schläge, Kristallfaden.
func _werkzeug_bild(i: int) -> void:
	var welt := get_parent()
	var ort := spitze(i)
	var waffe := global_position + Vector3(0, WAFFE_Y, 0)
	var weg := ort - waffe
	weg = Vector3(weg.x, 0.0, weg.z).normalized() if Vector2(weg.x, weg.z).length() > 0.02 else Vector3.RIGHT
	match String(arme[i].art):
		"schweiss":
			var blau := Color(0.55, 0.75, 1.0)
			Effektwerk.blitz(welt, ort, waffe + weg * 0.06 + Vector3(0, randf_range(-0.05, 0.05), 0), {"farbe": blau, "breite": 0.035, "kraft": 14.0, "dauer": 0.09,
				"aeste": false})
			Effektwerk.funken(welt, ort, {"menge": 12, "tempo": Vector2(0.8, 4.2), "richtung": weg + Vector3(0, 0.3, 0), "streu": 55.0, "dauer": 0.8,
				"laenge": 0.07, "dicke": 0.006})
		"fraese":
			Effektwerk.funken(welt, ort, {"menge": 18, "tempo": Vector2(3.0, 6.5), "richtung": Vector3.UP.cross(weg) + weg * 0.35 + Vector3(0, 0.25, 0), "streu": 9.0,
				"dauer": 0.5, "laenge": 0.14, "dicke": 0.006, "stoss": 0.4})
		"niet":
			Effektwerk.funken(welt, ort, {"menge": 16, "tempo": Vector2(1.5, 5.0), "richtung": weg, "streu": 80.0, "flach": 0.4, "dauer": 0.35, "laenge": 0.08,
				"dicke": 0.006})
			Effektwerk.welle(welt, ort, weg, Vector2(0.02, 0.22), {"farbe": Color(1.0, 0.7, 0.4), "kraft": 1.4, "dauer": 0.14})
		"bohrer":
			Effektwerk.funken(welt, ort, {"menge": 12, "tempo": Vector2(0.8, 2.6), "richtung": weg, "streu": 28.0, "wirbel": 14.0, "dauer": 0.6, "laenge": 0.06,
				"dicke": 0.006})
		"nadel":
			var farbe: Color = _auftrag.get("farbe", RUHE_FARBE)
			Effektwerk.blitz(welt, ort, waffe + Vector3(randf_range(-0.3, 0.3), randf_range(-0.06, 0.06), 0).rotated(Vector3.UP, rotation.y),
				{"farbe": farbe, "breite": 0.05, "dauer": 0.18})
			Effektwerk.funken(welt, ort, {"farbe": farbe, "menge": 5, "tempo": Vector2(0.4, 1.6), "dauer": 0.5, "laenge": 0.05, "dicke": 0.006, "schwer": 1.5})


## Ab Stufe VII: Das Netz bricht ein, die Dunkelheit läuft vom Rüstwerk weg durch die Etage, dann kommt der Strom zurück.
func _netz_einbruch() -> void:
	var b := get_tree().current_scene as Bunker
	if b == null or b.licht == null or not b.licht.strom or b.licht.netz_faktor <= 0.05:
		return
	var anlage = b.anker.get("schaltanlage")
	if anlage != null and anlage.netz_vorher >= 0.0:
		return   # die Schaltwarte der Kolonie fährt Volllast: das Netz liegt schon am Boden
	dunkel += 1
	var voll: float = b.licht.netz_faktor
	b.licht.spannung(0.0, global_position)
	_klang("dunkel", Vector3(0, 3.0, 0), 2.0)
	var t := b.licht.create_tween()   # hängt an der Beleuchtung: Der Strom kommt auch zurück, wenn der Bereich einschläft
	t.tween_interval(DUNKEL_DAUER)
	t.tween_callback(b.licht.spannung.bind(voll, global_position))


func _ausgabe() -> void:
	var t := create_tween().set_parallel(true)
	t.tween_property(_halter, "position", ABLAGE + Vector3(0, 1.15, 0), 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(_halter, "scale", Vector3.ONE * 0.1, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(_ringlicht, "emission_energy_multiplier", 0.6, 1.2)
	t.tween_property(_kranz, "emission_energy_multiplier", 0.5, 1.2)
	t.tween_property(_licht, "light_energy", 0.5, 1.2)
	if is_inside_tree():   # frisch geschmiedet: raucht noch, wenn sie herauskommt
		Effektwerk.rauch(get_parent(), global_transform * (ABLAGE + Vector3(0, 1.15, 0)), {"menge": 6, "tempo": Vector2(0.1, 0.35), "dauer": 1.6, "gross": Vector2(0.12, 0.26),
			"deckung": 0.35, "radius": 0.15, "glut": 0.4})


func _ende() -> void:
	if not beschaeftigt:
		return
	var w := (_auftrag.waffe as WeakRef).get_ref() as Waffe if _auftrag.has("waffe") else null
	var ziel: int = _auftrag.get("ziel", AB_STUFE)
	beschaeftigt = false
	stufe_laeuft = 0
	if _schwebe:
		_schwebe.queue_free()
		_schwebe = null
		_glut = null
	if is_instance_valid(w):
		w.stufe_setzen(w.resonanz, ziel)
		w.in_kammer = false
		var kennung := String(_auftrag.get("kennung", ""))
		gebaut[kennung] = maxi(int(gebaut.get(kennung, 0)), ziel)
		if is_inside_tree():
			Effekte.klang_bei(get_parent(), Klang.resonanz_klang("blitz"), global_transform * ABLAGE + Vector3(0, 1.0, 0), 0.0)
			var b := get_tree().current_scene as Bunker
			if b and b.hud:
				b.hud.ansage(w.anzeige_name(), Resonanz.farbe_von(w.resonanz))
		fertig.emit(w)


## Nach der Show: alles in Ruhestellung, _process aus.
func _ruhe() -> void:
	if beschaeftigt:
		return
	_ring_tempo = Vector3.ZERO
	_parken = 0.0
	for arm in arme:
		arm.soll = RUHE
		arm.ist = RUHE
		arm.arbeitet = false
		_arm_stellen(arm)
	for stoff: StandardMaterial3D in [_kern, _kranz, _ringlicht]:
		stoff.emission = RUHE_FARBE
		stoff.emission_energy_multiplier = 0.5
	_spitze.emission_energy_multiplier = 0.3
	_arbeitslicht.light_energy = 0.0
	_licht.light_color = RUHE_FARBE
	_licht.light_energy = 0.5
	fluss.set_shader_parameter("farbe", RUHE_FARBE)
	_fluss(-10.0, -20.0)
	set_process(false)


## Der Bereich schläft ein (Raumschlaf): Die bezahlte Waffe kommt sofort fertig zurück.
func _notification(was: int) -> void:
	if was == NOTIFICATION_DISABLED and beschaeftigt:
		if _ablauf:
			_ablauf.kill()
		_ende()
		_ruhe()


func _process(delta: float) -> void:
	_zeit += delta
	# Kreisel: drehen oder in die Parklage fahren (a zwischen die Arme, b und c flach)
	if _parken > 0.0:
		var k := minf(delta * 7.0, 1.0) * _parken
		_ringe[0].rotation.y = lerp_angle(_ringe[0].rotation.y, PI / 6.0, k)
		_ringe[1].rotation.x = lerp_angle(_ringe[1].rotation.x, PI / 2.0, k)
		_ringe[2].rotation.y = lerp_angle(_ringe[2].rotation.y, 0.0, k)
	else:
		_ringe[0].rotation.y += _ring_tempo.x * delta
		_ringe[1].rotation.x += _ring_tempo.y * delta
		_ringe[2].rotation.y += _ring_tempo.z * delta
	# Arme: den Sollwinkeln nachfahren, bei der Arbeit zittert das Werkzeug
	var aktiv := false
	for i in arme.size():
		var arm := arme[i]
		var soll: Vector2 = arm.soll
		if arm.arbeitet:
			aktiv = true
			soll += Vector2(sin(_zeit * 31.0 + i), cos(_zeit * 27.0 + i * 2.0)) * 0.012
			if arm.art in ["fraese", "bohrer"]:
				(arm.kopf as Node3D).rotation.y += delta * 40.0
			elif arm.art == "niet":
				(arm.kopf as Node3D).position.y = UNTERARM - 0.05 * absf(sin(_zeit * 15.7))
		arm.ist = (arm.ist as Vector2).lerp(soll, minf(delta * 6.5, 1.0))
		_arm_stellen(arm)
	_spitze.emission_energy_multiplier = (2.0 + 4.0 * absf(sin(_zeit * 43.0))) if aktiv else 0.3
	_arbeitslicht.light_energy = (1.2 + 2.2 * absf(sin(_zeit * 37.0)) * absf(sin(_zeit * 11.0))) if aktiv else 0.0
	if aktiv:
		_funken_takt -= delta
		if _funken_takt <= 0.0 and is_inside_tree():
			_funken_takt = 0.14
			for i in arme.size():
				if arme[i].arbeitet and arme[i].art != "greifer":
					_werkzeug_bild(i)
	if _glut:
		_glut.set_shader_parameter("wuchs", _wuchs)
		_glut.set_shader_parameter("stoss", clampf(_glut_kraft - 0.9, 0.0, 1.0))
		_glut_kraft = move_toward(_glut_kraft, minf(_glut_kraft, 1.0), delta * 1.2)


func _klang(art: String, ort: Vector3, pegel: float, tonhoehe := 1.0) -> void:
	if is_inside_tree():
		Effekte.klang_bei(get_parent(), Klang.ruest(art), global_transform * ort, pegel, tonhoehe)


## Zahlt Rohkristalle und Bosskerne aus der Kasse des Bunkers. "" = bezahlt, sonst der Grund (nichts abgezogen).
## nur_pruefen: zieht nichts ab.
static func kasse(b: Bunker, kristalle: int, kerne: int, nur_pruefen := false) -> String:
	if b == null:
		return ""
	if kristalle > 0 and b.schicht and b.schicht.kristalle < kristalle:
		return "Zu wenig Rohkristalle"
	var reliquien: Variant = b.nebenraeume.reliquien if b.nebenraeume else null
	if kerne > 0 and (reliquien == null or reliquien.kerne < kerne):
		return "Bosskern fehlt"
	if nur_pruefen:
		return ""
	if kristalle > 0 and b.schicht and not b.schicht.kristall_ausgeben(kristalle):
		return "Zu wenig Rohkristalle"
	if kerne > 0:
		reliquien.kerne -= kerne
	return ""
