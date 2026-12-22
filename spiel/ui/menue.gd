class_name Hauptmenue
extends Control
## Hauptmenü: Map wählen (Zechenkolonie als Hauptmodus, der alte Bunker mit Wellen, Run durch den Bunker, Zombie-Grube
## zum Spaß, Schießstand zum Üben), Schwierigkeit, Startwaffe, Nahkampfwaffe und Beenden. Bunker und Run laden dieselbe
## Map, der Eintrag setzt Steuerung.modus. Der Eintrag mit „haupt“ steht groß oben (Türkis, Türbild ui/menuetuer.gd).
## „Anpassen“ öffnet den Waffeneditor (ui/waffeneditor.gd); oben rechts schaltet man zwischen „Frei“ (Startwaffe mit
## Aufsätzen und Resonanz aus dem Editor) und „Normal“ (nackte Startwaffe).
## Dahinter liegt eine 3D-Bühne (ui/menue_buehne.gd): ein Bunkergang, rechts steht ein Blockmann unter einer Lampe
## und zeigt, was einen in der gewählten Map erwartet.
## Mit F3 kommt man aus jeder Map hierher zurück (Steuerung.zum_menue).
## Feinschliff (nur im Menü, kostet im Spiel nichts): Auftritt aus dem Schwarzen, Hintergrund und Kamera folgen leicht
## der Maus, Staub im Lichtkegel, die Lampe flackert ab und zu, leise Bunker-Atmo, Klicks beim Wählen, Abblende zur Map.

const EINTRAEGE := [
	{"titel": "Zechenkolonie", "text": "Dieselbe Tür, ein anderer Raum: Die Kolonie baut sich um, während du kämpfst",
		"pfad": Steuerung.KOLONIE, "animation": "Walk", "haupt": true},
	{"titel": "Bunker klassisch", "text": "Wellen überleben, Schotte kaufen, den Strom einschalten", "pfad": Steuerung.BUNKER, "animation": "Walk"},
	{"titel": "Run", "text": "Von der Brecherhalle bis zur Chefetage: Proben bergen, Reaktorwesen besiegen, Schacht 9 versiegeln", "pfad": Steuerung.BUNKER,
		"modus": Steuerung.RUN, "animation": "Run"},
	{"titel": "Geisterschicht", "text": "Gruselmodus: kein Licht, nur deine Kopflampe – und die sehen sie auch", "pfad": Steuerung.BUNKER,
		"modus": Steuerung.GEISTER, "animation": "Idle_Attack"},
	{"titel": "Zombie-Grube", "text": "Nur zum Spaß: von oben in die Grube schießen, kein Körperkontakt", "pfad": Steuerung.GRUBE, "animation": "Idle_Attack"},
	{"titel": "Schießstand", "text": "Waffen testen: Ziele, Entfernungen, Schaden je Sekunde", "pfad": Steuerung.SCHIESSSTAND, "animation": "Idle"},
]
const KNOCHEN := UiStil.KNOCHEN
const AKZENT := UiStil.AKZENT
const KOLONIE_FARBE := Color(0.27, 0.92, 0.85)   ## Türkis von Schacht 09: gehört im Menü nur dem Hauptmodus
## Schleier über der 3D-Bühne: links dunkel, damit die Schrift gut lesbar bleibt, dazu Nebelschwaden, Vignette,
## ein Hauch Rot von unten und feines Filmkorn.
const GRUND_SHADER := """
shader_type canvas_item;
uniform vec2 blick = vec2(0.0);  // Mausversatz: Schwaden ziehen leicht gegen die Kamera
float zufall(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float wert(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(zufall(i), zufall(i + vec2(1.0, 0.0)), f.x), mix(zufall(i + vec2(0.0, 1.0)), zufall(i + vec2(1.0, 1.0)), f.x), f.y);
}
float nebel(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) { s += a * wert(p); p *= 2.03; a *= 0.5; }
	return s;
}
void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.025;
	float n = nebel(uv * vec2(3.0, 2.0) + vec2(t, -t * 0.4) - blick * 0.06);
	float links = smoothstep(0.66, 0.02, uv.x) * (0.7 + 0.2 * n);
	float rand = smoothstep(0.38, 1.0, length((uv - vec2(0.55, 0.5)) * vec2(1.15, 1.0)));
	float deckung = clamp(links + rand * 0.85, 0.0, 0.95);
	vec3 farbe = mix(vec3(0.008, 0.01, 0.012), vec3(0.05, 0.06, 0.065), n * 0.6);
	farbe += vec3(0.16, 0.015, 0.008) * smoothstep(0.7, 1.0, uv.y) * (0.4 + 0.6 * n);
	deckung = max(deckung, 0.35 * smoothstep(0.75, 1.0, uv.y));
	farbe += (zufall(uv * 900.0 + fract(TIME) * 17.0) - 0.5) * 0.03;
	COLOR = vec4(farbe, deckung);
}
"""
const FEIN := UiStil.FEIN   ## dunkles Rot für Verläufe

