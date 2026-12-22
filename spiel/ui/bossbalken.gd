class_name Bossbalken
extends Control
## Bosswelle im Wellen-Modus (gegner/boss/bosse.gd): oben in der Mitte Name und Titel des Bosses in seiner Farbe,
## darunter sein Leben als breiter Balken (die Striche zeigen, wann er Helfer ruft) und ein Hinweis, wo er verwundbar
## ist. Ist er besiegt, blendet alles aus.

const BALKEN := Vector2(640, 12)
const OBEN := 50.0

var regie: Regie
var boss: Node3D             ## Zombie oder ein anderer Gegner mit leben, max_leben, ist_tot() (Mutterader)
var _marken: Array = []      ## Striche im Balken (Anteile)
var _name: Label
var _hinweis: Label
var _farbe := Color.WHITE
var _anteil := 1.0          ## gezeigtes Leben (läuft dem echten hinterher)
var _tween: Tween


func verbinden(r: Regie) -> void:
	regie = r
	r.boss_erscheint.connect(zeigen)
	r.boss_besiegt.connect(func(z: Zombie):
		if is_instance_valid(boss) and boss != z and not boss.call(&"ist_tot"):
			return   # der Balken gehört einem anderen, der noch lebt
		ausblenden())


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = _label(24)
	_name.offset_top = 14
	_name.offset_bottom = 44
	_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # schon übersetzt (zeigen)
	_hinweis = _label(16)
	_hinweis.offset_top = OBEN + BALKEN.y + 6
	_hinweis.offset_bottom = OBEN + BALKEN.y + 30
	_hinweis.modulate = Color(0.9, 0.86, 0.78, 0.8)
	modulate.a = 0.0
	visible = false


func zeigen(z: Zombie) -> void:
	if not Bosse.ist_boss(z.spezial):
		return
	if is_instance_valid(boss) and boss != z and not (boss is Zombie) and not boss.call(&"ist_tot"):
		return   # der Balken gehört gerade der Mutterader
	boss = z
	_farbe = Bosse.farbe_von(z.spezial)
	_name.text = "%s · %s" % [tr(Bosse.name_von(z.spezial)), tr(String(Bosse.ARTEN[z.spezial].titel))]
	_name.modulate = _farbe
	_hinweis.text = String(Bosse.ARTEN[z.spezial].text)
	_marken = Bosse.ARTEN[z.spezial].get("helfer_bei", [])
	_einblenden()


## Balken für einen Gegner, der kein Zombie ist (die Mutterader der Geheimquest): braucht leben, max_leben, ist_tot().
func zeigen_frei(ziel: Node3D, name_text: String, titel: String, hinweis: String, farbe: Color, marken: Array) -> void:
	boss = ziel
	_farbe = farbe
	_name.text = "%s · %s" % [tr(name_text), tr(titel)]
	_name.modulate = farbe
	_hinweis.text = hinweis
	_marken = marken
	_einblenden()


func _einblenden() -> void:
	_anteil = 1.0
	visible = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.6)


func ausblenden() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(1.2)
	_tween.tween_property(self, "modulate:a", 0.0, 1.0)
	_tween.tween_callback(hide)


func _process(delta: float) -> void:
	if not visible:
		return
	var soll := 0.0
	if is_instance_valid(boss) and not boss.call(&"ist_tot"):
		soll = clampf(float(boss.get(&"leben")) / maxf(float(boss.get(&"max_leben")), 1.0), 0.0, 1.0)
	_anteil = lerpf(_anteil, soll, 1.0 - exp(-6.0 * delta))
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(boss):
		return
	var r := Rect2(Vector2((size.x - BALKEN.x) / 2.0, OBEN), BALKEN)
	draw_rect(r.grow(3), Color(0, 0, 0, 0.6))
	draw_rect(r, Color(0.08, 0.09, 0.1, 0.85))
	var echt := clampf(float(boss.get(&"leben")) / maxf(float(boss.get(&"max_leben")), 1.0), 0.0, 1.0) if not boss.call(&"ist_tot") else 0.0
	draw_rect(Rect2(r.position, Vector2(r.size.x * _anteil, r.size.y)), Color(1, 1, 1, 0.5))   # eben verloren
	draw_rect(Rect2(r.position, Vector2(r.size.x * echt, r.size.y)), _farbe)
	for schwelle: float in _marken:
		var x := r.position.x + r.size.x * schwelle
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(0, 0, 0, 0.75), 2.0)


func _label(groesse: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", maxi(4, groesse / 5))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	l.offset_left = -500
	l.offset_right = 500
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l
