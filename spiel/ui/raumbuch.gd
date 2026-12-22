class_name Raumbuch
extends Control
## Seite „Raumbuch“ im Hauptmenü: Was in der Zechenkolonie alles kommen kann. Oben ein Foto je Raum (falsche Räume bleiben
## unkenntlich, bis man einmal drin war; gezeigt wird das Erspielte, auch im freien Modus), darunter Umbaukarten und Schichtbefehle mit Segen und Fluch. Gesperrtes nennt
## die Herausforderung, die es freispielt (Herausforderungen „frei“). Fotos: assets/raumbuch/, aufgenommen mit
## tests/foto.gd. Esc oder „Zurück“ schließt.

signal geschlossen

const GOLD := Color(1.0, 0.82, 0.2)
const KACHEL := Vector2(364, 176)   ## Größe eines Fotos; liegen mehr als vier in einer Reihe, werden sie schmaler …
const REIHE := 1498.0              ## … damit die Reihe so breit bleibt
const LUECKE := 14.0
const BILD := "res://assets/raumbuch/%s.jpg"
## Schwarzweiß und fast dunkel, mit Bildrauschen: So sieht aus, was noch fehlt.
const DUNKEL_SHADER := """
shader_type canvas_item;
uniform float unscharf = 0.0;
float zufall(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec3 f = textureLod(TEXTURE, UV, unscharf).rgb;
	float grau = dot(f, vec3(0.3, 0.59, 0.11));
	float korn = zufall(floor(UV * vec2(384.0, 160.0)) + floor(TIME * 12.0));
	COLOR = vec4(vec3(grau * 0.3) * vec3(1.0, 0.93, 0.9) + (korn - 0.5) * 0.05 + 0.02, 1.0);
}
"""

var kacheln := {}                ## Raum → {name: Label, text: Label, bild: TextureRect}
var zeilen := {}                 ## „karte:…“ bzw. „befehl:…“ → {titel: Label, text: Label}
var zurueck: Button
var hinweis: Label               ## was der Modus Frei/Normal hier bedeutet
var _k := 1.0
var _tick: AudioStreamPlayer
var _ruhig_bis := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_k = UiStil.masstab(get_viewport())
	_ruhig_bis = Time.get_ticks_msec() + 400
	var rahmen := UiStil.tafel(self, _k, 26.0)
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", int(7 * _k))
	rahmen.add_child(spalte)
	var kopf := _text("ZECHENKOLONIE  ·  VERWALTUNG", 14, Color(UiStil.AKZENT, 0.95))
	kopf.add_theme_font_override("font", UiStil.gesperrt(6, 0.3))
	spalte.add_child(kopf)
	var titelreihe := HBoxContainer.new()
	spalte.add_child(titelreihe)
	var titel := _text("RAUMBUCH", 42, UiStil.KNOCHEN)
	titel.add_theme_font_override("font", UiStil.gesperrt(8, 0.4))
	titel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titelreihe.add_child(titel)
	var zaehler := _text(tr("%d von %d freigespielt") % _gezaehlt(), 22, Color(GOLD, 0.9))
	zaehler.size_flags_vertical = Control.SIZE_SHRINK_END
	titelreihe.add_child(zaehler)
	spalte.add_child(UiStil.verlauf(Vector2(520, 2) * _k, UiStil.AKZENT))
	spalte.add_child(UiStil.abstand(2 * _k))
	var raeume: Array = Raumvorrat.RAEUME.keys()
	_raeume_bauen(spalte, "Räume", raeume.filter(func(r: String) -> bool: return not Raumvorrat.ist_traum(r)))
	_raeume_bauen(spalte, "Falsche Räume", raeume.filter(Raumvorrat.ist_traum))
	var unten := HBoxContainer.new()
	unten.add_theme_constant_override("separation", int(48 * _k))
	spalte.add_child(unten)
	_liste_bauen(unten, "Umbaukarten", "karte", Akte.KARTEN)
	_liste_bauen(unten, "Schichtbefehle", "befehl", Akte.BEFEHLE)
	spalte.add_child(UiStil.abstand(6 * _k))
	zurueck = UiStil.knopf("Zurück", int(22 * _k), Vector2(190, 48) * _k)
	zurueck.pressed.connect(schliessen)
	var fuss := HBoxContainer.new()
	fuss.add_theme_constant_override("separation", int(16 * _k))
	spalte.add_child(fuss)
	fuss.add_child(zurueck)
	hinweis = _text("Freier Modus: Alles liegt im Topf. Im Modus „Normal“ kommt nur, was du erspielt hast." if Steuerung.frei
		else "Im Topf liegt, was du erspielt hast. Im freien Modus liegt alles darin.", 16, Color(1, 1, 1, 0.45))
	hinweis.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fuss.add_child(hinweis)
	_tick = UiStil.klicken(self, spalte, _klick)
	zurueck.grab_focus.call_deferred()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.22)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		schliessen()


func schliessen() -> void:
	if is_queued_for_deletion():
		return
	geschlossen.emit()
	queue_free()


# --- Bausteine -----------------------------------------------------------------------------------