var eintraege: Array[Button] = []
var stufen: Array[Button] = []
var startwahl: Button             ## zeigt die Startwaffe; Klick nimmt die nächste
var _waffen_text: Label
var nahkampfwahl: Button          ## zeigt die Nahkampfwaffe (V); Klick nimmt die nächste
var _nahkampf_text: Label
var _hieb_titel: Label             ## „Nahkampf (V)“ mit der Taste der Belegung
var _tasten_stand := -1
var _ausruestung_text: Label
var anpassen: Button               ## öffnet den Waffeneditor
var editor: Waffeneditor
var bestwerte: Button               ## öffnet Bestwerte und Herausforderungen (ui/bestenseite.gd)
var raumbuch: Button                ## öffnet das Raumbuch der Kolonie (ui/raumbuch.gd)
var einstellungen: Button           ## öffnet die Einstellungen (ui/einstellungsmenue.gd)
var frei_knopf: Button
var normal_knopf: Button
var sprach_knoepfe := {}             ## Sprachcode → Button (Deutsch / English, oben rechts)
var _schalter: Control
var _sprachwahl: Control           ## Deutsch / English, verschwindet hinter dem Waffeneditor
var _figur_viewport: SubViewport
var figur: Blockfigur
var _etikett: Label
var _probe := 0                      ## Nummer der Probe auf dem Etikett unter dem Blockmann
var _zufall := RandomNumberGenerator.new()
# Feinschliff
var _grund_stoff: ShaderMaterial
var _rand: MarginContainer
var _blende: ColorRect               ## Schwarz über allem: Auftritt und Abblende zur Map
var _kegel: SpotLight3D
var _kegel_kraft := 9.0
var _kamera: Camera3D
var buehne: MenueBuehne              ## 3D-Bunkergang hinter dem Menü (ui/menue_buehne.gd)
var _blick := Vector2.ZERO           ## geglättete Mausposition (-1 … 1)
var _zeit := 0.0
var _flackern_in := 4.0
var _tropfen_in := 7.0
var _atmo: AudioStreamPlayer
var _tick: AudioStreamPlayer
var _bestaetigen: AudioStreamPlayer
var _tropfen: AudioStreamPlayer
var _ruhig_bis := 0                  ## bis dahin keine Klicks (erster Fokus beim Laden)
var startet := false                 ## Abblende zur Map läuft schon


func _ready() -> void:
	add_to_group(Steuerung.GRUPPE_MENUE)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_zufall.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ruhig_bis = Time.get_ticks_msec() + 600
	_vorschau()
	_hintergrund()
	_spalte()
	_modus_schalter()
	_sprach_schalter()
	_klang()
	_auftritt()
	resized.connect(_einpassen)
	_einpassen()
	eintraege[0].grab_focus.call_deferred()


func _hintergrund() -> void:
	var grund := ColorRect.new()
	var stoff := ShaderMaterial.new()
	stoff.shader = Shader.new()
	stoff.shader.code = GRUND_SHADER
	_grund_stoff = stoff
	grund.material = stoff
	grund.set_anchors_preset(Control.PRESET_FULL_RECT)
	grund.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grund)


## Die Spalte braucht rund 1200 Zeilen. In kleineren Fenstern wird sie als Ganzes kleiner, damit alles sichtbar bleibt.
func _einpassen() -> void:
	if _rand == null or size.y <= 0.0:
		return
	var k := minf(1.0, minf(size.y / _rand.get_combined_minimum_size().y, size.x / 1920.0))
	_rand.scale = Vector2(k, k)
	_rand.anchor_right = 0.55 / k
	_rand.anchor_bottom = 1.0 / k


