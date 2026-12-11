class_name Skillmenue
extends Control
## Skilltree im Hauptmenü: drei Zweige als Bäume aus Sechsecken (ui/skillknoten.gd), verbunden durch Leiterbahnen,
## in denen Energie fließt, sobald ein Knoten gelernt ist. Am Ende jedes Zweigs glüht sein Kernstück; der Ring darum
## füllt sich mit den Splittern, die im Zweig stecken. Rechts steht, was der gewählte Knoten jetzt und in der nächsten
## Stufe bringt. Klick (oder Enter) lernt die nächste Stufe für Kernsplitter (Steuerung.skilltree, wird gleich
## gespeichert). Gilt ab der nächsten Partie im Bunker. Esc oder „Zurück“ schließt die Seite.
## Neue Knoten erscheinen von selbst (Skilltree.KNOTEN mit platz und symbol). Oben wechseln Reiter zwischen den Seiten
## (Skilltree.SEITEN); Schalter (Kuriositäten) lassen sich nach dem Lernen per Klick an- und ausschalten.

const GRUND_SHADER := """
shader_type canvas_item;
uniform vec2 aufloesung = vec2(1920.0, 1080.0);
float zufall(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float hexabstand(vec2 p) { p = abs(p); return max(dot(p, normalize(vec2(1.0, 1.732))), p.x); }
vec4 hexgitter(vec2 uv) {
	vec2 r = vec2(1.0, 1.732);
	vec2 h = r * 0.5;
	vec2 a = mod(uv, r) - h;
	vec2 b = mod(uv - h, r) - h;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	return vec4(g, uv - g);
}
void fragment() {
	vec2 px = UV * aufloesung;
	vec4 h = hexgitter(px / (aufloesung.y / 24.0));
	float kante = smoothstep(0.44, 0.5, hexabstand(h.xy));
	float flimmer = zufall(h.zw);
	float welle = 0.5 + 0.5 * sin(TIME * 0.7 - length(UV - vec2(0.36, 0.62)) * 8.0 + flimmer * 2.5);
	vec3 farbe = mix(vec3(0.010, 0.011, 0.016), vec3(0.024, 0.026, 0.038), 1.0 - UV.y);
	farbe += vec3(0.045, 0.05, 0.08) * kante * (0.2 + 0.6 * welle * flimmer);
	farbe += vec3(0.07, 0.05, 0.11) * smoothstep(0.95, 0.0, length((UV - vec2(0.36, -0.05)) * vec2(1.0, 1.5)));
	farbe *= 1.0 - 0.6 * smoothstep(0.35, 1.1, length((UV - 0.5) * vec2(1.2, 1.0)));
	vec2 s = px / (aufloesung.y / 12.0) + vec2(0.0, TIME * 0.3);
	vec2 zelle = floor(s);
	vec2 ort = vec2(zufall(zelle + 1.3), zufall(zelle + 7.1));
	float staub = smoothstep(0.05, 0.0, length(fract(s) - ort)) * step(0.8, zufall(zelle));
	farbe += vec3(0.55, 0.42, 0.9) * staub * 0.22 * (0.5 + 0.5 * sin(TIME * 2.0 + zufall(zelle) * 40.0));
	COLOR = vec4(farbe, 1.0);
}
"""
const KNOCHEN := Color(0.9, 0.86, 0.76)
const HINWEIS_SCHALTER := "Gelernte Schalter schaltest du per Klick an und aus. Sie gelten ab der nächsten Partie; im freien Modus sind alle frei."
const HINWEIS_TIEFE := "Perks der Tiefenschicht wirken nur ausgerüstet. Ab Rang „Schachtmeister“ bringt jeder Rang einen Platz mehr; umstecken kostet nichts."
const GRUEN := Color(0.45, 1.0, 0.6)
const GRAU := Color(0.7, 0.7, 0.74)

