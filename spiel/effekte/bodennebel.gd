class_name Bodennebel
extends FogVolume
## Dunst dicht über dem Boden rings um den Spieler, vom Rauschen zerrissen und langsam ziehend. Er leuchtet nicht, man sieht
## ihn unter Lampen und im Kegel der Kopflampe. In den Stollen und im Krater steht er dichter, oben in der Chefetage kaum.
## Läuft nur, wo es Volumen-Nebel gibt (nicht auf „Leistung“). Hängt am Spieler, bleibt aber waagerecht am Boden.

const WEITE := 30.0                ## Kantenlänge des Kissens (m)
const HOEHE := 0.85                ## so hoch steht er
const DICHTE := 0.65
const JE_ETAGE := [1.0, 0.6, 0.3]  ## Grube, Zeche bzw. Kolonie, Chefetage
const TAKT := 0.3

var spieler: Spieler
var staerke := 1.0                 ## Stellschraube von außen (Geisterschicht, Ereignisse)
var _stoff: ShaderMaterial
var _boden := 0.0
var _dichte := 0.0
var _rest := 0.0

static var _rauschen: NoiseTexture2D


func _init() -> void:
	name = "Bodennebel"
	top_level = true
	shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	size = Vector3(WEITE, HOEHE * 2.6, WEITE)
	if _rauschen == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.025
		n.fractal_octaves = 3
		n.seed = 9
		_rauschen = NoiseTexture2D.new()
		_rauschen.width = 256
		_rauschen.height = 256
		_rauschen.seamless = true
		_rauschen.generate_mipmaps = true
		_rauschen.noise = n
	_stoff = ShaderMaterial.new()
	_stoff.shader = preload("res://effekte/bodennebel.gdshader")
	_stoff.set_shader_parameter("rauschen", _rauschen)
	_stoff.set_shader_parameter("hoehe", HOEHE)
	_stoff.set_shader_parameter("dichte", 0.0)
	material = _stoff


func einrichten(sp: Spieler) -> Bodennebel:
	spieler = sp
	_boden = sp.position.y
	return self


## So dicht soll er an diesem Ort stehen (0 = keiner).
static func dichte_bei(ort: Vector3) -> float:
	var etage := clampi(BunkerPlan.etage_von(ort.y), 0, JE_ETAGE.size() - 1)
	# auf dem Steg über dem Krater hinge er in der Luft
	if BunkerPlan.bereich_von(ort) == BunkerPlan.KRATER and ort.y > -BunkerPlan.KRATER_TIEFE + 1.5:
		return 0.0
	return DICHTE * float(JE_ETAGE[etage])


func _process(delta: float) -> void:
	if not is_instance_valid(spieler):
		return
	if spieler.am_boden() and spieler.platz == null:
		# neue Etage oder Sprung: gleich dort, sonst weich (Rampen, Stufen)
		var y := spieler.global_position.y
		_boden = y if absf(y - _boden) > 2.0 else lerpf(_boden, y, 1.0 - exp(-4.0 * delta))
	global_position = Vector3(spieler.global_position.x, _boden + size.y * 0.5 - 0.5, spieler.global_position.z)
	global_rotation = Vector3.ZERO
	_rest -= delta
	if _rest > 0.0:
		return
	_rest = TAKT
	visible = Steuerung.grafik_stufe <= Grafik.MITTEL
	_dichte = lerpf(_dichte, dichte_bei(spieler.global_position) * staerke, 0.35)
	_stoff.set_shader_parameter("boden", _boden)
	_stoff.set_shader_parameter("dichte", _dichte)