## Linke Spalte: Titel, Maps, Schwierigkeit, Beenden.
func _spalte() -> void:
	var rand := MarginContainer.new()
	rand.set_anchors_preset(Control.PRESET_FULL_RECT)
	rand.anchor_right = 0.55
	for seite in ["left", "top", "bottom"]:
		rand.add_theme_constant_override("margin_" + seite, 110 if seite == "left" else 34)
	rand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rand)
	_rand = rand
	var spalte := VBoxContainer.new()
	spalte.alignment = BoxContainer.ALIGNMENT_CENTER
	spalte.add_theme_constant_override("separation", 7)
	rand.add_child(spalte)
	var kopf := _text("SPERRGEBIET  ·  EBENE −9", 15, Color(AKZENT, 0.95))
	kopf.add_theme_font_override("font", _gesperrt(6, 0.3))
	spalte.add_child(kopf)
	var titel := _text("SCHACHT 9", 104, KNOCHEN)
	titel.add_theme_font_override("font", _gesperrt(12, 0.5))
	titel.add_theme_constant_override("outline_size", 0)
	titel.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	titel.add_theme_constant_override("shadow_offset_x", 0)
	titel.add_theme_constant_override("shadow_offset_y", 5)
	titel.add_theme_constant_override("shadow_outline_size", 6)
	spalte.add_child(titel)
	var unterzeile := _text("Forschungsbunker  ·  Zombie-Survival", 21, Color(KNOCHEN, 0.6))
	unterzeile.add_theme_font_override("font", _gesperrt(2))
	spalte.add_child(unterzeile)
	spalte.add_child(_verlauf(Vector2(520, 2), AKZENT))
	spalte.add_child(_abstand(18))
	for e in EINTRAEGE:
		var knopf := _eintrag(e.titel, e.text, eintraege.size() + 1, e.get("haupt", false))
		var pfad: String = e.pfad
		var animation: String = e.animation
		var modus: String = e.get("modus", Steuerung.WELLEN)
		knopf.pressed.connect(starten.bind(modus, pfad))
		knopf.focus_entered.connect(_zeige.bind(animation))
		knopf.mouse_entered.connect(knopf.grab_focus)
		spalte.add_child(knopf)
		eintraege.append(knopf)
	spalte.add_child(_abstand(12))
	spalte.add_child(_text("Schwierigkeit in Kolonie, Bunker und Run", 18, Color(KNOCHEN, 0.55)))
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 10)
	spalte.add_child(reihe)
	var gruppe := ButtonGroup.new()
	for i in Wellen.STUFEN_NAMEN.size():
		var b := _knopf(Wellen.STUFEN_NAMEN[i], 20, Vector2(150, 46))
		b.toggle_mode = true
		b.button_group = gruppe
		b.button_pressed = i == Steuerung.schwierigkeit
		b.pressed.connect(Steuerung.setze_schwierigkeit.bind(i))
		reihe.add_child(b)
		stufen.append(b)
	spalte.add_child(_abstand(4))
	spalte.add_child(_text("Startwaffe (alle wählbar; weitere hängen unter Tage an den Wänden)", 18, Color(KNOCHEN, 0.55)))
	var waffen_reihe := HBoxContainer.new()
	waffen_reihe.add_theme_constant_override("separation", 10)
	spalte.add_child(waffen_reihe)
	var zurueck := _knopf("<", 24, Vector2(56, 46))
	zurueck.pressed.connect(waffe_waehlen.bind(-1))
	waffen_reihe.add_child(zurueck)
	startwahl = _knopf("", 22, Vector2(300, 46))
	startwahl.pressed.connect(waffe_waehlen.bind(1))
	waffen_reihe.add_child(startwahl)
	var vor := _knopf(">", 24, Vector2(56, 46))
	vor.pressed.connect(waffe_waehlen.bind(1))
	waffen_reihe.add_child(vor)
	anpassen = _knopf("Anpassen", 22, Vector2(170, 46))
	anpassen.pressed.connect(editor_oeffnen)
	waffen_reihe.add_child(anpassen)
	_waffen_text = _text("", 16, Color(1, 1, 1, 0.5))
	_waffen_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_waffen_text.custom_minimum_size.x = 200
	_waffen_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	waffen_reihe.add_child(_abstand(4))
	waffen_reihe.add_child(_waffen_text)
	_ausruestung_text = _text("", 17, Color(KNOCHEN, 0.6))
	spalte.add_child(_ausruestung_text)
	var hieb_reihe := HBoxContainer.new()
	hieb_reihe.add_theme_constant_override("separation", 10)
	spalte.add_child(hieb_reihe)
	_hieb_titel = _text("", 18, Color(KNOCHEN, 0.55))
	_hieb_titel.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # übersetzt _tasten_zeigen
	_hieb_titel.custom_minimum_size.x = 150
	_hieb_titel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hieb_reihe.add_child(_hieb_titel)
	_tasten_zeigen()
	var hieb_zurueck := _knopf("<", 22, Vector2(48, 40))
	hieb_zurueck.pressed.connect(nahkampf_waehlen.bind(-1))
	hieb_reihe.add_child(hieb_zurueck)
	nahkampfwahl = _knopf("", 20, Vector2(230, 40))
	nahkampfwahl.pressed.connect(nahkampf_waehlen.bind(1))
	hieb_reihe.add_child(nahkampfwahl)
	var hieb_vor := _knopf(">", 22, Vector2(48, 40))
	hieb_vor.pressed.connect(nahkampf_waehlen.bind(1))
	hieb_reihe.add_child(hieb_vor)
	_nahkampf_text = _text("", 16, Color(1, 1, 1, 0.5))
	_nahkampf_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_nahkampf_text.custom_minimum_size.x = 260
	_nahkampf_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hieb_reihe.add_child(_abstand(4))
	hieb_reihe.add_child(_nahkampf_text)
	_startwaffe_zeigen()
	spalte.add_child(_abstand(12))
	var ende := _knopf("Beenden", 20, Vector2(150, 46))
	ende.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ende.pressed.connect(_beenden)
	var aktionen := HBoxContainer.new()
	aktionen.add_theme_constant_override("separation", 12)
	spalte.add_child(aktionen)
	aktionen.add_child(ende)
	var skills := _knopf("Skilltree", 20, Vector2(150, 46))
	aktionen.add_child(skills)
	skills.pressed.connect(func():
		if has_node("Skillmenue"):
			return
		var fenster := Skillmenue.new()
		fenster.name = "Skillmenue"
		fenster.menue = self
		add_child(fenster)
		fenster.tree_exited.connect(_fokus_zurueck.bind(skills)))
	bestwerte = _knopf("Herausforderungen", 20, Vector2(230, 46))
	aktionen.add_child(bestwerte)
	bestwerte.pressed.connect(bestwerte_oeffnen)
	raumbuch = _knopf("Raumbuch", 20, Vector2(150, 46))
	aktionen.add_child(raumbuch)
	raumbuch.pressed.connect(raumbuch_oeffnen)
	einstellungen = _knopf("Einstellungen", 20, Vector2(180, 46))
	aktionen.add_child(einstellungen)
	einstellungen.pressed.connect(einstellungen_oeffnen)
	spalte.add_child(_abstand(8))
	spalte.add_child(_text("Pfeiltasten und Enter, Gamepad oder Maus · F2 Grafikstufe · F11 Vollbild · im Spiel: Esc Pause, F3 zurück hierher, Mausrad Waffe wechseln", 16, Color(1, 1, 1, 0.35)))
	# leiser Klick bei jedem Knopf der Spalte (Editor und Skilltree bleiben wie sie sind)
	for b: Button in spalte.find_children("*", "Button", true, false):
		b.focus_entered.connect(_klick)