var menue: Hauptmenue
var knoepfe := {}              ## Knoten → Skillknoten
var gewaehlt := ""             ## Knoten, den die Seite rechts erklärt
var _stand: Label              ## Kernsplitter (große Zahl)
var _masstab := 1.0
var _zeit := 0.0
var _grund_stoff: ShaderMaterial
var _baum: Control
var _kopf: Control             ## Rang-Leiste und Kristall neben der Zahl
var _titel: Label
var _rang: Label
var _stand_klein: Label
var _info: PanelContainer
var _info_rahmen: StyleBoxFlat
var _info_zweig: Label
var _info_name: Label
var _info_text: Label
var _info_jetzt: Label
var _info_naechste: Label
var _info_preis: Label
var _info_grund: Label
var _ziel: Label
var _kerne := {}               ## Kernstück der angezeigten Seite → Label in der Übersicht rechts unten
var _kern_zeilen: Array[Label] = []
var _zurueck: Button
var _neu: Button
var _neu_sicher_bis := 0
var _anzeige := 0.0            ## angezeigte Splitterzahl (zählt sichtbar herunter)
var _zweig_x := {}             ## Zweig → Mitte der Spalte
var _spalte_breite := 0.0
var _flaeche := Rect2()
var seite := 0                 ## angezeigte Seite (Skilltree.SEITEN)
var reiter: Array[Button] = []
var _kerne_kopf: Label
var _schalter_hinweis: Label
var _plaetze: Label            ## Tiefenschicht: belegte Ausrüst-Plätze


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_masstab = clampf(get_viewport().get_visible_rect().size.y / 1080.0, 0.6, 2.0)
	var grund := ColorRect.new()
	grund.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grund.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grund_stoff = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = GRUND_SHADER
	_grund_stoff.shader = sh
	grund.material = _grund_stoff
	add_child(grund)
	_baum = Control.new()
	_baum.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_baum.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_baum.draw.connect(_baum_zeichnen)
	add_child(_baum)
	_kopf = Control.new()
	_kopf.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_kopf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kopf.draw.connect(_kopf_zeichnen)
	add_child(_kopf)
	_titel = _text("SKILLTREE", 50, KNOCHEN)
	_titel.add_theme_font_override("font", _gesperrt(10, 0.5))
	add_child(_titel)
	_rang = _text("", 19, Color(KNOCHEN, 0.75))
	_rang.add_theme_font_override("font", _gesperrt(2))
	add_child(_rang)
	_stand = _text("0", 64, Color(0.86, 0.74, 1.0))
	_stand.add_theme_font_override("font", _gesperrt(2, 0.6))
	_stand.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_stand)
	_stand_klein = _text("Kernsplitter", 17, Color(0.86, 0.74, 1.0, 0.7))
	_stand_klein.add_theme_font_override("font", _gesperrt(3))
	_stand_klein.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_stand_klein)
	for id: String in Skilltree.KNOTEN:
		var k := Skillknoten.new()
		k.id = id
		k.kern = Skilltree.KNOTEN[id].get("kern", false)
		k.farbe = Skilltree.ZWEIG_FARBEN[Skilltree.KNOTEN[id].zweig]
		k.masstab = _masstab
		k.pressed.connect(lernen.bind(id))
		k.umlegen.connect(umlegen.bind(id))
		k.mouse_entered.connect(k.grab_focus)
		k.focus_entered.connect(_waehlen.bind(id))
		add_child(k)
		knoepfe[id] = k
	_info_bauen()
	for i in Skilltree.SEITEN.size():
		var r := _knopf(String(Skilltree.SEITEN[i].name), 18, Vector2(190, 44))
		r.toggle_mode = true
		r.pressed.connect(zeige_seite.bind(i))
		add_child(r)
		reiter.append(r)
	_plaetze = _text("", 17, Color(KNOCHEN, 0.8))
	add_child(_plaetze)
	_zurueck = _knopf("Zurück", 20, Vector2(150, 46))
	_zurueck.pressed.connect(queue_free)
	add_child(_zurueck)
	_neu = _knopf("Alles zurücksetzen", 20, Vector2(250, 46))
	_neu.pressed.connect(_zuruecksetzen)
	add_child(_neu)
	_anzeige = Steuerung.skilltree.splitter
	resized.connect(_anordnen)
	_anordnen()
	auffrischen()
	var start := String(Steuerung.skilltree.naechstes_ziel().get("id", Skilltree.KNOTEN.keys()[0]))
	zeige_seite(Skilltree.seite_von(start), start)