## [freie, alle] über Räume, Karten und Befehle.
func _gezaehlt() -> Array:
	var h := Steuerung.herausforderungen
	var frei := 0
	var alle := 0
	for art: Array in [["raum", Raumvorrat.RAEUME], ["karte", Akte.KARTEN], ["befehl", Akte.BEFEHLE]]:
		frei += (art[1] as Dictionary).keys().filter(func(n: String) -> bool: return h.ist_erspielt("%s:%s" % [art[0], n])).size()
		alle += (art[1] as Dictionary).size()
	return [frei, alle]


func _raeume_bauen(eltern: Control, name: String, raeume: Array) -> void:
	UiStil.abschnitt(eltern, name, int(15 * _k))
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", int(LUECKE * _k))
	eltern.add_child(reihe)
	var breite := minf(KACHEL.x, (REIHE - LUECKE * (raeume.size() - 1)) / raeume.size())
	for r: String in raeume:
		reihe.add_child(_kachel(r, breite))


func _kachel(raum: String, breite: float) -> Control:
	var h := Steuerung.herausforderungen
	var frei := h.ist_erspielt("raum:" + raum)
	var bekannt := frei and (not Raumvorrat.ist_traum(raum) or raum in h.gesehen)
	var feld := Control.new()
	feld.custom_minimum_size = Vector2(breite, KACHEL.y) * _k
	feld.clip_contents = true
	feld.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bild := TextureRect.new()
	if ResourceLoader.exists(BILD % raum):
		bild.texture = load(BILD % raum)
	bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bild.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bild.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not bekannt:
		var stoff := ShaderMaterial.new()
		stoff.shader = Shader.new()
		stoff.shader.code = DUNKEL_SHADER
		stoff.set_shader_parameter("unscharf", 5.0 if Raumvorrat.ist_traum(raum) else 3.0)
		bild.material = stoff
	feld.add_child(bild)
	var fuss := ColorRect.new()
	fuss.color = Color(0, 0, 0, 0.62)
	fuss.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fuss.offset_top = -54 * _k
	fuss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feld.add_child(fuss)
	var kante := ColorRect.new()
	kante.color = UiStil.AKZENT if bekannt else Color(1, 1, 1, 0.15)
	kante.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	kante.offset_right = 4 * _k
	kante.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feld.add_child(kante)
	var schrift := VBoxContainer.new()
	schrift.add_theme_constant_override("separation", 0)
	schrift.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	schrift.offset_top = -52 * _k
	schrift.offset_left = (16 if breite > 320.0 else 12) * _k
	schrift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feld.add_child(schrift)
	var geheim := Raumvorrat.ist_traum(raum) and not bekannt
	var name := _text("???" if geheim else Raumvorrat.titel(raum), 19, UiStil.KNOCHEN if bekannt else Color(UiStil.KNOCHEN, 0.6))
	schrift.add_child(name)
	var zeile := "erspielt" if Herausforderungen.sperre("raum:" + raum) != "" else "von Anfang an da"
	if not frei:
		zeile = _sperrtext("raum:" + raum)
	elif geheim:
		zeile = "Hinter irgendeiner Tür"
	elif Raumvorrat.ist_traum(raum):
		zeile = "Du warst drin"
	var text := _text(zeile, 14 if breite > 320.0 else 13, Color(GOLD, 0.8) if not frei else Color(1, 1, 1, 0.55))
	schrift.add_child(text)
	kacheln[raum] = {"name": name, "text": text, "bild": bild}
	return feld


func _liste_bauen(eltern: Control, name: String, art: String, alle: Dictionary) -> void:
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", int(3 * _k))
	spalte.custom_minimum_size.x = 718 * _k
	eltern.add_child(spalte)
	UiStil.abschnitt(spalte, name, int(15 * _k))
	for id: String in alle:
		var was := "%s:%s" % [art, id]
		var frei := Steuerung.herausforderungen.ist_erspielt(was)
		var reihe := HBoxContainer.new()
		spalte.add_child(reihe)
		var titel := _text(alle[id].titel, 16, UiStil.KNOCHEN if frei else Color(UiStil.KNOCHEN, 0.45))
		titel.custom_minimum_size.x = 168 * _k
		reihe.add_child(titel)
		var text := _text("", 14, Color(1, 1, 1, 0.6) if frei else Color(GOLD, 0.75))
		text.text = "+ %s   − %s" % [tr(alle[id].segen), tr(alle[id].fluch)] if frei else _sperrtext(was)
		text.custom_minimum_size.x = 540 * _k
		text.clip_text = true
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		reihe.add_child(text)
		zeilen[was] = {"titel": titel, "text": text}


## „In der Kolonie Welle 10 erreichen (7 / 10)“
func _sperrtext(was: String) -> String:
	var id := Herausforderungen.sperre(was)
	return "%s (%s)" % [tr(String(Herausforderungen.LISTE[id].text)), Steuerung.herausforderungen.stand_text(id)]


func _text(inhalt: String, groesse: int, farbe: Color) -> Label:
	return UiStil.text(inhalt, int(groesse * _k), farbe)


func _klick() -> void:
	if Time.get_ticks_msec() < _ruhig_bis:
		return
	_tick.pitch_scale = randf_range(0.92, 1.08)
	_tick.play()