## Nächste (schritt = 1) oder vorige Startwaffe; wird gespeichert und gilt ab der nächsten Map.
func waffe_waehlen(schritt: int) -> void:
	var waffen := Arsenal.startwahl(Steuerung.frei)
	Steuerung.setze_startwaffe(waffen[posmod(waffen.find(Steuerung.startwaffe) + schritt, waffen.size())])
	_startwaffe_zeigen()


## Nächste oder vorige Nahkampfwaffe (Taste V im Spiel); gespeichert wie die Startwaffe.
func nahkampf_waehlen(schritt: int) -> void:
	var liste := Nahkampf.startwahl(Steuerung.frei)
	Steuerung.setze_nahkampf(liste[posmod(liste.find(Steuerung.nahkampf_start()) + schritt, liste.size())])
	_startwaffe_zeigen()


func _startwaffe_zeigen() -> void:
	if nahkampfwahl:
		var n := Nahkampf.laden(Steuerung.nahkampf_start())
		nahkampfwahl.text = n.name
		_nahkampf_text.text = n.beschreibung
	var d := Steuerung.startwaffe_daten()
	startwahl.text = d.name
	_waffen_text.text = tr("%s · %d Schuss") % [tr(d.beschreibung), d.magazin]
	if Steuerung.frei:
		_ausruestung_text.text = tr("Frei: ") + Ausruestung.zusammenfassung(Steuerung.ausruestung_von(Steuerung.startwaffe)) \
			+ tr(" · %d Punkte zum Start") % Konto.START_FREI
	else:
		_ausruestung_text.text = "Normal: nackte Waffe, Aufsätze und Resonanz gibt es unter Tage"


## Waffeneditor über dem Menü öffnen (der Schalter oben rechts bleibt sichtbar).
func editor_oeffnen() -> void:
	if editor:
		return
	editor = Waffeneditor.new()
	editor.menue = self
	_figur_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	figur.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(editor)
	move_child(editor, _schalter.get_index())
	_sprachwahl.visible = false
	editor.geschlossen.connect(func():
		editor = null
		_sprachwahl.visible = true
		_figur_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		figur.process_mode = Node.PROCESS_MODE_INHERIT
		_startwaffe_zeigen()
		anpassen.grab_focus())


## Bestwerte, Herausforderungen und Lackierungen über dem Menü öffnen.
func bestwerte_oeffnen() -> Bestenseite:
	var seite := get_node_or_null("Bestenseite") as Bestenseite
	if seite or startet:
		return seite
	seite = Bestenseite.new()
	seite.name = "Bestenseite"
	add_child(seite)
	seite.geschlossen.connect(bestwerte.grab_focus)
	return seite