## Wechselt die angezeigte Seite; waehle = Knoten, der danach gewählt ist ("" = der erste der Seite).
func zeige_seite(nummer: int, waehle := "") -> void:
	seite = clampi(nummer, 0, Skilltree.SEITEN.size() - 1)
	for i in reiter.size():
		reiter[i].set_pressed_no_signal(i == seite)
	for id: String in knoepfe:
		(knoepfe[id] as Control).visible = Skilltree.seite_von(id) == seite
	# Zeilen werden nur neu beschriftet, nie versteckt: versteckte Labels mit Umbruch blähen die Erklärung rechts auf
	_kerne = {}
	for zeile in _kern_zeilen:
		zeile.text = ""
	var i := 0
	for zweig: String in seite_zweige():
		var kern := _kern_von(zweig)
		if kern != "" and i < _kern_zeilen.size():
			_kern_zeilen[i].add_theme_color_override("font_color", Skilltree.ZWEIG_FARBEN[zweig])
			_kerne[kern] = _kern_zeilen[i]
			i += 1
	if _kerne_kopf:
		_kerne_kopf.text = "KERNSTÜCKE" if i > 0 else "SCHALTER"
		_schalter_hinweis.text = HINWEIS_TIEFE if seite == 1 else (HINWEIS_SCHALTER if i == 0 else "")
	_anordnen()
	_anordnen.call_deferred()   # noch einmal, wenn die Zeilen rechts neu vermessen sind
	if waehle == "" or Skilltree.seite_von(waehle) != seite:
		var liste := Skilltree.knoten_auf_seite(seite)
		waehle = liste[0] if not liste.is_empty() else ""
	if waehle != "":
		_waehlen(waehle)
		(knoepfe[waehle] as Control).grab_focus.call_deferred()
	auffrischen()


func seite_zweige() -> Array:
	return Skilltree.SEITEN[seite].zweige


## Kernstück eines Zweigs auf der angezeigten Seite ("" = keins).
func _kern_von(zweig: String) -> String:
	for id: String in Skilltree.knoten_auf_seite(seite, zweig):
		if Skilltree.KNOTEN[id].get("kern", false):
			return id
	return ""


func _process(delta: float) -> void:
	_zeit += delta
	var ziel := float(Steuerung.skilltree.splitter)
	if absf(_anzeige - ziel) > 0.01:
		_anzeige = move_toward(_anzeige, ziel, maxf(absf(_anzeige - ziel) * 6.0, 8.0) * delta)
		_stand.text = str(roundi(_anzeige))
	if _neu_sicher_bis > 0 and Time.get_ticks_msec() > _neu_sicher_bis:
		_neu_sicher_bis = 0
		_neu.text = "Alles zurücksetzen"
	_baum.queue_redraw()
	_kopf.queue_redraw()


# --- Aufbau ----------------------------------------------------------------------------------------------

func _info_bauen() -> void:
	_info = PanelContainer.new()
	_info_rahmen = StyleBoxFlat.new()
	_info_rahmen.bg_color = Color(0.02, 0.022, 0.03, 0.88)
	_info_rahmen.border_color = Color(1, 1, 1, 0.12)
	_info_rahmen.border_width_left = 4
	_info_rahmen.border_width_top = 1
	_info_rahmen.border_width_right = 1
	_info_rahmen.border_width_bottom = 1
	_info_rahmen.corner_radius_top_right = 8
	_info_rahmen.corner_radius_bottom_right = 8
	for seite in ["left", "right", "top", "bottom"]:
		_info_rahmen.set("content_margin_" + seite, 28.0 * _masstab)
	_info.add_theme_stylebox_override("panel", _info_rahmen)
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_info)
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", int(10 * _masstab))
	_info.add_child(spalte)
	_info_zweig = _text("", 15, Color.WHITE)
	_info_zweig.add_theme_font_override("font", _gesperrt(4, 0.3))
	spalte.add_child(_info_zweig)
	_info_name = _text("", 36, KNOCHEN)
	_info_name.add_theme_font_override("font", _gesperrt(1, 0.5))
	spalte.add_child(_info_name)
	_info_text = _text("", 19, Color(KNOCHEN, 0.72))
	spalte.add_child(_info_text)
	spalte.add_child(_linie())
	_info_jetzt = _text("", 18, Color(KNOCHEN, 0.6))
	spalte.add_child(_info_jetzt)
	_info_naechste = _text("", 21, Color.WHITE)
	spalte.add_child(_info_naechste)
	_info_preis = _text("", 22, Color(0.86, 0.74, 1.0))
	spalte.add_child(_info_preis)
	_info_grund = _text("", 18, GRUEN)
	spalte.add_child(_info_grund)
	var luft := Control.new()
	luft.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spalte.add_child(luft)
	# Übersicht der Kernstücke: das große Ziel jedes Zweigs, immer sichtbar
	var kopf := _text("KERNSTÜCKE", 14, Color(KNOCHEN, 0.5))
	kopf.add_theme_font_override("font", _gesperrt(4, 0.3))
	spalte.add_child(kopf)
	_kerne_kopf = kopf
	for zweig: String in Skilltree.SEITEN[0].zweige:
		var l := _text("", 16, Skilltree.ZWEIG_FARBEN[zweig])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		spalte.add_child(l)
		_kern_zeilen.append(l)
	_schalter_hinweis = _text("", 16, Color(KNOCHEN, 0.6))
	_schalter_hinweis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spalte.add_child(_schalter_hinweis)
	spalte.add_child(_linie())
	_ziel = _text("", 17, Color(KNOCHEN, 0.6))
	spalte.add_child(_ziel)
	for l: Label in [_info_text, _info_jetzt, _info_naechste, _info_grund, _ziel, _info_name]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Alles nach der Fenstergröße setzen: Kopf oben, drei Spalten mit den Bäumen, rechts die Erklärung.
