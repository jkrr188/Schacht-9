class_name Chorpegel
extends Control
## Chor-Pegel oben am Rand (Geschichte „Der Chor“, quest/chorwerk.gd): ein schmaler Balken bis 06:00 mit der Uhrzeit.
## Jede Welle schiebt ihn nach rechts, jedes Kapitel zurück; ändert er sich, blitzt er kurz auf. Während einer
## Chorwelle pulst er rot. Steht ein Bossbalken oben, rückt er darunter.

const BREITE := 300.0
const HOEHE := 6.0
const OBEN := 16.0
const SCHRIFT := preload("res://assets/schriften/barlow_semi_condensed_semibold.ttf")
const LEISE := Color("58d2c0")
const LAUT := Color("ff4d6d")

var werk: Chorwerk
var _gezeigt := -1.0                    ## gezeigter Pegel (läuft dem echten nach)
var _blitz := 0.0
var _zeit := 0.0


func _init(chorwerk: Chorwerk) -> void:
	werk = chorwerk
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	werk.geaendert.connect(func() -> void: _blitz = 1.0)


func _process(delta: float) -> void:
	_zeit += delta
	var echt := werk.logik.pegel
	if _gezeigt < 0.0:
		_gezeigt = echt
	_gezeigt = move_toward(_gezeigt, echt, delta * 0.25)
	_blitz = maxf(0.0, _blitz - delta * 0.8)
	queue_redraw()


func zeigt() -> bool:
	var sp := werk.bunker.spieler
	return werk.aktiv and is_instance_valid(sp) and not sp.tot and werk.bunker.hud != null \
		and not werk.bunker.hud._ende.visible and not werk.bunker.hud._fernrohr.visible \
		and not (werk.bunker.klub != null and werk.bunker.klub.feld.visible)


func _boss_oben() -> bool:
	for kind in get_parent().get_children():
		if kind is Bossbalken and (kind as Control).visible and (kind as Control).modulate.a > 0.05:
			return true
	return false


func _draw() -> void:
	if not zeigt():
		return
	var l := werk.logik
	var mitte := get_viewport_rect().size.x / 2.0
	var oben := OBEN + (Bossbalken.OBEN + Bossbalken.BALKEN.y + 40.0 if _boss_oben() else 0.0)
	var farbe := LEISE.lerp(LAUT, smoothstep(0.3, 1.0, _gezeigt))
	if l.chorwelle:
		farbe = LAUT.lerp(Color.WHITE, 0.35 * (0.5 + 0.5 * sin(_zeit * 9.0)))
	var balken := Rect2(mitte - BREITE / 2.0, oben + 24.0, BREITE, HOEHE)
	# Grund, Füllung, Striche an den Warnungen, Ende bei 06:00
	draw_rect(balken.grow(2.0), Color(0.02, 0.03, 0.035, 0.75))
	draw_rect(Rect2(balken.position, Vector2(balken.size.x * clampf(_gezeigt, 0.0, 1.0), balken.size.y)), farbe)
	if _blitz > 0.0:
		draw_rect(balken.grow(2.0 + 3.0 * _blitz), Color(farbe, 0.5 * _blitz), false, 1.5)
	for w: float in Chor.WARNUNGEN:
		var x := balken.position.x + balken.size.x * w
		draw_line(Vector2(x, balken.position.y - 1), Vector2(x, balken.end.y + 1), Color(0, 0, 0, 0.7), 1.0)
	# Beschriftung: links „CHOR“, rechts die Uhrzeit, darunter bei der Chorwelle die Warnung
	var font := get_theme_default_font()
	var links := tr("DER CHOR SINGT") if l.chorwelle else tr("CHOR · PEGEL")
	_s(font, Vector2(balken.position.x, oben + 14.0), links, HORIZONTAL_ALIGNMENT_LEFT, 200.0, 12, Color(farbe, 0.95))
	_s(SCHRIFT, Vector2(balken.end.x - 120.0, oben + 15.0), l.uhr(), HORIZONTAL_ALIGNMENT_RIGHT, 120.0, 17,
		Color("f4efe4").lerp(farbe, 0.4))
	_s(font, Vector2(balken.end.x + 8.0, balken.end.y + 1.0), "06:00", HORIZONTAL_ALIGNMENT_LEFT, 60.0, 11, Color(LAUT, 0.7))


func _s(font: Font, pos: Vector2, text: String, ausrichtung: HorizontalAlignment, breite: float, groesse: int, farbe: Color) -> void:
	draw_string_outline(font, pos, text, ausrichtung, breite, groesse, 4, Color(0, 0, 0, 0.85))
	draw_string(font, pos, text, ausrichtung, breite, groesse, farbe)