## Raumbuch der Zechenkolonie über dem Menü öffnen: Räume, Umbaukarten und Schichtbefehle, frei und gesperrt.
func raumbuch_oeffnen() -> Raumbuch:
	var seite := get_node_or_null("Raumbuch") as Raumbuch
	if seite or startet:
		return seite
	seite = Raumbuch.new()
	seite.name = "Raumbuch"
	add_child(seite)
	seite.geschlossen.connect(raumbuch.grab_focus)
	return seite


## Einstellungen über dem Menü öffnen (Maus, Sichtfeld, Ton, Grafik).
func einstellungen_oeffnen() -> Einstellungsmenue:
	var seite := get_node_or_null("Einstellungsmenue") as Einstellungsmenue
	if seite or startet:
		return seite
	seite = Einstellungsmenue.new()
	seite.name = "Einstellungsmenue"
	add_child(seite)
	seite.geschlossen.connect(einstellungen.grab_focus)
	return seite


## Schalter oben rechts: Frei (mit Ausrüstung spawnen) oder Normal (nackte Waffe). Wird gespeichert.
func modus_setzen(an: bool) -> void:
	Steuerung.setze_frei(an)
	frei_knopf.set_pressed_no_signal(an)
	normal_knopf.set_pressed_no_signal(not an)
	_startwaffe_zeigen()
	if editor:
		editor.modus_gewechselt()


func _modus_schalter() -> void:
	var kasten := VBoxContainer.new()
	kasten.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	kasten.offset_left = -430
	kasten.offset_right = -60
	kasten.offset_top = 46
	kasten.offset_bottom = 150
	kasten.add_theme_constant_override("separation", 6)
	add_child(kasten)
	_schalter = kasten
	kasten.add_child(_text("Spawn", 16, Color(KNOCHEN, 0.5)))
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 8)
	kasten.add_child(reihe)
	var gruppe := ButtonGroup.new()
	gruppe.allow_unpress = false
	frei_knopf = _knopf("Frei", 22, Vector2(176, 48))
	normal_knopf = _knopf("Normal", 22, Vector2(176, 48))
	for b: Button in [frei_knopf, normal_knopf]:
		b.toggle_mode = true
		b.button_group = gruppe
		reihe.add_child(b)
	frei_knopf.button_pressed = Steuerung.frei
	normal_knopf.button_pressed = not Steuerung.frei
	frei_knopf.pressed.connect(modus_setzen.bind(true))
	normal_knopf.pressed.connect(modus_setzen.bind(false))
	var hinweis := _text("Frei: mit Aufsätzen und Resonanz aus dem Editor\nNormal: mit nackter Startwaffe", 14, Color(1, 1, 1, 0.35))
	kasten.add_child(hinweis)


## Sprachwahl oben rechts unter dem Spawn-Schalter. Die Namen stehen immer in ihrer eigenen Sprache.
func _sprach_schalter() -> void:
	var kasten := VBoxContainer.new()
	kasten.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	kasten.offset_left = -430
	kasten.offset_right = -60
	kasten.offset_top = 176
	kasten.offset_bottom = 250
	kasten.add_theme_constant_override("separation", 6)
	add_child(kasten)
	_sprachwahl = kasten
	kasten.add_child(_text("Sprache", 16, Color(KNOCHEN, 0.5)))
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 8)
	kasten.add_child(reihe)
	var gruppe := ButtonGroup.new()
	gruppe.allow_unpress = false
	for code: String in Sprache.SPRACHEN:
		var b := _knopf(Sprache.SPRACHEN[code], 20, Vector2(176, 44))
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.toggle_mode = true
		b.button_group = gruppe
		b.button_pressed = code == Sprache.aktuell
		b.pressed.connect(sprache_setzen.bind(code))
		b.focus_entered.connect(_klick)
		reihe.add_child(b)
		sprach_knoepfe[code] = b


## Sprache der Oberfläche umstellen (wird gespeichert). Feste Texte stellt Godot selbst um, zusammengesetzte hier.
func sprache_setzen(code: String) -> void:
	Sprache.setze(code)
	Steuerung._speichern()
	for c: String in sprach_knoepfe:
		(sprach_knoepfe[c] as Button).set_pressed_no_signal(c == Sprache.aktuell)
	_startwaffe_zeigen()
	_etikett_zeigen()
	_tasten_zeigen()


## Nach einer Seite steht der Fokus wieder auf ihrem Knopf (das Gamepad braucht einen Fokus); nicht, wenn das Menü geht.
func _fokus_zurueck(knopf: Control) -> void:
	if is_instance_valid(knopf) and knopf.is_inside_tree() and not startet:
		knopf.grab_focus()


## Taste der Nahkampfwaffe neben ihrem Titel (folgt Belegung, Gerät und Sprache).
func _tasten_zeigen() -> void:
	_tasten_stand = Steuerung.tasten_stand
	if _hieb_titel:
		_hieb_titel.text = tr("Nahkampf (%s)") % Steuerung.taste("nahkampf")