func _anordnen() -> void:
	var k := _masstab
	var breite := size.x
	var hoehe := size.y
	var rand := 70.0 * k
	var info_breite := clampf(breite * 0.25, 380.0 * k, 520.0 * k)
	_flaeche = Rect2(rand, 175.0 * k, breite - rand * 2.0 - info_breite - 36.0 * k, hoehe - 175.0 * k - 92.0 * k)
	_titel.position = Vector2(rand, 34.0 * k)
	_rang.position = Vector2(rand + 4.0 * k, 104.0 * k)
	var rechts := breite - rand
	_stand.size = Vector2(400.0 * k, 0)
	_stand.position = Vector2(rechts - _stand.size.x, 22.0 * k)
	_stand_klein.size = Vector2(400.0 * k, 0)
	_stand_klein.position = Vector2(rechts - _stand_klein.size.x, 108.0 * k)
	_info.position = Vector2(rechts - info_breite, _flaeche.position.y)
	_info.custom_minimum_size = Vector2(info_breite, _flaeche.size.y)   # vom Maß, nicht von size: die kann noch aufgebläht sein
	_info.size = _info.custom_minimum_size
	var zweige := seite_zweige()
	_spalte_breite = _flaeche.size.x / zweige.size()
	_zweig_x = {}
	for i in zweige.size():
		_zweig_x[zweige[i]] = _flaeche.position.x + _spalte_breite * (i + 0.5)
	for i in reiter.size():
		reiter[i].position = Vector2(rand + (440.0 + 205.0 * i) * k, 40.0 * k)
	_plaetze.position = Vector2(rand + (440.0 + 205.0 * reiter.size()) * k, 50.0 * k)
	var oben := _flaeche.position.y + 156.0 * k
	var kern_y := _flaeche.end.y - 88.0 * k
	var schritt := (kern_y - oben) / 4.2
	for id: String in knoepfe:
		var kn: Skillknoten = knoepfe[id]
		if not _zweig_x.has(Skilltree.KNOTEN[id].zweig) or Skilltree.seite_von(id) != seite:
			continue
		var platz: Vector2i = Skilltree.KNOTEN[id].get("platz", Vector2i.ZERO)
		var mitte := Vector2(_zweig_x[Skilltree.KNOTEN[id].zweig] + platz.x * _spalte_breite * 0.29,
			kern_y if kn.kern else oben + platz.y * schritt)
		kn.size = Vector2(minf(_spalte_breite * 0.42, (230.0 if kn.kern else 180.0) * k), kn.radius() * 2.24 + 48.0 * k)
		kn.position = mitte - Vector2(kn.size.x * 0.5, kn.radius() * 1.12)
	_zurueck.position = Vector2(rand, hoehe - 66.0 * k)
	_neu.position = Vector2(rand + 170.0 * k, hoehe - 66.0 * k)
	_grund_stoff.set_shader_parameter("aufloesung", size)


# --- Zeichnen --------------------------------------------------------------------------------------------

func _mitte_von(id: String) -> Vector2:
	var kn: Skillknoten = knoepfe[id]
	return kn.position + kn.mitte()


