class_name Linse
extends ColorRect
## Blick durch die Helmkamera, ganz unten im HUD: Die Linse dunkelt zum Rand ab, und im Dunkeln rauscht der Sensor,
## weil die Kamera die Verstärkung hochdreht (Lichtstimmung.rauschen_fuer, nach dem Lichtmesser des Spielers). Kein
## Bildschirmkopieren, darum fast ohne Kosten. Schaltet mit der Einstellung „Helmkamera“ (Einstellungen.bodycam).

const RAND := 0.42          ## so stark dunkelt die Linse in den Ecken ab
const NACHLAUF := 1.6       ## so schnell folgt das Rauschen dem Licht (1/s): Der Sensor regelt nach

var spieler: Spieler
var _stoff: ShaderMaterial
var _rauschen := Lichtstimmung.RAUSCHEN_HELL
var _takt := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stoff = ShaderMaterial.new()
	_stoff.shader = preload("res://ui/linse.gdshader")
	_stoff.set_shader_parameter("rand", RAND)
	material = _stoff


func _process(delta: float) -> void:
	visible = Einstellungen.bodycam
	if not visible:
		return
	var licht := 1.0
	if is_instance_valid(spieler) and spieler.tarnung:
		licht = spieler.tarnung.licht
	_rauschen = lerpf(_rauschen, Lichtstimmung.rauschen_fuer(licht), 1.0 - exp(-NACHLAUF * delta))
	_takt += delta
	_stoff.set_shader_parameter("rauschen", _rauschen)
	_stoff.set_shader_parameter("takt", fposmod(floorf(_takt * 30.0), 997.0))
	var groesse := get_viewport_rect().size
	_stoff.set_shader_parameter("seiten", groesse.x / maxf(groesse.y, 1.0))