## Ein Map-Eintrag: Nummer, großer Name, darunter eine Zeile, worum es geht. Mit Fokus wird ein roter Verlauf
## hell, der Balken links breiter und der Text gleitet ein Stück nach rechts. Der Hauptmodus (haupt) ist höher und breiter,
## leuchtet türkis, trägt eine Zeile über dem Namen und rechts die Tür, hinter der jedes Mal ein anderer Raum steht.
func _eintrag(titel: String, text: String, nummer: int, haupt := false) -> Button:
	var farbe := KOLONIE_FARBE if haupt else AKZENT
	var knopf := _knopf("", 30, Vector2(960, 132) if haupt else Vector2(620, 66))
	var grund := _kasten(Color(0.012, 0.05, 0.052, 0.72) if haupt else Color(0.03, 0.035, 0.04, 0.35), Color(farbe, 0.3 if haupt else 0.0))
	grund.border_width_left = 0
	if haupt:
		grund.border_width_top = 1
		grund.border_width_bottom = 1
	for art in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
		knopf.add_theme_stylebox_override(art, grund if art == "normal" or haupt else StyleBoxEmpty.new())
	var ruhe := 0.45 if haupt else 0.0         # der Hauptmodus glüht auch ohne Fokus
	var balken_ruhe := Color(farbe, 0.7) if haupt else Color(1, 1, 1, 0.14)
	var glanz := _verlauf(Vector2.ZERO, Color(farbe, 0.3) if haupt else Color(FEIN, 0.5))
	glanz.set_anchors_preset(Control.PRESET_FULL_RECT)
	glanz.stretch_mode = TextureRect.STRETCH_SCALE
	glanz.modulate.a = ruhe
	knopf.add_child(glanz)
	var balken := ColorRect.new()
	balken.color = balken_ruhe
	balken.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	balken.offset_right = 4 if haupt else 2
	balken.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knopf.add_child(balken)
	var zahl := _text("%02d" % nummer, 15, Color(farbe, 0.8) if haupt else Color(KNOCHEN, 0.35))
	zahl.add_theme_font_override("font", _gesperrt(2))
	zahl.position = Vector2(24, 17 if haupt else 12)
	knopf.add_child(zahl)
	var inhalt := VBoxContainer.new()
	inhalt.set_anchors_preset(Control.PRESET_FULL_RECT)
	inhalt.offset_left = 64
	inhalt.offset_right = -16
	inhalt.alignment = BoxContainer.ALIGNMENT_CENTER
	inhalt.add_theme_constant_override("separation", 0 if haupt else -2)
	inhalt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knopf.add_child(inhalt)
	var tuer: Menuetuer = null
	if haupt:
		var zeile := _text("HAUPTMODUS", 14, Color(farbe, 0.95))
		zeile.add_theme_font_override("font", _gesperrt(6, 0.4))
		inhalt.add_child(zeile)
		tuer = Menuetuer.new()
		tuer.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		tuer.offset_left = -114
		tuer.offset_right = -20
		tuer.offset_top = 12
		tuer.offset_bottom = -12
		knopf.add_child(tuer)
		inhalt.offset_right = -134
	var name_zeile := _text(titel, 48 if haupt else 30, KNOCHEN)
	if haupt:
		name_zeile.add_theme_font_override("font", _gesperrt(2, 0.35))
	inhalt.add_child(name_zeile)
	var worum := _text(text, 18, Color(1, 1, 1, 0.72 if haupt else 0.55))
	if haupt:
		worum.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS   # läuft nie unter die Tür
	inhalt.add_child(worum)
	var weich := func(an: bool) -> void:
		var t := knopf.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(glanz, "modulate:a", 1.0 if an else ruhe, 0.22)
		t.tween_property(balken, "offset_right", (8.0 if haupt else 5.0) if an else (4.0 if haupt else 2.0), 0.22)
		t.tween_property(balken, "color", farbe if an else balken_ruhe, 0.22)
		t.tween_property(inhalt, "offset_left", 78.0 if an else 64.0, 0.28)
		if haupt:
			tuer.laufen(an)
		else:
			t.tween_property(zahl, "modulate", Color(1.4, 0.45, 0.35, 2.6) if an else Color.WHITE, 0.22)
	knopf.focus_entered.connect(weich.bind(true))
	knopf.focus_exited.connect(weich.bind(false))
	return knopf


func _knopf(text: String, groesse: int, mindest: Vector2) -> Button:
	return UiStil.knopf(text, groesse, mindest)


func _kasten(grund: Color, kante: Color) -> StyleBoxFlat:
	return UiStil.kasten(grund, kante)


func _text(text: String, groesse: int, farbe: Color) -> Label:
	return UiStil.text(text, groesse, farbe)


func _abstand(hoehe: float) -> Control:
	return UiStil.abstand(hoehe)


# --- Blockmann rechts ---------------------------------------------------------------------------