## Spalten, Zweig-Köpfe und Leiterbahnen zwischen den Knoten.
func _baum_zeichnen() -> void:
	var k := _masstab
	var baum := Steuerung.skilltree
	var schrift := get_theme_default_font()
	for zweig: String in seite_zweige():
		var farbe: Color = Skilltree.ZWEIG_FARBEN[zweig]
		var x: float = _zweig_x[zweig]
		var spalte := Rect2(x - _spalte_breite * 0.5 + 10.0 * k, _flaeche.position.y, _spalte_breite - 20.0 * k, _flaeche.size.y)
		var kasten := StyleBoxFlat.new()
		kasten.bg_color = Color(farbe, 0.03)
		kasten.border_color = Color(farbe, 0.1)
		kasten.set_border_width_all(1)
		kasten.border_width_top = int(3 * k)
		kasten.set_corner_radius_all(int(8 * k))
		_baum.draw_style_box(kasten, spalte)
		var glanz := Rect2(spalte.position, Vector2(spalte.size.x, 90.0 * k))
		_baum.draw_rect(glanz, Color(farbe, 0.05))
		var name := tr(Skilltree.ZWEIG_NAMEN[zweig]).to_upper()
		var y := _flaeche.position.y + 42.0 * k
		_baum.draw_string_outline(schrift, Vector2(spalte.position.x, y), name, HORIZONTAL_ALIGNMENT_CENTER, spalte.size.x, int(28 * k), 6, Color(0, 0, 0, 0.7))
		_baum.draw_string(schrift, Vector2(spalte.position.x, y), name, HORIZONTAL_ALIGNMENT_CENTER, spalte.size.x, int(28 * k), farbe)
		_baum.draw_string(schrift, Vector2(spalte.position.x, y + 26.0 * k), tr(Skilltree.ZWEIG_UNTERTITEL[zweig]),
			HORIZONTAL_ALIGNMENT_CENTER, spalte.size.x, int(15 * k), Color(KNOCHEN, 0.5))
		var zeile := tr("%d Kernsplitter im Zweig") % baum.einsatz(zweig)
		for id: String in Skilltree.knoten_auf_seite(seite, zweig):
			var schwelle: int = Skilltree.KNOTEN[id].get("einsatz", 0)
			if schwelle > 0 and baum.einsatz(zweig) < schwelle:
				zeile = tr("%d / %d Kernsplitter bis zum Kernstück") % [baum.einsatz(zweig), schwelle]
		_baum.draw_string(schrift, Vector2(spalte.position.x, y + 52.0 * k), zeile,
			HORIZONTAL_ALIGNMENT_CENTER, spalte.size.x, int(15 * k), Color(farbe, 0.75))
	# Leiterbahnen: vom Knoten nach unten, quer, dann senkrecht in den nächsten
	for id: String in knoepfe:
		var vorher: String = Skilltree.KNOTEN[id].get("braucht", "")
		if vorher == "" or not knoepfe.has(vorher) or Skilltree.seite_von(id) != seite or Skilltree.seite_von(vorher) != seite:
			continue
		var farbe: Color = Skilltree.ZWEIG_FARBEN[Skilltree.KNOTEN[id].zweig]
		var a := _mitte_von(vorher) + Vector2(0, (knoepfe[vorher] as Skillknoten).radius() + 40.0 * k)   # unter dem Namen
		var b := _mitte_von(id) - Vector2(0, (knoepfe[id] as Skillknoten).radius() * (1.36 if (knoepfe[id] as Skillknoten).kern else 1.0))
		var knick := lerpf(a.y, b.y, 0.5)
		var bahn := PackedVector2Array([a, Vector2(a.x, knick), Vector2(b.x, knick), b])
		var gelernt := baum.stufe(id) > 0
		var offen := baum.stufe(vorher) >= int(Skilltree.KNOTEN[id].get("braucht_stufe", 1))
		if gelernt:
			_baum.draw_polyline(bahn, Color(farbe, 0.16), 10.0 * k, true)
			_baum.draw_polyline(bahn, farbe, 3.0 * k, true)
			_impulse(bahn, farbe, id.hash() % 100 / 100.0)
		elif offen:
			_baum.draw_polyline(bahn, Color(farbe, 0.45), 2.0 * k, true)
			_impulse(bahn, Color(farbe, 0.5), id.hash() % 100 / 100.0, 0.5)
		else:
			_gestrichelt(bahn, Color(1, 1, 1, 0.13), 2.0 * k)


