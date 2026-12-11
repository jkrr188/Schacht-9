class_name UiStil
extends RefCounted
## Bausteine im Look des Hauptmenüs (Knochenweiß auf Dunkel, roter Akzent, Kante links) für Seiten, die auch ohne
## Hauptmenü aufgehen: Pausenmenü, Einstellungen, Herausforderungen. Größen kommen fertig umgerechnet herein (siehe masstab).

const KNOCHEN := Color(0.9, 0.86, 0.76)
const AKZENT := Color(0.78, 0.1, 0.06)
const FEIN := Color(0.62, 0.08, 0.05)
## Schleier über dem angehaltenen Spiel: Das Bild dahinter wird weich und dunkel, Ränder noch dunkler, links ein
## Schatten für die Schrift, dazu feines Filmkorn. „deckung“ blendet alles ein (0 … 1).
const SCHLEIER_SHADER := """
shader_type canvas_item;
uniform sampler2D bild : hint_screen_texture, filter_linear_mipmap;
uniform float deckung = 1.0;
uniform float links = 1.0;
float zufall(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec3 scharf = textureLod(bild, SCREEN_UV, 0.0).rgb;
	vec3 weich = textureLod(bild, SCREEN_UV, 3.2 * deckung).rgb;
	float grau = dot(weich, vec3(0.3, 0.59, 0.11));
	vec3 farbe = mix(weich, vec3(grau) * vec3(1.0, 0.94, 0.9), 0.55) * 0.42;
	float rand = smoothstep(0.3, 1.0, length((UV - 0.5) * vec2(1.15, 1.0)));
	farbe *= 1.0 - 0.7 * rand;
	farbe *= 1.0 - 0.75 * links * smoothstep(0.6, 0.0, UV.x);
	farbe += vec3(0.1, 0.01, 0.005) * smoothstep(0.75, 1.0, UV.y);
	farbe += (zufall(UV * 900.0 + fract(TIME) * 17.0) - 0.5) * 0.025;
	COLOR = vec4(mix(scharf, farbe, deckung), 1.0);
}
"""


## Maßstab der Oberfläche: 1,0 bei 1080 Zeilen, in QHD entsprechend größer.
static func masstab(ansicht: Viewport) -> float:
	return clampf(ansicht.get_visible_rect().size.y / 1080.0, 0.6, 2.0)


static func schleier(links := 1.0) -> ColorRect:
	var stoff := ShaderMaterial.new()
	stoff.shader = Shader.new()
	stoff.shader.code = SCHLEIER_SHADER
	stoff.set_shader_parameter("links", links)
	var r := ColorRect.new()
	r.material = stoff
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP   # Klicks daneben fangen nicht die Maus
	return r


## Seite als Tafel über dem weichgezeichneten Spiel: Schleier, in der Mitte ein dunkles Feld mit roter Oberkante.
## Hängt alles an seite und gibt das Feld zurück, in das der Inhalt kommt. rand = Innenabstand oben und unten.
static func tafel(seite: Control, k: float, rand := 32.0) -> PanelContainer:
	seite.add_child(schleier(0.0))
	var mitte := CenterContainer.new()
	mitte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mitte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seite.add_child(mitte)
	var rahmen := PanelContainer.new()
	var flaeche := StyleBoxFlat.new()
	flaeche.bg_color = Color(0.02, 0.022, 0.026, 0.86)
	flaeche.border_width_top = maxi(int(3 * k), 2)
	flaeche.border_color = Color(AKZENT, 0.9)
	flaeche.shadow_color = Color(0, 0, 0, 0.5)
	flaeche.shadow_size = int(30 * k)
	flaeche.content_margin_left = 54.0 * k
	flaeche.content_margin_right = 54.0 * k
	flaeche.content_margin_top = rand * k
	flaeche.content_margin_bottom = rand * k
	rahmen.add_theme_stylebox_override("panel", flaeche)
	mitte.add_child(rahmen)
	return rahmen


## Überschrift eines Abschnitts in Versalien mit feiner Linie darunter.
static func abschnitt(eltern: Control, name: String, groesse: int) -> void:
	var l := text(Sprache.t(name).to_upper(), groesse, Color(AKZENT.lightened(0.25), 0.95))
	l.add_theme_font_override("font", gesperrt(4, 0.3))
	eltern.add_child(l)
	var linie := ColorRect.new()
	linie.color = Color(1, 1, 1, 0.08)
	linie.custom_minimum_size = Vector2(0, 1)
	linie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eltern.add_child(linie)