func _vorschau() -> void:
	var rahmen := SubViewportContainer.new()
	rahmen.stretch = true
	rahmen.set_anchors_preset(Control.PRESET_FULL_RECT)
	rahmen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rahmen)
	var ansicht := SubViewport.new()
	_figur_viewport = ansicht
	ansicht.own_world_3d = true
	ansicht.msaa_3d = Viewport.MSAA_2X
	rahmen.add_child(ansicht)
	buehne = MenueBuehne.new(_zufall)
	ansicht.add_child(buehne)
	figur = buehne.figur
	_kamera = buehne.kamera
	_kegel = buehne.kegel
	_kegel_kraft = MenueBuehne.KEGEL_KRAFT
	var staub := _staub()
	staub.position = Vector3(0.1, 1.8, 0.9)
	buehne.add_child(staub)
	_etikett = _text("", 18, Color(KNOCHEN, 0.5))
	_probe = _zufall.randi_range(3, 41)
	_etikett_zeigen()
	_etikett.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_etikett.offset_left = -420
	_etikett.offset_right = -80
	_etikett.offset_top = -100
	_etikett.offset_bottom = -70
	_etikett.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_etikett)
	_zeige("Idle")


func _etikett_zeigen() -> void:
	_etikett.text = tr("Probe %02d · %s") % [_probe, tr(buehne.sorte.capitalize())]


## Der Blockmann zeigt, was einen in der Map erwartet (laufen, hochgreifen, stillstehen).
func _zeige(animation: String) -> void:
	if figur == null or figur.anim == null or not figur.anim.has_animation(animation):
		return
	figur.anim.play(animation, 0.3)


# --- Feinschliff: Schrift, Verlauf, Auftritt, Bewegung, Klang ------------------------------------

## Standardschrift mit Sperrung (Abstand zwischen den Buchstaben) und etwas mehr Gewicht.
func _gesperrt(abstand: int, gewicht := 0.0) -> FontVariation:
	return UiStil.gesperrt(abstand, gewicht)


## Waagerechter Verlauf von farbe nach durchsichtig (Linie unter dem Titel, Glanz der Einträge).
func _verlauf(groesse: Vector2, farbe: Color) -> TextureRect:
	return UiStil.verlauf(groesse, farbe)


## Feine Staubkörner, die im Lichtkegel schweben (nur dort sieht man sie, weil sie Licht brauchen).
func _staub() -> CPUParticles3D:
	var korn := QuadMesh.new()
	korn.size = Vector2(0.012, 0.012)
	var stoff := StandardMaterial3D.new()
	stoff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff.albedo_color = Color(1.0, 0.95, 0.85, 0.5)
	stoff.disable_ambient_light = true
	stoff.vertex_color_use_as_albedo = true
	korn.material = stoff
	var staub := CPUParticles3D.new()
	staub.mesh = korn
	staub.amount = 140
	staub.lifetime = 12.0
	staub.preprocess = 12.0
	staub.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	staub.emission_box_extents = Vector3(1.3, 1.7, 1.1)
	staub.direction = Vector3(0.2, 0.1, 0.0)
	staub.spread = 180.0
	staub.gravity = Vector3(0.0, -0.006, 0.0)
	staub.initial_velocity_min = 0.01
	staub.initial_velocity_max = 0.06
	staub.scale_amount_min = 0.5
	staub.scale_amount_max = 1.4
	var blenden := Gradient.new()
	blenden.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	blenden.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	staub.color_ramp = blenden
	staub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return staub


## Alles kommt aus dem Schwarzen: Spalte gleitet von links herein, Zeilen nacheinander, der Blockmann zuletzt.
func _auftritt() -> void:
	_blende = ColorRect.new()
	_blende.color = Color.BLACK
	_blende.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blende.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_blende)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_blende, "modulate:a", 0.0, 0.9).from(1.0)
	t.tween_property(_rand, "offset_left", 0.0, 0.9).from(-40.0)
	var spalte := _rand.get_child(0) as Control
	for i in spalte.get_child_count():
		var zeile := spalte.get_child(i) as CanvasItem
		zeile.modulate.a = 0.0
		t.tween_property(zeile, "modulate:a", 1.0, 0.5).set_delay(0.15 + 0.035 * i)
	_figur_viewport.get_parent().modulate.a = 0.0
	t.tween_property(_figur_viewport.get_parent(), "modulate:a", 1.0, 1.6).set_delay(0.35)
	_schalter.modulate.a = 0.0
	t.tween_property(_schalter, "modulate:a", 1.0, 0.8).set_delay(0.5)
	t.tween_property(_atmo, "volume_db", -24.0, 2.5).from(-60.0)
	t.tween_callback(_strom).set_delay(0.45)