## Lichtpunkte, die durch eine Leiterbahn wandern.
func _impulse(bahn: PackedVector2Array, farbe: Color, versatz: float, tempo := 1.0) -> void:
	var laenge := 0.0
	for i in bahn.size() - 1:
		laenge += bahn[i].distance_to(bahn[i + 1])
	for n in 2:
		var weg := fposmod(_zeit * 0.45 * tempo + versatz + n * 0.5, 1.0) * laenge
		for i in bahn.size() - 1:
			var stueck := bahn[i].distance_to(bahn[i + 1])
			if weg <= stueck:
				var p := bahn[i].lerp(bahn[i + 1], weg / maxf(stueck, 0.001))
				_baum.draw_circle(p, 7.0 * _masstab, Color(farbe, 0.18))
				_baum.draw_circle(p, 3.0 * _masstab, farbe.lightened(0.5))
				break
			weg -= stueck


func _gestrichelt(bahn: PackedVector2Array, farbe: Color, breite: float) -> void:
	for i in bahn.size() - 1:
		_baum.draw_dashed_line(bahn[i], bahn[i + 1], farbe, breite, 8.0 * _masstab, true)


## Rang-Leiste unter dem Titel und Kristall neben der Splitterzahl.
func _kopf_zeichnen() -> void:
	var k := _masstab
	var baum := Steuerung.skilltree
	var r := Skilltree.rang(baum.eingesetzt())
	var links := Vector2(70.0 * k + 4.0 * k, 140.0 * k)
	var breite := 420.0 * k
	_kopf.draw_rect(Rect2(links, Vector2(breite, 6.0 * k)), Color(1, 1, 1, 0.08))
	var anteil := 1.0
	if int(r.bis) > 0:
		anteil = float(baum.eingesetzt() - int(r.von)) / float(int(r.bis) - int(r.von))
	var voll := Color(0.86, 0.74, 1.0)
	_kopf.draw_rect(Rect2(links, Vector2(breite * anteil, 6.0 * k)), voll)
	_kopf.draw_circle(links + Vector2(breite * anteil, 3.0 * k), 7.0 * k, Color(voll, 0.25 + 0.15 * sin(_zeit * 3.0)))
	var spitze := _stand.position + Vector2(_stand.size.x - _stand.get_minimum_size().x - 42.0 * k, 48.0 * k)
	Skillbilder.zeichnen(_kopf, "kristall", spitze, 26.0 * k, voll, 3.0 * k)
	_kopf.draw_circle(spitze, 34.0 * k, Color(voll, 0.05 + 0.03 * sin(_zeit * 2.0)))


# --- Zustand ----------------------------------------------------------------------------------------------

func auffrischen() -> void:
	var baum := Steuerung.skilltree
	_stand.text = str(roundi(_anzeige))
	var r := Skilltree.rang(baum.eingesetzt())
	if int(r.bis) > 0:
		_rang.text = tr("Rang %d  ·  %s   —   noch %d Kernsplitter bis Rang %d") % [r.nummer, tr(r.titel), int(r.bis) - baum.eingesetzt(), int(r.nummer) + 1]
	else:
		_rang.text = tr("Rang %d  ·  %s") % [r.nummer, tr(r.titel)]
	for id: String in knoepfe:
		var kn: Skillknoten = knoepfe[id]
		var n := baum.stufe(id)
		var hoch := Skilltree.max_stufe(id)
		var grund := baum.hindernis(id)
		var zustand := Skillknoten.Zustand.GESPERRT
		if n >= hoch:
			zustand = Skillknoten.Zustand.VOLL
		elif grund == "":
			zustand = Skillknoten.Zustand.LERNBAR
		elif grund == "Zu wenig Kernsplitter":
			zustand = Skillknoten.Zustand.TEUER
		var schwelle: int = Skilltree.KNOTEN[id].get("einsatz", 0)
		var fortschritt := float(baum.einsatz(Skilltree.KNOTEN[id].zweig)) / schwelle if schwelle > 0 else 0.0
		kn.schalter = Skilltree.ist_schalter(id) or Skilltree.ist_ausruestbar(id)
		kn.aus = (baum.verfuegbar(id) and not baum.ist_an(id)) or (Skilltree.ist_ausruestbar(id) and n > 0 and not baum.ausgeruestet(id))
		if baum.verfuegbar(id):   # freier Modus: Schalter ohne Lernen
			zustand = Skillknoten.Zustand.VOLL
			n = hoch
		kn.zeigen(zustand, n, hoch, fortschritt)
	_ziel.text = baum.ziel_text()
	_plaetze.visible = seite == 1
	_plaetze.text = tr("Ausgerüstet: %d / %d Plätze") % [baum.belegt(), baum.plaetze()]
	for id: String in _kerne:
		var k: Dictionary = Skilltree.KNOTEN[id]
		var stand := tr("gelernt") if baum.stufe(id) > 0 else "%d / %d" % [mini(baum.einsatz(k.zweig), int(k.einsatz)), k.einsatz]
		(_kerne[id] as Label).text = "%s  ·  %s\n%s" % [tr(k.name), stand, tr(k.text)]
		(_kerne[id] as Label).modulate.a = 1.0 if baum.stufe(id) > 0 or baum.hindernis(id) == "" else 0.8
	if gewaehlt != "":
		_waehlen(gewaehlt)


