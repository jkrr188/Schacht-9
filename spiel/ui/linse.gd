class_name Linse
extends ColorRect
## Blick durch die Kamera am Helm, ganz unten im HUD. Stellt je Bild die Kamera des Spielers: den Linsenschritt der
## Grafikkarte (Optik: Weitwinkel, Farbsaum, Rand, Bewegungsunschärfe, Bildstörung) und die Belichtungsautomatik
## (Lichtstimmung.AUTOMATIK_*), beides nur mit Forward+. Selbst zeichnet sie das Sensorrauschen, das im Dunkeln stärker
## wird, weil die Kamera die Verstärkung hochdreht (Lichtstimmung.rauschen_fuer, nach dem Lichtmesser des Spielers), und
## wo es den Linsenschritt nicht gibt, auch den dunklen Rand. Kein Bildschirmkopieren, darum fast ohne Kosten.
## Einstellung „Kamera am Helm“ (Einstellungen.helmkamera): aus, Helmkamera oder Bodycam (stärker, mit Zeitstempel).
## Am Spieltisch und durchs Zielfernrohr ist das Bild gerade: Karten und Fernrohr sollen nicht verbogen sein.

const RAND := 0.42          ## so stark dunkelt die Linse in den Ecken ab (ohne Linsenschritt der Grafikkarte)
const NACHLAUF := 1.6       ## so schnell folgt das Rauschen dem Licht (1/s): Der Sensor regelt nach
const BODYCAM_RAUSCHEN := 1.7   ## … und so viel stärker rauscht der billigere Sensor der Bodycam
const STEMPEL_FARBE := Color(0.93, 0.95, 0.9, 0.62)
const SCHRIFT := preload("res://assets/schriften/barlow_semi_condensed_semibold.ttf")

var spieler: Spieler
var stoerung := 0.0         ## 0 … 1: gestörte Übertragung, klingt von selbst ab (stoeren)
var _stoff: ShaderMaterial
var _rauschen := Lichtstimmung.RAUSCHEN_HELL
var _takt := 0.0
var _stempel: Control
var _sekunde := -1
var _stoerungen: Array[Vector2] = []   ## laufende Störungen: Stärke, Rest in Sekunden


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stoff = ShaderMaterial.new()
	_stoff.shader = preload("res://ui/linse.gdshader")
	_stoff.set_shader_parameter("rand", RAND)
	material = _stoff
	_stempel = Control.new()
	_stempel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stempel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stempel.draw.connect(_stempeln)
	add_child(_stempel)


## Übertragung stören: staerke 0 … 1, dauer Sekunden (Bosse, Schläge, Spuk). Laufen mehrere, gilt die stärkste.
func stoeren(staerke: float, dauer: float) -> void:
	_stoerungen.append(Vector2(clampf(staerke, 0.0, 1.0), dauer))


func _process(delta: float) -> void:
	var staerkste := 0.0
	for i in range(_stoerungen.size() - 1, -1, -1):
		_stoerungen[i].y -= delta
		if _stoerungen[i].y <= 0.0:
			_stoerungen.remove_at(i)
		else:
			staerkste = maxf(staerkste, _stoerungen[i].x)
	stoerung = move_toward(stoerung, staerkste, delta * 9.0)
	var art := Einstellungen.helmkamera
	_kamera_stellen(art, delta)
	visible = art != Einstellungen.KAMERA_AUS
	if not visible:
		return
	var licht := 1.0
	if is_instance_valid(spieler) and spieler.tarnung:
		licht = spieler.tarnung.umgebungslicht
	var soll := Lichtstimmung.rauschen_fuer(licht) * (BODYCAM_RAUSCHEN if art == Einstellungen.KAMERA_BODYCAM else 1.0) + 0.05 * stoerung
	_rauschen = lerpf(_rauschen, soll, 1.0 - exp(-NACHLAUF * delta))
	_takt += delta
	_stoff.set_shader_parameter("rauschen", _rauschen)
	_stoff.set_shader_parameter("takt", fposmod(floorf(_takt * 30.0), 997.0))
	var groesse := get_viewport_rect().size
	_stoff.set_shader_parameter("seiten", groesse.x / maxf(groesse.y, 1.0))
	_stempel.visible = art == Einstellungen.KAMERA_BODYCAM
	if _stempel.visible and int(_takt) != _sekunde:
		_sekunde = int(_takt)
		_stempel.queue_redraw()


## Linsenschritt und Belichtungsautomatik der Spielerkamera nach der Einstellung stellen.
func _kamera_stellen(art: int, delta: float) -> void:
	if not is_instance_valid(spieler) or spieler.optik == null:
		return
	var o := spieler.optik
	var an := art != Einstellungen.KAMERA_AUS
	var voll := art == Einstellungen.KAMERA_BODYCAM
	# „Leistung“ rechnet mit FSR 2 hoch, das Bewegungen selbst verfolgt: eine Linse davor brächte es durcheinander
	var linse := Steuerung.grafik_stufe != Grafik.LEISTUNG
	var gerade: bool = (spieler.platz != null and spieler.platz.tisch) or (spieler.waffe != null and spieler.waffe.durchs_zielfernrohr())
	o.ziel_woelbung = (Optik.WOELBUNG_VOLL if voll else Optik.WOELBUNG) if an and linse and not gerade else 0.0
	o.farbsaum = Optik.FARBSAUM * (1.8 if voll else 1.0) if an and linse else 0.0
	o.rand = (Optik.RAND_VOLL if voll else Optik.RAND) if an and linse else 0.0
	o.verschluss = Optik.VERSCHLUSS if Einstellungen.wischen and linse else 0.0
	o.stoerung = stoerung if an and linse else 0.0
	var sicht := Optik.eng(spieler.kamera.fov)
	if gerade:
		Optik.woelbung = 0.0   # sofort: Das Fernrohr legt sich in einem Bild vors Auge
	o.tick(delta)
	spieler.kamera.fov = Optik.weit(sicht)   # in der Bildmitte bleibt alles gleich groß, während sich die Linse umstellt
	_stoff.set_shader_parameter("rand", 0.0 if o.enabled and o.rand > 0.0 else RAND)
	var belichtung := spieler.kamera.attributes as CameraAttributesPractical
	if belichtung != null and belichtung.auto_exposure_enabled != an:
		belichtung.auto_exposure_enabled = an


## Zeitstempel der Bodycam oben rechts: Die Aufnahme beginnt um zwei Uhr nachts, die Nachtschicht läuft.
func _stempeln() -> void:
	var breit := _stempel.size.x
	var t := 2 * 3600 + int(_takt)
	var zeit := "%02d:%02d:%02d" % [(t / 3600) % 24, (t / 60) % 60, t % 60]
	if t % 2 == 0:
		_stempel.draw_circle(Vector2(breit - 214.0, 29.0), 5.0, Color(0.95, 0.16, 0.1, 0.8), true, -1.0, true)
	for zeile: Array in [["REC  " + zeit, 35.0, 18], [tr("SCHACHT 9 · HELMKAMERA 04"), 55.0, 13]]:
		_stempel.draw_string_outline(SCHRIFT, Vector2(breit - 324.0, zeile[1]), zeile[0], HORIZONTAL_ALIGNMENT_RIGHT, 300, zeile[2], 4, Color(0, 0, 0, 0.35))
		_stempel.draw_string(SCHRIFT, Vector2(breit - 324.0, zeile[1]), zeile[0], HORIZONTAL_ALIGNMENT_RIGHT, 300, zeile[2], STEMPEL_FARBE)