## Strom an: erst ist nur das Notlicht da, dann springen die Lampen im Gang nacheinander an.
func _strom() -> void:
	if not is_inside_tree() or startet:
		return
	buehne.strom_an()
	_tropfen.stream = Klang.strom()
	_tropfen.volume_db = -14.0
	_tropfen.play()
	_flackern_in = 6.0


## Map starten: Modus sofort setzen, dann kurz abblenden (Bild und Klang) und wechseln.
func starten(modus: String, pfad: String) -> void:
	if startet:
		return
	startet = true
	Steuerung.modus = modus
	_bestaetigen.play()
	_abblenden(func(): Steuerung.wechseln(pfad))


func _beenden() -> void:
	if startet:
		return
	startet = true
	_abblenden(func():
		for s: AudioStreamPlayer in [_atmo, _tick, _bestaetigen, _tropfen]:
			s.stop()
		get_tree().quit())


func _abblenden(danach: Callable) -> void:
	_blende.mouse_filter = Control.MOUSE_FILTER_STOP
	move_child(_blende, -1)
	var t := create_tween().set_parallel()
	t.tween_property(_blende, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	t.tween_property(_atmo, "volume_db", -60.0, 0.45)
	t.chain().tween_callback(danach)


func _klang() -> void:
	# eigene Kopie als Schleife, die mit dem Menü verschwindet (nicht im Zwischenspeicher von Klang)
	var brummen := (load(Klang.ORDNER + "spaceEngineLow_000.ogg") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	brummen.loop = true
	_atmo = _spieler(brummen, -60.0)
	_atmo.pitch_scale = 0.8
	_atmo.play()
	_tick = _spieler(Klang.klick(), -20.0)
	_bestaetigen = _spieler(Klang.datei("woosh2.wav"), -9.0)
	_tropfen = _spieler(null, -27.0)


func _spieler(strom: AudioStream, lautstaerke: float) -> AudioStreamPlayer:
	var s := AudioStreamPlayer.new()
	s.stream = strom
	s.volume_db = lautstaerke
	add_child(s)
	return s


## Leiser Klick, wenn ein Knopf der Spalte den Fokus bekommt (nicht beim ersten Fokus nach dem Laden).
func _klick() -> void:
	if Time.get_ticks_msec() < _ruhig_bis or startet:
		return
	_tick.pitch_scale = _zufall.randf_range(0.92, 1.08)
	_tick.play()


## Bewegung im Menü: Hintergrund und Kamera folgen leicht der Maus, die Kamera atmet, die Lampe flackert manchmal,
## ab und zu tropft es irgendwo. Läuft nur, solange das Menü offen ist.
func _process(delta: float) -> void:
	_zeit += delta
	if _tasten_stand != Steuerung.tasten_stand:
		_tasten_zeigen()
	var fenster := get_viewport_rect().size
	if fenster.x > 0.0 and fenster.y > 0.0:
		var maus := get_viewport().get_mouse_position() / fenster * 2.0 - Vector2.ONE
		_blick = _blick.lerp(maus.clampf(-1.0, 1.0), 1.0 - exp(-delta * 2.5))
	_grund_stoff.set_shader_parameter("blick", _blick)
	if _kamera and editor == null:
		# langsame Fahrt vor und zurück, leichtes Atmen, dazu ein wenig Maus
		_kamera.position = MenueBuehne.KAMERA_ORT + Vector3(_blick.x * 0.18 + sin(_zeit * 0.31) * 0.05,
			-_blick.y * 0.08 + sin(_zeit * 0.47) * 0.03, sin(_zeit * 0.11) * 0.35)
		_kamera.look_at(MenueBuehne.KAMERA_ZIEL + Vector3(_blick.x * 0.1, 0.0, 0.0))
	_flackern_in -= delta
	if _flackern_in <= 0.0 and buehne.licht.strom:
		_flackern_in = _zufall.randf_range(5.0, 11.0)
		_flackern()
	_tropfen_in -= delta
	if _tropfen_in <= 0.0:
		_tropfen_in = _zufall.randf_range(6.0, 14.0)
		_tropfen.stream = Klang.datei("drip%d.ogg" % _zufall.randi_range(1, 4))
		_tropfen.volume_db = -27.0
		_tropfen.pitch_scale = _zufall.randf_range(0.85, 1.1)
		_tropfen.play()


## Die Lampe über dem Blockmann setzt kurz aus (zwei, drei Zuckungen), Kegel im Hintergrund zuckt mit.
func _flackern() -> void:
	var t := create_tween()
	for i in _zufall.randi_range(2, 4):
		var tief := _zufall.randf_range(0.15, 0.6)
		t.tween_method(_licht, 1.0, tief, 0.04)
		t.tween_method(_licht, tief, 1.0, _zufall.randf_range(0.05, 0.12))


func _licht(staerke: float) -> void:
	_kegel.light_energy = _kegel_kraft * staerke