## Leises Klicken, wenn ein Knopf in bereich den Fokus bekommt (klick = Methode der Seite, die die Ruhezeit kennt).
static func klicken(seite: Node, bereich: Node, klick: Callable) -> AudioStreamPlayer:
	var tick := AudioStreamPlayer.new()
	tick.stream = Klang.klick()
	tick.volume_db = -20.0
	seite.add_child(tick)
	for b: Button in bereich.find_children("*", "Button", true, false):
		b.focus_entered.connect(klick)
	return tick


static func knopf(text: String, groesse: int, mindest: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = mindest
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("font_size", groesse)
	b.add_theme_color_override("font_color", Color(KNOCHEN, 0.8))
	b.add_theme_color_override("font_hover_color", KNOCHEN)
	b.add_theme_color_override("font_focus_color", KNOCHEN)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", kasten(Color(0.05, 0.055, 0.06, 0.6), Color(1, 1, 1, 0.12)))
	b.add_theme_stylebox_override("hover", kasten(Color(0.13, 0.1, 0.09, 0.8), AKZENT))
	b.add_theme_stylebox_override("focus", kasten(Color(0, 0, 0, 0), AKZENT))
	b.add_theme_stylebox_override("pressed", kasten(Color(0.3, 0.05, 0.03, 0.85), AKZENT))
	b.add_theme_stylebox_override("hover_pressed", kasten(Color(0.36, 0.06, 0.04, 0.9), AKZENT))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


static func kasten(grund: Color, kante: Color) -> StyleBoxFlat:
	var k := StyleBoxFlat.new()
	k.bg_color = grund
	k.border_color = kante
	k.border_width_left = 4
	k.content_margin_left = 16
	k.content_margin_right = 16
	return k


static func text(inhalt: String, groesse: int, farbe: Color) -> Label:
	var l := Label.new()
	l.text = inhalt
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", farbe)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", maxi(4, groesse / 8))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func abstand(hoehe: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, hoehe)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Standardschrift mit Sperrung (Abstand zwischen den Buchstaben) und etwas mehr Gewicht.
static func gesperrt(sperrung: int, gewicht := 0.0) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.spacing_glyph = sperrung
	f.variation_embolden = gewicht
	return f


## Waagerechter Verlauf von farbe nach durchsichtig (Linie unter einem Titel).
static func verlauf(groesse: Vector2, farbe: Color) -> TextureRect:
	var stufen := Gradient.new()
	stufen.colors = PackedColorArray([farbe, Color(farbe, 0.0)])
	var bild := GradientTexture2D.new()
	bild.gradient = stufen
	bild.width = 256
	bild.height = 4
	var r := TextureRect.new()
	r.texture = bild
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = groesse
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Schieberegler: dünne Schiene, rot gefüllt bis zum Griff, der Griff ein knochenweißer Riegel.
static func regler(von: float, bis: float, schritt: float, breite: float, k := 1.0) -> HSlider:
	var s := HSlider.new()
	s.min_value = von
	s.max_value = bis
	s.step = schritt
	s.custom_minimum_size = Vector2(breite, 30.0 * k)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var schiene := StyleBoxFlat.new()
	schiene.bg_color = Color(1, 1, 1, 0.12)
	schiene.content_margin_top = 2.0 * k
	schiene.content_margin_bottom = 2.0 * k
	var voll := StyleBoxFlat.new()
	voll.bg_color = AKZENT
	s.add_theme_stylebox_override("slider", schiene)
	s.add_theme_stylebox_override("grabber_area", voll)
	s.add_theme_stylebox_override("grabber_area_highlight", voll)
	var griff := _riegel(Color(KNOCHEN, 0.85), k)
	s.add_theme_icon_override("grabber", griff)
	s.add_theme_icon_override("grabber_highlight", _riegel(Color.WHITE, k))
	s.add_theme_icon_override("grabber_disabled", griff)
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return s


static func _riegel(farbe: Color, k: float) -> ImageTexture:
	var bild := Image.create(maxi(int(10 * k), 4), maxi(int(24 * k), 8), false, Image.FORMAT_RGBA8)
	bild.fill(farbe)
	return ImageTexture.create_from_image(bild)