## Rechts erklären, was ein Knoten jetzt bringt und was die nächste Stufe kostet.
func _waehlen(id: String) -> void:
	if not Skilltree.KNOTEN.has(id):
		return
	gewaehlt = id
	var baum := Steuerung.skilltree
	var k: Dictionary = Skilltree.KNOTEN[id]
	var farbe: Color = Skilltree.ZWEIG_FARBEN[k.zweig]
	var n := baum.stufe(id)
	var hoch := Skilltree.max_stufe(id)
	_info_rahmen.border_color = Color(farbe, 0.85)
	var art := tr("Kernstück") if k.get("kern", false) else tr("Stufe %d von %d") % [n, hoch]
	_info_zweig.text = "%s  ·  %s" % [tr(Skilltree.ZWEIG_NAMEN[k.zweig]).to_upper(), art]
	_info_zweig.add_theme_color_override("font_color", farbe)
	_info_name.text = k.name
	_info_text.text = k.text
	_info_jetzt.text = tr("Jetzt: %s") % tr(Skilltree.stufen_text(id, n)) if n > 0 else tr("Noch nicht gelernt")
	if baum.verfuegbar(id):
		_info_zweig.text = "%s  ·  %s" % [tr(Skilltree.ZWEIG_NAMEN[k.zweig]).to_upper(), tr("Schalter")]
		_info_jetzt.text = tr(Skilltree.stufen_text(id, 1))
		_info_naechste.text = "Eingeschaltet" if baum.ist_an(id) else "Ausgeschaltet"
		_info_naechste.add_theme_color_override("font_color", GRUEN if baum.ist_an(id) else GRAU)
		_info_preis.text = ""
		_info_grund.text = "Klick oder Enter: ausschalten" if baum.ist_an(id) else "Klick oder Enter: einschalten"
		if Steuerung.pad_aktiv:
			_info_grund.text = tr("%s: ausschalten" if baum.ist_an(id) else "%s: einschalten") % Belegung.knopf(JOY_BUTTON_A)
		_info_grund.add_theme_color_override("font_color", farbe.lerp(Color.WHITE, 0.4))
		return
	var grund := baum.hindernis(id)
	if Skilltree.ist_ausruestbar(id) and n > 0:
		_info_jetzt.text += "\n" + (tr("Ausgerüstet") if baum.ausgeruestet(id) else tr("Abgelegt: wirkt gerade nicht"))
	if n >= hoch:
		_info_naechste.text = "Voll ausgebaut"
		_info_preis.text = ""
		_info_grund.text = ""
		if Skilltree.ist_ausruestbar(id):
			_info_grund.text = _umlegen_text(id)
			_info_grund.add_theme_color_override("font_color", farbe.lerp(Color.WHITE, 0.4))
		return
	_info_naechste.text = (tr("Stufe %d: %s") % [n + 1, tr(Skilltree.stufen_text(id, n + 1))]) if hoch > 1 else tr(Skilltree.stufen_text(id, 1))
	_info_naechste.add_theme_color_override("font_color", farbe.lerp(Color.WHITE, 0.55))
	var preis := Skilltree.kosten(id, n)
	_info_preis.text = tr("%d Kernsplitter") % preis
	if grund == "":
		_info_grund.text = tr("%s: lernen") % Belegung.knopf(JOY_BUTTON_A) if Steuerung.pad_aktiv else "Klick oder Enter: lernen"
		_info_grund.add_theme_color_override("font_color", GRUEN)
	elif grund == "Zu wenig Kernsplitter":
		_info_grund.text = tr("Es fehlen noch %d Kernsplitter. Jede Welle bringt drei.") % (preis - baum.splitter)
		_info_grund.add_theme_color_override("font_color", Color(1.0, 0.72, 0.4))
	else:
		var zusatz := ""
		var schwelle: int = k.get("einsatz", 0)
		if grund.begins_with("Erst %d" % schwelle) and schwelle > 0:
			zusatz = tr(" (jetzt %d)") % baum.einsatz(k.zweig)
		_info_grund.text = baum.hindernis_text(id) + zusatz
		_info_grund.add_theme_color_override("font_color", GRAU)


## Lernt die nächste Stufe eines Knotens und speichert. Gibt false zurück, wenn es nicht geht.
## Hinweis, wie man einen gelernten Perk der Tiefenschicht an- oder ablegt.
func _umlegen_text(id: String) -> String:
	var baum := Steuerung.skilltree
	var y := Belegung.knopf(JOY_BUTTON_Y)
	if baum.ausgeruestet(id):
		return tr("%s: ablegen") % y if Steuerung.pad_aktiv else tr("Rechtsklick oder R: ablegen")
	if baum.belegt() >= baum.plaetze():
		return tr("Alle %d Plätze belegt: erst einen anderen Perk ablegen (Rechtsklick)") % baum.plaetze()
	return tr("%s: ausrüsten") % y if Steuerung.pad_aktiv else tr("Rechtsklick oder R: ausrüsten")


## Perk der Tiefenschicht an- oder ablegen (Rechtsklick, R; voll ausgebaut auch Klick). Speichert gleich.
func umlegen(id: String) -> bool:
	var ok := Steuerung.skilltree.ausruesten(id) == ""
	if ok:
		Steuerung._speichern()
		if menue and menue._bestaetigen:
			menue._bestaetigen.play()
	auffrischen()
	_waehlen(id)
	return ok


## Gelernte Schalter schaltet ein Klick an oder aus; voll ausgebaute Perks der Tiefenschicht legt er an oder ab.
func lernen(id: String) -> bool:
	var baum := Steuerung.skilltree
	if Skilltree.ist_ausruestbar(id) and baum.stufe(id) >= Skilltree.max_stufe(id):
		return umlegen(id)
	var ok := baum.umschalten(id) if baum.verfuegbar(id) else baum.lernen(id)
	if ok:
		Steuerung._speichern()
		(knoepfe[id] as Skillknoten).feiern()
		if menue and menue._bestaetigen:
			menue._bestaetigen.play()
	auffrischen()
	_waehlen(id)
	return ok


func _zuruecksetzen() -> void:
	if _neu_sicher_bis == 0:
		_neu_sicher_bis = Time.get_ticks_msec() + 3000
		_neu.text = "Wirklich? Noch mal klicken"
		return
	_neu_sicher_bis = 0
	_neu.text = "Alles zurücksetzen"
	Steuerung.skilltree.zuruecksetzen()
	Steuerung._speichern()
	auffrischen()


func _unhandled_input(event: InputEvent) -> void:
	var r: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R
	var knopf := (event as InputEventJoypadButton).button_index if event is InputEventJoypadButton and event.pressed else -1
	if (r or knopf == JOY_BUTTON_Y) and Skilltree.ist_ausruestbar(gewaehlt):
		get_viewport().set_input_as_handled()
		umlegen(gewaehlt)
		return
	if knopf in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:   # Gamepad: LB/RB blättern die Seiten
		get_viewport().set_input_as_handled()
		zeige_seite(posmod(seite + (1 if knopf == JOY_BUTTON_RIGHT_SHOULDER else -1), Skilltree.SEITEN.size()))
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()


# --- Bausteine (Schrift und Knöpfe wie im Hauptmenü) ----------------------------------------------------

func _text(text: String, groesse: int, farbe: Color) -> Label:
	if menue:
		return menue._text(text, int(groesse * _masstab), farbe)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(groesse * _masstab))
	l.add_theme_color_override("font_color", farbe)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _knopf(text: String, groesse: int, mindest: Vector2) -> Button:
	if menue:
		return menue._knopf(text, int(groesse * _masstab), mindest * _masstab)
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = mindest * _masstab
	return b


func _gesperrt(abstand: int, gewicht := 0.0) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.spacing_glyph = abstand
	f.variation_embolden = gewicht
	return f


func _linie() -> Control:
	var l := ColorRect.new()
	l.color = Color(1, 1, 1, 0.08)
	l.custom_minimum_size = Vector2(0, 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
